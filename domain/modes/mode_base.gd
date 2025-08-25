extends Resource
class_name MatchMode

# 模式需實作的介面（以委派給 match 使用）
func assign_teams(_m: Node) -> void:
	push_error("MatchMode.assign_teams not implemented")

func get_enemies(_m: Node, _of_pid: int) -> Array[int]:
	push_error("MatchMode.get_enemies not implemented")
	return []

func get_allies(_m: Node, _of_pid: int) -> Array[int]:
	push_error("MatchMode.get_allies not implemented")
	return []

func should_game_end(_m: Node) -> bool:
	# 預設不結束
	return false

func next_player_index(m: Node, current_idx: int) -> int:
	# 預設輪流
	return (current_idx + 1) % m.players.size()
