extends Node
class_name StatusValidator

var allowed_types := {
	"react": true,
	"passive": true,
	"aura": true,
	"active": true
}


func validate(status_dir: String = "res://data/status") -> Dictionary:
	var result: Dictionary = {
		"ok": true,
		"errors": []
	}
	return _validate_dir(status_dir, result)

func _looks_like_event(evt: String) -> bool:
	if not evt.contains("."):
		return false
	for ch in evt:
		if ch == "." or ch == "_":
			continue
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			continue
		return false
	return true

func _validate_dir(dir_path: String, result: Dictionary) -> Dictionary:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		result["ok"] = false
		result["errors"].append("Status dir not found: %s" % dir_path)
		return result
	dir.list_dir_begin()
	while true:
		var f := dir.get_next()
		if f == "":
			break
		if dir.current_is_dir():
			continue
		if not f.ends_with(".json"):
			continue
		var path := dir_path.path_join(f)
		_validate_file(path, result)
	dir.list_dir_end()
	return result

func _validate_file(path: String, result: Dictionary) -> void:
	var txt := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(txt)
	if typeof(data) != TYPE_DICTIONARY:
		result["ok"] = false
		result["errors"].append("Invalid JSON: %s" % path)
		return
	if data.has("abilities"):
		for ability in data["abilities"]:
			var t := String(ability.get("type", ""))
			if t != "" and not allowed_types.has(t):
				result["ok"] = false
				result["errors"].append("%s: abilities[%s].type '%s' not allowed" % [path, ability.get("id", "?"), t])
			var when := String(ability.get("when", ""))
			if when != "" and not _looks_like_event(when ):
				result["ok"] = false
				result["errors"].append("%s: abilities[%s].when '%s' not valid dot-notation" % [path, ability.get("id", "?"), when ])
