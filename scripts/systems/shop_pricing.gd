class_name ShopPricing
extends RefCounted
## Shop prices. Buying rounds up and selling rounds down, so buying and selling back never
## makes money. Phase 7 replaces base_value with the economy price.


## Price of one item bought from the shop.
static func buy_price(item: ItemData, shop: ShopData) -> int:
	if item == null:
		return 0
	return maxi(0, ceili(item.base_value * shop.buy_markup - 0.0001))


## Money for one item sold to the shop. 0 for items with no value.
static func sell_price(item: ItemData, shop: ShopData) -> int:
	if item == null:
		return 0
	return maxi(0, floori(item.base_value * shop.category_multiplier(item.category) * shop.sell_fraction + 0.0001))
