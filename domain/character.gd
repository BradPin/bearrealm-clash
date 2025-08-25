extends Resource
class_name Character

# 角色基本資訊
var character_id: String
var character_name: String
var team: Types.Team

# 基礎屬性
var base_power: int = 0
var base_shield: int = 0

# 行動資源管理
var action_resource: ActionResource

func _init(id: String, name: String) -> void:
	character_id = id
	character_name = name
	action_resource = ActionResource.new()

# 獲取可用的行動選項
func get_available_actions(player: Player, card_db: CardDB) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	
	# 從卡牌獲取行動
	actions.append_array(_get_card_actions(player, card_db))
	
	# 從角色技能獲取行動
	actions.append_array(_get_character_skill_actions(player, card_db))
	
	# 基礎整備行動（總是可用）
	actions.append_array(_get_basic_prepare_actions())
	
	return actions

# 從卡牌獲取行動
func _get_card_actions(player: Player, card_db: CardDB) -> Array[Dictionary]:
	var card_actions: Array[Dictionary] = []
	
	for card_id in player.hand:
		var card = card_db.get_by_code(card_id)
		if not card.has("abilities"):
			continue
			
		for ability in card.get("abilities", []):
			if ability.get("when") == "on_play":
				var action = _create_card_action(card_id, ability, card)
				card_actions.append(action)
	
	return card_actions

# 創建卡牌行動
func _create_card_action(card_id: String, ability: Dictionary, card: Dictionary) -> Dictionary:
	# 根據卡牌的consume屬性直接指定行動類型
	var action_type = ActionResource.Type.ATTACK # 預設為攻擊，實際應該根據卡牌類型決定
	
	return {
		"type": "card_action",
		"action_type": action_type,
		"name": card.get("name", "未知卡牌"),
		"description": ability.get("text", ""),
		"card_id": card_id,
		"ability": ability,
		"card": card,
		"action_cost": 1,
		"source": "card"
	}

# 從角色技能獲取行動
func _get_character_skill_actions(player: Player, card_db: CardDB) -> Array[Dictionary]:
	var skill_actions: Array[Dictionary] = []
	
	# 讓子類別添加特殊技能
	skill_actions.append_array(_get_special_actions(player, card_db))
	
	return skill_actions

# 獲取特殊行動（子類別覆寫）
func _get_special_actions(player: Player, card_db: CardDB) -> Array[Dictionary]:
	return []

# 基礎整備行動
func _get_basic_prepare_actions() -> Array[Dictionary]:
	var prepare_actions: Array[Dictionary] = []
	
	prepare_actions.append({
		"type": "prepare_action",
		"action_type": ActionResource.Type.PREPARE,
		"name": "回收整理",
		"description": "從棄牌堆回收牌並獲得能量",
		"action_cost": 1,
		"source": "character"
	})
	
	prepare_actions.append({
		"type": "prepare_action",
		"action_type": ActionResource.Type.PREPARE,
		"name": "能量充盈",
		"description": "從牌庫抽牌並獲得能量",
		"action_cost": 1,
		"source": "character"
	})
	
	return prepare_actions

# 檢查行動是否可用
func can_execute_action(action: Dictionary, player: Player) -> bool:
	var action_type = action.get("action_type", ActionResource.Type.ANY)
	var action_cost = action.get("action_cost", 1)
	
	# 檢查是否有足夠的行動資源
	if not action_resource.has_actions(action_type, action_cost):
		return false
	
	# 檢查特定行動的條件
	match action.get("type"):
		"card_action":
			return _can_execute_card_action(action, player)
		"prepare_action":
			return _can_execute_prepare_action(action, player)
		_:
			return _can_execute_special_action(action, player)
	
	return true

# 檢查卡牌行動是否可用
func _can_execute_card_action(action: Dictionary, player: Player) -> bool:
	var card_id = action.get("card_id")
	return card_id in player.hand

# 檢查整備行動是否可用
func _can_execute_prepare_action(action: Dictionary, player: Player) -> bool:
	var action_name = action.get("name")
	
	match action_name:
		"回收整理":
			return player.pile.size() > 0 and player.hand.size() < 6
		"能量充盈":
			return player.library.size() > 0 and player.hand.size() < 6
		_:
			return true

# 檢查特殊行動是否可用（子類別覆寫）
func _can_execute_special_action(action: Dictionary, player: Player) -> bool:
	return true

# 執行行動
func execute_action(action: Dictionary, player: Player, match_instance: Match) -> void:
	var action_type = action.get("action_type", ActionResource.Type.ANY)
	var action_cost = action.get("action_cost", 1)
	
	# 消耗行動資源
	if not action_resource.consume_action(action_type, action_cost):
		print("警告：無法消耗行動資源")
		return
	
	# 根據行動類型執行
	match action.get("type"):
		"card_action":
			_execute_card_action(action, player, match_instance)
		"prepare_action":
			_execute_prepare_action(action, player, match_instance)
		_:
			_execute_special_action(action, player, match_instance)

# 執行卡牌行動
func _execute_card_action(action: Dictionary, player: Player, match_instance: Match) -> void:
	var card_id = action.get("card_id")
	var ability = action.get("ability")
	
	# 執行卡牌效果
	match_instance.effect_resolver.run(ability.get("effects", []), {
		"source_id": player.id,
		"card_id": card_id
	})
	
	# 移除卡牌
	player.hand.erase(card_id)
	player.pile.append(card_id)
	
	# 發送事件
	match_instance.bus.emit(&"Card:Played", {
		"player_id": player.id,
		"card_id": card_id
	})

# 執行整備行動
func _execute_prepare_action(action: Dictionary, player: Player, match_instance: Match) -> void:
	var action_name = action.get("name")
	
	match action_name:
		"回收整理":
			_execute_recycle_action(player, match_instance)
		"能量充盈":
			_execute_energy_action(player, match_instance)

# 執行回收整理
func _execute_recycle_action(player: Player, match_instance: Match) -> void:
	# 這裡需要從外部獲取 X 值
	var x_value = 1 # 暫時固定為1，實際應該從UI獲取
	
	if player.pile.size() < x_value:
		return
	
	if player.hand.size() + x_value > 6:
		return
	
	# 執行回收整理
	for i in range(x_value):
		if player.pile.is_empty():
			break
		player.hand.append(player.pile.pop_back())
	
	# 獲得 +1 能量
	player.power = min(player.power + 1, 5)

# 執行能量充盈
func _execute_energy_action(player: Player, match_instance: Match) -> void:
	# 這裡需要從外部獲取 X 值
	var x_value = 1 # 暫時固定為1，實際應該從UI獲取
	
	if player.library.size() < x_value:
		return
	
	if player.hand.size() + x_value > 6:
		return
	
	# 執行能量充盈
	for i in range(x_value):
		if player.library.is_empty():
			break
		player.hand.append(player.library.pop_front())
	
	# 獲得 X 能量
	player.power = min(player.power + x_value, 5)

# 執行特殊行動（子類別覆寫）
func _execute_special_action(action: Dictionary, player: Player, match_instance: Match) -> void:
	pass

# 重置行動資源（每回合開始時調用）
func reset_action_points() -> void:
	action_resource.reset_to_basic()

# 增加行動資源
func add_action_points(type: ActionResource.Type, amount: int) -> void:
	action_resource.add_action(type, amount)

# 增加靈活行動資源
func add_flexible_action_points(types: Array[ActionResource.Type], amount: int) -> void:
	action_resource.add_flexible_action(types, amount)

# 獲取當前行動資源描述
func get_action_points_description() -> String:
	return action_resource.get_available_actions_description()

# 獲取行動資源陣列（用於調試）
func get_action_resources() -> Array[int]:
	return action_resource.get_all_resources()
