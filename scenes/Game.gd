extends Node

# Minimal headless runner that wires systems and drives one turn with a simple bot.

@onready var bus: EventBus = get_node("/root/EventBus")
@onready var broker: DecisionBroker = get_node("/root/DecisionBroker")

var game_match: Match


func _ready() -> void:
	# Plug a primitive bot to automatically answer decisions
	broker.decision_requested.connect(_on_decision_requested)

	game_match = Match.new(bus, broker)
	game_match.bootstrap_minimal()  # two players, small decks, load cards

	print("=== Start Match ===")
	await game_match.run_one_full_turn()
	print("=== End Match ===")

	# Quit when running from editor "Run" (optional)
	if OS.has_feature("editor"):
		get_tree().quit()


func _on_decision_requested(id: String, kind: String, options: Array, _meta: Dictionary) -> void:
	# Super simple heuristic for MVP: prefer spell->attack->end, target enemy[0]
	var choice
	if kind == "choose_action":
		if "spell" in options:
			choice = "spell"
		elif "attack" in options:
			choice = "attack"
		else:
			choice = "end"
	elif kind == "choose_spell_card":
		choice = options[0]  # first spell in hand
	elif kind == "choose_attack_card":
		choice = options[0]
	elif kind == "choose_target":
		choice = options[0]  # first legal target
	else:
		choice = options[0] if options.size() > 0 else null

	broker.resolve(id, choice)
