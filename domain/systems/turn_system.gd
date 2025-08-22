extends Node
class_name TurnSystem

var bus: EventBus
var game_match: Match
var timeout_config: Dictionary = {
	"action_phase": 120.0, # 行動階段：2分鐘
	"card_selection": 60.0, # 卡牌選擇：1分鐘
	"target_selection": 30.0, # 目標選擇：30秒
	"response_time": 15.0 # 應戰反應：15秒
}

const PHASES = ["START", "DRAW", "ACTION", "END"]


func _init(_bus: EventBus, _match: Match) -> void:
	bus = _bus
	game_match = _match


func run_turn(pid: int) -> void:
	_phase("START", pid)
	_phase("DRAW", pid)
	await _phase_action(pid)
	_phase("END", pid)


func _phase(phase_name: String, pid: int) -> void:
	bus.emit(&"PhaseStarted", {"phase": phase_name, "player_id": pid})
	if phase_name == "DRAW":
		game_match.players[pid].draw(1)
	bus.emit(&"PhaseEnded", {"phase": phase_name, "player_id": pid})


func _phase_action(pid: int) -> void:
	bus.emit(&"PhaseStarted", {"phase": "ACTION", "player_id": pid})
	bus.emit(&"RequestActions", {"player_id": pid})
	
	# 使用本地超時配置，避免依賴外部節點
	var timeout = timeout_config.get("action_phase", 120.0)
	
	# 使用超時等待
	var action_result = await bus.wait_for_signal_with_timeout(&"ActionsCompleted", timeout)
	
	if action_result == null:
		# 超時處理
		_handle_action_timeout(pid)
		return
	
	bus.emit(&"PhaseEnded", {"phase": "ACTION", "player_id": pid})

# 超時處理
func _handle_action_timeout(pid: int) -> void:
	bus.emit(&"ActionTimeout", {"player_id": pid, "action_type": "action_phase"})
	print("Action phase timed out for player: ", pid)
	
	# 自動恢復：跳過到結束階段
	bus.emit(&"PhaseEnded", {"phase": "ACTION", "player_id": pid})

# 更新超時配置（可選，用於動態調整）
func update_timeout_config(new_config: Dictionary) -> void:
	timeout_config.merge(new_config)
	print("TurnSystem timeout config updated: ", timeout_config)
