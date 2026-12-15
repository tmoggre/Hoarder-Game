class_name ActivitySpot
extends Interactable
## A place in the world that starts an activity (for example a fishing dock): `interact` emits
## Events.activity_requested with `activity_id`.

@export var activity_id: StringName = &""
@export var marker_color: Color = Color("f2c23d")


func prompt() -> String:
	var activity: ActivityData = WorldDB.get_activity(activity_id)
	return activity.display_name if activity != null else ""


func interact(player: Player) -> void:
	Events.activity_requested.emit(player, activity_id)


func _draw() -> void:
	draw_circle(Vector2(0, -2), 4.0, Color("1b1b2a"))
	draw_circle(Vector2(0, -2), 3.0, marker_color)
