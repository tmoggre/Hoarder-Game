class_name MovementMath
extends RefCounted
## Pure movement helpers, kept out of scenes so they can be unit tested.

const FACING_DOWN: StringName = &"down"
const FACING_UP: StringName = &"up"
const FACING_LEFT: StringName = &"left"
const FACING_RIGHT: StringName = &"right"


## Clamps a raw input vector to length 1, so diagonal input is never faster than straight input.
## Analog input below length 1 is kept as is (gentle stick tilt walks slower).
static func clamp_input(raw: Vector2) -> Vector2:
	return raw.limit_length(1.0)


## Moves velocity toward direction * max_speed, accelerating while there is input
## and applying friction when there is none.
static func step_velocity(velocity: Vector2, direction: Vector2, max_speed: float, acceleration: float, friction: float, delta: float) -> Vector2:
	if direction.is_zero_approx():
		return velocity.move_toward(Vector2.ZERO, friction * delta)
	return velocity.move_toward(direction * max_speed, acceleration * delta)


## Picks one of four facing directions from a movement vector.
## On an exact diagonal the current facing is kept if it matches one of the two axes,
## so facing does not flicker when moving diagonally.
static func facing_from(direction: Vector2, current: StringName) -> StringName:
	if direction.is_zero_approx():
		return current
	var horizontal: StringName = FACING_RIGHT if direction.x > 0.0 else FACING_LEFT
	var vertical: StringName = FACING_DOWN if direction.y > 0.0 else FACING_UP
	var ax: float = absf(direction.x)
	var ay: float = absf(direction.y)
	if is_equal_approx(ax, ay):
		if current == horizontal or current == vertical:
			return current
		return horizontal
	return horizontal if ax > ay else vertical


static func facing_to_vector(facing: StringName) -> Vector2:
	match facing:
		FACING_UP:
			return Vector2.UP
		FACING_LEFT:
			return Vector2.LEFT
		FACING_RIGHT:
			return Vector2.RIGHT
		_:
			return Vector2.DOWN
