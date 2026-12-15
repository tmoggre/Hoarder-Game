class_name Health
extends Node
## Hit points with invincibility frames after each hit.
## `dodging` is set by the owner while it cannot be hit for another reason (the player's dash).

signal damaged(amount: int, hit: HitInfo)
signal healed(amount: int)
signal changed(current: int, maximum: int)
signal died

@export var max_hp: int = 100
## Seconds of invincibility after taking damage.
@export var invincibility_time: float = 0.5

var current: int = 0
var dodging: bool = false
var invincible_left: float = 0.0


func _ready() -> void:
	reset()


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if invincible_left > 0.0:
		invincible_left = maxf(0.0, invincible_left - delta)


## Full HP, no invincibility.
func reset() -> void:
	current = max_hp
	invincible_left = 0.0
	changed.emit(current, max_hp)


func is_dead() -> bool:
	return current <= 0


func is_invincible() -> bool:
	return dodging or invincible_left > 0.0


## Changes the maximum. Raising it also raises current HP by the same amount.
func set_maximum(value: int) -> void:
	var new_max: int = maxi(1, value)
	if new_max > max_hp and not is_dead():
		current += new_max - max_hp
	max_hp = new_max
	current = mini(current, max_hp)
	changed.emit(current, max_hp)


## Applies damage unless dead or invincible. Returns the damage taken.
func take_damage(amount: int, hit: HitInfo = null) -> int:
	if amount <= 0 or is_dead() or is_invincible():
		return 0
	var taken: int = mini(amount, current)
	current -= taken
	invincible_left = invincibility_time
	damaged.emit(taken, hit)
	changed.emit(current, max_hp)
	if current <= 0:
		died.emit()
	return taken


## Restores HP up to the maximum. Returns the HP restored. Does nothing when dead.
func heal(amount: int) -> int:
	if amount <= 0 or is_dead():
		return 0
	var restored: int = mini(amount, max_hp - current)
	if restored > 0:
		current += restored
		healed.emit(restored)
		changed.emit(current, max_hp)
	return restored


func set_current(value: int) -> void:
	current = clampi(value, 0, max_hp)
	changed.emit(current, max_hp)
