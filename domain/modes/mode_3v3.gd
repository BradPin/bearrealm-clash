extends Resource
class_name MatchMode3v3

func assign_teams(m: Node) -> void:
	m.red_team_players.clear()
	m.blue_team_players.clear()
	var indices := range(m.players.size())
	indices.shuffle()
	for i in range(3):
		var p = m.players[indices[i]]
		p.team = Types.Team.RED
		m.red_team_players.append(p)
	for i in range(3, 6):
		var p2 = m.players[indices[i]]
		p2.team = Types.Team.BLUE
		m.blue_team_players.append(p2)

func get_enemies(m: Node, of_pid: int) -> Array[int]:
	var me = m.players[of_pid]
	var result: Array[int] = []
	for i in range(m.players.size()):
		if i != of_pid and m.players[i].team != me.team:
			result.append(i)
	return result

func get_allies(m: Node, of_pid: int) -> Array[int]:
	var me = m.players[of_pid]
	var result: Array[int] = []
	for i in range(m.players.size()):
		if i != of_pid and m.players[i].team == me.team:
			result.append(i)
	return result

func should_game_end(_m: Node) -> bool:
	return false

func next_player_index(m: Node, current_idx: int) -> int:
	return (current_idx + 1) % m.players.size()
