extends Resource
class_name ActionResource

# 行動類型（使用bit flag）
enum Type {
	ATTACK = 1, # 攻擊行動
	SPELL = 2, # 法術行動
	PREPARE = 4, # 整備行動
	ANY = 7 # 任意行動 (ATTACK | SPELL | PREPARE)
}

# 玩家手上的行動資源陣列
var resources: Array[int] = []

# 初始化
func _init() -> void:
	pass

# 添加行動資源
func add_action(type: Type, amount: int = 1) -> void:
	for i in range(amount):
		resources.append(type)

# 添加靈活行動資源（可選擇類型）
func add_flexible_action(types: Array[Type], amount: int = 1) -> void:
	for i in range(amount):
		# 計算組合mask
		var mask = 0
		for action_type in types:
			mask |= action_type
		resources.append(mask)

# 檢查是否有指定類型的行動
func has_action(type: Type) -> bool:
	for resource in resources:
		if (resource & type) != 0:
			return true
	return false

# 檢查是否有足夠數量的指定類型行動
func has_actions(type: Type, amount: int) -> bool:
	var count = 0
	for resource in resources:
		if (resource & type) != 0:
			count += 1
			if count >= amount:
				return true
	return false

# 消耗行動資源（自動選擇最優的資源）
func consume_action(type: Type, amount: int = 1) -> bool:
	if not has_actions(type, amount):
		return false
	
	var remaining = amount
	
	# 第一步：優先消耗完全匹配的純類型資源
	var i = 0
	while remaining > 0 and i < resources.size():
		var resource = resources[i]
		if resource == type: # 完全匹配
			resources.remove_at(i)
			remaining -= 1
		else:
			i += 1
	
	# 第二步：如果還有剩餘，消耗組合類型資源
	if remaining > 0:
		i = 0
		while remaining > 0 and i < resources.size():
			var resource = resources[i]
			if (resource & type) != 0: # 包含目標類型
				resources.remove_at(i)
				remaining -= 1
			else:
				i += 1
	
	return remaining == 0

# 獲取指定類型的行動數量
func get_action_count(type: Type) -> int:
	var count = 0
	for resource in resources:
		if (resource & type) != 0:
			count += 1
	return count

# 獲取所有行動資源
func get_all_resources() -> Array[int]:
	return resources.duplicate()

# 清空所有資源
func clear() -> void:
	resources.clear()

# 重置為基礎資源（每回合開始時調用）
func reset_to_basic() -> void:
	clear()
	add_action(Type.ATTACK, 1) # 每回合1個基礎行動

# 獲取可用行動類型的描述
func get_available_actions_description() -> String:
	var descriptions: Array[String] = []
	
	# 統計純類型行動
	var pure_attack_count = 0
	var pure_spell_count = 0
	var pure_prepare_count = 0
	
	# 統計組合類型行動
	var combined_actions: Array[String] = []
	
	for resource in resources:
		if resource == Type.ATTACK:
			pure_attack_count += 1
		elif resource == Type.SPELL:
			pure_spell_count += 1
		elif resource == Type.PREPARE:
			pure_prepare_count += 1
		elif resource == Type.ANY:
			# 任意行動類型
			combined_actions.append("任意行動")
		else:
			# 組合類型，分析包含的行動
			var action_types: Array[String] = []
			if (resource & Type.ATTACK) != 0:
				action_types.append("攻擊")
			if (resource & Type.SPELL) != 0:
				action_types.append("法術")
			if (resource & Type.PREPARE) != 0:
				action_types.append("整備")
			
			if action_types.size() > 1:
				combined_actions.append("或".join(action_types) + "行動")
			else:
				# 單一類型，計入純類型統計
				if (resource & Type.ATTACK) != 0:
					pure_attack_count += 1
				elif (resource & Type.SPELL) != 0:
					pure_spell_count += 1
				elif (resource & Type.PREPARE) != 0:
					pure_prepare_count += 1
	
	# 添加純類型描述
	if pure_attack_count > 0:
		descriptions.append(str(pure_attack_count) + "個攻擊行動")
	if pure_spell_count > 0:
		descriptions.append(str(pure_spell_count) + "個法術行動")
	if pure_prepare_count > 0:
		descriptions.append(str(pure_prepare_count) + "個整備行動")
	
	# 添加組合類型描述
	for combined in combined_actions:
		descriptions.append("1個" + combined)
	
	if descriptions.is_empty():
		return "無可用行動"
	
	return ", ".join(descriptions)
