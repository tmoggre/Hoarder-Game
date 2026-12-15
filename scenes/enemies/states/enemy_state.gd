class_name EnemyState
extends State
## Base for enemy states. Gives typed access to the Enemy.

var enemy: Enemy:
	get:
		return actor as Enemy
