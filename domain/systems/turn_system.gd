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


func _init(_bus: EventBus, _match: Match) -> void:
	bus = _bus
	game_match = _match


func run_turn(pid: int) -> void:
	_phase_turn_start(pid)
	_phase_prepare(pid)
	await _phase_action(pid)
	_phase_turn_end(pid)


func _phase_turn_start(pid: int) -> void:
	bus.emit(&"phase.turn_start.pre", {"player_id": pid})
	bus.emit(&"phase.turn_start.on", {"player_id": pid})
	bus.emit(&"phase.turn_start.post", {"player_id": pid})

func _phase_prepare(pid: int) -> void:
	bus.emit(&"phase.prepare.pre", {"player_id": pid})
	# 調整抽牌窗口（毒等在此介入）
	bus.emit(&"phase.prepare.adjust", {"player_id": pid})
	# 目前抽牌仍由 Match 管理；此處僅發事件
	bus.emit(&"phase.prepare.on", {"player_id": pid})
	bus.emit(&"phase.prepare.post", {"player_id": pid})

func _phase_action(pid: int) -> void:
	bus.emit(&"phase.action_start.pre", {"player_id": pid})
	bus.emit(&"phase.action_start.on", {"player_id": pid})
	bus.emit(&"phase.action_start.post", {"player_id": pid})
	bus.emit(&"RequestActions", {"player_id": pid})
	var timeout = timeout_config.get("action_phase", 120.0)
	var action_result = await bus.wait_for_signal_with_timeout(&"ActionsCompleted", timeout)
	if action_result == null:
		_handle_action_timeout(pid)
		return
	bus.emit(&"phase.action_end.pre", {"player_id": pid})
	bus.emit(&"phase.action_end.on", {"player_id": pid})
	bus.emit(&"phase.action_end.post", {"player_id": pid})

func _phase_turn_end(pid: int) -> void:
	bus.emit(&"phase.turn_end.pre", {"player_id": pid})
	bus.emit(&"phase.turn_end.on", {"player_id": pid})
	bus.emit(&"phase.turn_end.post", {"player_id": pid})

func _handle_action_timeout(pid: int) -> void:
	bus.emit(&"ActionTimeout", {"player_id": pid, "action_type": "action_phase"})
	print("Action phase timed out for player: ", pid)
	bus.emit(&"phase.action_end.on", {"player_id": pid})
	bus.emit(&"phase.action_end.post", {"player_id": pid})

func update_timeout_config(new_config: Dictionary) -> void:
	timeout_config.merge(new_config)
	print("TurnSystem timeout config updated: ", timeout_config)
