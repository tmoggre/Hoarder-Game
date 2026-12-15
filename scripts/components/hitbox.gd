class_name Hitbox
extends Area2D
## Deals hits to overlapping Hurtboxes while active. Each hurtbox is hit at most once per
## activation, or again after `rehit_interval` seconds when that is above 0.

signal hit_landed(hurtbox: Hurtbox, damage: int, killed: bool)
## Emitted when `max_targets` hurtboxes have been damaged.
signal exhausted

@export var rehit_interval: float = 0.0
## Deactivates after damaging this many hurtboxes. 0 means no limit.
@export var max_targets: int = 0

var active: bool = false
var hit: HitInfo
## Optional extra check: (hurtbox: Hurtbox) -> bool.
var filter: Callable
var targets_hit: int = 0

## Hurtbox instance id -> seconds until it can be hit again (INF: not this activation).
var _cooldowns: Dictionary[int, float] = {}


func activate(p_hit: HitInfo) -> void:
	hit = p_hit
	_cooldowns.clear()
	targets_hit = 0
	active = true


func deactivate() -> void:
	active = false


func _physics_process(delta: float) -> void:
	for id: int in _cooldowns.keys():
		_cooldowns[id] -= delta
		if _cooldowns[id] <= 0.0:
			_cooldowns.erase(id)
	if active:
		scan()


## Hits every overlapping hurtbox that is allowed. Called each physics frame while active.
func scan() -> void:
	for area: Area2D in get_overlapping_areas():
		if not active:
			return
		var hurtbox: Hurtbox = area as Hurtbox
		if hurtbox != null:
			try_hit(hurtbox)


## Hits one hurtbox if allowed. Returns the damage dealt.
func try_hit(hurtbox: Hurtbox) -> int:
	var id: int = hurtbox.get_instance_id()
	var source: Node = hit.source if is_instance_valid(hit.source) else null
	if not active or _cooldowns.has(id) or (source != null and hurtbox.actor() == source):
		return 0
	if filter.is_valid() and not filter.call(hurtbox):
		return 0
	var direction: Vector2 = hit.direction
	if direction == Vector2.ZERO:
		var from: Vector2 = (source as Node2D).global_position if source is Node2D else global_position
		direction = (hurtbox.global_position - from).normalized()
	var dealt: int = hurtbox.receive(hit.with_direction(direction))
	# A dodged hit (dash, invincibility) counts as tried, so the same swing cannot land later.
	_cooldowns[id] = INF if rehit_interval <= 0.0 else rehit_interval
	if dealt <= 0:
		return 0
	targets_hit += 1
	hit_landed.emit(hurtbox, dealt, hurtbox.health.is_dead())
	if max_targets > 0 and targets_hit >= max_targets:
		active = false
		exhausted.emit()
	return dealt
