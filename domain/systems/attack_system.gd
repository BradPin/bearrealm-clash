extends Node
class_name AttackSystem

var bus: EventBus
var game_match: Match
var damage: DamageSystem
var targeting: Targeting
var card_db: CardDB
var broker: DecisionBroker

func _init(_bus: EventBus, _match: Match, _damage: DamageSystem, _targeting: Targeting, _card_db: CardDB, _broker: DecisionBroker) -> void:
	bus = _bus
	game_match = _match
	damage = _damage
	targeting = _targeting
	card_db = _card_db
	broker = _broker


# === 出牌並執行攻擊（完整流程，包含卡牌區域轉移）===
func play_attack_card(attacker_id: int, card_id: String, target_id: int) -> void:
	var attacker = game_match.players[attacker_id]
	
	# 1. 出牌前事件
	var play_ctx = {
		"player_id": attacker_id,
		"card_id": card_id,
		"action_type": "attack",
		"target_id": target_id
	}
	bus.emit(&"card.play.pre", play_ctx)
	
	# 2. 出牌動作：手牌 → 施法區
	if not attacker.play_card_to_casting(card_id):
		push_error("[AttackSystem] 無法將卡牌移至施法區: %s" % card_id)
		return
	
	# 3. 出牌時事件
	bus.emit(&"card.play.on", play_ctx)
	
	# 4. 發動攻擊行動（插入攻擊時間軸）
	perform_attack(attacker_id, card_id, target_id)
	
	# 5. 棄牌動作：施法區 → 棄牌區
	if not attacker.discard_from_casting(card_id):
		push_error("[AttackSystem] 無法將卡牌從施法區棄置: %s" % card_id)
	
	# 6. 出牌後事件
	bus.emit(&"card.play.post", play_ctx)


# === 執行攻擊（僅攻擊階段，不處理卡牌區域轉移）===
func perform_attack(attacker_id: int, card_id: String, target_id: int) -> void:
	var card = card_db.get_by_code(card_id)
	var _target = game_match.players[target_id]
	var attack_ctx = {
		"source_id": attacker_id,
		"target_id": target_id,
		"card_id": card_id,
		"element": card.get("element", "NATURE"),
		"base_damage": card.get("base_damage", 2)
	}
	bus.emit(&"attack.declare.pre", attack_ctx)
	bus.emit(&"attack.declare.on", attack_ctx)
	bus.emit(&"attack.declare.post", attack_ctx)
	bus.emit(&"attack.targeted.pre", attack_ctx)
	bus.emit(&"attack.targeted.on", attack_ctx)
	bus.emit(&"attack.targeted.post", attack_ctx)
	# 反應窗口：交由 abilities 自註冊者處理（例如應戰/保護）
	if not attack_ctx.has("hit"):
		attack_ctx["hit"] = true
	bus.emit(&"attack.react.on", attack_ctx)
	bus.emit(&"attack.hit.pre", attack_ctx)
	bus.emit(&"attack.hit.on", attack_ctx)
	bus.emit(&"attack.hit.post", attack_ctx)
	# 若被能力設為未命中（hit=false），則不造成傷害
	if bool(attack_ctx.get("hit", true)):
		damage.resolve_damage(attacker_id, target_id, String(attack_ctx.get("element")), int(attack_ctx.get("base_damage", 2)))
	# 攻擊結束（pre/on/post）
	bus.emit(&"attack.resolve.pre", attack_ctx)
	bus.emit(&"attack.resolve.on", attack_ctx)
	bus.emit(&"attack.resolve.post", attack_ctx)
