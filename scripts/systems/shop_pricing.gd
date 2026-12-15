class_name ShopPricing
extends RefCounted
## Shop prices. Buying rounds up and selling rounds down, so buying and selling back never
## makes money.
## Phase 5: buy = base_value * buy_markup, sell = base_value * category multiplier * sell_fraction.
## Phase 7: `market_price` (the economy price) replaces base_value when given (>= 0), and the buy
## price is also multiplied by `buy_multiplier` (reputation tier and monopoly markup).


## Price of one item bought from the shop.
static func buy_price(item: ItemData, shop: ShopData, market_price: float = -1.0, buy_multiplier: float = 1.0) -> int:
	if item == null:
		return 0
	var value: float = market_price if market_price >= 0.0 else float(item.base_value)
	return maxi(0, ceili(value * shop.buy_markup * buy_multiplier - 0.0001))


## Money for one item sold to the shop. 0 for items with no value.
static func sell_price(item: ItemData, shop: ShopData, market_price: float = -1.0) -> int:
	if item == null:
		return 0
	var value: float = market_price if market_price >= 0.0 else float(item.base_value)
	return maxi(0, floori(value * shop.category_multiplier(item.category) * shop.sell_fraction + 0.0001))
