class_name Enemy
extends CharacterBody2D
## One enemy, configured by an EnemyData resource. States: Idle (wander), Chase, Attack, Hurt, Dead.
## Targets the nearest living player in the `players` group within detection range that it is
## willing to attack: members of a faction attack on sight only where the player is Hostile with
## that faction (FactionManager.attacks_on_sight); otherwise only players who hit them first.

signal killed(enemy: Enemy, killer: Node)

const GROUP: StringName = &"enemies"
const STATE_IDLE: StringName = &"Idle"
const STATE_CHASE: StringName = &"Chase"
const STATE_ATTACK: StringName = &"Attack"
const STATE_HURT: StringName = &"Hurt"
const STATE_DEAD: StringName = &"Dead"

@export var data: EnemyData
## A chased player is dropped once farther than detection range times this.
@export var lose_target_multiplier: float = 1.5
@export var knockback_friction: float = 700.0
@export var hurt_time: float = 0.15
@export var wander_speed_multiplier: float = 0.4
@export var wander_wait_min: float = 0.8
@export var wander_wait_max: float = 2.5
## Ranged enemies back off when the target is closer than attack range times this.
@export var retreat_fraction: float = 0.45
@export var death_fade_time: float = 0.3
@export var loot_scatter: float = 8.0
@export var loot_pickup_delay: float = 0.4
## Offset from the feet to the body's center.
@export var aim_offset: Vector2 = Vector2(0, -7)
@export var muzzle_distance: float = 6.0
@export var projectile_color: Color = Color("e05a9a")
@export var windup_color: Color = Color(1.8, 1.8, 0.7)
@export var animation_fps: float = 4.0

var home: Vector2
var target: Player
var last_attacker: Node
## Players who hit this enemy. It fights back whatever the player's reputation.
var provoked_by: Array[Player] = []
var knockback_velocity: Vector2 = Vector2.ZERO
var attack_cooldown: Cooldown
var rng := RandomNumberGenerator.new()

var _anim_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var attack_hitbox: Hitbox = $AttackHitbox
@onready var attack_shape: CollisionShape2D = $AttackHitbox/CollisionShape2D
@onready var hit_flash: HitFlash = $HitFlash
@onready var hp_bar: EnemyHpBar = $HpBar
@onready var tier_label: Label = $TierLabel
@onready var state_machine: StateMachine = $StateMachine


func _ready() -> void:
	add_to_group(GROUP)
	rng.randomize()
	home = global_position
	apply_data()
	health.changed.connect(hp_bar.set_values)
	# Recorded on `damaged`, which comes before `died`, so the killing blow is credited.
	health.damaged.connect(func(_amount: int, hit: HitInfo) -> void:
		if hit != null and is_instance_valid(hit.source):
			last_attacker = hit.source)
	health.died.connect(func() -> void: state_machine.transition_to(STATE_DEAD))
	hurtbox.hurt.connect(_on_hurt)
	state_machine.setup(self)


func apply_data() -> void:
	if data == null:
		push_error("Enemy: no EnemyData on %s" % name)
		data = EnemyData.new()
	health.max_hp = data.max_hp
	health.reset()
	hurtbox.defense = data.defense
	attack_cooldown = Cooldown.new(data.attack_cooldown)
	sprite.texture = data.texture
	sprite.hframes = maxi(1, data.hframes)
	sprite.self_modulate = data.tint
	sprite.scale = Vector2.ONE * data.sprite_scale
	(body_shape.shape as CircleShape2D).radius = data.body_radius
	(attack_shape.shape as CircleShape2D).radius = data.attack_radius
	tier_label.text = "T%d" % data.tier
	hp_bar.set_values(health.current, health.max_hp)


func _physics_process(delta: float) -> void:
	attack_cooldown.tick(delta)
	if is_alive():
		update_target()
	state_machine.physics_update(delta)


func _process(delta: float) -> void:
	if not is_alive() or sprite.hframes <= 1:
		return
	_anim_time += delta
	sprite.frame = int(_anim_time * animation_fps) % sprite.hframes


func is_alive() -> bool:
	return not health.is_dead()


func aim_point() -> Vector2:
	return global_position + aim_offset


## Keeps the current target while it is alive, close enough and inside the leash;
## otherwise picks the nearest living player within detection range.
func update_target() -> void:
	if target != null and is_instance_valid(target) and target.is_alive() \
			and global_position.distance_to(target.global_position) <= data.detection_range * lose_target_multiplier \
			and home.distance_to(global_position) <= data.leash_range:
		return
	target = null
	if home.distance_to(global_position) > data.leash_range:
		return
	target = nearest_player(data.detection_range)


func nearest_player(max_distance: float) -> Player:
	var best: Player = null
	var best_distance: float = max_distance
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null or not player.is_alive() or not attacks(player):
			continue
		var distance: float = global_position.distance_to(player.global_position)
		if distance <= best_distance:
			best = player
			best_distance = distance
	return best


## True if this enemy attacks `player` when it sees them.
func attacks(player: Player) -> bool:
	if provoked_by.has(player):
		return true
	return FactionManager.attacks_on_sight(data.faction_id if data != null else &"", global_position)


func distance_to_target() -> float:
	return INF if target == null else global_position.distance_to(target.global_position)


func direction_to_target() -> Vector2:
	if target == null:
		return Vector2.DOWN
	var direction: Vector2 = target.aim_origin() - aim_point()
	return direction.normalized() if direction != Vector2.ZERO else Vector2.DOWN


## Moves toward a point at `speed`, plus any knockback.
func move_toward_point(point: Vector2, speed: float, delta: float) -> void:
	var offset: Vector2 = point - global_position
	velocity = offset.normalized() * speed if offset.length() > 1.0 else Vector2.ZERO
	if velocity.x != 0.0:
		sprite.flip_h = velocity.x < 0.0
	_move_with_knockback(delta)


## Stands still apart from knockback.
func stand(delta: float) -> void:
	velocity = Vector2.ZERO
	_move_with_knockback(delta)


func _move_with_knockback(delta: float) -> void:
	velocity += knockback_velocity
	move_and_slide()
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_friction * delta)


func start_windup() -> void:
	attack_cooldown.duration = data.attack_cooldown
	attack_cooldown.trigger()
	sprite.modulate = windup_color


func end_windup() -> void:
	sprite.modulate = Color.WHITE


## Activates the melee hitbox in front of the enemy, toward `direction`.
func start_melee_attack(direction: Vector2) -> void:
	attack_hitbox.position = aim_offset + direction * data.attack_range * 0.6
	attack_hitbox.activate(HitInfo.create(data.damage, data.knockback, self, direction))


func fire_projectile(direction: Vector2) -> Projectile:
	return Projectile.spawn(get_parent(), aim_point() + direction * muzzle_distance, direction,
		data.projectile_speed, data.projectile_range, 0, HitInfo.create(data.damage, data.knockback, self, direction),
		CollisionLayers.ENEMY_HITBOX, CollisionLayers.PLAYER_HURTBOX, projectile_color)


func _on_hurt(hit: HitInfo, _damage: int) -> void:
	if is_instance_valid(hit.source) and hit.source is Player:
		var attacker: Player = hit.source as Player
		if not provoked_by.has(attacker):
			provoked_by.append(attacker)
		if target == null:
			target = attacker
	hit_flash.flash()
	knockback_velocity = DamageMath.knockback(hit.direction, hit.knockback, data.knockback_resistance)
	if is_alive() and data.knockback_resistance < data.stagger_immunity and state_machine.current_name() != STATE_ATTACK:
		state_machine.transition_to(STATE_HURT)


## The player credited with the kill, or null.
func killer() -> Node:
	if last_attacker != null and is_instance_valid(last_attacker) and last_attacker.is_in_group(&"players"):
		return last_attacker
	return null


## Drops loot, reports the kill and fades out.
func die() -> void:
	attack_hitbox.deactivate()
	hurtbox.set_deferred(&"monitorable", false)
	body_shape.set_deferred(&"disabled", true)
	hp_bar.visible = false
	drop_loot()
	var by: Node = killer()
	Events.enemy_killed.emit(by, data.id, data.faction_id)
	killed.emit(self, by)
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"modulate:a", 0.0, death_fade_time)
	tween.tween_callback(queue_free)


func drop_loot() -> void:
	if data.loot_table == null:
		return
	for stack: ItemStack in data.loot_table.roll(rng, data.loot_rolls):
		var offset := Vector2(rng.randf_range(-loot_scatter, loot_scatter), rng.randf_range(-loot_scatter, loot_scatter))
		Pickup.spawn(get_parent(), stack.item_id, stack.count, global_position + offset, loot_pickup_delay)
