extends PlayerState


func physics_update(delta: float) -> StringName:
	var next: StringName = land_transition()
	if next != &"":
		return next
	if player.move_input == Vector2.ZERO:
		return Player.STATE_IDLE
	if player.is_sprinting:
		return Player.STATE_SPRINT
	player.update_facing(player.move_input)
	player.apply_movement(player.stats.get_stat(&"move_speed"), delta)
	player.play_animation("walk")
	return &""
