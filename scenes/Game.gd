extends Control
class_name Game

# UI 引用
var turn_label: Label
var phase_label: Label
var current_player_label: Label
var match_state_label: Label
var red_team_label: Label
var blue_team_label: Label
var message_label: Label
var hand_cards: HBoxContainer

# 按鈕引用
var attack_button: Button
var spell_button: Button
var end_turn_button: Button

# 遊戲系統
var match_instance: Match
var current_player_id: int = 0

func _ready() -> void:
	# 獲取UI引用
	_get_ui_references()
	
	# 連接按鈕信號
	_connect_button_signals()
	
	# 初始化遊戲
	_initialize_game()

func _get_ui_references() -> void:
	turn_label = $TopPanel/GameInfo/TurnInfo/TurnLabel
	phase_label = $TopPanel/GameInfo/TurnInfo/PhaseLabel
	current_player_label = $TopPanel/GameInfo/TurnInfo/CurrentPlayerLabel
	match_state_label = $TopPanel/GameInfo/TurnInfo/MatchStateLabel
	red_team_label = $TopPanel/GameInfo/TeamInfo/RedTeamLabel
	blue_team_label = $TopPanel/GameInfo/TeamInfo/BlueTeamLabel
	message_label = $BottomPanel/ActionArea/MessagePanel/MessageLabel
	hand_cards = $BottomPanel/ActionArea/HandArea/HandCards
	
	attack_button = $BottomPanel/ActionArea/ActionButtons/AttackButton
	spell_button = $BottomPanel/ActionArea/ActionButtons/SpellButton
	end_turn_button = $BottomPanel/ActionArea/ActionButtons/EndTurnButton

func _connect_button_signals() -> void:
	attack_button.pressed.connect(_on_attack_button_pressed)
	spell_button.pressed.connect(_on_spell_button_pressed)
	end_turn_button.pressed.connect(_on_end_turn_button_pressed)

func _initialize_game() -> void:
	# 創建對戰實例
	var event_bus = get_node("/root/EventBus")
	var decision_broker = get_node("/root/DecisionBroker")
	
	match_instance = Match.new(event_bus, decision_broker)
	add_child(match_instance)
	
	# 注入 3v3 模式
	var mode_3v3 = preload("res://domain/modes/mode_3v3.gd").new()
	match_instance.mode = mode_3v3
	
	# 初始化對戰
	match_instance.create_players_for_3v3()
	match_instance.assign_teams_3v3()
	match_instance.initialize_players_basic_decks()
	
	# 開始第一個回合
	match_instance.start_first_turn()
	
	# 更新UI
	_update_ui()
	
	# 顯示初始訊息
	_show_message("遊戲開始！玩家1的回合")

func _update_ui() -> void:
	if not match_instance:
		return
	
	# 更新回合資訊
	turn_label.text = "回合: " + str(match_instance.current_turn)
	phase_label.text = "階段: " + _get_phase_text(match_instance.current_phase)
	
	var current_player = match_instance.players[match_instance.current_player_idx]
	current_player_label.text = "當前玩家: " + current_player.player_name
	
	match_state_label.text = "狀態: " + _get_state_text(match_instance.get_match_state())
	
	# 更新隊伍資訊
	_update_team_info()
	
	# 更新玩家區域
	_update_player_areas()
	
	# 更新手牌區域
	_update_hand_area()

func _get_phase_text(phase: Types.TurnPhase) -> String:
	match phase:
		Types.TurnPhase.START:
			return "開始"
		Types.TurnPhase.DRAW:
			return "抽牌"
		Types.TurnPhase.ACTION:
			return "行動"
		Types.TurnPhase.END:
			return "結束"
		_:
			return "未知"

func _get_state_text(state: Types.MatchState) -> String:
	match state:
		Types.MatchState.SETUP:
			return "準備中"
		Types.MatchState.IN_PROGRESS:
			return "進行中"
		Types.MatchState.GAME_OVER:
			return "遊戲結束"
		_:
			return "未知"

func _update_team_info() -> void:
	var red_team = match_instance.get_team_players(Types.Team.RED)
	var blue_team = match_instance.get_team_players(Types.Team.BLUE)
	
	var red_names: Array = []
	for p in red_team:
		red_names.append(p.player_name)
	
	var blue_names: Array = []
	for p in blue_team:
		blue_names.append(p.player_name)
	
	red_team_label.text = "紅隊: " + ", ".join(red_names)
	blue_team_label.text = "藍隊: " + ", ".join(blue_names)

func _update_player_areas() -> void:
	# 更新每個玩家的資訊
	for i in range(match_instance.players.size()):
		var player = match_instance.players[i]
		_update_single_player_area(i, player)

func _update_single_player_area(player_index: int, player: Player) -> void:
	# 這裡需要根據玩家索引找到對應的UI元素
	# 由於UI結構複雜，我們先實現基本功能
	pass

func _update_hand_area() -> void:
	# 清空手牌區域
	for child in hand_cards.get_children():
		child.queue_free()
	
	# 顯示當前玩家的手牌
	var current_player = match_instance.players[match_instance.current_player_idx]
	for card_id in current_player.hand:
		var card_button = Button.new()
		card_button.text = card_id
		card_button.custom_minimum_size = Vector2(80, 60)
		card_button.pressed.connect(_on_card_button_pressed.bind(card_id))
		hand_cards.add_child(card_button)

func _show_message(message: String) -> void:
	message_label.text = message
	print("[Game] " + message)

# --- 按鈕事件處理 ---

func _on_attack_button_pressed() -> void:
	_show_message("選擇攻擊卡牌...")
	# 這裡會觸發ActionSystem的攻擊流程

func _on_spell_button_pressed() -> void:
	_show_message("選擇法術卡牌...")
	# 這裡會觸發ActionSystem的法術流程

func _on_end_turn_button_pressed() -> void:
	_show_message("結束回合")
	# 執行回合結束邏輯
	match_instance.run_current_turn()
	_update_ui()
	
	var next_player = match_instance.players[match_instance.current_player_idx]
	_show_message("輪到 " + next_player.player_name + " 的回合")

func _on_card_button_pressed(card_id: String) -> void:
	_show_message("選擇了卡牌: " + card_id)
	# 這裡會觸發卡牌選擇邏輯

# --- 遊戲事件處理 ---

func _on_player_defeated(data: Dictionary) -> void:
	var player_id = data.get("player_id")
	var team = data.get("team")
	var player = match_instance.players[player_id]
	
	_show_message(player.player_name + " 陣亡了！")
	
	# 更新UI
	_update_ui()

func _on_match_ended(data: Dictionary) -> void:
	var winner_team = data.get("winner_team")
	var final_turn = data.get("final_turn")
	
	var winner_text = "紅隊" if winner_team == Types.Team.RED else "藍隊"
	_show_message("遊戲結束！" + winner_text + " 獲勝！(第" + str(final_turn) + "回合)")
	
	# 禁用行動按鈕
	attack_button.disabled = true
	spell_button.disabled = true
	end_turn_button.disabled = true
