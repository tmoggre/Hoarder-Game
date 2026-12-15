class_name EnemyHpBar
extends Node2D
## A tiny HP bar over an enemy, shown once it has taken damage.

@export var size: Vector2 = Vector2(14, 2)
@export var back_color: Color = Color("1b1b2a")
@export var fill_color: Color = Color("d0453f")

var _ratio: float = 1.0


func set_values(current: int, maximum: int) -> void:
	_ratio = clampf(float(current) / maxf(1.0, float(maximum)), 0.0, 1.0)
	visible = _ratio < 1.0 and current > 0
	queue_redraw()


func _draw() -> void:
	var origin := Vector2(-size.x * 0.5, 0)
	draw_rect(Rect2(origin - Vector2.ONE, size + Vector2(2, 2)), back_color)
	draw_rect(Rect2(origin, Vector2(size.x * _ratio, size.y)), fill_color)
