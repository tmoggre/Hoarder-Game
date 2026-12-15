extends PlayerState
## Uses the held item toward the aim direction (Player.perform_attack), then stays for the swing
## or shot. The player can still move slowly, dash out of it, and faces the aim direction.

var _time_left: float = 0.0


func enter(_previous: StringName) -> void:
	_time_left = player.perform_attack()


func physics_update(delta: float) -> StringName:
	if player.in_water:
		return Player.STATE_SWIM
	if player.wants_dash():
		return Player.STATE_DASH
	player.update_facing(player.attack_aim)
	player.apply_movement(player.stats.get_stat(&"move_speed") * player.attack_move_multiplier, delta)
	player.play_animation("walk" if player.move_input != Vector2.ZERO else "idle")
	_time_left -= delta
	if _time_left <= 0.0:
		return player.ground_state()
	return &""
