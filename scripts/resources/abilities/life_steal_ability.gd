class_name LifeStealAbility
extends AccessoryAbility
## Heals the player for every kill.

@export var heal_per_kill: int = 6


func on_kill(_target: Node) -> void:
	player.heal(heal_per_kill)
