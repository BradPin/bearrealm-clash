extends Node
class_name GameService

var bus: EventBus
var broker: DecisionBroker
var match_instance: Match
var auto_decision_enabled: bool = true

func _init(_bus: EventBus, _broker: DecisionBroker, _match: Match) -> void:
	bus = _bus
	broker = _broker
	match_instance = _match
	# Hook MVP auto-decisions
	if auto_decision_enabled and broker and not broker.decision_requested.is_connected(_on_decision_requested):
		broker.decision_requested.connect(_on_decision_requested)

func start() -> void:
	match_instance.start_first_turn()

func run_current_turn() -> void:
	match_instance.run_current_turn()

func current_player_name() -> String:
	return match_instance.players[match_instance.current_player_idx].player_name

func _on_decision_requested(id: String, kind: String, options: Array, _meta: Dictionary) -> void:
	var result: Variant = null
	match kind:
		"choose_action":
			if options.is_empty():
				result = null
			else:
				result = 0
		"choose_target":
			if options.is_empty():
				result = null
			else:
				result = options[0]
		"choose_defense":
			if options.has("take_damage"):
				result = "take_damage"
			elif options.has("counter"):
				result = "counter"
			else:
				if options.is_empty():
					result = null
				else:
					result = options[0]
		"choose_counter_card":
			if options.is_empty():
				result = null
			else:
				result = options[0]
		"choose_counter_target":
			if options.is_empty():
				result = null
			else:
				result = options[0]
		"choose_prepare_value":
			result = 1
		_:
			if options.is_empty():
				result = null
			else:
				result = options[0]
	if broker:
		broker.resolve(id, result)
