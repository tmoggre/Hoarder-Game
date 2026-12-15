class_name EconomyMath
extends RefCounted
## The economy's price formula (docs/BUILD_GUIDE.md phase 7, step 5):
## price = base_value * clamp((target_supply / max(current_supply, 1)) ^ 0.5, 0.25, 4.0)


static func multiplier(target_supply: float, current_supply: float, exponent: float = 0.5,
		min_multiplier: float = 0.25, max_multiplier: float = 4.0) -> float:
	if target_supply <= 0.0:
		return 1.0
	return clampf(pow(target_supply / maxf(current_supply, 1.0), exponent), min_multiplier, max_multiplier)


static func price(base_value: float, target_supply: float, current_supply: float, exponent: float = 0.5,
		min_multiplier: float = 0.25, max_multiplier: float = 4.0) -> float:
	return base_value * multiplier(target_supply, current_supply, exponent, min_multiplier, max_multiplier)


## Mean of the values, or `fallback` for none.
static func mean(values: Array, fallback: float = 0.0) -> float:
	if values.is_empty():
		return fallback
	var total: float = 0.0
	for value: Variant in values:
		total += float(value)
	return total / values.size()
