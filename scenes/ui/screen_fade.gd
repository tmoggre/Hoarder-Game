class_name ScreenFade
extends CanvasLayer
## A full-screen black fade for level changes.

signal faded

var rect: ColorRect


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	rect = ColorRect.new()
	rect.color = Color("0b0b14")
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.modulate.a = 0.0
	add_child(rect)


## Fades to black over `seconds`. Await the returned signal.
func fade_out(seconds: float) -> Signal:
	return _fade_to(1.0, seconds)


func fade_in(seconds: float) -> Signal:
	return _fade_to(0.0, seconds)


func _fade_to(alpha: float, seconds: float) -> Signal:
	var tween: Tween = create_tween()
	tween.tween_property(rect, ^"modulate:a", alpha, maxf(0.0, seconds))
	tween.tween_callback(faded.emit)
	return tween.finished
