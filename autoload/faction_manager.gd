extends Node
## Reputation with every faction for the current save (docs/BUILD_GUIDE.md phase 7, steps 1 to 4).
## Loads FactionData from res://data/factions/ and the ReputationRules. Listens to Events: kills
## credited to a player change reputation with the victim's faction, its allies and its enemies;
## trading at a shop raises reputation with the shop's faction a little. Quest rewards come from
## QuestManager. Saved under "factions".

signal changed
signal reputation_changed(faction_id: StringName, value: float, old_tier: int, new_tier: int)

const FACTIONS_PATH: String = "res://data/factions"
const RULES_PATH: String = "res://data/factions/reputation_rules.tres"
const REGIONS_PATH: String = "res://data/regions"

var catalog := ResourceCatalog.new("FactionManager")
var book: FactionBook
var region_map: RegionMap
## True while a scene laid out on the overworld's tiles is loaded (the overworld sets it), so
## territory follows the regions there. Elsewhere (base, arenas, underwater) every faction is on
## its own territory.
var use_regions: bool = false


func _init() -> void:
	catalog.load_folder(FACTIONS_PATH, FactionData)
	var rules: ReputationRules = load(RULES_PATH) as ReputationRules if ResourceLoader.exists(RULES_PATH) else null
	book = FactionBook.new(catalog, rules)
	book.reputation_changed.connect(_on_reputation_changed)
	region_map = RegionMap.load_folder(REGIONS_PATH)


func _ready() -> void:
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.item_bought.connect(_on_trade)
	Events.item_sold.connect(_on_trade)


func get_faction(faction_id: StringName) -> FactionData:
	return book.get_faction(faction_id)


func value_of(faction_id: StringName) -> float:
	return book.value_of(faction_id)


func tier_of(faction_id: StringName) -> Reputation.Tier:
	return book.tier_of(faction_id)


func change(faction_id: StringName, amount: float) -> void:
	book.change(faction_id, amount)


func apply_rewards(rewards: Dictionary) -> void:
	book.apply_rewards(rewards)


## True if a member of `faction_id` standing at `world_position` attacks players on sight:
## the player is Hostile with the faction and the position is in its territory. Enemies with no
## (or an unknown) faction always do.
func attacks_on_sight(faction_id: StringName, world_position: Vector2) -> bool:
	if not book.has_faction(faction_id):
		return true
	if book.tier_of(faction_id) != Reputation.Tier.HOSTILE:
		return false
	if not use_regions:
		return true
	return book.is_territory(faction_id, region_map.regions_at(world_position))


func _on_enemy_killed(player: Node, _enemy_id: StringName, faction_id: StringName) -> void:
	if player != null and faction_id != &"":
		book.record_kill(faction_id)


func _on_trade(player: Node, item_id: StringName, count: int, shop_id: StringName) -> void:
	if player == null:
		return
	var faction: FactionData = book.faction_of_shop(shop_id)
	if faction != null:
		book.record_trade(faction.id, Economy.price(item_id) * count)


func _on_reputation_changed(faction_id: StringName, value: float, old_tier: int, new_tier: int) -> void:
	reputation_changed.emit(faction_id, value, old_tier, new_tier)
	if old_tier != new_tier:
		var faction: FactionData = book.get_faction(faction_id)
		Events.reputation_tier_changed.emit(faction_id, new_tier)
		Events.message_posted.emit("%s: you are now %s" % [faction.display_name, Reputation.tier_name(new_tier)])
	changed.emit()


func reset() -> void:
	book.reset()
	changed.emit()


func to_save_dict() -> Dictionary:
	return book.to_save_dict()


func load_save_dict(data: Dictionary) -> void:
	book.load_save_dict(data)
	changed.emit()
