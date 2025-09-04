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
	var actions_taken := 0 # 記錄已執行的行動數量
	var player = game_match.players[pid]
	var character = player.character # 假設Player有character屬性
	
	# 重置行動資源（每回合開始時）
	character.reset_action_points()
	
	# 給予基礎行動資源（每回合1點）
	character.add_action_points(ActionResource.Type.ATTACK, 1)
	
	while true:
		# 從角色獲取可用行動
		var available_actions = character.get_available_actions(player, card_db)
		
		# 過濾掉不可用的行動
		var valid_actions = available_actions.filter(func(action):
			return character.can_execute_action(action, player)
		)
		
		if valid_actions.is_empty():
			break
		
		# 讓玩家選擇行動
		var action_choice = await _choose_action(valid_actions, pid)
		if action_choice.is_empty():
			break
		
		# 執行行動
		await _execute_action(action_choice, player, character)
		actions_taken += 1
		
		# 檢查是否還有行動資源
		var action_description = character.get_action_points_description()
		if action_description == "無可用行動":
			break

	# Signal that actions are completed
	bus.emit(&"ActionsCompleted", {"player_id": pid, "actions_taken": actions_taken})


# 讓玩家選擇行動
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
	return {} # 返回空字典而不是null


# 執行選擇的行動
func _execute_action(action: Dictionary, player: Player, character) -> void:
	var action_type = action.get("type")
	
	match action_type:
		"card_action":
			await _execute_card_action(action, player, character)
		"prepare_action":
			await _execute_prepare_action(action, player, character)
		_:
			# 特殊行動由角色自己處理
			character.execute_action(action, player, game_match)


# 執行卡牌行動
func _execute_card_action(action: Dictionary, player: Player, character) -> void:
	var _card_id = action.get("card_id")
	var ability = action.get("ability")
	var _card = action.get("card")
	
	# 根據卡牌類型執行不同的邏輯
	match ability.get("cost", {}).get("consume", ""):
		"ATTACK":
			await _execute_attack_card(action, player, character)
		"SPELL":
			await _execute_spell_card(action, player, character)
		_:
			# 其他類型的卡牌行動
			character.execute_action(action, player, game_match)


# 執行攻擊卡牌
func _execute_attack_card(action: Dictionary, player: Player, character) -> void:
	var card_id = action.get("card_id")
	var ability = action.get("ability")
	
	# 選擇目標
	var target_options = targeting.find_targets(ability.get("target", {"relation": "enemy", "count": 1}), player.id)
	var target_id = await broker.request("choose_target", target_options, {"player_id": player.id})
	if target_id == null or target_id == "":
		return
	
	# 構建行動資料
	var _action_data = {
		"card_id": card_id,
		"target_id": target_id
	}
	
	# 由角色執行攻擊
	character.execute_action(action, player, game_match)
	
	# 發起攻擊流程
	await resolve_attack(player.id, card_id, target_id)


# 執行法術卡牌
func _execute_spell_card(action: Dictionary, player: Player, character) -> void:
	var _card_id = action.get("card_id")
	var ability = action.get("ability")
	
	# 檢查是否需要選擇目標
	var target_spec = ability.get("target")
	if target_spec:
		var target_options = targeting.find_targets(target_spec, player.id)
		if target_options.size() > 1:
			var target_id = await broker.request("choose_target", target_options, {"player_id": player.id})
			if target_id == null or target_id == "":
				return
	
	# 由角色執行法術
	character.execute_action(action, player, game_match)


# 執行整備行動
func _execute_prepare_action(action: Dictionary, player: Player, character) -> void:
	var _action_name = action.get("name")
	
	# 選擇 X 值
	var x_value = await broker.request("choose_prepare_value", [1, 2, 3], {"player_id": player.id})
	if x_value == null:
		return
	
	# 構建行動資料
	var _action_data = {
		"x_value": x_value
	}
	
	# 由角色執行整備行動
	character.execute_action(action, player, game_match)


# 解析攻擊（供角色調用）
func resolve_attack(attacker_id: int, card_id: String, target_id: int) -> void:
	var card = card_db.get_by_code(card_id)
	var _attacker = game_match.players[attacker_id]
	var target = game_match.players[target_id]
	
	# 攻擊宣告（dot-notation）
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

	# 被指定為目標（targeted）
	bus.emit(&"attack.targeted.pre", attack_ctx)
	bus.emit(&"attack.targeted.on", attack_ctx)
	bus.emit(&"attack.targeted.post", attack_ctx)

	# 受攻擊者反應窗口
	bus.emit(&"attack.react.on", attack_ctx)
	var can_counter = _can_counter_attack(target, card.get("element", "NATURE"))
	var response = await _ask_counter_response(target_id, card_id, can_counter)

	if response == "counter":
		await _resolve_counter_attack(target_id, card_id, attacker_id)
		# 原攻擊時間軸到此收束
		bus.emit(&"attack.resolve.on", attack_ctx)
		return

	# 命中/非命中（MVP：未選 counter 視為命中）
	bus.emit(&"attack.hit.pre", attack_ctx)
	bus.emit(&"attack.hit.on", attack_ctx)
	bus.emit(&"attack.hit.post", attack_ctx)

	# 若玩家選了 shield，仍改由 damage.reduce 統一處理（此處僅記錄保護意圖）
	if response == "shield":
		bus.emit(&"attack.protect.on", attack_ctx)

	# 造成傷害（統一交由 DamageSystem）
	game_match.damage_system.resolve_attack(attacker_id, target_id, String(attack_ctx.get("element")), int(attack_ctx.get("base_damage", 2)))

	# 攻擊結束
	bus.emit(&"attack.resolve.on", attack_ctx)


# 檢查是否可以應戰
func _can_counter_attack(target: Player, attack_element: String) -> bool:
	return target.hand.any(func(cid):
		var card = card_db.get_by_code(cid)
		return card.get("type") == "ATTACK" and card.get("element") == attack_element
	)


# 詢問應戰回應
func _ask_counter_response(target_id: int, attack_card_id: String, can_counter: bool) -> String:
	var options = ["take_damage"]
	
	if can_counter:
		options.append("counter")
	
	# 檢查是否有護盾
	var target = game_match.players[target_id]
	if target.shield > 0:
		options.append("shield")
	
	return await broker.request("choose_defense", options, {
		"player_id": target_id,
		"attack_card_id": attack_card_id
	})


# 解析應戰攻擊
func _resolve_counter_attack(defender_id: int, attack_card_id: String, original_attacker_id: int) -> void:
	var defender = game_match.players[defender_id]
	var attack_card = card_db.get_by_code(attack_card_id)
	
	# 選擇應戰卡牌
	var counter_cards = defender.hand.filter(func(cid):
		var card = card_db.get_by_code(cid)
		return card.get("type") == "ATTACK" and card.get("element") == attack_card.get("element")
	)
	
	if counter_cards.is_empty():
		return
		
	var counter_card_id = await broker.request("choose_counter_card", counter_cards, {
		"player_id": defender_id
	})
	
	# 選擇新的攻擊目標（不能是原攻擊者）
	var new_targets = targeting.find_targets({"relation": "enemy", "count": 1}, defender_id)
	new_targets = new_targets.filter(func(tid): return tid != original_attacker_id)
	
	if new_targets.is_empty():
		# 沒有可攻擊的目標，跳過應戰
		bus.emit(&"CounterAttack:Skipped", {
			"defender_id": defender_id,
			"reason": "no_valid_targets"
		})
		return
	
	var new_target = await broker.request("choose_counter_target", new_targets, {
		"player_id": defender_id
	})
	
	# 執行應戰攻擊
	await resolve_attack(defender_id, counter_card_id, new_target)
	
	# 移除應戰卡牌
	defender.hand.erase(counter_card_id)
	defender.pile.append(counter_card_id)


# 解析護盾防禦
func _resolve_shield_defense(target_id: int) -> void:
	var target = game_match.players[target_id]
	target.shield = max(0, target.shield - 1)
	
	bus.emit(&"Defense:ShieldUsed", {
		"player_id": target_id,
		"remaining_shield": target.shield
	})


# 解析直接傷害
func _resolve_direct_damage(attacker_id: int, target_id: int, card: Dictionary) -> void:
	var target = game_match.players[target_id]
	var damage = card.get("base_damage", 2)
	
	# 計算最終傷害（考慮護盾）
	var final_damage = max(0, damage - target.shield)
	target.shield = max(0, target.shield - damage)
	
	# 造成傷害
	if final_damage > 0:
		# 抽牌（受傷玩家抽等量的牌）
		target.draw(final_damage)
		
		bus.emit(&"Damage:Dealt", {
			"attacker_id": attacker_id,
			"target_id": target_id,
			"damage": final_damage,
			"cards_drawn": final_damage
		})
	
	bus.emit(&"Attack:Resolved", {
		"attacker_id": attacker_id,
		"target_id": target_id,
		"damage": final_damage,
		"shield_consumed": min(damage, target.shield)
	})
