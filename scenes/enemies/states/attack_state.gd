extends EnemyState
## Windup (stands still and flashes: the moment to dash), then the hit or the shot, then recovery.

enum Phase { WINDUP, ACTIVE, RECOVER }

var _phase: Phase = Phase.WINDUP
var _time_left: float = 0.0


func enter(_previous: StringName) -> void:
	_phase = Phase.WINDUP
	_time_left = enemy.data.attack_windup
	enemy.start_windup()


func exit() -> void:
	enemy.end_windup()
	enemy.attack_hitbox.deactivate()


func physics_update(delta: float) -> StringName:
	enemy.stand(delta)
	_time_left -= delta
	if _time_left > 0.0:
		return &""
	match _phase:
		Phase.WINDUP:
			enemy.end_windup()
			var direction: Vector2 = enemy.direction_to_target()
			if enemy.data.is_ranged():
				enemy.fire_projectile(direction)
				_phase = Phase.RECOVER
				_time_left = enemy.data.attack_recovery
			else:
				enemy.start_melee_attack(direction)
				_phase = Phase.ACTIVE
				_time_left = enemy.data.attack_active_time
		Phase.ACTIVE:
			enemy.attack_hitbox.deactivate()
			_phase = Phase.RECOVER
			_time_left = enemy.data.attack_recovery
		Phase.RECOVER:
			return Enemy.STATE_CHASE
	return &""
