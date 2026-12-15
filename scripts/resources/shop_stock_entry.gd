class_name ShopStockEntry
extends Resource
## One item a shop sells: how many it has when fully stocked, and how many in-game hours
## after the first sale the stock is refilled.

@export var item_id: StringName = &""
@export var count: int = 10
@export var restock_hours: int = 12
## Reputation.Tier needed with the shop's faction to see and buy it (phase 7).
@export_enum("Hostile", "Unfriendly", "Neutral", "Friendly", "Honored") var min_tier: int = Reputation.Tier.NEUTRAL


static func create(p_item_id: StringName, p_count: int, p_restock_hours: int) -> ShopStockEntry:
	var entry := ShopStockEntry.new()
	entry.item_id = p_item_id
	entry.count = p_count
	entry.restock_hours = p_restock_hours
	return entry
