class_name DamageMath
extends RefCounted
## Damage formula (docs/BUILD_GUIDE.md phase 3):
##   damage = max(1, round(attack * (100 / (100 + defense))))
## Negative defense counts as 0.

const DEFENSE_SCALE: float = 100.0


static func damage(attack: float, defense: float) -> int:
	var reduction: float = DEFENSE_SCALE / (DEFENSE_SCALE + maxf(defense, 0.0))
	return maxi(1, roundi(attack * reduction))


## True when `roll` (uniform in 0..1) lands under the crit chance.
static func is_crit(chance: float, roll: float) -> bool:
	return roll < chance


## Attack value after a crit roll.
static func with_crit(attack: float, crit: bool, multiplier: float) -> float:
	return attack * multiplier if crit else attack


## Knockback velocity for a hit. `resistance` 0 takes the full force, 1 takes none.
static func knockback(direction: Vector2, force: float, resistance: float) -> Vector2:
	if direction == Vector2.ZERO:
		return Vector2.ZERO
	return direction.normalized() * force * (1.0 - clampf(resistance, 0.0, 1.0))
