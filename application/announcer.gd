extends Node

var bus: EventBus
var logger

func _init(_bus: EventBus, _logger) -> void:
	bus = _bus
	logger = _logger

func start() -> void:
	if bus == null:
		return
	# 監聽戰鬥關鍵事件，轉為玩家可讀訊息
	bus.subscribe(&"attack.declare.on", _on_attack_declare)
	bus.subscribe(&"attack.resolve.on", _on_attack_resolve)
	bus.subscribe(&"damage.resolved.on", _on_damage_resolved)

func _announce(text: String, meta: Dictionary = {}) -> void:
	# 對外只發出 announce.on，UI 可統一訂閱
	if bus:
		bus.emit(&"announce.on", {"text": text, "meta": meta})
	if logger:
		logger.info("announce", {"text": text}.merged(meta))

func _on_attack_declare(p: Dictionary) -> void:
	var s := int(p.get("source_id", -1))
	var t := int(p.get("target_id", -1))
	var card_id := String(p.get("card_id", ""))
	_announce("玩家%s發動攻擊（%s）→ 玩家%s" % [str(s + 1), card_id, str(t + 1)], p)

func _on_attack_resolve(p: Dictionary) -> void:
	var s := int(p.get("source_id", -1))
	var t := int(p.get("target_id", -1))
	_announce("攻擊結束：玩家%s → 玩家%s" % [str(s + 1), str(t + 1)], p)

func _on_damage_resolved(p: Dictionary) -> void:
	var src := int(p.get("source_id", -1))
	var tgt := int(p.get("target_id", -1))
	var final := int(p.get("final_damage", p.get("base_damage", 0)))
	_announce("玩家%s 對 玩家%s 造成 %d 傷害" % [str(src + 1), str(tgt + 1), final], p)
