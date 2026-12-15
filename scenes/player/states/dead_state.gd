extends PlayerState
## Lies still for `respawn_delay`, then respawns at the spawn point.

var _time_left: float = 0.0


func enter(_previous: StringName) -> void:
	_time_left = player.respawn_delay
	player.velocity = Vector2.ZERO
	player.sprite.rotation_degrees = 90.0
	player.sprite.stop()


func exit() -> void:
	player.sprite.rotation_degrees = 0.0


func physics_update(delta: float) -> StringName:
	_time_left -= delta
	if _time_left <= 0.0:
		player.respawn()
	return &""
