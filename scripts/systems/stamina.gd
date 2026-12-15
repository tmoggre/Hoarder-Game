class_name Stamina
extends RefCounted
## Stamina logic, used only by sprinting.
## - Sprinting drains stamina at drain_rate per second.
## - At 0, sprint is locked out until the sprint input is released and pressed again.
## - Regen (regen_rate per second) starts regen_delay seconds after the last stamina use.

signal changed(current: float, maximum: float)
signal depleted

var maximum: float
var current: float
var regen_rate: float
var drain_rate: float
var regen_delay: float

var is_locked_out: bool = false
var _time_since_use: float = 0.0


func _init(p_maximum: float = 100.0, p_regen_rate: float = 25.0, p_drain_rate: float = 30.0, p_regen_delay: float = 1.0) -> void:
	maximum = p_maximum
	current = p_maximum
	regen_rate = p_regen_rate
	drain_rate = p_drain_rate
	regen_delay = p_regen_delay
	_time_since_use = p_regen_delay


## Advances stamina by delta seconds and returns whether the actor sprints this frame.
## sprint_held: the sprint input is held. can_sprint: the actor is in a state that allows
## sprinting (moving on land). When can_sprint is false no stamina is used.
func tick(delta: float, sprint_held: bool, can_sprint: bool) -> bool:
	if not sprint_held:
		is_locked_out = false

	var sprinting: bool = sprint_held and can_sprint and not is_locked_out and current > 0.0
	var before: float = current
	if sprinting:
		current = maxf(0.0, current - drain_rate * delta)
		_time_since_use = 0.0
		if current <= 0.0:
			is_locked_out = true
			depleted.emit()
	else:
		_time_since_use += delta
		if _time_since_use >= regen_delay:
			current = minf(maximum, current + regen_rate * delta)

	if current != before:
		changed.emit(current, maximum)
	return sprinting


func set_maximum(value: float) -> void:
	maximum = maxf(0.0, value)
	current = minf(current, maximum)
	changed.emit(current, maximum)


func is_full() -> bool:
	return current >= maximum


func ratio() -> float:
	return current / maximum if maximum > 0.0 else 0.0
