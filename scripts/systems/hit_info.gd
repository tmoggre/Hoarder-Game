class_name HitInfo
extends RefCounted
## One attack landing on a Hurtbox. The Hurtbox turns `attack` into damage with the defense formula.

## Attack value before defense, crit already applied.
var attack: float = 0.0
var knockback: float = 0.0
## Knockback direction. Zero means "away from the source".
var direction: Vector2 = Vector2.ZERO
## The actor that attacked (a Player or an Enemy), also for projectiles and trails.
var source: Node
var is_crit: bool = false


static func create(p_attack: float, p_knockback: float, p_source: Node, p_direction: Vector2 = Vector2.ZERO, p_crit: bool = false) -> HitInfo:
	var hit := HitInfo.new()
	hit.attack = p_attack
	hit.knockback = p_knockback
	hit.source = p_source
	hit.direction = p_direction
	hit.is_crit = p_crit
	return hit


func with_direction(p_direction: Vector2) -> HitInfo:
	return HitInfo.create(attack, knockback, source, p_direction, is_crit)
