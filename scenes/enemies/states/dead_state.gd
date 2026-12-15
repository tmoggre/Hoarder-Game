extends EnemyState
## Drops loot, reports the kill and fades out (Enemy.die).


func enter(_previous: StringName) -> void:
	enemy.velocity = Vector2.ZERO
	enemy.die()


func physics_update(_delta: float) -> StringName:
	return &""
