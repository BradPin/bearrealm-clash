extends Node
class_name EffectResolver

var bus: EventBus
var game_match: Match


func _init(_bus: EventBus, _match: Match) -> void:
	bus = _bus
	game_match = _match


func run(steps: Array, ctx: Dictionary) -> void:
	for step in steps:
		var op: String = step.get("op", "")
		match op:
			"attack":
				_op_attack(step, ctx)
			"attach_status":
				_op_attach_status(step, ctx)
			"deal_damage":
				_op_deal_damage(step, ctx)
			"draw_cards":
				_op_draw_cards(step, ctx)
			_:
				push_warning("Unknown op: %s" % op)


func _op_attack(step: Dictionary, ctx: Dictionary) -> void:
	var src = int(ctx.get("source_id"))
	var element = step.get("element", "neutral")
	var base = int(step.get("base_damage", 1))
	var tgt = _resolve_target(step.get("target"), ctx)
	game_match.damage_system.resolve_attack(src, tgt, element, base)


func _op_attach_status(step: Dictionary, ctx: Dictionary) -> void:
	var tgt = _resolve_target(step.get("target", {"relation": "enemy"}), ctx)
	var status_id: String = step.get("status_id", "")
	var props: Dictionary = step.get("props", {})
	game_match.players[tgt].add_status(status_id, props)
	bus.emit(&"Status:Attached", {"player_id": tgt, "status_id": status_id})


func _op_deal_damage(step: Dictionary, ctx: Dictionary) -> void:
	var amt = int(step.get("amount", 1))
	var src = int(ctx.get("source_id"))
	var tgt = _resolve_target(step.get("target"), ctx)
	var element = step.get("element", "neutral")
	game_match.damage_system.resolve_attack(src, tgt, element, amt)


func _op_draw_cards(step: Dictionary, ctx: Dictionary) -> void:
	var tgt = _resolve_target(step.get("target"), ctx)
	var cnt = int(step.get("count", 1))
	game_match.players[tgt].draw(cnt)


func _resolve_target(spec: Dictionary, ctx: Dictionary) -> int:
	if spec.has("fixed"):
		return int(spec.get("fixed"))
	# Fallback to enemy-of-source
	var src = int(ctx.get("source_id"))
	var enemies = game_match.get_enemy_ids(src)
	return enemies[0]
