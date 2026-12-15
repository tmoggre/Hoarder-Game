class_name ShopData
extends Resource
## A shop (docs/BUILD_GUIDE.md phase 5, step 8). Content lives in res://data/shops/*.tres.
## Buy price = base_value * buy_markup. Sell price = base_value * category multiplier * sell_fraction.
## Any shop buys any item; shops that specialize in a category pay more for it.

@export var id: StringName = &""
@export var display_name: String = ""
@export var stock: Array[ShopStockEntry] = []
## ItemData.Category -> multiplier on the sell price. Categories not listed use 1.0.
@export var category_multipliers: Dictionary[int, float] = {}
@export var buy_markup: float = 1.25
@export var sell_fraction: float = 0.5


func category_multiplier(category: int) -> float:
	return category_multipliers.get(category, 1.0)


func stock_entry(item_id: StringName) -> ShopStockEntry:
	for entry: ShopStockEntry in stock:
		if entry.item_id == item_id:
			return entry
	return null
