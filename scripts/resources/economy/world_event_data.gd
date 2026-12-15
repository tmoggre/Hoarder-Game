class_name WorldEventData
extends Resource
## A world event (docs/BUILD_GUIDE.md phase 7, step 6), fired through Events.world_event, usually by
## a quest's world_event_id. Content lives in res://data/world_events/*.tres.

@export var id: StringName = &""
@export var display_name: String = ""
## Shown on the HUD when the event fires.
@export_multiline var message: String = ""
@export var effects: Array[WorldEventEffect] = []
## Fires again every time if true; otherwise only the first time.
@export var repeatable: bool = false


## `shops` is a Callable(shop_id) -> ShopState.
func apply(market: Market, shops: Callable) -> void:
	for effect: WorldEventEffect in effects:
		if effect != null:
			effect.apply(market, shops)
