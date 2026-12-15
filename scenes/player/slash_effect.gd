class_name SlashEffect
extends Node2D
## Draws a fading wedge for a melee swing.

@export var color: Color = Color(1.0, 1.0, 0.9, 0.75)
@export var segments: int = 10

var _aim: Vector2 = Vector2.RIGHT
var _reach: float = 20.0
var _arc: float = 90.0
var _duration: float = 0.12
var _time_left: float = 0.0


func play(aim: Vector2, reach: float, arc_degrees: float, duration: float) -> void:
	_aim = aim
	_reach = reach
	_arc = arc_degrees
	_duration = maxf(duration, 0.01)
	_time_left = _duration
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	if _time_left <= 0.0:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		visible = false
	queue_redraw()


func _draw() -> void:
	if _time_left <= 0.0:
		return
	var alpha: float = _time_left / _duration
	var half: float = deg_to_rad(_arc) * 0.5
	var points := PackedVector2Array()
	var inner: float = _reach * 0.45
	for i: int in segments + 1:
		points.append(_aim.rotated(lerpf(-half, half, float(i) / segments)) * _reach)
	for i: int in range(segments, -1, -1):
		points.append(_aim.rotated(lerpf(-half, half, float(i) / segments)) * inner)
	draw_colored_polygon(points, Color(color, color.a * alpha))
