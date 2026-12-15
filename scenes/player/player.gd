class_name Player
extends CharacterBody2D
## The player character. Movement logic lives in the states under StateMachine;
## this script reads input, owns stamina and the dash cooldown, and offers helpers to the states.

signal stamina_changed(current: float, maximum: float)
signal dash_cooldown_changed(progress: float)
signal dash_started

const STATE_IDLE: StringName = &"Idle"
const STATE_WALK: StringName = &"Walk"
const STATE_SPRINT: StringName = &"Sprint"
const STATE_DASH: StringName = &"Dash"
const STATE_SWIM: StringName = &"Swim"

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

## Set during the dash. Phase 3 damage checks this.
var is_invincible: bool = false
var is_sprinting: bool = false
var in_water: bool = false
var move_input: Vector2 = Vector2.ZERO
var facing: StringName = MovementMath.FACING_DOWN

var stamina: Stamina
var dash_cooldown: Cooldown

@onready var stats: Stats = $Stats
@onready var state_machine: StateMachine = $StateMachine
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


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
	state_machine.setup(self)


func _physics_process(delta: float) -> void:
	move_input = read_move_input()
	in_water = TerrainQuery.is_water_at(get_tree(), global_position)

	if not dash_cooldown.is_ready():
		dash_cooldown.tick(delta)
		dash_cooldown_changed.emit(dash_cooldown.progress())

	var on_land_and_moving: bool = not in_water and move_input != Vector2.ZERO and state_machine.current_name() != STATE_DASH
	is_sprinting = stamina.tick(delta, Input.is_action_pressed(&"sprint"), on_land_and_moving)

	state_machine.physics_update(delta)


## Reads this player's movement input. Kept in one place so co-op can route it per device later.
func read_move_input() -> Vector2:
	return MovementMath.clamp_input(Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down"))


func wants_dash() -> bool:
	return Input.is_action_just_pressed(&"dash") and dash_cooldown.is_ready() and not in_water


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


func set_camera_limits(bounds: Rect2i) -> void:
	var camera: Camera2D = $Camera2D
	camera.limit_left = bounds.position.x
	camera.limit_top = bounds.position.y
	camera.limit_right = bounds.end.x
	camera.limit_bottom = bounds.end.y
