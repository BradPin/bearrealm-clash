extends Control
class_name MatchScene

# 導入原 Game.gd 內容，僅更名類別以避免與 domain/core/match.gd 衝突
# 以下直接包含目前 Game.gd 的實作（保持一致），未改動內部成員名稱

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
var decision_broker: DecisionBroker
var game_service

# PlayerPanel 實例管理
var player_panels: Array = [] # Array[PlayerPanel]
var player_panel_scene := preload("res://ui/PlayerPanel.tscn")

func _ready() -> void:
	_get_ui_references()
	_connect_button_signals()
	_initialize_game()

func _get_ui_references() -> void:
	turn_label = get_node_or_null(NodePath("TopPanel/GameInfo/TurnInfo/TurnLabel"))
	phase_label = get_node_or_null(NodePath("TopPanel/GameInfo/TurnInfo/PhaseLabel"))
	current_player_label = get_node_or_null(NodePath("TopPanel/GameInfo/TurnInfo/CurrentPlayerLabel"))
	match_state_label = get_node_or_null(NodePath("TopPanel/GameInfo/TurnInfo/MatchStateLabel"))
	red_team_label = get_node_or_null(NodePath("TopPanel/GameInfo/TeamInfo/RedTeamLabel"))
	blue_team_label = get_node_or_null(NodePath("TopPanel/GameInfo/TeamInfo/BlueTeamLabel"))
	message_label = get_node_or_null(NodePath("BottomPanel/ActionArea/MessagePanel/MessageLabel"))
	hand_cards = get_node_or_null(NodePath("BottomPanel/ActionArea/HandArea/HandCards"))
	attack_button = get_node_or_null(NodePath("BottomPanel/ActionArea/ActionButtons/AttackButton"))
	spell_button = get_node_or_null(NodePath("BottomPanel/ActionArea/ActionButtons/SpellButton"))
	end_turn_button = get_node_or_null(NodePath("BottomPanel/ActionArea/ActionButtons/EndTurnButton"))

func _connect_button_signals() -> void:
	if attack_button:
		attack_button.pressed.connect(_on_attack_button_pressed)
	if spell_button:
		spell_button.pressed.connect(_on_spell_button_pressed)
	if end_turn_button:
		end_turn_button.pressed.connect(_on_end_turn_button_pressed)

func _initialize_game() -> void:
	var composed := preload("res://application/game_composer.gd").new().compose_3v3_match()
	var event_bus: EventBus = composed["bus"]
	decision_broker = composed["broker"]
	# 確保在任何流程開始前即連線決策回覆
	if decision_broker and not decision_broker.decision_requested.is_connected(_on_decision_requested):
		decision_broker.decision_requested.connect(_on_decision_requested)
	match_instance = composed["match"]
	add_child(match_instance)
	game_service = preload("res://application/game_service.gd").new(event_bus, decision_broker, match_instance)
	_install_player_panels()
	game_service.start()
	_update_ui()
	_show_message("戰鬥開始！" + game_service.current_player_name() + "的回合")
	# 決策連線已提前於上方建立
	if match_instance and match_instance.bus:
		match_instance.bus.subscribe(&"draw.on", func(_p): _update_ui())
		match_instance.bus.subscribe(&"damage.resolved.on", func(_p): _update_ui())
		match_instance.bus.subscribe(&"attack.resolve.on", func(_p): _update_ui())

func _update_ui() -> void:
	if not match_instance:
		return
	turn_label.text = "回合: " + str(match_instance.current_turn)
	phase_label.text = "階段: " + _get_phase_text(match_instance.current_phase)
	var current_player = match_instance.players[match_instance.current_player_idx]
	current_player_label.text = "當前玩家: " + current_player.player_name
	match_state_label.text = "狀態: " + _get_state_text(match_instance.get_match_state())
	_update_team_info()
	_update_player_areas()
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
	for i in range(match_instance.players.size()):
		var player = match_instance.players[i]
		_update_single_player_area(i, player)

func _update_single_player_area(player_index: int, player: Player) -> void:
	if player_index >= 0 and player_index < player_panels.size():
		var panel = player_panels[player_index]
		if panel and panel.has_method("update_from_player"):
			panel.update_from_player(player)

func _install_player_panels() -> void:
	player_panels.clear()
	var red_host = get_node_or_null(NodePath("CenterArea/PlayerAreas/RedTeamArea"))
	var blue_host = get_node_or_null(NodePath("CenterArea/PlayerAreas/BlueTeamArea"))
	# 清空現有子節點（保留標題）
	if red_host:
		for c in red_host.get_children():
			if c.name != "RedTeamTitle":
				red_host.remove_child(c)
				c.queue_free()
	if blue_host:
		for c in blue_host.get_children():
			if c.name != "BlueTeamTitle":
				blue_host.remove_child(c)
				c.queue_free()
	# 依據對戰資料建立面板（不寫死 6 位）
	var total_players := match_instance.players.size()
	player_panels.resize(total_players)
	for i in range(total_players):
		var p: Player = match_instance.players[i]
		var host = red_host if p.team == Types.Team.RED else blue_host
		if host:
			var panel = player_panel_scene.instantiate()
			# 讓面板在 VBoxContainer 內可自動展寬
			panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			host.add_child(panel)
			player_panels[i] = panel
			if panel.has_method("update_from_player"):
				panel.update_from_player(p)
		else:
			player_panels[i] = null

func _update_hand_area() -> void:
	if hand_cards == null:
		return
	for child in hand_cards.get_children():
		child.queue_free()
	var current_player = match_instance.players[match_instance.current_player_idx]
	for card_id in current_player.hand:
		var card_button = Button.new()
		card_button.text = card_id
		card_button.custom_minimum_size = Vector2(80, 60)
		card_button.pressed.connect(_on_card_button_pressed.bind(card_id))
		hand_cards.add_child(card_button)

func _show_message(message: String) -> void:
	if message_label:
		message_label.text = message
	print("[MatchScene] " + message)

func _on_attack_button_pressed() -> void:
	_show_message("選擇攻擊卡牌...")
	if match_instance == null or match_instance.action_system == null:
		return
	var attacker_id := match_instance.current_player_idx
	var player := match_instance.players[attacker_id]
	# MVP：選擇第一張攻擊卡（以 card_db 定義為準）
	var chosen_card: String = ""
	for cid in player.hand:
		var card := match_instance.card_db.get_by_code(cid)
		var is_attack := false
		if not card.is_empty():
			var t := String(card.get("type", "")).to_upper()
			if t == "ATTACK":
				is_attack = true
			else:
				var abilities: Array = card.get("abilities", [])
				for ab in abilities:
					var consume := String(ab.get("cost", {}).get("consume", "")).to_upper()
					if consume == "ATTACK":
						is_attack = true
						break
		if is_attack:
			chosen_card = cid
			break
	if chosen_card == "":
		# 後備：若辨識不到攻擊卡，先使用第一張手牌測試攻擊流程（MVP）
		if player.hand.size() > 0:
			chosen_card = String(player.hand[0])
			_show_message("未辨識到攻擊標記，改用第一張卡: " + chosen_card)
		else:
			_show_message("手牌沒有可用的攻擊卡")
			return
	var enemy_ids := match_instance.get_enemy_ids(attacker_id)
	# 防呆：過濾與我同隊的（應該已由 get_enemy_ids 保證）
	enemy_ids = enemy_ids.filter(func(i): return match_instance.players[i].team != match_instance.players[attacker_id].team)
	if enemy_ids.is_empty():
		_show_message("沒有可攻擊的目標")
		return
	var target_id := enemy_ids[0]
	if match_instance.attack_system != null:
		match_instance.attack_system.play_attack_card(attacker_id, chosen_card, target_id)
	else:
		push_error("AttackSystem not initialized")
	_update_ui()

func _on_spell_button_pressed() -> void:
	_show_message("選擇法術卡牌...")

func _on_end_turn_button_pressed() -> void:
	_show_message("結束回合")
	match_instance.run_current_turn()
	_update_ui()
	var next_player = match_instance.players[match_instance.current_player_idx]
	_show_message("輪到 " + next_player.player_name + " 的回合")

func _on_card_button_pressed(card_id: String) -> void:
	_show_message("選擇了卡牌: " + card_id)

func _on_decision_requested(id: String, kind: String, options: Array, _meta: Dictionary) -> void:
	var result: Variant = null
	match kind:
		"choose_action":
			if options.is_empty():
				result = null
			else:
				result = 0
		"choose_target":
			if options.is_empty():
				result = null
			else:
				result = options[0]
		"choose_defense":
			if options.has("take_damage"):
				result = "take_damage"
			elif options.has("counter"):
				result = "counter"
			else:
				if options.is_empty():
					result = null
				else:
					result = options[0]
		"choose_counter_card":
			if options.is_empty():
				result = null
			else:
				result = options[0]
		"choose_counter_target":
			if options.is_empty():
				result = null
			else:
				result = options[0]
		"choose_prepare_value":
			result = 1
		_:
			if options.is_empty():
				result = null
			else:
				result = options[0]
	if decision_broker:
		decision_broker.resolve(id, result)


func _on_player_defeated(data: Dictionary) -> void:
	var player_id = data.get("player_id")
	var _team = data.get("team")
	var player = match_instance.players[player_id]
	_show_message(player.player_name + " 陣亡了！")
	_update_ui()

func _on_match_ended(data: Dictionary) -> void:
	var winner_team = data.get("winner_team")
	var final_turn = data.get("final_turn")
	var winner_text = "紅隊" if winner_team == Types.Team.RED else "藍隊"
	_show_message("遊戲結束！" + winner_text + " 獲勝！(第" + str(final_turn) + "回合)")
	attack_button.disabled = true
	spell_button.disabled = true
	end_turn_button.disabled = true
