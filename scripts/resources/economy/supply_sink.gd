class_name SupplySink
extends Resource
## Something that takes an item out of the world's supply every in-game hour: NPC crafting,
## consumption, or shops selling to NPCs (docs/BUILD_GUIDE.md phase 7, step 5).
## Content lives in res://data/economy/sinks/*.tres.

@export var id: StringName = &""
@export var display_name: String = ""
@export var item_id: StringName = &""
@export var per_hour: float = 1.0
