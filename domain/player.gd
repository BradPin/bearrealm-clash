extends Node
class_name Player

# 基本資訊
var id: int
var player_name: String
var team: Types.Team

# 遊戲屬性
var power: int = 0 # 能量，初始為0
var shield: int = 0 # 護盾，上限3

# 牌組管理（區域）
var library: Array[String] = [] # 牌庫（抽完會死掉的36張牌）
var hand: Array[String] = [] # 手牌區
var pile: Array[String] = [] # 棄牌堆（pile）
var front: Array[String] = [] # 前場區（放置持續/面前的牌）

# 狀態效果
var statuses: Array[Dictionary] = [] # each: {id:String, props:Dictionary}


func _init(_id: int, _name: String) -> void:
	id = _id
	player_name = _name


func draw(n: int) -> void:
	for i in n:
		if library.is_empty():
			break
		hand.append(library.pop_front())


func add_status(status_id: String, props := {}) -> void:
	statuses.append({"id": status_id, "props": props})


func remove_status(status_id: String) -> void:
	statuses = statuses.filter(func(s): return s.get("id") != status_id)
