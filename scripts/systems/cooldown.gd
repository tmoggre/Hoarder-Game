class_name Cooldown
extends RefCounted
## A simple cooldown timer driven by tick(delta). Used by the dash.

signal ready_again

var duration: float
var remaining: float = 0.0


func _init(p_duration: float = 1.0) -> void:
	duration = p_duration


func is_ready() -> bool:
	return remaining <= 0.0


## Starts the cooldown. Returns false (and does nothing) if it is still running.
func trigger() -> bool:
	if not is_ready():
		return false
	remaining = duration
	return true


func tick(delta: float) -> void:
	if remaining <= 0.0:
		return
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.0:
		ready_again.emit()


## 0.0 when ready, 1.0 right after triggering.
func progress() -> float:
	return remaining / duration if duration > 0.0 else 0.0
