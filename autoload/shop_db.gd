extends Node
## Loads every ShopData from res://data/shops/ and keeps each shop's runtime stock (ShopState).
## Restocks once per in-game hour from WorldTime. Saved with the game. Prices come from the
## Economy and the shop's faction (FactionManager).

const SHOPS_PATH: String = "res://data/shops"

var catalog := ResourceCatalog.new("ShopDB")
var _states: Dictionary[StringName, ShopState] = {}


func _init() -> void:
	catalog.load_folder(SHOPS_PATH, ShopData)


func _ready() -> void:
	WorldTime.hour_passed.connect(func(_hours: int) -> void: tick_hour())


func get_shop(shop_id: StringName) -> ShopData:
	return catalog.get_entry(shop_id) as ShopData


## The runtime state of a shop, created on first use. Null for unknown ids.
func state(shop_id: StringName) -> ShopState:
	if _states.has(shop_id):
		return _states[shop_id]
	var data: ShopData = get_shop(shop_id)
	if data == null:
		return null
	var shop := ShopState.new(data, ItemDB.catalog, Economy.market, FactionManager.book)
	_states[shop_id] = shop
	return shop


func tick_hour() -> void:
	for shop: ShopState in _states.values():
		shop.tick_hour()


func reset() -> void:
	_states.clear()


func to_save_dict() -> Dictionary:
	var result: Dictionary = {}
	for shop_id: StringName in _states:
		result[String(shop_id)] = _states[shop_id].to_save_dict()
	return result


func load_save_dict(data: Dictionary) -> void:
	_states.clear()
	for key: Variant in data:
		var shop: ShopState = state(StringName(str(key)))
		if shop != null and typeof(data[key]) == TYPE_DICTIONARY:
			shop.load_save_dict(data[key])
