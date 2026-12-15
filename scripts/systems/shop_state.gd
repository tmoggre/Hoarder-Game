class_name ShopState
extends RefCounted
## Runtime state of one shop: stock left per item and hours until it restocks.
## buy() and sell() move items and money between a player's inventory and a wallet, all or nothing.
## Phase 7: with a Market, prices follow the economy; with a FactionBook, the shop's faction
## decides the price multiplier and whether it trades at all, stock entries can need a reputation
## tier, monopoly items are only stocked by the owning faction (at a markup), and world events can
## add stock (extra_stock), which ignores monopolies.

signal changed

enum Result { OK, UNKNOWN_ITEM, NOT_STOCKED, OUT_OF_STOCK, NOT_ENOUGH_MONEY, NO_ROOM, NOT_ENOUGH_ITEMS, WORTHLESS, BAD_COUNT, REFUSED, LOCKED }

var data: ShopData
var catalog: ItemCatalog
## Null: prices use base_value.
var market: Market
## Null: every shop is Neutral and there are no monopolies.
var factions: FactionBook
## The faction running this shop, or null.
var faction: FactionData
## Stock added by world events, on top of data.stock.
var extra_stock: Array[ShopStockEntry] = []
## item_id -> items left.
var stock_left: Dictionary[StringName, int] = {}
## item_id -> in-game hours until the item is back to full stock (only for items below full).
var restock_in: Dictionary[StringName, int] = {}


func _init(p_data: ShopData, p_catalog: ItemCatalog, p_market: Market = null, p_factions: FactionBook = null) -> void:
	data = p_data
	catalog = p_catalog
	market = p_market
	factions = p_factions
	if factions != null:
		faction = factions.faction_of_shop(data.id)
	for entry: ShopStockEntry in data.stock:
		stock_left[entry.item_id] = entry.count


func id() -> StringName:
	return data.id


func faction_id() -> StringName:
	return faction.id if faction != null else &""


## Every item this shop stocks: its own stock without other factions' monopoly items, then the
## stock added by world events.
func entries() -> Array[ShopStockEntry]:
	var result: Array[ShopStockEntry] = []
	for entry: ShopStockEntry in data.stock:
		if not _blocked_by_monopoly(entry.item_id):
			result.append(entry)
	for entry: ShopStockEntry in extra_stock:
		if _entry_in(result, entry.item_id) == null:
			result.append(entry)
	return result


func stock_entry(item_id: StringName) -> ShopStockEntry:
	return _entry_in(entries(), item_id)


func is_stocked(item_id: StringName) -> bool:
	return stock_entry(item_id) != null


## Entries the player's reputation unlocks.
func visible_entries() -> Array[ShopStockEntry]:
	var result: Array[ShopStockEntry] = []
	for entry: ShopStockEntry in entries():
		if is_unlocked(entry):
			result.append(entry)
	return result


## How many stocked items need a better reputation.
func locked_count() -> int:
	return entries().size() - visible_entries().size()


func tier() -> Reputation.Tier:
	return factions.tier_of(faction_id()) if factions != null else Reputation.Tier.NEUTRAL


func can_trade() -> bool:
	return Reputation.can_trade(tier())


func is_unlocked(entry: ShopStockEntry) -> bool:
	return entry != null and tier() >= entry.min_tier


## True if this shop's faction holds a monopoly on the item (it charges the monopoly markup).
func has_monopoly(item_id: StringName) -> bool:
	return faction != null and faction.monopoly_items.has(item_id)


func add_extra_stock(entry: ShopStockEntry) -> void:
	for i: int in extra_stock.size():
		if extra_stock[i].item_id == entry.item_id:
			extra_stock[i] = entry
			stock_left[entry.item_id] = entry.count
			changed.emit()
			return
	extra_stock.append(entry)
	stock_left[entry.item_id] = entry.count
	changed.emit()


func stock_of(item_id: StringName) -> int:
	return stock_left.get(item_id, 0) if is_stocked(item_id) else 0


## The economy price of one item before shop markups, or the base value without a market.
func market_price(item_id: StringName) -> float:
	if market != null and market.has_item(item_id):
		return market.price(item_id)
	var item: ItemData = catalog.get_item(item_id)
	return 0.0 if item == null else float(item.base_value)


## Reputation multiplier times the monopoly markup (1.0 without factions).
func buy_multiplier(item_id: StringName) -> float:
	if factions == null:
		return 1.0
	var multiplier: float = Reputation.price_multiplier(tier(), factions.rules) if can_trade() else factions.rules.neutral_multiplier
	if has_monopoly(item_id):
		multiplier *= factions.rules.monopoly_markup
	return multiplier


func buy_price(item_id: StringName) -> int:
	return ShopPricing.buy_price(catalog.get_item(item_id), data, market_price(item_id), buy_multiplier(item_id))


func sell_price(item_id: StringName) -> int:
	return ShopPricing.sell_price(catalog.get_item(item_id), data, market_price(item_id))


func _blocked_by_monopoly(item_id: StringName) -> bool:
	if factions == null:
		return false
	var owner: FactionData = factions.monopoly_owner(item_id)
	return owner != null and owner != faction


static func _entry_in(list: Array[ShopStockEntry], item_id: StringName) -> ShopStockEntry:
	for entry: ShopStockEntry in list:
		if entry.item_id == item_id:
			return entry
	return null


func check_buy(item_id: StringName, count: int, inventory: PlayerInventory, wallet: Wallet) -> Result:
	if count <= 0:
		return Result.BAD_COUNT
	if not catalog.has_item(item_id):
		return Result.UNKNOWN_ITEM
	if not can_trade():
		return Result.REFUSED
	var entry: ShopStockEntry = stock_entry(item_id)
	if entry == null:
		return Result.NOT_STOCKED
	if not is_unlocked(entry):
		return Result.LOCKED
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
		restock_in[item_id] = maxi(1, stock_entry(item_id).restock_hours)
	changed.emit()
	return Result.OK


func check_sell(item_id: StringName, count: int, inventory: PlayerInventory) -> Result:
	if count <= 0:
		return Result.BAD_COUNT
	if not catalog.has_item(item_id):
		return Result.UNKNOWN_ITEM
	if not can_trade():
		return Result.REFUSED
	if inventory.count_of(item_id) < count:
		return Result.NOT_ENOUGH_ITEMS
	if sell_price(item_id) <= 0:
		return Result.WORTHLESS
	return Result.OK


## Sells `count` of an item from the inventory for sell_price each. The shop's own stock does not
## grow from what players sell; the economy's supply does (Economy listens to Events.item_sold).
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
			var entry: ShopStockEntry = stock_entry(item_id)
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
		Result.REFUSED:
			return "They refuse to trade with you"
		Result.LOCKED:
			return "Needs a better reputation"
	return "Invalid count"


func to_save_dict() -> Dictionary:
	var stock_out: Dictionary = {}
	for item_id: StringName in stock_left:
		stock_out[String(item_id)] = stock_left[item_id]
	var restock_out: Dictionary = {}
	for item_id: StringName in restock_in:
		restock_out[String(item_id)] = restock_in[item_id]
	var extra_out: Array = []
	for entry: ShopStockEntry in extra_stock:
		extra_out.append({"item_id": String(entry.item_id), "count": entry.count,
			"restock_hours": entry.restock_hours, "min_tier": entry.min_tier})
	return {"stock": stock_out, "restock_in": restock_out, "extra_stock": extra_out}


## Restores counts for items the shop still sells; items no longer stocked are skipped.
func load_save_dict(saved: Dictionary) -> void:
	restock_in.clear()
	extra_stock.clear()
	stock_left.clear()
	var saved_extra: Variant = saved.get("extra_stock", [])
	if typeof(saved_extra) == TYPE_ARRAY:
		for raw: Variant in saved_extra:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var item_id := StringName(str(raw.get("item_id", "")))
			if not catalog.has_item(item_id):
				push_warning("ShopState: unknown item '%s' in saved extra stock" % item_id)
				continue
			var extra: ShopStockEntry = ShopStockEntry.create(item_id, maxi(1, int(raw.get("count", 1))), maxi(1, int(raw.get("restock_hours", 12))))
			extra.min_tier = clampi(int(raw.get("min_tier", Reputation.Tier.NEUTRAL)), Reputation.Tier.HOSTILE, Reputation.Tier.HONORED)
			extra_stock.append(extra)
	for entry: ShopStockEntry in data.stock:
		stock_left[entry.item_id] = entry.count
	for entry: ShopStockEntry in extra_stock:
		stock_left[entry.item_id] = entry.count
	var saved_stock: Dictionary = saved.get("stock", {})
	for key: Variant in saved_stock:
		var item_id := StringName(str(key))
		var entry: ShopStockEntry = stock_entry(item_id)
		if entry != null:
			stock_left[item_id] = clampi(int(saved_stock[key]), 0, entry.count)
	var saved_restock: Dictionary = saved.get("restock_in", {})
	for key: Variant in saved_restock:
		var item_id := StringName(str(key))
		if stock_entry(item_id) != null and int(saved_restock[key]) > 0:
			restock_in[item_id] = int(saved_restock[key])
