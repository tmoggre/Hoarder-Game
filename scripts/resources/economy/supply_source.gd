class_name SupplySource
extends Resource
## Something that adds an item to the world's supply every in-game hour, for example a mine
## (docs/BUILD_GUIDE.md phase 7, step 5). Content lives in res://data/economy/sources/*.tres.

@export var id: StringName = &""
@export var display_name: String = ""
@export var item_id: StringName = &""
@export var per_hour: float = 1.0
## World events can disable (and enable) a source.
@export var enabled: bool = true
