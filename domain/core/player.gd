extends Node
class_name Player

# 基本資訊
var id: int
var player_name: String
var team: Types.Team

# 遊戲屬性
var power: int = 0 # 能量，初始為0
var shield: int = 0 # 護盾，上限3

# 牌組管理（區域）
var library: Array[String] = [] # 牌庫（抽完會死掉的36張牌）
var hand: Array[String] = [] # 手牌區
var casting: Array[String] = [] # 施法區（出牌時的暫時區域）
var pile: Array[String] = [] # 棄牌堆（pile）
var front: Array[String] = [] # 前場區（放置持續/面前的牌）
var void_zone: Array[String] = [] # 虛無區（被移除遊戲的牌）

# 狀態效果
var statuses: Array[Dictionary] = [] # each: {id:String, props:Dictionary}
var _status_subs: Dictionary = {} # status_id -> Array[Dictionary{evt, handler}]
var _hand_subs: Dictionary = {} # card_code -> Array[Dictionary{evt, handler}]
var bus: EventBus
var card_db: CardDB
var match_ref


func _init(_id: int, _name: String) -> void:
	id = _id
	player_name = _name


func _require_infra(where: String) -> bool:
	if bus == null or match_ref == null:
		push_error("[Player %s] Missing dependencies (bus/match_ref) at %s" % [str(id), where])
		return false
	return true


func draw(n: int) -> void:
	if not _require_infra("draw"):
		return
	# 事件：draw.pre（宣告本次抽牌意圖與數量）
	bus.emit(&"draw.pre", {"player_id": id, "count": n})
	# 陣亡判定：若牌庫數量不足以完成本次抽牌，直接宣告陣亡
	if library.size() < n:
		if match_ref != null and match_ref.has_method("_handle_player_death"):
			match_ref._handle_player_death(self)
		return
	# 事件：draw.on（抽牌時窗口；一次性，依 CSV 規格）
	bus.emit(&"draw.on", {"player_id": id, "count": n})
	# 抽牌行為：將牌庫頂的 n 張放入手牌
	for i in n:
		var card_code = library.pop_front()
		hand.append(card_code)
		_register_card_abilities(card_code)
	# 事件：draw.post（抽牌結束）
	bus.emit(&"draw.post", {"player_id": id, "count": n})


# === 卡牌區域轉移方法 ===

# 出牌：手牌 → 施法區
func play_card_to_casting(card_id: String) -> bool:
	if not _require_infra("play_card_to_casting"):
		return false
	var index = hand.find(card_id)
	if index == -1:
		push_error("[Player %d] 嘗試打出不在手牌中的卡: %s" % [id, card_id])
		return false
	# 移除手牌技能訂閱
	on_hand_card_removed(card_id)
	# 移動卡牌
	hand.remove_at(index)
	casting.append(card_id)
	# 發送區域轉移事件
	if bus:
		bus.emit(&"zone.move.on", {
			"player_id": id,
			"card_id": card_id,
			"from": "hand",
			"to": "casting"
		})
	return true


# 棄牌：施法區 → 棄牌區
func discard_from_casting(card_id: String) -> bool:
	if not _require_infra("discard_from_casting"):
		return false
	var index = casting.find(card_id)
	if index == -1:
		push_error("[Player %d] 嘗試從施法區棄牌，但卡不在施法區: %s" % [id, card_id])
		return false
	# 移動卡牌（面朝下置於棄牌區頂部）
	casting.remove_at(index)
	pile.append(card_id)
	# 發送區域轉移事件
	if bus:
		bus.emit(&"zone.move.on", {
			"player_id": id,
			"card_id": card_id,
			"from": "casting",
			"to": "pile"
		})
	return true


# 棄牌：手牌 → 棄牌區
func discard_from_hand(card_id: String) -> bool:
	if not _require_infra("discard_from_hand"):
		return false
	var index = hand.find(card_id)
	if index == -1:
		push_error("[Player %d] 嘗試從手牌棄牌，但卡不在手牌: %s" % [id, card_id])
		return false
	# 移除手牌技能訂閱
	on_hand_card_removed(card_id)
	# 移動卡牌
	hand.remove_at(index)
	pile.append(card_id)
	# 發送區域轉移事件
	if bus:
		bus.emit(&"zone.move.on", {
			"player_id": id,
			"card_id": card_id,
			"from": "hand",
			"to": "pile"
		})
	return true


func add_status(status_id: String, props := {}, stacks: int = 1) -> void:
	if not _require_infra("add_status"):
		return
	if stacks <= 0:
		return
	# 依據狀態資料的 stack_limit 做上限裁切
	var status_data := _load_status(status_id)
	var limit := int(status_data.get("stack_limit", -1))
	var current := get_status_stacks(status_id)
	var addable := stacks
	if limit >= 0:
		addable = min(stacks, max(0, limit - current))
	if addable <= 0:
		return
	var was_zero := current == 0
	for i in addable:
		statuses.append({"id": status_id, "props": props})
	if was_zero:
		_register_status_abilities(status_id)


func remove_status(status_id: String, stacks: Variant = null) -> void:
	if not _require_infra("remove_status"):
		return
	var to_remove: int
	if stacks == null:
		to_remove = get_status_stacks(status_id)
	else:
		to_remove = int(stacks)
	if to_remove <= 0:
		return
	var remaining := to_remove
	var new_list: Array[Dictionary] = []
	for s in statuses:
		if remaining > 0 and String(s.get("id", "")) == status_id:
			remaining -= 1
			continue
		new_list.append(s)
	statuses = new_list
	if get_status_stacks(status_id) == 0:
		_unregister_status_abilities(status_id)

func on_hand_card_removed(card_code: String) -> void:
	if not _require_infra("on_hand_card_removed"):
		return
	# 卡牌離手：退訂其 abilities 事件
	if not _hand_subs.has(card_code):
		return
	for rec in _hand_subs[card_code]:
		bus.unsubscribe(rec.evt, rec.handler)
	_hand_subs.erase(card_code)

func _register_status_abilities(status_id: String) -> void:
	if not _require_infra("_register_status_abilities"):
		return
	var status_data := _load_status(status_id)
	var handlers: Array = []
	for ability in status_data.get("abilities", []):
		var when := String(ability.get("when", ""))
		if when == "":
			continue
		# TODO: 支援 abilities.condition 的判斷與上下文評估，移除此暫時跳過
		if ability.has("condition"):
			continue
		var handler := func(payload: Dictionary):
			if match_ref and match_ref.effect_resolver:
				match_ref.effect_resolver.run(ability.get("effects", []), {
					"owner_id": id,
					"source_id": id
				}.merged(payload))
		bus.subscribe(when , handler)
		handlers.append({"evt": StringName(when ), "handler": handler})
	_status_subs[status_id] = handlers

func _unregister_status_abilities(status_id: String) -> void:
	if not _status_subs.has(status_id):
		return
	for rec in _status_subs[status_id]:
		bus.unsubscribe(rec.evt, rec.handler)
	_status_subs.erase(status_id)

func _register_card_abilities(card_code: String) -> void:
	if not _require_infra("_register_card_abilities") or card_db == null:
		return
	var card := card_db.get_by_code(card_code)
	var handlers: Array = []
	for ability in card.get("abilities", []):
		var when := String(ability.get("when", ""))
		if when == "":
			continue
		# TODO: 支援 abilities.condition 的判斷與上下文評估，移除此暫時跳過
		if ability.has("condition"):
			continue
		var handler := func(payload: Dictionary):
			if match_ref and match_ref.effect_resolver:
				match_ref.effect_resolver.run(ability.get("effects", []), {
					"owner_id": id,
					"source_id": id
				}.merged(payload))
		bus.subscribe(when , handler)
		handlers.append({"evt": StringName(when ), "handler": handler})
	_hand_subs[card_code] = handlers

func _load_status(status_id: String) -> Dictionary:
	var path = "res://data/status/%s.json" % status_id
	if not FileAccess.file_exists(path):
		return {}
	var txt = FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(txt)
	return data if typeof(data) == TYPE_DICTIONARY else {}


# === Status stacks API ===
func get_status_stacks(status_id: String) -> int:
	var n := 0
	for s in statuses:
		if String(s.get("id", "")) == status_id:
			n += 1
	return n
