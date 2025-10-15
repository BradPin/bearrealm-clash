extends Node
class_name Logger

var bus: EventBus

func _init(_bus: EventBus) -> void:
	bus = _bus

func write_log(level: String, message: String, meta: Dictionary = {}) -> void:
	var payload := {
		"level": level,
		"message": message,
		"meta": meta
	}
	if bus:
		bus.emit(&"log.on", payload)
	match level.to_lower():
		"trace", "debug":
			print("[LOG] ", level, " ", message, " ", meta)
		"info":
			print("[INFO] ", message, " ", meta)
		"warn":
			push_warning("[WARN] %s %s" % [message, str(meta)])
		"error":
			push_error("[ERROR] %s %s" % [message, str(meta)])
		_:
			print("[LOG] ", level, " ", message, " ", meta)

func trace(message: String, meta: Dictionary = {}) -> void:
	write_log("trace", message, meta)

func debug(message: String, meta: Dictionary = {}) -> void:
	write_log("debug", message, meta)

func info(message: String, meta: Dictionary = {}) -> void:
	write_log("info", message, meta)

func warn(message: String, meta: Dictionary = {}) -> void:
	write_log("warn", message, meta)

func error(message: String, meta: Dictionary = {}) -> void:
	write_log("error", message, meta)
