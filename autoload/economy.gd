extends Node
## The living economy of the current save (docs/BUILD_GUIDE.md phase 7, steps 5 to 9). Owns the
## Market: every item in ItemDB, the supply sources and sinks in res://data/economy/, and the world
## events in res://data/world_events/. Ticks once per in-game hour from WorldTime, moves supply when
## players trade (Events.item_sold / item_bought) and applies Events.world_event. Saved under "economy".
## In debug builds it also adds the developer-only EconomyDebugPanel (the `debug_economy` action).

signal changed

const CONFIG_PATH: String = "res://data/economy/economy_config.tres"
const SOURCES_PATH: String = "res://data/economy/sources"
const SINKS_PATH: String = "res://data/economy/sinks"
const EVENTS_PATH: String = "res://data/world_events"

var config: EconomyConfig
var market: Market
var events := ResourceCatalog.new("Economy events")
## The sources as authored (the market keeps runtime copies).
var authored_sources: Array[SupplySource] = []
var debug_panel: CanvasLayer


func _init() -> void:
	config = load(CONFIG_PATH) as EconomyConfig if ResourceLoader.exists(CONFIG_PATH) else null
	if config == null:
		config = EconomyConfig.new()
	market = Market.new(config)
	market.register_catalog(ItemDB.catalog)
	var source_catalog := ResourceCatalog.new("Economy sources")
	source_catalog.load_folder(SOURCES_PATH, SupplySource)
	for resource: Resource in source_catalog.entries():
		authored_sources.append(resource as SupplySource)
		market.add_source(resource as SupplySource)
	var sink_catalog := ResourceCatalog.new("Economy sinks")
	sink_catalog.load_folder(SINKS_PATH, SupplySink)
	for resource: Resource in sink_catalog.entries():
		market.add_sink(resource as SupplySink)
	events.load_folder(EVENTS_PATH, WorldEventData)
	market.changed.connect(changed.emit)


func _ready() -> void:
	WorldTime.hour_passed.connect(func(_hours: int) -> void: market.tick_hour())
	Events.item_sold.connect(func(_p: Node, item_id: StringName, count: int, _shop: StringName) -> void: market.add_supply(item_id, count))
	Events.item_bought.connect(func(_p: Node, item_id: StringName, count: int, _shop: StringName) -> void: market.add_supply(item_id, -count))
	Events.world_event.connect(fire_event)
	if OS.is_debug_build():
		debug_panel = EconomyDebugPanel.new()
		add_child(debug_panel)


func price(item_id: StringName) -> float:
	return market.price(item_id)


## The 3-day moving average used for net worth.
func smoothed_price(item_id: StringName) -> float:
	return market.smoothed_price(item_id)


## Whole-number value of one item for net worth.
func net_worth_value(item_id: StringName) -> int:
	return roundi(market.smoothed_price(item_id))


## Net worth value of an item shown in menus; items the market does not know use base_value.
func value_of(item: ItemData) -> int:
	if item == null:
		return 0
	return net_worth_value(item.id) if market.has_item(item.id) else item.base_value


func get_event(event_id: StringName) -> WorldEventData:
	return events.get_entry(event_id) as WorldEventData


## Applies a world event by id. Unknown ids are logged. Returns true if it was applied.
func fire_event(event_id: StringName) -> bool:
	var event: WorldEventData = get_event(event_id)
	if event == null:
		push_warning("Economy: unknown world event '%s'" % event_id)
		return false
	if not market.fire_event(event, ShopDB.state):
		return false
	if event.message != "":
		Events.message_posted.emit(event.message)
	return true


## Advances the in-game clock (the debug panel's fast-forward). Every hour crossed ticks the economy
## and the shops, as in normal play.
func fast_forward_hours(hours: int) -> void:
	WorldTime.clock.advance_minutes(float(hours * WorldClock.MINUTES_PER_HOUR))


func reset() -> void:
	market.reset(authored_sources)


func to_save_dict() -> Dictionary:
	return market.to_save_dict()


func load_save_dict(data: Dictionary) -> void:
	market.reset(authored_sources)
	market.load_save_dict(data)
