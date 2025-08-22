extends Node
class_name Player

# Very small model for MVP: deck/hand/discard as arrays of card ids.

var id: int
var player_name: String
var energy: int = 0
var deck: Array[String] = []
var hand: Array[String] = []
var discard: Array[String] = []
var statuses: Array[Dictionary] = [] # each: {id:String, props:Dictionary}


func _init(_id: int, _name: String) -> void:
	id = _id
	player_name = _name


func draw(n: int) -> void:
	for i in n:
		if deck.is_empty():
			break
		hand.append(deck.pop_front())


func add_status(status_id: String, props := {}) -> void:
	statuses.append({"id": status_id, "props": props})


func remove_status(status_id: String) -> void:
	statuses = statuses.filter(func(s): return s.get("id") != status_id)
