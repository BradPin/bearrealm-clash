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
var trigger_system: TriggerSystem
var targeting: Targeting

# Data
var card_db: CardDB


func _init(_bus: EventBus, _broker: DecisionBroker) -> void:
	bus = _bus
	broker = _broker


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
