extends Node

# 直接搬移自 application/game_manager.gd（維持行為），僅路徑變更

enum GameState {MENU, LOBBY, MATCH_SETUP, IN_GAME, PAUSED, GAME_OVER}

var current_state: GameState = GameState.MENU
var game_config: Dictionary = {}

var players: Array[Player] = []
var current_player_id: int = 0

var systems: Dictionary = {}
var system_states: Dictionary = {}

var timeout_config: Dictionary = {
	"action_phase": 120.0,
	"card_selection": 60.0,
	"target_selection": 30.0,
	"response_time": 15.0
}

var match_instance: Match
var is_match_running: bool = false

signal game_state_changed(old_state: GameState, new_state: GameState)
signal match_started(match_data: Dictionary)
signal match_ended(result: Dictionary)

func _ready() -> void:
	_load_default_config()
	print("GameManager initialized")

func _load_default_config() -> void:
	game_config = {
		"max_players": 6,
		"starting_hand_size": 4,
		"max_hand_size": 6,
		"max_shield_layers": 3,
		"max_energy": 5
	}

func change_game_state(new_state: GameState) -> void:
	var old_state = current_state
	current_state = new_state
	emit_signal("game_state_changed", old_state, new_state)
	print("Game state changed: ", old_state, " -> ", new_state)

func register_system(system_name: String, system: Node) -> void:
	systems[system_name] = system
	system_states[system_name] = "INITIALIZED"
	add_child(system)
	print("System registered: ", system_name)

func start_system(system_name: String) -> bool:
	if not systems.has(system_name):
		print("System not found: ", system_name)
		return false
	var system = systems[system_name]
	if system.has_method("start"):
		system.start()
		system_states[system_name] = "RUNNING"
		print("System started: ", system_name)
		return true
	else:
		system_states[system_name] = "RUNNING"
		print("System marked as running: ", system_name)
		return true

func stop_system(system_name: String) -> bool:
	if not systems.has(system_name):
		return false
	var system = systems[system_name]
	if system.has_method("stop"):
		system.stop()
		system_states[system_name] = "STOPPED"
		print("System stopped: ", system_name)
		return true
	return false

func get_system_state(system_name: String) -> String:
	return system_states.get(system_name, "UNKNOWN")

func update_timeout_config(new_config: Dictionary) -> void:
	timeout_config.merge(new_config)
	print("Timeout config updated: ", timeout_config)

func get_timeout_config(action_type: String) -> float:
	return timeout_config.get(action_type, 30.0)

func start_new_match(match_data: Dictionary) -> void:
	change_game_state(GameState.MATCH_SETUP)
	match_instance = Match.new(get_node("/root/EventBus"), get_node("/root/DecisionBroker"))
	add_child(match_instance)
	match_instance.create_players_for_3v3()
	match_instance.assign_teams_3v3()
	match_instance.initialize_players_basic_decks()
	change_game_state(GameState.IN_GAME)
	is_match_running = true
	emit_signal("match_started", match_data)
	print("New 3v3 match started")

func end_match(result: Dictionary) -> void:
	if is_match_running:
		is_match_running = false
		change_game_state(GameState.GAME_OVER)
		emit_signal("match_ended", result)
		print("Match ended with result: ", result)

func pause_game() -> void:
	if current_state == GameState.IN_GAME:
		change_game_state(GameState.PAUSED)
		print("Game paused")

func resume_game() -> void:
	if current_state == GameState.PAUSED:
		change_game_state(GameState.IN_GAME)
		print("Game resumed")

func get_current_state() -> GameState:
	return current_state

func get_all_system_states() -> Dictionary:
	return system_states.duplicate()
