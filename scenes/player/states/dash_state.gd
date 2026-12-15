extends PlayerState
## Short burst in the movement direction (or facing direction when standing still).
## No stamina cost; invincible for the whole dash.

var _direction: Vector2 = Vector2.DOWN
var _time_left: float = 0.0


func enter(_previous: StringName) -> void:
	_direction = player.move_input.normalized() if player.move_input != Vector2.ZERO else MovementMath.facing_to_vector(player.facing)
	_time_left = player.dash_duration
	player.dash_cooldown.trigger()
	player.dash_cooldown_changed.emit(player.dash_cooldown.progress())
	player.is_invincible = true
	player.update_facing(_direction)
	player.velocity = _direction * player.dash_speed
	player.play_animation("dash")
	player.dash_started.emit()


func exit() -> void:
	player.is_invincible = false
	# Carry walking speed out of the dash so it does not stop dead.
	player.velocity = _direction * minf(player.velocity.length(), player.stats.get_stat(&"move_speed"))


func physics_update(delta: float) -> StringName:
	player.velocity = _direction * player.dash_speed
	player.move_and_slide()
	_time_left -= delta
	if player.in_water:
		return Player.STATE_SWIM
	if _time_left <= 0.0:
		return player.ground_state()
	return &""
