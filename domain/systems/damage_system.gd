extends Node
class_name DamageSystem

var bus: EventBus
var game_match: Match


func _init(_bus: EventBus, _match: Match) -> void:
	bus = _bus
	game_match = _match


func resolve_attack(src: int, tgt: int, element: String, base_damage: int) -> void:
	var ctx = {"src": src, "tgt": tgt, "element": element, "damage": base_damage}
	# dot-notation events per 事件列表.csv (minimal MVP sequence)
	bus.emit(&"damage.start.on", ctx)
	bus.emit(&"damage.adjust.on", ctx)

	# Reduce by shield here (MVP: simple flat reduction)
	var pid: int = int(ctx["tgt"])
	var shield_before: int = int(game_match.players[pid].shield)
	var damage_before: int = int(ctx["damage"])
	var absorbed: int = min(damage_before, shield_before)
	if absorbed > 0:
		game_match.players[pid].shield = max(0, shield_before - absorbed)
		ctx["damage"] = max(0, damage_before - absorbed)
		bus.emit(&"damage.reduce", {
			"tgt": pid,
			"absorbed": absorbed,
			"shield_after": game_match.players[pid].shield
		})
	else:
		bus.emit(&"damage.reduce", {"tgt": pid, "absorbed": 0, "shield_after": shield_before})
	_apply_damage(ctx)
	bus.emit(&"damage.resolved.on", ctx)
	_draw_on_damage(ctx)
	bus.emit(&"draw.on", ctx)


func _apply_damage(ctx: Dictionary) -> void:
	# MVP: no HP; we only log application.
	print(
		"[DAMAGE] ", ctx["src"], " -> ", ctx["tgt"], " : ", ctx["damage"], " (", ctx["element"], ")"
	)


func _draw_on_damage(ctx: Dictionary) -> void:
	var pid = int(ctx["tgt"]) # wounded player draws cards equal to damage
	game_match.players[pid].draw(int(ctx["damage"]))
