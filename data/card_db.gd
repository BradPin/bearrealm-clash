extends RefCounted
class_name CardDB

var cards_by_code: Dictionary = {} # card_code -> dict

func load_all(dir_path: String) -> void:
	cards_by_code.clear()
	_load_dir_recursive(dir_path)
	print("[CardDB] Loaded ", cards_by_code.size(), " cards")

func _load_dir_recursive(dir_path: String) -> void:
	var dir = DirAccess.open(dir_path)
	if dir == null:
		push_warning("Card dir not found: %s" % dir_path)
		return
	dir.list_dir_begin()
	while true:
		var f = dir.get_next()
		if f == "":
			break
		var path = dir_path.path_join(f)
		if dir.current_is_dir():
			if f != "." and f != "..":
				_load_dir_recursive(path)
			continue
		if not f.ends_with(".json"):
			continue
		var txt = FileAccess.get_file_as_string(path)
		var data = JSON.parse_string(txt)
		if typeof(data) == TYPE_DICTIONARY:
			var code = data.get("card_code", "")
			if code != "":
				cards_by_code[code] = data
	dir.list_dir_end()

func get_by_code(code: String) -> Dictionary:
	return cards_by_code.get(code, {})
