class_name EconomyConfig
extends Resource
## Tunable numbers for the living economy (docs/BUILD_GUIDE.md phase 7, steps 5, 7 and 8).
## Content: res://data/economy/economy_config.tres.
## price = base_value * clamp((target_supply / max(current_supply, 1)) ^ exponent, min_multiplier, max_multiplier)

## Target supply of items not listed in target_supply.
@export var default_target_supply: int = 100
## item_id -> target supply.
@export var target_supply: Dictionary[StringName, int] = {}
@export var exponent: float = 0.5
@export var min_multiplier: float = 0.25
@export var max_multiplier: float = 4.0
## Items with no sources and no sinks drift back toward their target by this fraction of the gap
## every in-game hour, so a big sale or purchase fades out over a few days.
@export_range(0.0, 1.0) var reversion_per_hour: float = 0.02
## Daily prices kept per item.
@export var history_days: int = 30
## Days in the moving average that net worth uses.
@export var average_days: int = 3


func target_for(item_id: StringName) -> int:
	return target_supply.get(item_id, default_target_supply)
