extends Node
class_name GameComposer

func _root() -> Node:
	var ml = Engine.get_main_loop()
	if ml and ml is SceneTree:
		return (ml as SceneTree).root
	return null

func _get_or_create_bus() -> EventBus:
	var root = _root()
	var bus = root.get_node_or_null("EventBus") if root != null else null
	if bus == null:
		bus = preload("res://infrastructure/events/event_bus.gd").new()
		bus.name = "EventBus"
		if root != null:
			root.add_child.call_deferred(bus)
	return bus

func _get_or_create_logger(bus: EventBus):
	var root = _root()
	var logger = root.get_node_or_null("Logger") if root != null else null
	if logger == null:
		logger = preload("res://infrastructure/logging/logger.gd").new(bus)
		logger.name = "Logger"
		if root != null:
			root.add_child.call_deferred(logger)
	return logger

func _get_or_create_announcer(bus: EventBus, logger):
	var root = _root()
	var announcer = root.get_node_or_null("Announcer") if root != null else null
	if announcer == null:
		announcer = preload("res://application/announcer.gd").new(bus, logger)
		announcer.name = "Announcer"
		if root != null:
			root.add_child.call_deferred(announcer)
		announcer.call_deferred("start")
	return announcer

func _get_or_create_broker() -> DecisionBroker:
	var root = _root()
	var broker = root.get_node_or_null("DecisionBroker") if root != null else null
	if broker == null:
		broker = preload("res://infrastructure/brokers/decision_broker.gd").new()
		broker.name = "DecisionBroker"
		if root != null:
			root.add_child.call_deferred(broker)
	return broker


func compose_3v3_match() -> Dictionary:
	var bus: EventBus = _get_or_create_bus()
	var logger = _get_or_create_logger(bus)
	var announcer = _get_or_create_announcer(bus, logger)
	var broker: DecisionBroker = _get_or_create_broker()
	var match_instance: Match = Match.new(bus, broker)
	# attach into scene tree only by caller (UI) to control ownership
	var mode_3v3 = preload("res://domain/modes/mode_3v3.gd").new()
	match_instance.mode = mode_3v3
	# systems and data
	var card_db := preload("res://data/card_db.gd").new()
	card_db.load_all("res://data/cards")
	var resolver := preload("res://domain/systems/effect_resolver.gd").new(bus, match_instance)
	var targeting := preload("res://domain/systems/targeting.gd").new(match_instance)
	var damage := preload("res://domain/systems/damage_system.gd").new(bus, match_instance)
	var action := preload("res://domain/systems/action_system.gd").new(bus, broker, match_instance, resolver, targeting, card_db)
	var attack := preload("res://domain/systems/attack_system.gd").new(bus, match_instance, damage, targeting, card_db, broker)
	var turn := preload("res://domain/systems/turn_system.gd").new(bus, match_instance)
	match_instance.card_db = card_db
	match_instance.effect_resolver = resolver
	match_instance.targeting = targeting
	match_instance.damage_system = damage
	match_instance.action_system = action
	match_instance.attack_system = attack
	match_instance.turn_system = turn
	# initialize players and decks
	match_instance.create_players_for_3v3()
	# 先注入 infra 至每位玩家，避免初始化流程中缺依賴
	for p in match_instance.players:
		p.bus = bus
		p.card_db = card_db
		p.match_ref = match_instance
	match_instance.assign_teams_3v3()
	match_instance.initialize_players_basic_decks()
	return {
		"bus": bus,
		"logger": logger,
		"announcer": announcer,
		"broker": broker,
		"match": match_instance
	}
