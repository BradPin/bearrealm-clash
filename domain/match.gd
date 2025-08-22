extends Node
class_name Match

var bus: EventBus
var broker: DecisionBroker

var players: Array[Player] = []
var current_player_idx := 0

# Systems
var turn_system: TurnSystem
var action_system: ActionSystem
var damage_system: DamageSystem
var effect_resolver: EffectResolver
var trigger_system: TriggerSystem
var targeting: Targeting

# Data
var card_db: CardDB


func _init(_bus: EventBus, _broker: DecisionBroker) -> void:
	bus = _bus
	broker = _broker


func bootstrap_minimal() -> void:
	# Data
	card_db = CardDB.new()
	card_db.load_all("res://data/cards")

	# Players
	var p1 = Player.new(0, "P1")
	var p2 = Player.new(1, "P2")
	players = [p1, p2]

	# Tiny decks for demo
	p1.deck = ["spell_poison", "attack_water", "attack_water"] as Array[String]
	p2.deck = ["attack_water", "attack_water", "spell_poison"] as Array[String]
	p1.draw(2)
	p2.draw(2)

	# Systems (inject dependencies)
	targeting = Targeting.new(self)
	add_child(targeting)
	
	damage_system = DamageSystem.new(bus, self)
	add_child(damage_system)
	
	effect_resolver = EffectResolver.new(bus, self)
	add_child(effect_resolver)
	
	trigger_system = TriggerSystem.new(bus, self, effect_resolver)
	add_child(trigger_system)
	
	action_system = ActionSystem.new(bus, broker, self, effect_resolver, targeting, card_db)
	add_child(action_system)
	
	turn_system = TurnSystem.new(bus, self)
	add_child(turn_system)


func run_one_full_turn() -> void:
	await turn_system.run_turn(current_player_idx)


func get_enemy_ids(of_pid: int) -> Array[int]:
	# 1v1 MVP – enemies are the other players
	var enemies: Array[int] = []
	for i in range(players.size()):
		if i != of_pid:
			enemies.append(i)
	return enemies
