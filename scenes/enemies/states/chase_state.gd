extends EnemyState
## Moves toward the target and attacks in range. Ranged enemies keep their distance.


func physics_update(delta: float) -> StringName:
	if enemy.target == null:
		return Enemy.STATE_IDLE
	var distance: float = enemy.distance_to_target()
	var data: EnemyData = enemy.data
	if distance <= data.attack_range and enemy.attack_cooldown.is_ready():
		return Enemy.STATE_ATTACK
	var to_target: Vector2 = enemy.target.global_position
	if data.is_ranged():
		if distance < data.attack_range * enemy.retreat_fraction:
			enemy.move_toward_point(enemy.global_position * 2.0 - to_target, data.speed, delta)
		elif distance > data.attack_range * 0.9:
			enemy.move_toward_point(to_target, data.speed, delta)
		else:
			enemy.stand(delta)
	elif distance > data.attack_range * 0.6:
		enemy.move_toward_point(to_target, data.speed, delta)
	else:
		enemy.stand(delta)
	return &""
