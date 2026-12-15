class_name ProductionMultiplierEffect
extends WorldEventEffect
## Multiplies what every source of an item produces, for a number of in-game days.

@export var item_id: StringName = &""
@export var multiplier: float = 2.0
@export var days: float = 3.0


func apply(market: Market, _shops: Callable) -> void:
	market.add_production_multiplier(item_id, multiplier, roundi(days * WorldClock.HOURS_PER_DAY))


func describe() -> String:
	return "%s production x%.2f for %.1f days" % [item_id, multiplier, days]
