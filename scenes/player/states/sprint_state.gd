extends PlayerState


func physics_update(delta: float) -> StringName:
	var next: StringName = land_transition()
	if next != &"":
		return next
	if player.move_input == Vector2.ZERO:
		return Player.STATE_IDLE
	if not player.is_sprinting:
		return Player.STATE_WALK
	player.update_facing(player.move_input)
	var speed: float = player.stats.get_stat(&"move_speed") * player.stats.get_stat(&"sprint_multiplier")
	player.apply_movement(speed, delta)
	player.play_animation("sprint")
	return &""
