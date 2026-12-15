class_name DashTrailAbility
extends AccessoryAbility
## Every dash leaves a burning trail that hurts enemies standing in it.

@export var damage: float = 6.0
@export var lifetime: float = 1.5
## Seconds before the same enemy can be burned again by the same trail.
@export var burn_interval: float = 0.4
@export var patch_radius: float = 7.0
@export var patch_spacing: float = 8.0


func on_dash() -> void:
	DashTrail.spawn(player, damage, player.dash_duration, lifetime, burn_interval, patch_radius, patch_spacing)
