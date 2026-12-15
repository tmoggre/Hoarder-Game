class_name ShopState
extends RefCounted
## Runtime state of one shop: stock left per item and hours until it restocks.
## buy() and sell() move items and money between a player's inventory and a wallet, all or nothing.

signal changed

enum Result { OK, UNKNOWN_ITEM, NOT_STOCKED, OUT_OF_STOCK, NOT_ENOUGH_MONEY, NO_ROOM, NOT_ENOUGH_ITEMS, WORTHLESS, BAD_COUNT }

var data: ShopData
var catalog: ItemCatalog
## item_id -> items left.
var stock_left: Dictionary[StringName, int] = {}
## item_id -> in-game hours until the item is back to full stock (only for items below full).
var restock_in: Dictionary[StringName, int] = {}


func _init(p_data: ShopData, p_catalog: ItemCatalog) -> void:
	data = p_data
	catalog = p_catalog
	for entry: ShopStockEntry in data.stock:
		stock_left[entry.item_id] = entry.count


func id() -> StringName:
	return data.id


func stock_of(item_id: StringName) -> int:
	return stock_left.get(item_id, 0)


func buy_price(item_id: StringName) -> int:
	return ShopPricing.buy_price(catalog.get_item(item_id), data)


func sell_price(item_id: StringName) -> int:
	return ShopPricing.sell_price(catalog.get_item(item_id), data)


func check_buy(item_id: StringName, count: int, inventory: PlayerInventory, wallet: Wallet) -> Result:
	if count <= 0:
		return Result.BAD_COUNT
	if not catalog.has_item(item_id):
		return Result.UNKNOWN_ITEM
	if not stock_left.has(item_id):
		return Result.NOT_STOCKED
	if stock_of(item_id) < count:
		return Result.OUT_OF_STOCK
	if not wallet.can_afford(buy_price(item_id) * count):
		return Result.NOT_ENOUGH_MONEY
	if inventory.space_for(item_id) < count:
		return Result.NO_ROOM
	return Result.OK


## Buys `count` of an item into the inventory. Takes nothing unless everything succeeds.
func buy(item_id: StringName, count: int, inventory: PlayerInventory, wallet: Wallet) -> Result:
	var result: Result = check_buy(item_id, count, inventory, wallet)
	if result != Result.OK:
		return result
	wallet.spend(buy_price(item_id) * count)
	inventory.add(item_id, count)
	stock_left[item_id] = stock_of(item_id) - count
	if not restock_in.has(item_id):
		var entry: ShopStockEntry = data.stock_entry(item_id)
		restock_in[item_id] = maxi(1, entry.restock_hours)
	changed.emit()
	return Result.OK


func check_sell(item_id: StringName, count: int, inventory: PlayerInventory) -> Result:
	if count <= 0:
		return Result.BAD_COUNT
	if not catalog.has_item(item_id):
		return Result.UNKNOWN_ITEM
	if inventory.count_of(item_id) < count:
		return Result.NOT_ENOUGH_ITEMS
	if sell_price(item_id) <= 0:
		return Result.WORTHLESS
	return Result.OK


## Sells `count` of an item from the inventory for sell_price each. The shop does not restock
## from what players sell (the economy in phase 7 adds that).
func sell(item_id: StringName, count: int, inventory: PlayerInventory, wallet: Wallet) -> Result:
	var result: Result = check_sell(item_id, count, inventory)
	if result != Result.OK:
		return result
	inventory.remove(item_id, count)
	wallet.add(sell_price(item_id) * count)
	changed.emit()
	return Result.OK


## Called once per in-game hour. Items whose countdown reaches 0 are back to full stock.
func tick_hour() -> void:
	var refilled: bool = false
	for item_id: StringName in restock_in.keys():
		restock_in[item_id] -= 1
		if restock_in[item_id] <= 0:
			restock_in.erase(item_id)
			var entry: ShopStockEntry = data.stock_entry(item_id)
			if entry != null:
				stock_left[item_id] = entry.count
				refilled = true
	if refilled:
		changed.emit()


static func result_text(result: Result) -> String:
	match result:
		Result.OK:
			return "Done"
		Result.UNKNOWN_ITEM:
			return "Unknown item"
		Result.NOT_STOCKED:
			return "Not sold here"
		Result.OUT_OF_STOCK:
			return "Out of stock"
		Result.NOT_ENOUGH_MONEY:
			return "Not enough money"
		Result.NO_ROOM:
			return "No room in your bag"
		Result.NOT_ENOUGH_ITEMS:
			return "You don't have that many"
		Result.WORTHLESS:
			return "Worthless here"
	return "Invalid count"


func to_save_dict() -> Dictionary:
	var stock_out: Dictionary = {}
	for item_id: StringName in stock_left:
		stock_out[String(item_id)] = stock_left[item_id]
	var restock_out: Dictionary = {}
	for item_id: StringName in restock_in:
		restock_out[String(item_id)] = restock_in[item_id]
	return {"stock": stock_out, "restock_in": restock_out}


## Restores counts for items the shop still sells; items no longer stocked are skipped.
func load_save_dict(saved: Dictionary) -> void:
	restock_in.clear()
	for entry: ShopStockEntry in data.stock:
		stock_left[entry.item_id] = entry.count
	var saved_stock: Dictionary = saved.get("stock", {})
	for key: Variant in saved_stock:
		var item_id := StringName(str(key))
		var entry: ShopStockEntry = data.stock_entry(item_id)
		if entry != null:
			stock_left[item_id] = clampi(int(saved_stock[key]), 0, entry.count)
	var saved_restock: Dictionary = saved.get("restock_in", {})
	for key: Variant in saved_restock:
		var item_id := StringName(str(key))
		if data.stock_entry(item_id) != null and int(saved_restock[key]) > 0:
			restock_in[item_id] = int(saved_restock[key])
