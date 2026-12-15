class_name Market
extends RefCounted
## The living economy of one save (docs/BUILD_GUIDE.md phase 7, steps 5 to 8): per item a current
## and a target supply, supply sources (mines, farms) and sinks (NPC crafting and consumption).
## tick_hour() applies them once per in-game hour; every 24 ticks today's prices go into the price
## history (the last `history_days` days). Players' trades move supply right away: selling to a
## shop adds supply, buying from one takes it.

signal changed
signal day_recorded(day: int)

var config: EconomyConfig
## item_id -> base value.
var base_values: Dictionary[StringName, int] = {}
## item_id -> current supply.
var supply: Dictionary[StringName, float] = {}
## source_id -> SupplySource (runtime copies, so world events do not change the content files).
var sources: Dictionary[StringName, SupplySource] = {}
var sinks: Array[SupplySink] = []
## Active production multipliers: {"item_id", "multiplier", "hours_left"}.
var multipliers: Array[Dictionary] = []
## item_id -> daily prices, oldest first.
var history: Dictionary[StringName, Array] = {}
## In-game hours ticked since the last daily record.
var hours_into_day: int = 0
## Days recorded so far.
var days_recorded: int = 0
## World events that have fired (for one-time events and the debug panel).
var fired_events: Array[StringName] = []

## Items with a source or a sink; the others drift back to their target.
var _managed: Dictionary[StringName, bool] = {}


func _init(p_config: EconomyConfig = null) -> void:
	config = p_config if p_config != null else EconomyConfig.new()


## Adds an item to the market at its target supply.
func register_item(item_id: StringName, base_value: int) -> void:
	base_values[item_id] = base_value
	if not supply.has(item_id):
		supply[item_id] = float(target_of(item_id))


func register_catalog(catalog: ItemCatalog) -> void:
	for item_id: StringName in catalog.ids():
		register_item(item_id, catalog.get_item(item_id).base_value)


func add_source(source: SupplySource) -> void:
	if source == null or source.id == &"":
		return
	sources[source.id] = source.duplicate() as SupplySource
	_managed[source.item_id] = true


func add_sink(sink: SupplySink) -> void:
	if sink == null:
		return
	sinks.append(sink)
	_managed[sink.item_id] = true


func has_item(item_id: StringName) -> bool:
	return base_values.has(item_id)


func item_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(base_values.keys())
	result.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return result


func target_of(item_id: StringName) -> int:
	return config.target_for(item_id)


func supply_of(item_id: StringName) -> float:
	return supply.get(item_id, float(target_of(item_id)))


func set_supply(item_id: StringName, amount: float) -> void:
	if not has_item(item_id):
		return
	supply[item_id] = maxf(0.0, amount)
	changed.emit()


## Supply change from trades: positive when players sell to shops, negative when they buy.
func add_supply(item_id: StringName, amount: float) -> void:
	set_supply(item_id, supply_of(item_id) + amount)


## The price multiplier on the base value (0.25 to 4.0 by default).
func multiplier_of(item_id: StringName) -> float:
	return EconomyMath.multiplier(target_of(item_id), supply_of(item_id), config.exponent,
		config.min_multiplier, config.max_multiplier)


## Current price of one item. Unknown items cost nothing.
func price(item_id: StringName) -> float:
	if not has_item(item_id):
		return 0.0
	return base_values[item_id] * multiplier_of(item_id)


## The moving average net worth uses (step 8): the last `average_days - 1` daily prices and the
## current price, so one spike does not swing the leaderboard.
func smoothed_price(item_id: StringName) -> float:
	if not has_item(item_id):
		return 0.0
	var days: Array = history.get(item_id, [])
	var count: int = maxi(0, config.average_days - 1)
	var values: Array = days.slice(maxi(0, days.size() - count)) if count > 0 else []
	values.append(price(item_id))
	return EconomyMath.mean(values)


func history_of(item_id: StringName) -> Array:
	return history.get(item_id, [])


func is_source_enabled(source_id: StringName) -> bool:
	return sources.has(source_id) and sources[source_id].enabled


func set_source_enabled(source_id: StringName, enabled: bool) -> void:
	if not sources.has(source_id):
		push_warning("Market: unknown supply source '%s'" % source_id)
		return
	sources[source_id].enabled = enabled
	changed.emit()


func add_production_multiplier(item_id: StringName, multiplier: float, hours: int) -> void:
	if hours <= 0:
		return
	multipliers.append({"item_id": item_id, "multiplier": multiplier, "hours_left": hours})
	changed.emit()


## Product of the active multipliers on an item's production.
func production_multiplier(item_id: StringName) -> float:
	var result: float = 1.0
	for entry: Dictionary in multipliers:
		if StringName(entry["item_id"]) == item_id:
			result *= float(entry["multiplier"])
	return result


## Net supply change per hour from sources and sinks.
func net_production(item_id: StringName) -> float:
	var total: float = 0.0
	for source: SupplySource in sources.values():
		if source.enabled and source.item_id == item_id:
			total += source.per_hour * production_multiplier(item_id)
	for sink: SupplySink in sinks:
		if sink.item_id == item_id:
			total -= sink.per_hour
	return total


## One in-game hour: sources add, sinks take, unmanaged items drift toward their target,
## multipliers count down, and every 24 hours the day's prices are recorded.
func tick_hour() -> void:
	var delta: Dictionary[StringName, float] = {}
	for source: SupplySource in sources.values():
		if source.enabled and has_item(source.item_id):
			delta[source.item_id] = delta.get(source.item_id, 0.0) + source.per_hour * production_multiplier(source.item_id)
	for sink: SupplySink in sinks:
		if has_item(sink.item_id):
			delta[sink.item_id] = delta.get(sink.item_id, 0.0) - sink.per_hour
	for item_id: StringName in delta:
		supply[item_id] = maxf(0.0, supply_of(item_id) + delta[item_id])
	if config.reversion_per_hour > 0.0:
		for item_id: StringName in base_values:
			if not _managed.has(item_id):
				var current: float = supply_of(item_id)
				supply[item_id] = current + (float(target_of(item_id)) - current) * config.reversion_per_hour
	for i: int in range(multipliers.size() - 1, -1, -1):
		multipliers[i]["hours_left"] = int(multipliers[i]["hours_left"]) - 1
		if int(multipliers[i]["hours_left"]) <= 0:
			multipliers.remove_at(i)
	hours_into_day += 1
	if hours_into_day >= WorldClock.HOURS_PER_DAY:
		hours_into_day = 0
		record_day()
	changed.emit()


## Appends today's price of every item to its history, keeping the last `history_days`.
func record_day() -> void:
	for item_id: StringName in base_values:
		var days: Array = history.get(item_id, [])
		days.append(snappedf(price(item_id), 0.01))
		while days.size() > maxi(1, config.history_days):
			days.pop_front()
		history[item_id] = days
	days_recorded += 1
	day_recorded.emit(days_recorded)


## Applies a world event once (or every time if repeatable). Returns false if it was skipped.
func fire_event(event: WorldEventData, shops: Callable = Callable()) -> bool:
	if event == null:
		return false
	if not event.repeatable and fired_events.has(event.id):
		return false
	event.apply(self, shops)
	if not fired_events.has(event.id):
		fired_events.append(event.id)
	changed.emit()
	return true


## Back to targets, sources as authored, no history.
func reset(authored_sources: Array[SupplySource] = []) -> void:
	for item_id: StringName in base_values:
		supply[item_id] = float(target_of(item_id))
	for source: SupplySource in authored_sources:
		if sources.has(source.id):
			sources[source.id].enabled = source.enabled
	multipliers.clear()
	history.clear()
	hours_into_day = 0
	days_recorded = 0
	fired_events.clear()
	changed.emit()


func to_save_dict() -> Dictionary:
	var supply_out: Dictionary = {}
	for item_id: StringName in supply:
		supply_out[String(item_id)] = snappedf(supply[item_id], 0.001)
	var sources_out: Dictionary = {}
	for source_id: StringName in sources:
		sources_out[String(source_id)] = sources[source_id].enabled
	var history_out: Dictionary = {}
	for item_id: StringName in history:
		history_out[String(item_id)] = history[item_id].duplicate()
	var multipliers_out: Array = []
	for entry: Dictionary in multipliers:
		multipliers_out.append({"item_id": String(entry["item_id"]), "multiplier": entry["multiplier"], "hours_left": entry["hours_left"]})
	var fired_out: Array = []
	for event_id: StringName in fired_events:
		fired_out.append(String(event_id))
	return {
		"supply": supply_out,
		"sources": sources_out,
		"multipliers": multipliers_out,
		"history": history_out,
		"hours_into_day": hours_into_day,
		"days_recorded": days_recorded,
		"fired_events": fired_out,
	}


## Unknown item and source ids are skipped. Items missing from the save start at their target.
func load_save_dict(data: Dictionary) -> void:
	for item_id: StringName in base_values:
		supply[item_id] = float(target_of(item_id))
	var saved_supply: Variant = data.get("supply", {})
	if typeof(saved_supply) == TYPE_DICTIONARY:
		for key: Variant in saved_supply:
			var item_id := StringName(str(key))
			if has_item(item_id):
				supply[item_id] = maxf(0.0, float(saved_supply[key]))
	var saved_sources: Variant = data.get("sources", {})
	if typeof(saved_sources) == TYPE_DICTIONARY:
		for key: Variant in saved_sources:
			var source_id := StringName(str(key))
			if sources.has(source_id):
				sources[source_id].enabled = bool(saved_sources[key])
	multipliers.clear()
	var saved_multipliers: Variant = data.get("multipliers", [])
	if typeof(saved_multipliers) == TYPE_ARRAY:
		for entry: Variant in saved_multipliers:
			if typeof(entry) == TYPE_DICTIONARY and int(entry.get("hours_left", 0)) > 0:
				multipliers.append({"item_id": StringName(str(entry.get("item_id", ""))),
					"multiplier": float(entry.get("multiplier", 1.0)), "hours_left": int(entry["hours_left"])})
	history.clear()
	var saved_history: Variant = data.get("history", {})
	if typeof(saved_history) == TYPE_DICTIONARY:
		for key: Variant in saved_history:
			var item_id := StringName(str(key))
			if has_item(item_id) and typeof(saved_history[key]) == TYPE_ARRAY:
				var days: Array = []
				for value: Variant in saved_history[key]:
					days.append(float(value))
				history[item_id] = days.slice(maxi(0, days.size() - config.history_days))
	hours_into_day = clampi(int(data.get("hours_into_day", 0)), 0, WorldClock.HOURS_PER_DAY - 1)
	days_recorded = maxi(0, int(data.get("days_recorded", 0)))
	fired_events.clear()
	var saved_fired: Variant = data.get("fired_events", [])
	if typeof(saved_fired) == TYPE_ARRAY:
		for event_id: Variant in saved_fired:
			fired_events.append(StringName(str(event_id)))
	changed.emit()
