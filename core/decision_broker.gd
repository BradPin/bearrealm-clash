extends Node
class_name DecisionBroker

signal decision_requested(id: String, kind: String, options: Array, meta: Dictionary)
signal _answer(id: String, result: Variant)


func request(kind: String, options: Array, meta := {}) -> Variant:
	var rid := "%d_%s" % [Time.get_ticks_msec(), kind]
	emit_signal("decision_requested", rid, kind, options, meta)
	while true:
		var a = await self._answer
		if a[0] == rid:
			return a[1]
	# This should never be reached, but satisfies the compiler
	return null


func resolve(id: String, result: Variant) -> void:
	emit_signal("_answer", id, result)
