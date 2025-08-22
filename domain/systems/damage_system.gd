extends Node
class_name DamageSystem

var bus: EventBus
var game_match: Match


func _init(_bus: EventBus, _match: Match) -> void:
	bus = _bus
	game_match = _match


func resolve_attack(src: int, tgt: int, element: String, base_damage: int) -> void:
	var ctx = {"src": src, "tgt": tgt, "element": element, "damage": base_damage}
	bus.emit(&"Damage:Start", ctx)
	bus.emit(&"Damage:Modify", ctx)
	bus.emit(&"Damage:Shield", ctx)
	_apply_damage(ctx)
	bus.emit(&"Damage:Apply", ctx)
	_draw_on_damage(ctx)
	bus.emit(&"Damage:Draw", ctx)


func _apply_damage(ctx: Dictionary) -> void:
	# MVP: no HP; we only log application.
	print(
		"[DAMAGE] ", ctx["src"], " -> ", ctx["tgt"], " : ", ctx["damage"], " (", ctx["element"], ")"
	)


func _draw_on_damage(ctx: Dictionary) -> void:
	var pid = int(ctx["tgt"]) # wounded player draws cards equal to damage
	game_match.players[pid].draw(int(ctx["damage"]))
