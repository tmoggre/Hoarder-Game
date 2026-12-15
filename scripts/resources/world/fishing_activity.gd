class_name FishingActivity
extends ActivityData
## Fishing: a timing bar (FishingRules). A win rolls `loot_table` once per catch.

@export var loot_table: LootTable
@export var marker_speed: float = 0.8
@export var zone_width: float = 0.22
@export var catches_needed: int = 3
@export var max_misses: int = 3
@export var speed_up: float = 0.15
