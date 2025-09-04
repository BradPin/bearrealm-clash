extends Control
class_name PlayerPanel

@export var name_label_path: NodePath
@export var team_label_path: NodePath
@export var zones_label_path: NodePath
@export var stats_label_path: NodePath

var name_label: Label
var team_label: Label
var zones_label: Label
var stats_label: Label

func _ready() -> void:
	# 嘗試使用匯出路徑；若未設定，則使用預設結構路徑
	if name_label_path != NodePath(""):
		name_label = get_node_or_null(name_label_path)
	else:
		name_label = get_node_or_null(NodePath("VBox/Name"))
	if team_label_path != NodePath(""):
		team_label = get_node_or_null(team_label_path)
	else:
		team_label = get_node_or_null(NodePath("VBox/Team"))
	if zones_label_path != NodePath(""):
		zones_label = get_node_or_null(zones_label_path)
	else:
		zones_label = get_node_or_null(NodePath("VBox/Zones"))
	if stats_label_path != NodePath(""):
		stats_label = get_node_or_null(stats_label_path)
	else:
		stats_label = get_node_or_null(NodePath("VBox/Stats"))

func update_from_player(player: Player) -> void:
	if player == null:
		return
	if name_label:
		name_label.text = player.player_name
	if team_label:
		var team_text = "紅隊" if player.team == Types.Team.RED else "藍隊"
		team_label.text = team_text
	if zones_label:
		zones_label.text = "牌庫: %d  手牌: %d  棄牌: %d  前場: %d" % [
			player.library.size(), player.hand.size(), player.pile.size(), player.front.size()
		]
	if stats_label:
		stats_label.text = "護盾: %d  能量: %d" % [player.shield, player.power]
