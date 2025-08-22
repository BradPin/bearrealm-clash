extends Node
class_name Targeting

var game_match: Match


func _init(_match: Match) -> void:
	game_match = _match


func find_targets(selector: Dictionary, pid: int) -> Array[int]:
	var relation = selector.get("relation", "enemy")
	match relation:
		"self":
			return [pid]
		"ally":
			return [pid] # MVP 1v1: self is the only ally
		"enemy":
			return game_match.get_enemy_ids(pid)
		_:
			return [pid]
