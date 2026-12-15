class_name PriceGraph
extends Control
## A small line graph of an item's daily prices (docs/BUILD_GUIDE.md phase 7, step 7), with the
## current price as the last point. Used in shop tooltips and the shop's detail line.

@export var line_color: Color = Color("f2c23d")
@export var background_color: Color = Color(0.08, 0.08, 0.14, 0.9)
@export var border_color: Color = Color("5a5a7a")
@export var font_size: int = 8
@export var padding: float = 2.0

## Daily prices, oldest first, then the current price.
var values: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	custom_minimum_size = Vector2(90, 30)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(history: Array, current: float) -> void:
	values = PackedFloat32Array()
	for value: Variant in history:
		values.append(float(value))
	values.append(current)
	queue_redraw()


func low() -> float:
	var result: float = INF
	for value: float in values:
		result = minf(result, value)
	return 0.0 if result == INF else result


func high() -> float:
	var result: float = -INF
	for value: float in values:
		result = maxf(result, value)
	return 0.0 if result == -INF else result


## The graph's points in local coordinates (one per value, left to right).
func points() -> PackedVector2Array:
	var result := PackedVector2Array()
	if values.is_empty():
		return result
	var area := Rect2(Vector2(padding, padding + font_size), size - Vector2(padding * 2.0, padding * 2.0 + font_size))
	var lo: float = low()
	var span: float = maxf(high() - lo, 0.0001)
	var steps: int = maxi(1, values.size() - 1)
	for i: int in values.size():
		var x: float = area.position.x + area.size.x * (float(i) / steps if values.size() > 1 else 0.5)
		var y: float = area.end.y - area.size.y * ((values[i] - lo) / span if high() > lo else 0.5)
		result.append(Vector2(x, y))
	return result


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), background_color)
	draw_rect(Rect2(Vector2.ZERO, size), border_color, false, 1.0)
	var font: Font = get_theme_default_font()
	var days: int = values.size() - 1
	var label: String = "Today only" if days <= 0 else "%d days: %d-%d" % [days, floori(low()), ceili(high())]
	draw_string(font, Vector2(padding, padding + font_size - 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
	var pts: PackedVector2Array = points()
	if pts.size() >= 2:
		draw_polyline(pts, line_color, 1.0)
	if not pts.is_empty():
		draw_circle(pts[pts.size() - 1], 1.5, line_color)
