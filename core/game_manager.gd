extends Node
class_name GameManager

# 遊戲狀態管理
enum GameState {MENU, LOBBY, MATCH_SETUP, IN_GAME, PAUSED, GAME_OVER}

var current_state: GameState = GameState.MENU
var game_config: Dictionary = {}

# 玩家管理
var players: Array[Player] = []
var current_player_id: int = 0

# 系統管理
var systems: Dictionary = {}
var system_states: Dictionary = {}

# 配置管理 - 可調整的超時設定
var timeout_config: Dictionary = {
	"action_phase": 120.0, # 行動階段：2分鐘
	"card_selection": 60.0, # 卡牌選擇：1分鐘
	"target_selection": 30.0, # 目標選擇：30秒
	"response_time": 15.0 # 應戰反應：15秒
}

# 遊戲流程控制
var match_instance: Match
var is_match_running: bool = false

# 信號
signal game_state_changed(old_state: GameState, new_state: GameState)
# signal player_turn_started(player_id: int)  # 暫時註解，未來使用
# signal player_turn_ended(player_id: int)    # 暫時註解，未來使用
signal match_started(match_data: Dictionary)
signal match_ended(result: Dictionary)

func _ready() -> void:
	# 初始化遊戲配置
	_load_default_config()
	print("GameManager initialized")

# 載入預設配置
func _load_default_config() -> void:
	game_config = {
		"max_players": 6,
		"starting_hand_size": 4,
		"max_hand_size": 6,
		"max_shield_layers": 3,
		"max_energy": 5
	}

# 改變遊戲狀態
func change_game_state(new_state: GameState) -> void:
	var old_state = current_state
	current_state = new_state
	emit_signal("game_state_changed", old_state, new_state)
	print("Game state changed: ", old_state, " -> ", new_state)

# 註冊系統
func register_system(system_name: String, system: Node) -> void:
	systems[system_name] = system
	system_states[system_name] = "INITIALIZED"
	add_child(system)
	print("System registered: ", system_name)

# 啟動系統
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

# 停止系統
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

# 獲取系統狀態
func get_system_state(system_name: String) -> String:
	return system_states.get(system_name, "UNKNOWN")

# 更新超時配置
func update_timeout_config(new_config: Dictionary) -> void:
	timeout_config.merge(new_config)
	print("Timeout config updated: ", timeout_config)

# 獲取超時配置
func get_timeout_config(action_type: String) -> float:
	return timeout_config.get(action_type, 30.0)

# 開始新對戰
func start_new_match(match_data: Dictionary) -> void:
	change_game_state(GameState.MATCH_SETUP)
	
	# 創建對戰實例
	match_instance = Match.new(get_node("/root/EventBus"), get_node("/root/DecisionBroker"))
	add_child(match_instance)
	
	# 初始化3v3對戰
	match_instance.create_players_for_3v3()
	match_instance.assign_teams_3v3()
	match_instance.initialize_players_basic_decks()
	
	change_game_state(GameState.IN_GAME)
	is_match_running = true
	emit_signal("match_started", match_data)
	print("New 3v3 match started")

# 結束對戰
func end_match(result: Dictionary) -> void:
	if is_match_running:
		is_match_running = false
		change_game_state(GameState.GAME_OVER)
		emit_signal("match_ended", result)
		print("Match ended with result: ", result)

# 暫停遊戲
func pause_game() -> void:
	if current_state == GameState.IN_GAME:
		change_game_state(GameState.PAUSED)
		print("Game paused")

# 恢復遊戲
func resume_game() -> void:
	if current_state == GameState.PAUSED:
		change_game_state(GameState.IN_GAME)
		print("Game resumed")

# 獲取當前遊戲狀態
func get_current_state() -> GameState:
	return current_state

# 獲取所有系統狀態
func get_all_system_states() -> Dictionary:
	return system_states.duplicate()
