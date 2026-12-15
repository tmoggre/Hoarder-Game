extends PlayerState


func enter(_previous: StringName) -> void:
	player.play_animation("idle")


func physics_update(delta: float) -> StringName:
	player.apply_movement(0.0, delta)
	var next: StringName = land_transition()
	if next != &"":
		return next
	if player.move_input != Vector2.ZERO:
		return player.ground_state()
	player.play_animation("idle")
	return &""
