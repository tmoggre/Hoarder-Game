class_name FactionBook
extends RefCounted
## Every faction and the save's reputation with each (docs/BUILD_GUIDE.md phase 7, steps 1 to 4).
## Reputation runs from -100 to 100 and changes from quests, kills and trading. Also answers which
## faction runs a shop or a region and who holds a monopoly on an item. Saved by faction id.

## Fires for every change. old_tier and new_tier are Reputation.Tier values.
signal reputation_changed(faction_id: StringName, value: float, old_tier: int, new_tier: int)

var catalog: ResourceCatalog
var rules: ReputationRules
## faction_id -> reputation. Factions not listed are at their starting reputation.
var values: Dictionary[StringName, float] = {}


func _init(p_catalog: ResourceCatalog, p_rules: ReputationRules = null) -> void:
	catalog = p_catalog
	rules = p_rules if p_rules != null else ReputationRules.new()


func get_faction(faction_id: StringName) -> FactionData:
	return catalog.get_entry(faction_id) as FactionData


func factions() -> Array[FactionData]:
	var result: Array[FactionData] = []
	for resource: Resource in catalog.entries():
		result.append(resource as FactionData)
	return result


func has_faction(faction_id: StringName) -> bool:
	return catalog.has_id(faction_id)


func value_of(faction_id: StringName) -> float:
	if values.has(faction_id):
		return values[faction_id]
	var faction: FactionData = get_faction(faction_id)
	return 0.0 if faction == null else clampf(faction.starting_reputation, rules.min_value, rules.max_value)


## Neutral for unknown factions (and for things that belong to no faction).
func tier_of(faction_id: StringName) -> Reputation.Tier:
	if not has_faction(faction_id):
		return Reputation.Tier.NEUTRAL
	return Reputation.tier_for(value_of(faction_id), rules)


func price_multiplier(faction_id: StringName) -> float:
	return Reputation.price_multiplier(tier_of(faction_id), rules)


func can_trade(faction_id: StringName) -> bool:
	return Reputation.can_trade(tier_of(faction_id))


## Adds `amount` (negative to lower), clamped to the range. Locked and unknown factions do not change.
func change(faction_id: StringName, amount: float) -> void:
	var faction: FactionData = get_faction(faction_id)
	if faction == null or faction.locked_reputation or is_zero_approx(amount):
		return
	set_value(faction_id, value_of(faction_id) + amount)


func set_value(faction_id: StringName, value: float) -> void:
	if not has_faction(faction_id):
		return
	var old_value: float = value_of(faction_id)
	var new_value: float = clampf(value, rules.min_value, rules.max_value)
	if is_equal_approx(old_value, new_value) and values.has(faction_id):
		return
	var old_tier: Reputation.Tier = tier_of(faction_id)
	values[faction_id] = new_value
	reputation_changed.emit(faction_id, new_value, old_tier, tier_of(faction_id))


## A player killed a member of `faction_id`: that faction and its allies like the player less,
## and every faction that counts it as an enemy likes the player more.
func record_kill(faction_id: StringName) -> void:
	var killed: FactionData = get_faction(faction_id)
	if killed == null:
		return
	change(faction_id, -rules.kill_penalty)
	for ally_id: StringName in killed.allies:
		if ally_id != faction_id:
			change(ally_id, -rules.ally_kill_penalty)
	for faction: FactionData in factions():
		if faction.id != faction_id and faction.enemies.has(faction_id):
			change(faction.id, rules.enemy_kill_bonus)


## A player traded `value` money's worth with a shop of `faction_id`: a small gain.
func record_trade(faction_id: StringName, value: float) -> void:
	if value <= 0.0 or rules.trade_value_per_point <= 0.0:
		return
	change(faction_id, minf(value / rules.trade_value_per_point, rules.trade_max_points))


## Applies quest rewards: faction_id -> amount.
func apply_rewards(rewards: Dictionary) -> void:
	for key: Variant in rewards:
		change(StringName(str(key)), float(rewards[key]))


## The faction that runs a shop, or null.
func faction_of_shop(shop_id: StringName) -> FactionData:
	for faction: FactionData in factions():
		if faction.shops.has(shop_id):
			return faction
	return null


## The faction that controls a region, or null.
func faction_of_region(region_id: StringName) -> FactionData:
	for faction: FactionData in factions():
		if faction.regions.has(region_id):
			return faction
	return null


## The faction holding a monopoly on an item, or null.
func monopoly_owner(item_id: StringName) -> FactionData:
	for faction: FactionData in factions():
		if faction.monopoly_items.has(item_id):
			return faction
	return null


## True if `faction_id` considers any of `regions` its territory. A faction with no regions
## roams everywhere.
func is_territory(faction_id: StringName, regions: Array[RegionData]) -> bool:
	var faction: FactionData = get_faction(faction_id)
	if faction == null:
		return false
	if faction.regions.is_empty():
		return true
	for region: RegionData in regions:
		if region != null and faction.regions.has(region.id):
			return true
	return false


func reset() -> void:
	var changed_ids: Array[StringName] = []
	changed_ids.assign(values.keys())
	var old_tiers: Dictionary[StringName, int] = {}
	for faction_id: StringName in changed_ids:
		old_tiers[faction_id] = tier_of(faction_id)
	values.clear()
	for faction_id: StringName in changed_ids:
		reputation_changed.emit(faction_id, value_of(faction_id), old_tiers[faction_id], tier_of(faction_id))


func to_save_dict() -> Dictionary:
	var out: Dictionary = {}
	for faction_id: StringName in values:
		out[String(faction_id)] = values[faction_id]
	return {"reputation": out}


## Unknown faction ids are logged and skipped; values are clamped to the range.
func load_save_dict(data: Dictionary) -> void:
	values.clear()
	var saved: Variant = data.get("reputation", {})
	if typeof(saved) != TYPE_DICTIONARY:
		return
	for key: Variant in saved:
		var faction_id := StringName(str(key))
		if not has_faction(faction_id):
			push_warning("FactionBook: unknown faction '%s' in save" % faction_id)
			continue
		values[faction_id] = clampf(float(saved[key]), rules.min_value, rules.max_value)
