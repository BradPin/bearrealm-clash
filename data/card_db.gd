extends RefCounted
class_name CardDB

var cards: Dictionary = {}  # id -> dict


func load_all(dir_path: String) -> void:
	var dir = DirAccess.open(dir_path)
	if dir == null:
		push_warning("Card dir not found: %s" % dir_path)
		return
	dir.list_dir_begin()
	while true:
		var f = dir.get_next()
		if f == "":
			break
		if dir.current_is_dir():
			continue
		if not f.ends_with(".json"):
			continue
		var path = dir_path.path_join(f)
		var txt = FileAccess.get_file_as_string(path)
		var data = JSON.parse_string(txt)
		if typeof(data) == TYPE_DICTIONARY and data.has("id"):
			cards[data["id"]] = data
	dir.list_dir_end()
	print("[CardDB] Loaded ", cards.size(), " cards")


func get_card(id: String) -> Dictionary:
	return cards.get(id, {})


func get_type(id: String) -> String:
	return get_card(id).get("type", "")
