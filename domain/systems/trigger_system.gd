extends Node
class_name TriggerSystem

var bus: EventBus
var game_match: Match
var resolver: EffectResolver


func _init(_bus: EventBus, _match: Match, _resolver: EffectResolver) -> void:
	bus = _bus
	game_match = _match
	resolver = _resolver
	bus.subscribe(&"PhaseStarted", _on_phase_started)


func _on_phase_started(p: Dictionary) -> void:
	if p.get("phase") != "START":
		return
	var pid = int(p.get("player_id"))
	var player = game_match.players[pid]
	for s in player.statuses:
		if s.get("id") == "status_poison":
			# Execute poison: deal spell damage to self equal to props.damage
			var dmg = int(s.get("props", {}).get("damage", 1))
			resolver.run(
				[
					{
						"op": "deal_damage",
						"amount": dmg,
						"target": {"fixed": pid},
						"tags": ["spell"],
						"element": "poison"
					}
				],
				{"source_id": pid}
			)
