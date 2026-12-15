class_name DeliveryActivity
extends ActivityData
## A timed delivery run (DeliveryRules) to a map marker of the current world.

## Id of a MapMarkerData in the world's WorldMapData.
@export var destination_marker_id: StringName = &""
@export var time_limit: float = 60.0
@export var base_reward: int = 60
@export var time_bonus: int = 90
@export var arrive_radius: float = 24.0
