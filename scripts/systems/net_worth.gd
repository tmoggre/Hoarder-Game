class_name NetWorth
extends RefCounted
## Net worth (locked decision "Net worth", docs/BUILD_GUIDE.md phase 6, step 7):
## the value of every item in base storage, the carried inventory and the worn equipment,
## plus the wallet. Item value is `count x price`. Without a `price` Callable (item_id -> int) the
## price is the item's base_value; the game passes Economy.net_worth_value, the 3-day moving
## average of the economy price (phase 7, step 8).


## Sum of count x price over the inventories, plus the wallet.
static func calculate(inventories: Array[Inventory], wallet: int, catalog: ItemCatalog, price: Callable = Callable()) -> int:
	return items_value(inventories, catalog, price) + wallet


static func items_value(inventories: Array[Inventory], catalog: ItemCatalog, price: Callable = Callable()) -> int:
	var total: int = 0
	for inventory: Inventory in inventories:
		if inventory == null:
			continue
		for stack: ItemStack in inventory.slots:
			if stack != null:
				total += stack.count * value_of(stack.item_id, catalog, price)
	return total


static func value_of(item_id: StringName, catalog: ItemCatalog, price: Callable = Callable()) -> int:
	if price.is_valid():
		return int(price.call(item_id))
	var item: ItemData = catalog.get_item(item_id)
	return 0 if item == null else item.base_value


## {"wallet", "carried", "equipped", "stored", "total"} for the board and the HUD.
static func breakdown(carried: Array[Inventory], equipped: Array[Inventory], stored: Array[Inventory],
		wallet: int, catalog: ItemCatalog, price: Callable = Callable()) -> Dictionary:
	var result: Dictionary = {
		"wallet": wallet,
		"carried": items_value(carried, catalog, price),
		"equipped": items_value(equipped, catalog, price),
		"stored": items_value(stored, catalog, price),
	}
	result["total"] = int(result["wallet"]) + int(result["carried"]) + int(result["equipped"]) + int(result["stored"])
	return result
