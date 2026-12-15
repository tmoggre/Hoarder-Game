class_name HitFlash
extends Node
## Tints a CanvasItem briefly when its owner is hit.

@export var target: CanvasItem
@export var color: Color = Color(2.0, 0.6, 0.6)
@export var duration: float = 0.15

var _tween: Tween


func flash() -> void:
	if target == null:
		return
	if _tween != null:
		_tween.kill()
	target.modulate = color
	_tween = create_tween()
	_tween.tween_property(target, ^"modulate", Color.WHITE, duration)
