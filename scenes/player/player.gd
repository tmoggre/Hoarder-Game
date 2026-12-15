class_name Player
extends CharacterBody2D
## The player character. Movement logic lives in the states under StateMachine;
## this script reads input, owns stamina, the dash and attack cooldowns, health and the
## equipped abilities, and offers helpers to the states.

signal stamina_changed(current: float, maximum: float)
signal dash_cooldown_changed(progress: float)
signal dash_started
signal health_changed(current: int, maximum: int)
## kind is &"melee", &"ranged" or &"consumable".
signal attacked(kind: StringName, direction: Vector2)
signal out_of_ammo
signal died
signal respawned
signal upgrade_bought(upgrade_id: StringName, level: int)

const STATE_IDLE: StringName = &"Idle"
const STATE_WALK: StringName = &"Walk"
const STATE_SPRINT: StringName = &"Sprint"
const STATE_DASH: StringName = &"Dash"
const STATE_SWIM: StringName = &"Swim"
const STATE_ATTACK: StringName = &"Attack"
const STATE_HURT: StringName = &"Hurt"
const STATE_DEAD: StringName = &"Dead"
const HELD_SOURCE: StringName = &"held"
## Nodes in this group mark where players respawn. Without one, players respawn where they started.
const SPAWN_GROUP: StringName = &"player_spawn"
## A node in this group with on_player_respawned(player) decides where respawned players go
## (the overworld sends them home to the base, locked decision "Death").
const RESPAWN_HANDLER_GROUP: StringName = &"respawn_handler"

@export_group("Movement")
@export var acceleration: float = 800.0
@export var friction: float = 1000.0
@export_group("Stamina")
@export var sprint_drain_per_second: float = 30.0
@export var stamina_regen_delay: float = 1.0
@export_group("Dash")
@export var dash_speed: float = 260.0
@export var dash_duration: float = 0.2
@export var dash_cooldown_seconds: float = 4.0
@export_group("Combat")
## Offset from the feet to the body's center: where attacks start and enemies aim.
@export var body_offset: Vector2 = Vector2(0, -8)
@export var crit_multiplier: float = 2.0
## Movement speed multiplier while the attack state lasts.
@export var attack_move_multiplier: float = 0.5
## Seconds the player is locked in the attack state after a shot.
@export var ranged_lock_time: float = 0.1
## Seconds before trying again after clicking with no ammo.
@export var dry_fire_cooldown: float = 0.35
@export var consumable_cooldown: float = 0.5
@export var muzzle_distance: float = 6.0
@export var projectile_color: Color = Color("f2e6c9")
@export var hurt_time: float = 0.2
@export var knockback_friction: float = 900.0
@export var respawn_delay: float = 1.5
@export_group("Aiming")
@export var aim_deadzone: float = 0.2
## Controller only: ranged shots bend toward the nearest enemy in this cone...
@export var aim_assist_cone_degrees: float = 40.0
## ...by at most this much.
@export var aim_assist_max_degrees: float = 10.0

## Set during the dash: hits do nothing.
var is_invincible: bool = false:
	set(value):
		is_invincible = value
		if health != null:
			health.dodging = value
var is_sprinting: bool = false
var in_water: bool = false
var move_input: Vector2 = Vector2.ZERO
var facing: StringName = MovementMath.FACING_DOWN

var stamina: Stamina
var dash_cooldown: Cooldown
## Carried items (hotbar, main, ammo) and worn equipment. Created in _ready().
var inventory: PlayerInventory
var equipment: Equipment
## Permanent upgrade levels; their modifiers live in `stats` with source `upgrade_<id>`. Kept on death.
var upgrades: PlayerUpgrades
var attack_cooldown: Cooldown
## Direction of the current or last attack.
var attack_aim: Vector2 = Vector2.DOWN
var rng := RandomNumberGenerator.new()
## Abilities of the equipped items, one copy per item.
var abilities: Array[AccessoryAbility] = []

## Set while the player is in a sublevel (underwater): saves store this overworld position instead.
var in_sublevel: bool = false
var level_return_position: Vector2 = Vector2.ZERO
## Camera limits of the level; buildings push tighter limits on top (see push_camera_limits).
var level_camera_limits := Rect2i(-10000000, -10000000, 20000000, 20000000)

var _start_position: Vector2
var _camera_limit_stack: Array[Dictionary] = []
var _swing_left: float = 0.0
var _blink_time: float = 0.0

@onready var stats: Stats = $Stats
@onready var state_machine: StateMachine = $StateMachine
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var attack_hitbox: Hitbox = $AttackHitbox
@onready var attack_shape: CollisionShape2D = $AttackHitbox/CollisionShape2D
@onready var slash_effect: SlashEffect = $SlashEffect
@onready var interact_area: Area2D = $InteractArea
@onready var hit_flash: HitFlash = $HitFlash
@onready var dry_fire_sound: AudioStreamPlayer = $DryFireSound


func _ready() -> void:
	add_to_group(&"players")
	stamina = Stamina.new(
		stats.get_stat(&"max_stamina"),
		stats.get_stat(&"stamina_regen"),
		sprint_drain_per_second,
		stamina_regen_delay
	)
	stamina.changed.connect(func(current: float, maximum: float) -> void: stamina_changed.emit(current, maximum))
	stats.stat_changed.connect(_on_stat_changed)
	dash_cooldown = Cooldown.new(dash_cooldown_seconds)
	inventory = PlayerInventory.new(ItemDB.catalog)
	equipment = Equipment.new(ItemDB.catalog)
	inventory.selection_changed.connect(func(_index: int) -> void: _refresh_held_modifiers())
	inventory.hotbar.changed.connect(_refresh_held_modifiers)
	equipment.changed.connect(_refresh_equipment_modifiers)
	equipment.changed.connect(_refresh_abilities)
	upgrades = PlayerUpgrades.new(UpgradeDB.catalog)
	upgrades.bind_stats(stats.block)
	attack_cooldown = Cooldown.new(0.0)
	rng.randomize()
	_start_position = global_position
	health.max_hp = roundi(stats.get_stat(&"max_hp"))
	health.reset()
	health.changed.connect(func(current: int, maximum: int) -> void: health_changed.emit(current, maximum))
	health.died.connect(_on_died)
	hurtbox.hurt.connect(_on_hurt)
	attack_hitbox.position = body_offset
	register_hitbox(attack_hitbox)
	dash_started.connect(func() -> void:
		for ability: AccessoryAbility in abilities.duplicate():
			ability.on_dash())
	state_machine.setup(self)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		if try_interact():
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"hotbar_next"):
		inventory.select_next()
	elif event.is_action_pressed(&"hotbar_prev"):
		inventory.select_previous()
	else:
		for i: int in PlayerInventory.HOTBAR_SIZE:
			if event.is_action_pressed(StringName("hotbar_%d" % (i + 1))):
				inventory.select(i)
				break


func _physics_process(delta: float) -> void:
	move_input = read_move_input()
	var was_in_water: bool = in_water
	in_water = TerrainQuery.is_water_at(get_tree(), global_position)
	if in_water and not was_in_water:
		for ability: AccessoryAbility in abilities.duplicate():
			ability.on_enter_water()

	attack_cooldown.tick(delta)
	if _swing_left > 0.0:
		_swing_left -= delta
		if _swing_left <= 0.0:
			attack_hitbox.deactivate()
	for ability: AccessoryAbility in abilities.duplicate():
		ability.on_tick(delta)

	if not dash_cooldown.is_ready():
		dash_cooldown.tick(delta)
		dash_cooldown_changed.emit(dash_cooldown.progress())

	var on_land_and_moving: bool = not in_water and move_input != Vector2.ZERO and state_machine.current_name() != STATE_DASH
	is_sprinting = stamina.tick(delta, Input.is_action_pressed(&"sprint"), on_land_and_moving)

	state_machine.physics_update(delta)


## Reads this player's movement input. Kept in one place so co-op can route it per device later.
func read_move_input() -> Vector2:
	return MovementMath.clamp_input(Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down"))


func _process(delta: float) -> void:
	# Blink while invincible after a hit.
	_blink_time += delta
	var blinking: bool = health.invincible_left > 0.0 and not health.is_dead()
	sprite.self_modulate.a = 0.4 if blinking and fmod(_blink_time, 0.12) < 0.06 else 1.0


func wants_dash() -> bool:
	return Input.is_action_just_pressed(&"dash") and dash_cooldown.is_ready() and not in_water


## True when `attack` is pressed, the attack is ready and the held item can be used.
## Weapons fire while the button is held; consumables need a fresh press.
func wants_attack() -> bool:
	if not attack_cooldown.is_ready() or not Input.is_action_pressed(&"attack"):
		return false
	var item: ItemData = inventory.held_item()
	if item == null:
		return false
	if item.is_weapon():
		return item.weapon != null
	if item.category == ItemData.Category.CONSUMABLE and item.heal_amount > 0:
		return Input.is_action_just_pressed(&"attack")
	return false


## Where attacks start: the middle of the body.
func aim_origin() -> Vector2:
	return global_position + body_offset


## The attack direction for melee and ranged alike (locked decision "Attack aiming"):
## toward the mouse cursor with keyboard and mouse; the right stick on a controller,
## falling back to the facing direction when the stick is centered.
func get_aim_direction() -> Vector2:
	var stick: Vector2 = Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
	return AimMath.aim_direction(InputDevice.is_controller(), aim_origin(), get_global_mouse_position(),
		stick, MovementMath.facing_to_vector(facing), aim_deadzone)


## Uses the held item toward the aim direction. Returns the seconds to stay in the attack state.
func perform_attack() -> float:
	var item: ItemData = inventory.held_item()
	if item == null:
		return 0.0
	attack_aim = get_aim_direction()
	update_facing(attack_aim)
	match item.category:
		ItemData.Category.MELEE_WEAPON:
			swing(item.weapon, attack_aim)
			return item.weapon.active_time
		ItemData.Category.RANGED_WEAPON:
			return ranged_lock_time if fire(item.weapon, attack_aim) else 0.0
		ItemData.Category.CONSUMABLE:
			use_consumable(item)
	return 0.0


## Melee: activates the attack hitbox around the body; only hurtboxes inside the arc are hit,
## each at most once per swing.
func swing(weapon: WeaponData, aim: Vector2) -> void:
	_start_attack_cooldown(weapon.cooldown / maxf(0.1, stats.get_stat(&"attack_speed")))
	var crit: bool = roll_crit()
	var attack: float = DamageMath.with_crit(stats.get_stat(&"melee_damage"), crit, crit_multiplier)
	(attack_shape.shape as CircleShape2D).radius = weapon.reach
	var arc: float = weapon.arc_degrees
	attack_hitbox.filter = func(target: Hurtbox) -> bool:
		return AimMath.in_arc(attack_hitbox.global_position, aim, target.global_position, arc)
	attack_hitbox.activate(HitInfo.create(attack, weapon.knockback, self, Vector2.ZERO, crit))
	_swing_left = weapon.active_time
	slash_effect.position = body_offset
	slash_effect.play(aim, weapon.reach, arc, maxf(weapon.active_time, 0.12))
	attacked.emit(&"melee", aim)


## Ranged: takes one ammo from the ammo slots (unless the ammo saver chance hits) and fires a
## projectile. With no ammo it clicks and returns false.
func fire(weapon: WeaponData, aim: Vector2) -> bool:
	if weapon.ammo_id != &"" and inventory.ammo.count_of(weapon.ammo_id) <= 0:
		_start_attack_cooldown(dry_fire_cooldown)
		dry_fire_sound.play()
		out_of_ammo.emit()
		return false
	_start_attack_cooldown(weapon.cooldown / maxf(0.1, stats.get_stat(&"attack_speed")))
	if weapon.ammo_id != &"" and rng.randf() >= stats.get_stat(&"ammo_save_chance"):
		inventory.ammo.remove(weapon.ammo_id, 1)
	var direction: Vector2 = aim
	if InputDevice.is_controller():
		direction = AimMath.assist(aim, aim_origin(), enemy_aim_points(), aim_assist_cone_degrees,
			aim_assist_max_degrees, weapon.max_range)
	var crit: bool = roll_crit()
	var attack: float = DamageMath.with_crit(stats.get_stat(&"ranged_damage"), crit, crit_multiplier)
	var projectile: Projectile = Projectile.spawn(get_parent(), aim_origin() + direction * muzzle_distance, direction,
		weapon.projectile_speed, weapon.max_range, weapon.pierce,
		HitInfo.create(attack, weapon.knockback, self, direction, crit),
		CollisionLayers.PLAYER_HITBOX, CollisionLayers.ENEMY_HURTBOX, projectile_color)
	register_hitbox(projectile)
	attacked.emit(&"ranged", direction)
	return true


## Uses a consumable from the selected hotbar slot. Health potions are not used at full HP.
func use_consumable(item: ItemData) -> void:
	_start_attack_cooldown(consumable_cooldown)
	if item.heal_amount > 0 and heal(item.heal_amount) > 0:
		inventory.hotbar.take(inventory.selected, 1)
		attacked.emit(&"consumable", attack_aim)


func roll_crit() -> bool:
	return DamageMath.is_crit(stats.get_stat(&"crit_chance"), rng.randf())


## Where living enemies can be aimed at (controller aim assist).
func enemy_aim_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy != null and enemy.is_alive():
			points.append(enemy.aim_point())
	return points


func _start_attack_cooldown(seconds: float) -> void:
	attack_cooldown.duration = seconds
	attack_cooldown.remaining = 0.0
	attack_cooldown.trigger()


## Connects a hitbox the player owns (its swing, projectiles, trails) to the ability hooks.
func register_hitbox(hitbox: Hitbox) -> void:
	hitbox.hit_landed.connect(func(target: Hurtbox, damage: int, killed: bool) -> void:
		report_hit(target.actor(), damage, killed))


## Tells the equipped abilities that the player hit (and maybe killed) a target.
func report_hit(target: Node, damage: int, killed: bool) -> void:
	for ability: AccessoryAbility in abilities.duplicate():
		ability.on_hit(target, damage)
	if killed:
		for ability: AccessoryAbility in abilities.duplicate():
			ability.on_kill(target)


func heal(amount: int) -> int:
	return health.heal(amount)


func is_alive() -> bool:
	return not health.is_dead()


func _on_hurt(hit: HitInfo, damage: int) -> void:
	hit_flash.flash()
	var attacker: Node = hit.source if is_instance_valid(hit.source) else null
	for ability: AccessoryAbility in abilities.duplicate():
		ability.on_damaged(damage, attacker)
	if health.is_dead():
		return
	velocity = DamageMath.knockback(hit.direction, hit.knockback, 0.0)
	if state_machine.current_name() != STATE_DASH:
		state_machine.transition_to(STATE_HURT)


## Death (locked decision "Death"): carried items except weapons, armor and accessories go into
## a DeathBag where the player died; equipment is kept. The Dead state respawns the player.
func _on_died() -> void:
	attack_hitbox.deactivate()
	var dropped: Array[ItemStack] = DeathDrop.take_dropped_items(inventory)
	if not dropped.is_empty():
		DeathBag.spawn(get_parent(), global_position, dropped)
	Events.player_died.emit(self, global_position)
	died.emit()
	state_machine.transition_to(STATE_DEAD)


func respawn_point() -> Vector2:
	for node: Node in get_tree().get_nodes_in_group(SPAWN_GROUP):
		if node is Node2D:
			return (node as Node2D).global_position
	return _start_position


## Back at the spawn point with full HP.
func respawn() -> void:
	global_position = respawn_point()
	velocity = Vector2.ZERO
	health.max_hp = roundi(stats.get_stat(&"max_hp"))
	health.reset()
	$Camera2D.reset_smoothing()
	state_machine.transition_to(STATE_IDLE)
	respawned.emit()
	var handler: Node = get_tree().get_first_node_in_group(RESPAWN_HANDLER_GROUP)
	if handler != null:
		handler.call(&"on_player_respawned", self)


## Buys the next level of an upgrade with the save's wallet and this player's carried materials.
## Returns false and takes nothing if the cost is not covered or the upgrade is maxed.
func buy_upgrade(upgrade_id: StringName, wallet: Wallet = GameState.money) -> bool:
	if not upgrades.buy(upgrade_id, wallet, inventory):
		return false
	var level: int = upgrades.level_of(upgrade_id)
	upgrade_bought.emit(upgrade_id, level)
	Events.upgrade_bought.emit(self, upgrade_id, level)
	return true


func can_buy_upgrade(upgrade_id: StringName, wallet: Wallet = GameState.money) -> bool:
	return upgrades.can_buy(upgrade_id, wallet, inventory)


## Uses the nearest Interactable in reach. Returns true if there was one.
func try_interact() -> bool:
	if health.is_dead():
		return false
	var best: Interactable = nearest_interactable()
	if best == null:
		return false
	best.interact(self)
	return true


## The closest Interactable in reach, or null.
func nearest_interactable() -> Interactable:
	var best: Interactable = null
	var best_distance: float = INF
	for area: Area2D in interact_area.get_overlapping_areas():
		var target: Interactable = area as Interactable
		if target == null or not target.is_available():
			continue
		var distance: float = target.global_position.distance_to(global_position)
		if distance < best_distance:
			best = target
			best_distance = distance
	return best


## Accelerates toward move_input * max_speed (or slows down with no input) and moves.
func apply_movement(max_speed: float, delta: float) -> void:
	velocity = MovementMath.step_velocity(velocity, move_input, max_speed, acceleration, friction, delta)
	move_and_slide()


func update_facing(direction: Vector2) -> void:
	facing = MovementMath.facing_from(direction, facing)


## Plays "<base>_<facing>", for example "walk_left".
func play_animation(base: String) -> void:
	var anim: StringName = StringName("%s_%s" % [base, facing])
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)


## Name of the ground state to return to after dashing or swimming.
func ground_state() -> StringName:
	if move_input == Vector2.ZERO:
		return STATE_IDLE
	return STATE_SPRINT if is_sprinting else STATE_WALK


func _on_stat_changed(stat_name: StringName, value: float) -> void:
	match stat_name:
		&"max_stamina":
			stamina.set_maximum(value)
		&"stamina_regen":
			stamina.regen_rate = value
		&"max_hp":
			health.set_maximum(roundi(value))


## The selected hotbar item is held: its modifiers (a weapon's, for example) apply with source `held`.
func _refresh_held_modifiers() -> void:
	var item: ItemData = inventory.held_item()
	var held: Array[StatModifier] = []
	if item != null:
		held = item.held_modifiers()
	stats.replace_source(HELD_SOURCE, held)


## Each equipment slot adds its item's modifiers with source `equip_<slot>`.
func _refresh_equipment_modifiers() -> void:
	for i: int in equipment.size():
		stats.replace_source(Equipment.source_for(i), _modifiers_of(equipment.item_in(i)))


## Each equipped item with an ability gets its own copy of it.
func _refresh_abilities() -> void:
	for ability: AccessoryAbility in abilities:
		ability.on_unequip()
	abilities.clear()
	for i: int in equipment.size():
		var item: ItemData = equipment.item_in(i)
		if item == null or not item.ability is AccessoryAbility:
			continue
		var ability: AccessoryAbility = item.ability.duplicate() as AccessoryAbility
		ability.player = self
		abilities.append(ability)
		ability.on_equip()


static func _modifiers_of(item: ItemData) -> Array[StatModifier]:
	if item == null:
		return []
	return item.modifiers


func to_save_dict() -> Dictionary:
	var saved_position: Vector2 = level_return_position if in_sublevel else global_position
	return {
		"position": [saved_position.x, saved_position.y],
		"inventory": inventory.to_save_dict(),
		"equipment": equipment.to_save_dict(),
		"upgrades": upgrades.to_save_dict(),
		"hp": health.current,
	}


func load_save_dict(data: Dictionary) -> void:
	var saved_position: Array = data.get("position", [])
	if saved_position.size() == 2:
		global_position = Vector2(float(saved_position[0]), float(saved_position[1]))
		velocity = Vector2.ZERO
		$Camera2D.reset_smoothing()
	inventory.load_save_dict(data.get("inventory", {}))
	equipment.load_save_dict(data.get("equipment", {}))
	upgrades.load_save_dict(data.get("upgrades", {}))
	health.max_hp = roundi(stats.get_stat(&"max_hp"))
	var hp: int = int(data.get("hp", health.max_hp))
	health.set_current(hp if hp > 0 else health.max_hp)


## Sets the level's camera limits (the whole map). Clears any building limits.
func set_camera_limits(bounds: Rect2i) -> void:
	level_camera_limits = bounds
	_camera_limit_stack.clear()
	_apply_camera_limits(bounds)


## Limits the camera to `bounds` (a building interior) until pop_camera_limits(source).
## Bounds smaller than the view are widened around their center, so the room stays centered.
func push_camera_limits(source: Object, bounds: Rect2i) -> void:
	pop_camera_limits(source, false)
	_camera_limit_stack.append({"source": source, "bounds": bounds})
	_apply_camera_limits(bounds)


func pop_camera_limits(source: Object, apply: bool = true) -> void:
	for i: int in range(_camera_limit_stack.size() - 1, -1, -1):
		if _camera_limit_stack[i]["source"] == source:
			_camera_limit_stack.remove_at(i)
	if apply:
		_apply_camera_limits(current_camera_limits())


func current_camera_limits() -> Rect2i:
	if _camera_limit_stack.is_empty():
		return level_camera_limits
	return _camera_limit_stack.back()["bounds"]


func _apply_camera_limits(bounds: Rect2i) -> void:
	var camera: Camera2D = $Camera2D
	var view: Vector2 = get_viewport_rect().size / camera.zoom
	var rect := Rect2(bounds)
	if rect.size.x < view.x:
		rect = rect.grow_individual((view.x - rect.size.x) * 0.5, 0, (view.x - rect.size.x) * 0.5, 0)
	if rect.size.y < view.y:
		rect = rect.grow_individual(0, (view.y - rect.size.y) * 0.5, 0, (view.y - rect.size.y) * 0.5)
	camera.limit_left = floori(rect.position.x)
	camera.limit_top = floori(rect.position.y)
	camera.limit_right = ceili(rect.end.x)
	camera.limit_bottom = ceili(rect.end.y)
