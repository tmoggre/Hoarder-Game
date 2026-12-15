extends EnemyState
## Wanders around the home point and returns home after a chase. Switches to Chase on a target.

var _wander_target: Vector2
var _wait: float = 0.0


func enter(_previous: StringName) -> void:
	_wander_target = enemy.home
	_wait = enemy.rng.randf_range(enemy.wander_wait_min, enemy.wander_wait_max)


func physics_update(delta: float) -> StringName:
	if enemy.target != null:
		return Enemy.STATE_CHASE
	if _wait > 0.0:
		_wait -= delta
		enemy.stand(delta)
		if _wait <= 0.0:
			var radius: float = enemy.data.wander_radius
			_wander_target = enemy.home + Vector2(enemy.rng.randf_range(-radius, radius), enemy.rng.randf_range(-radius, radius))
		return &""
	var going_home: bool = enemy.global_position.distance_to(enemy.home) > enemy.data.wander_radius * 1.5
	var destination: Vector2 = enemy.home if going_home else _wander_target
	var speed: float = enemy.data.speed * (1.0 if going_home else enemy.wander_speed_multiplier)
	enemy.move_toward_point(destination, speed, delta)
	if enemy.global_position.distance_to(destination) < 2.0 or enemy.get_slide_collision_count() > 0:
		_wait = enemy.rng.randf_range(enemy.wander_wait_min, enemy.wander_wait_max)
	return &""
