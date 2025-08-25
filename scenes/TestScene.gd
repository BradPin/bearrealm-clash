extends Control
class_name TestScene

# 測試相關變數
var test_match
var output_text: TextEdit

func _ready() -> void:
	# 獲取UI元素引用
	output_text = $VBoxContainer/Output
	
	# 連接按鈕信號
	$VBoxContainer/TestButtons/TestMatchCreation.pressed.connect(_on_test_match_creation)
	$VBoxContainer/TestButtons/TestTeamAssignment.pressed.connect(_on_test_team_assignment)
	$VBoxContainer/TestButtons/TestPlayerInitialization.pressed.connect(_on_test_player_initialization)
	$VBoxContainer/TestButtons/TestTurnSystem.pressed.connect(_on_test_turn_system)
	# 若有「列印所有卡片」按鈕則綁定
	if $VBoxContainer/TestButtons.has_node("DumpAllCards"):
		$VBoxContainer/TestButtons/DumpAllCards.pressed.connect(_on_dump_all_cards)
	
	# 添加ActionResource測試按鈕連接
	if $VBoxContainer/TestButtons.has_node("TestActionResource"):
		$VBoxContainer/TestButtons/TestActionResource.pressed.connect(_on_test_action_resource)
	
	log_output("測試場景已載入，準備開始測試3v3團隊對戰框架...")

# 測試對戰創建
func _on_test_match_creation() -> void:
	log_output("\n=== 測試對戰創建 ===")
	
	# 創建測試對戰（使用 Match + Mode3v3）
	var event_bus = preload("res://core/event_bus.gd").new()
	var decision_broker = preload("res://core/decision_broker.gd").new()
	test_match = preload("res://domain/core/match.gd").new(event_bus, decision_broker)
	
	# 注入 3v3 模式
	var mode_3v3 = preload("res://domain/modes/mode_3v3.gd").new()
	test_match.mode = mode_3v3
	
	# 建立 3v3 玩家
	test_match.create_players_for_3v3()
	
	if test_match:
		log_output("✅ 測試對戰創建成功")
		
		# 驗證基本屬性
		log_output("對戰玩家數量: " + str(test_match.players.size()))
		log_output("當前玩家索引: " + str(test_match.current_player_idx))
		log_output("當前回合: " + str(test_match.current_turn))
	else:
		log_output("❌ 對戰創建失敗")

# 測試陣營分配
func _on_test_team_assignment() -> void:
	log_output("\n=== 測試陣營分配 ===")
	
	if not test_match:
		log_output("❌ 請先創建對戰")
		return
	
	# 分配陣營
	test_match.assign_teams_3v3()
	log_output("✅ 陣營分配成功")
	
	# 驗證陣營分配
	var red_team = test_match.get_team_players(Types.Team.RED)
	var blue_team = test_match.get_team_players(Types.Team.BLUE)

	var red_names: Array = []
	for p in red_team:
		red_names.append(p.player_name)
	var blue_names: Array = []
	for p in blue_team:
		blue_names.append(p.player_name)

	log_output("紅隊玩家: " + str(red_names))
	log_output("藍隊玩家: " + str(blue_names))
	
	# 驗證陣營數量
	if red_team.size() == 3 and blue_team.size() == 3:
		log_output("✅ 陣營分配正確：每隊3人")
	else:
		log_output("❌ 陣營分配錯誤：紅隊" + str(red_team.size()) + "人，藍隊" + str(blue_team.size()) + "人")

# 測試玩家初始化
func _on_test_player_initialization() -> void:
	log_output("\n=== 測試玩家初始化 ===")
	
	if not test_match:
		log_output("❌ 請先創建對戰")
		return
	
	# 初始化玩家
	test_match.initialize_players_basic_decks()
	log_output("✅ 玩家初始化成功")
	
	# 驗證每個玩家的狀態
	for player in test_match.players:
		log_output("玩家 " + player.player_name + ":")
		log_output("  牌庫數量: " + str(player.library.size()))
		log_output("  手牌數量: " + str(player.hand.size()))
		log_output("  棄牌堆數量: " + str(player.pile.size()))
		log_output("  前場數量: " + str(player.front.size()))
		log_output("  能量: " + str(player.power))
		log_output("  護盾: " + str(player.shield))
		log_output("  陣營: " + str(player.team))

# 測試回合系統
func _on_test_turn_system() -> void:
	log_output("\n=== 測試回合系統 ===")
	
	if not test_match:
		log_output("❌ 請先創建對戰")
		return
	
	# 開始第一個回合
	test_match.start_first_turn()
	log_output("✅ 回合開始成功")
	
	# 驗證回合狀態
	log_output("當前回合: " + str(test_match.current_turn))
	log_output("當前玩家: " + test_match.players[test_match.current_player_idx].player_name)
	log_output("回合階段: " + str(test_match.current_phase))
	
	# 模擬一個完整的回合
	test_match.run_current_turn()
	log_output("✅ 回合執行完成")

# 列印所有玩家所有區域的card_code
func _on_dump_all_cards() -> void:
	if not test_match:
		log_output("❌ 請先創建對戰並初始化玩家")
		return
	log_output("\n=== 列印所有玩家卡片區域 ===")
	for player in test_match.players:
		log_output("玩家 " + player.player_name + ":")
		log_output("  牌庫(library): " + str(player.library.size()) + "張 - " + str(player.library))
		log_output("  手牌(hand): " + str(player.hand.size()) + "張 - " + str(player.hand))
		log_output("  棄牌堆(pile): " + str(player.pile.size()) + "張 - " + str(player.pile))
		log_output("  前場(front): " + str(player.front.size()) + "張 - " + str(player.front))

# 測試ActionResource系統
func _on_test_action_resource() -> void:
	log_output("\n=== 測試 ActionResource 系統 ===")
	_test_action_resource_system()

# 測試新的ActionResource系統
func _test_action_resource_system() -> void:
	log_output("\n=== 測試 ActionResource 系統 ===")
	
	# 創建行動資源
	var action_resource = ActionResource.new()
	
	# 測試基本操作
	log_output("初始狀態: " + action_resource.get_available_actions_description())
	
	# 添加基礎行動
	action_resource.add_action(ActionResource.Type.ATTACK, 1)
	action_resource.add_action(ActionResource.Type.SPELL, 1)
	log_output("添加基礎行動後: " + action_resource.get_available_actions_description())
	
	# 添加靈活行動
	action_resource.add_flexible_action([
		ActionResource.Type.ATTACK,
		ActionResource.Type.PREPARE
	], 1)
	log_output("添加靈活行動後: " + action_resource.get_available_actions_description())
	
	# 顯示資源陣列
	log_output("資源陣列: " + str(action_resource.get_all_resources()))
	
	# 測試消耗
	log_output("\n=== 測試消耗 ===")
	
	# 消耗攻擊行動
	if action_resource.consume_action(ActionResource.Type.ATTACK, 1):
		log_output("✅ 消耗攻擊行動成功")
		log_output("消耗後: " + action_resource.get_available_actions_description())
		log_output("資源陣列: " + str(action_resource.get_all_resources()))
	else:
		log_output("❌ 消耗攻擊行動失敗")
	
	log_output("\n✅ ActionResource 系統測試完成")

# 輸出日誌
func log_output(message: String) -> void:
	output_text.text += message + "\n"
	output_text.scroll_vertical = output_text.get_line_count()
	print(message)
