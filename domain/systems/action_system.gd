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
	var done := false
	while not done:
		var options = _gather_options(pid)
		var pick = await broker.request("choose_action", options, {"player_id": pid})
		match pick:
			"spell":
				await _play_spell(pid)
			"attack":
				await _play_attack(pid)
			_:
				done = true

	# Signal that actions are completed
	bus.emit(&"ActionsCompleted", {"player_id": pid})


func _gather_options(pid: int) -> Array[String]:
	var p = game_match.players[pid]
	var opts: Array[String] = []
	if p.hand.any(func(cid): return card_db.get_type(cid) == "spell"):
		opts.append("spell")
	if p.hand.any(func(cid): return card_db.get_type(cid) == "attack"):
		opts.append("attack")
	opts.append("end")
	return opts


func _play_spell(pid: int) -> void:
	var p = game_match.players[pid]
	var spells = p.hand.filter(func(cid): return card_db.get_type(cid) == "spell")
	if spells.is_empty():
		return
	var card_id = await broker.request("choose_spell_card", spells, {"player_id": pid})
	var card = card_db.get_card(card_id)
	# Target selection may be requested by effect steps later
	resolver.run(card.get("play", []), {"source_id": pid})
	p.hand.erase(card_id)
	p.discard.append(card_id)
	bus.emit(&"Card:Played", {"player_id": pid, "card_id": card_id})


func _play_attack(pid: int) -> void:
	var p = game_match.players[pid]
	var attacks = p.hand.filter(func(cid): return card_db.get_type(cid) == "attack")
	if attacks.is_empty():
		return
	var card_id = await broker.request("choose_attack_card", attacks, {"player_id": pid})
	var card = card_db.get_card(card_id)
	var tgt_opts = targeting.find_targets({"relation": "enemy", "count": 1}, pid)
	var tgt = await broker.request("choose_target", tgt_opts, {"player_id": pid})
	resolver.run(
		[
			{
				"op": "attack",
				"element": card.get("element", "neutral"),
				"base_damage": card.get("base_damage", 1),
				"target": {"fixed": tgt}
			}
		],
		{"source_id": pid}
	)
	p.hand.erase(card_id)
	p.discard.append(card_id)
	bus.emit(&"Card:Played", {"player_id": pid, "card_id": card_id})
