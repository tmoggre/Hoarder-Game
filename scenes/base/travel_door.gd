class_name TravelDoor
extends Interactable
## A way between the base and the overworld (locked decision "Base": its own scene). `interact`
## carries the game state to `target_scene` and the players appear at the arrival point
## `arrival_id` there (see SaveManager.travel_to).

@export_file("*.tscn") var target_scene: String = ""
@export var arrival_id: StringName = &""
@export var prompt_text: String = "Leave"
@export var size: Vector2 = Vector2(32, 14)
@export var color: Color = Color("6b4423")
@export var trim_color: Color = Color("f2c23d")


func prompt() -> String:
	return prompt_text


func interact(_player: Player) -> void:
	if target_scene == "" or SaveManager.is_traveling():
		return
	SaveManager.travel_to(target_scene, arrival_id)


func _draw() -> void:
	var rect := Rect2(-size * 0.5, size)
	draw_rect(rect, color)
	draw_rect(rect, trim_color, false, 1.0)
	draw_line(Vector2(0, rect.position.y), Vector2(0, rect.end.y), trim_color, 1.0)
