class_name Hurtbox
extends Area2D
## Receives hits. Turns a hit's attack into damage with the defense formula (DamageMath)
## and applies it to `health`. Defense comes from `stats` when set, else from `defense`.

signal hurt(hit: HitInfo, damage: int)

@export var health: Health
@export var stats: Stats
@export var defense: float = 0.0


## The first Hurtbox child of an actor, or null.
static func find_on(actor: Node) -> Hurtbox:
	if actor == null:
		return null
	for child: Node in actor.get_children():
		if child is Hurtbox:
			return child
	return null


func current_defense() -> float:
	if stats != null and stats.has_stat(&"defense"):
		return stats.get_stat(&"defense")
	return defense


## The actor that owns this hurtbox.
func actor() -> Node:
	return get_parent()


## Applies a hit. Returns the damage dealt: 0 when dead or invincible.
func receive(hit: HitInfo) -> int:
	if health == null or health.is_dead() or health.is_invincible():
		return 0
	var dealt: int = health.take_damage(DamageMath.damage(hit.attack, current_defense()), hit)
	if dealt > 0:
		hurt.emit(hit, dealt)
	return dealt
