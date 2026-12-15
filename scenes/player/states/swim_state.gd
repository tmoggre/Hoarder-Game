extends PlayerState
## Swimming: slower, no sprint, no dash, no stamina use.


func enter(_previous: StringName) -> void:
	player.play_animation("swim")


func physics_update(delta: float) -> StringName:
	if not player.in_water:
		return player.ground_state()
	player.update_facing(player.move_input)
	player.apply_movement(player.stats.get_stat(&"swim_speed"), delta)
	player.play_animation("swim")
	return &""
