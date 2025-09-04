extends Node
class_name Match

var bus: EventBus
var broker: DecisionBroker

var players: Array[Player] = []
var current_player_idx := 0
var current_turn: int = 1
var current_phase: Types.TurnPhase = Types.TurnPhase.START

# Mode (strategy)
var mode

# Teams (for team modes like 3v3)
var red_team_players: Array[Player] = []
var blue_team_players: Array[Player] = []

# Systems
var turn_system: TurnSystem
var action_system: ActionSystem
var damage_system: DamageSystem
var effect_resolver: EffectResolver
var targeting: Targeting
var attack_system: AttackSystem

# Data
var card_db: CardDB

# Game state
var match_state: Types.MatchState = Types.MatchState.SETUP
var winner_team: Types.Team = Types.Team.RED # 預設值，實際會在遊戲結束時設定


func _init(_bus: EventBus, _broker: DecisionBroker) -> void:
	bus = _bus
	broker = _broker
	# 訂閱相關事件（dot-notation）
	bus.subscribe(&"damage.dealt.on", func(data): _on_damage_dealt(data))
	bus.subscribe(&"card.play.on", func(data): _on_card_played(data))


func run_one_full_turn() -> void:
	await turn_system.run_turn(current_player_idx)


func get_enemy_ids(of_pid: int) -> Array[int]:
	if mode:
		return mode.get_enemies(self, of_pid)
	# 1v1 MVP – enemies are the other players
	var enemies: Array[int] = []
	for i in range(players.size()):
		if i != of_pid:
			enemies.append(i)
	return enemies

func get_ally_ids(of_pid: int) -> Array[int]:
	if mode:
		return mode.get_allies(self, of_pid)
	return []

# --- 3v3 MVP helpers (mode-driven) ---
func create_players_for_3v3() -> void:
	players.clear()
	for i in range(6):
		var p = Player.new(i, "玩家" + str(i + 1))
		players.append(p)

func assign_teams_3v3() -> void:
	if mode:
		mode.assign_teams(self)

func get_team_players(team: Types.Team) -> Array[Player]:
	if team == Types.Team.RED:
		return red_team_players
	elif team == Types.Team.BLUE:
		return blue_team_players
	return []

func initialize_players_basic_decks() -> void:
	for p in players:
		# 建立牌庫：五張基礎卡 B-0-001 ~ B-0-005，各10張，總共50張
		var library: Array[String] = []
		for i in range(10): library.append("B-0-001")
		for i in range(10): library.append("B-0-002")
		for i in range(10): library.append("B-0-003")
		for i in range(10): library.append("B-0-004")
		for i in range(10): library.append("B-0-005")
		
		# 洗牌
		library.shuffle()
		
		# 棄置牌庫頂10張到棄牌堆（pile）
		for i in range(10):
			if library.is_empty():
				break
			p.pile.append(library.pop_front())
		
		# 剩餘36張作為牌庫（library）
		p.library = library
		
		# 抽4張到手牌
		p.draw(4)
		
		# 初始化其他屬性
		p.power = 0
		p.shield = 0
	
	# 設置遊戲狀態
	match_state = Types.MatchState.IN_PROGRESS

func start_first_turn() -> void:
	current_turn = 1
	current_player_idx = 0
	current_phase = Types.TurnPhase.START

func run_current_turn() -> void:
	var current_player = players[current_player_idx]
	_run_phase_start(current_player)
	_run_phase_draw(current_player)
	_run_phase_action(current_player)
	_run_phase_end(current_player)
	_next_player()

func _run_phase_start(_player: Player) -> void:
	current_phase = Types.TurnPhase.START

func _run_phase_draw(player: Player) -> void:
	current_phase = Types.TurnPhase.DRAW
	player.draw(1)
	
	# 檢查抽牌後是否陣亡
	_check_player_death(player)

func _run_phase_action(_player: Player) -> void:
	current_phase = Types.TurnPhase.ACTION
	# MVP: no-op

func _run_phase_end(_player: Player) -> void:
	current_phase = Types.TurnPhase.END

func _next_player() -> void:
	if mode:
		current_player_idx = mode.next_player_index(self, current_player_idx)
	else:
		current_player_idx = (current_player_idx + 1) % players.size()
	if current_player_idx == 0:
		current_turn += 1

# --- 勝利條件與陣亡檢查 ---

# 檢查玩家是否陣亡
func _check_player_death(player: Player) -> void:
	if player.library.is_empty():
		_handle_player_death(player)

# 處理玩家陣亡
func _handle_player_death(player: Player) -> void:
	# 發送陣亡事件
	bus.emit(&"player.defeated.on", {
		"player_id": player.id,
		"team": player.team
	})
	
	# 同陣營玩家從牌庫頂棄置5張
	var allies = get_ally_ids(player.id)
	for ally_id in allies:
		var ally = players[ally_id]
		for i in range(5):
			if ally.library.is_empty():
				break
			ally.pile.append(ally.library.pop_front())
		
		# 檢查盟友是否也陣亡
		_check_player_death(ally)
	
	# 檢查遊戲是否結束
	_check_game_end()

# 檢查遊戲是否結束
func _check_game_end() -> void:
	var red_team_alive = red_team_players.any(func(p): return p.library.size() > 0)
	var blue_team_alive = blue_team_players.any(func(p): return p.library.size() > 0)
	
	if not red_team_alive or not blue_team_alive:
		_end_match()

# 結束對戰
func _end_match() -> void:
	match_state = Types.MatchState.GAME_OVER
	
	if red_team_players.any(func(p): return p.library.size() > 0):
		winner_team = Types.Team.RED
	else:
		winner_team = Types.Team.BLUE
	
	bus.emit(&"match.ended.on", {
		"winner_team": winner_team,
		"final_turn": current_turn
	})

# --- 事件處理 ---

# 處理傷害事件
func _on_damage_dealt(data: Dictionary) -> void:
	var target_id = data.get("target_id")
	var target = players[target_id]
	
	# 檢查抽牌後是否陣亡
	_check_player_death(target)

# 處理出牌事件
func _on_card_played(_data: Dictionary) -> void:
	# 可以在這裡添加出牌後的邏輯
	pass

# --- 遊戲狀態查詢 ---

# 獲取遊戲狀態
func get_match_state() -> Types.MatchState:
	return match_state

# 獲取勝利隊伍
func get_winner_team() -> Types.Team:
	return winner_team

# 檢查玩家是否存活
func is_player_alive(player_id: int) -> bool:
	if player_id >= 0 and player_id < players.size():
		return players[player_id].library.size() > 0
	return false

# 獲取存活玩家數量
func get_alive_players_count() -> int:
	var alive_count = 0
	for player in players:
		if player.library.size() > 0:
			alive_count += 1
	return alive_count
