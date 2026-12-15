extends PlayerState
## Knocked back after a hit: no control for `hurt_time` while the knockback slows down.

var _time_left: float = 0.0


func enter(_previous: StringName) -> void:
	_time_left = player.hurt_time
	player.play_animation("idle")


func physics_update(delta: float) -> StringName:
	player.velocity = player.velocity.move_toward(Vector2.ZERO, player.knockback_friction * delta)
	player.move_and_slide()
	_time_left -= delta
	if _time_left > 0.0:
		return &""
	if player.in_water:
		return Player.STATE_SWIM
	return player.ground_state()
