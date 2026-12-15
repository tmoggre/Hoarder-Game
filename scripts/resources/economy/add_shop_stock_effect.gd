class_name AddShopStockEffect
extends WorldEventEffect
## Adds an item to a shop's stock for good. Stock added this way ignores monopolies, so quests
## can break one (docs/BUILD_GUIDE.md phase 7, step 4).

@export var shop_id: StringName = &""
@export var item_id: StringName = &""
@export var count: int = 10
@export var restock_hours: int = 12
## Reputation.Tier needed to buy it.
@export_enum("Hostile", "Unfriendly", "Neutral", "Friendly", "Honored") var min_tier: int = Reputation.Tier.NEUTRAL


func apply(_market: Market, shops: Callable) -> void:
	if not shops.is_valid():
		return
	var shop: ShopState = shops.call(shop_id) as ShopState
	if shop == null:
		push_warning("AddShopStockEffect: unknown shop '%s'" % shop_id)
		return
	var entry: ShopStockEntry = ShopStockEntry.create(item_id, count, restock_hours)
	entry.min_tier = min_tier
	shop.add_extra_stock(entry)


func describe() -> String:
	return "%s now stocks %s" % [shop_id, item_id]
