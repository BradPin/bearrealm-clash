extends Node
class_name ActionSystem

var bus: EventBus
var broker: DecisionBroker
var game_match: Match
var resolver: EffectResolver
var targeting: Targeting
var card_db: CardDB


func _init(
	_bus: EventBus,
	_broker: DecisionBroker,
	_match: Match,
	_resolver: EffectResolver,
	_targeting: Targeting,
	_card_db: CardDB
) -> void:
	bus = _bus
	broker = _broker
	game_match = _match
	resolver = _resolver
	targeting = _targeting
	card_db = _card_db
	bus.subscribe(&"RequestActions", func(p): await _do_actions(p.get("player_id")))


func _do_actions(pid: int) -> void:
	var actions_taken := 0
	var player = game_match.players[pid]
	var character = player.character
	character.reset_action_points()
	character.add_action_points(ActionResource.Type.ATTACK, 1)
	while true:
		var available_actions = character.get_available_actions(player, card_db)
		var valid_actions = available_actions.filter(func(action): return character.can_execute_action(action, player))
		if valid_actions.is_empty():
			break
		var action_choice = await _choose_action(valid_actions, pid)
		if action_choice.is_empty():
			break
		await _execute_action(action_choice, player, character)
		actions_taken += 1
		var action_description = character.get_action_points_description()
		if action_description == "無可用行動":
			break
	bus.emit(&"ActionsCompleted", {"player_id": pid, "actions_taken": actions_taken})


func _choose_action(available_actions: Array[Dictionary], pid: int) -> Dictionary:
	var action_names = []
	for action in available_actions:
		var source_text = ""
		match action.get("source"):
			"card":
				source_text = "[卡牌] "
			"character":
				source_text = "[技能] "
		action_names.append(source_text + action.get("name"))
	var choice_index = await broker.request("choose_action", action_names, {"player_id": pid})
	if choice_index >= 0 and choice_index < available_actions.size():
		return available_actions[choice_index]
	return {}


func _execute_action(action: Dictionary, player: Player, character) -> void:
	var action_type = action.get("type")
	match action_type:
		"card_action":
			await _execute_card_action(action, player, character)
		"prepare_action":
			await _execute_prepare_action(action, player, character)
		_:
			character.execute_action(action, player, game_match)


func _execute_card_action(action: Dictionary, player: Player, character) -> void:
	var _card_id = action.get("card_id")
	var ability = action.get("ability")
	var _card = action.get("card")
	match ability.get("cost", {}).get("consume", ""):
		"ATTACK":
			await _execute_attack_card(action, player, character)
		"SPELL":
			await _execute_spell_card(action, player, character)
		_:
			character.execute_action(action, player, game_match)


func _execute_attack_card(action: Dictionary, player: Player, character) -> void:
	var card_id = action.get("card_id")
	var ability = action.get("ability")
	var target_options = targeting.find_targets(ability.get("target", {"relation": "enemy", "count": 1}), player.id)
	var target_id = await broker.request("choose_target", target_options, {"player_id": player.id})
	if target_id == null or target_id == "":
		return
	var _action_data = {"card_id": card_id, "target_id": target_id}
	character.execute_action(action, player, game_match)
	if game_match.attack_system != null:
		game_match.attack_system.perform_attack(player.id, card_id, target_id)
	else:
		push_error("AttackSystem not initialized; cannot perform attack")


func _execute_spell_card(action: Dictionary, player: Player, character) -> void:
	var _card_id = action.get("card_id")
	var ability = action.get("ability")
	var target_spec = ability.get("target")
	if target_spec:
		var target_options = targeting.find_targets(target_spec, player.id)
		if target_options.size() > 1:
			var target_id = await broker.request("choose_target", target_options, {"player_id": player.id})
			if target_id == null or target_id == "":
				return
	character.execute_action(action, player, game_match)


func _execute_prepare_action(action: Dictionary, player: Player, character) -> void:
	var _action_name = action.get("name")
	var x_value = await broker.request("choose_prepare_value", [1, 2, 3], {"player_id": player.id})
	if x_value == null:
		return
	var _action_data = {"x_value": x_value}
	character.execute_action(action, player, game_match)
