extends Node
class_name DamageSystem

var bus: EventBus
var game_match: Match


func _init(_bus: EventBus, _match: Match) -> void:
	bus = _bus
	game_match = _match


func resolve_damage(source_id: int, target_id: int, element: String, base_damage: int) -> void:
	# 統一 context 欄位命名
	var ctx = {"source_id": source_id, "target_id": target_id, "element": element, "damage": base_damage}
	# 1) 宣告傷害
	bus.emit(&"damage.start.pre", ctx)
	bus.emit(&"damage.start.on", ctx)
	bus.emit(&"damage.start.post", ctx)
	# 2) 調整傷害
	bus.emit(&"damage.adjust.pre", ctx)
	bus.emit(&"damage.adjust.on", ctx)
	bus.emit(&"damage.adjust.post", ctx)
	# 若調整後為 0，直接結束傷害階段
	if int(ctx.get("damage", 0)) <= 0:
		return
	# 3) 受到傷害（窗口）
	bus.emit(&"damage.receive.pre", ctx)
	bus.emit(&"damage.receive.on", ctx)
	bus.emit(&"damage.receive.post", ctx)
	# 4) 抵擋（護盾等）
	var pid: int = int(ctx["target_id"])
	var damage_before: int = int(ctx["damage"])
	# 護盾以狀態層數表示：status_shield 疊層數
	var shield_stacks: int = game_match.players[pid].get_status_stacks("status_shield")
	var absorbed: int = min(damage_before, shield_stacks)
	if absorbed > 0:
		game_match.players[pid].remove_status("status_shield", absorbed)
		ctx["damage"] = max(0, damage_before - absorbed)
	bus.emit(&"damage.reduce", {
		"target_id": pid,
		"absorbed": absorbed,
		"shield_after": game_match.players[pid].get_status_stacks("status_shield")
	})
	# 若抵擋後為 0，直接結束傷害階段
	if int(ctx.get("damage", 0)) <= 0:
		return
	# 5) 結算傷害 + 插入抽牌
	bus.emit(&"damage.resolved.pre", ctx)
	bus.emit(&"damage.resolved.on", ctx)
	# 抽牌：由 Player.draw 內自行發出 draw.* 事件
	_draw_on_damage(ctx)
	bus.emit(&"damage.resolved.post", ctx)

func _draw_on_damage(ctx: Dictionary) -> void:
	var pid = int(ctx["target_id"]) # wounded player draws cards equal to damage
	game_match.players[pid].draw(int(ctx["damage"]))
