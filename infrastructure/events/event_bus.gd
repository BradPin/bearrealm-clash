extends Node
class_name EventBus

# Define signals for all events
signal PhaseStarted(phase, player_id)
signal PhaseEnded(phase, player_id)
signal RequestActions(player_id)
signal ActionsCompleted(player_id)
signal CardPlayed(player_id, card_id)

# 新增：錯誤處理信號
signal ActionTimeout(player_id, action_type)
# signal ActionError(player_id, error_message)  # 暫時註解，未來使用

var _listeners: Dictionary = {} # { StringName: Array[Callable] }


func subscribe(evt: StringName, cb: Callable) -> void:
	var arr: Array = _listeners.get(evt, [])
	arr.append(cb)
	_listeners[evt] = arr


func emit(evt: StringName, payload := {}) -> void:
	# Backward-compat aliases (temporary)
	var alias_map := {
		&"Card:Played": &"card.played.on",
		&"Player:Defeated": &"player.defeated.on",
		&"Match:Ended": &"match.ended.on",
		&"Damage:Dealt": &"damage.dealt.on",
		&"Attack:Resolved": &"attack.resolved",
		&"CounterAttack:Skipped": &"counter.skipped",
		&"Defense:ShieldUsed": &"defense.shield_used"
	}
	if alias_map.has(evt):
		evt = alias_map[evt]

	# Emit the signal if it exists
	match evt:
		"PhaseStarted":
			PhaseStarted.emit(payload.get("phase"), payload.get("player_id"))
		"PhaseEnded":
			PhaseEnded.emit(payload.get("phase"), payload.get("player_id"))
		"RequestActions":
			RequestActions.emit(payload.get("player_id"))
		"ActionsCompleted":
			ActionsCompleted.emit(payload.get("player_id"))
		"card.played.on":
			CardPlayed.emit(payload.get("player_id"), payload.get("card_id"))
	
	# Also call callbacks for backward compatibility
	for cb in _listeners.get(evt, []):
		cb.call_deferred(payload)
	# Also print for debugging / replay
	print("[EVENT] ", str(evt), " ", payload)


func unsubscribe(evt: StringName, cb: Callable) -> void:
	if _listeners.has(evt):
		var arr: Array = _listeners[evt]
		arr.erase(cb)
		if arr.is_empty():
			_listeners.erase(evt)

# 增強型等待方法 - 支援超時
func wait_for_signal_with_timeout(signal_name: StringName, timeout: float = 30.0) -> Variant:
	var timer = Timer.new()
	add_child(timer)
	timer.wait_time = timeout
	timer.one_shot = true
	
	var result = null
	var timeout_occurred = false
	
	# 使用信號連接來處理超時
	timer.timeout.connect(_on_timeout)
	
	# 啟動計時器
	timer.start()
	
	# 等待信號或超時
	if signal_name == "ActionsCompleted":
		# 使用 Godot 4 的 wait_for_signal 方法
		result = await ActionsCompleted
	elif signal_name == "PhaseStarted":
		result = await PhaseStarted
	elif signal_name == "PhaseEnded":
		result = await PhaseEnded
	
	# 檢查是否超時
	if timer.time_left <= 0:
		timeout_occurred = true
	
	# 清理計時器
	timer.queue_free()
	
	if timeout_occurred:
		ActionTimeout.emit(get_current_player_id(), signal_name)
		return null
	
	return result

# 超時處理回調
func _on_timeout() -> void:
	# 這個方法會在計時器超時時被調用
	pass

# 獲取當前玩家ID（需要從GameManager獲取）
func get_current_player_id() -> int:
	var game_manager = get_node_or_null("/root/GameManager")
	if game_manager:
		return game_manager.current_player_id
	return 0
