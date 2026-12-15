extends EnemyState
## A short stagger while the knockback slows down.

var _time_left: float = 0.0


func enter(_previous: StringName) -> void:
	_time_left = enemy.hurt_time


func physics_update(delta: float) -> StringName:
	enemy.stand(delta)
	_time_left -= delta
	if _time_left <= 0.0:
		return Enemy.STATE_CHASE
	return &""
