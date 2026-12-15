class_name Projectile
extends Hitbox
## A shot that flies straight, hits hurtboxes on its mask, passes through `pierce` extra targets,
## and stops at walls or after `max_range` pixels. Used by the player's ranged weapons and by enemies.

const SCENE_PATH: String = "res://scenes/projectiles/projectile.tscn"

@export var color: Color = Color("f2e6c9")
@export var length: float = 6.0

var direction: Vector2 = Vector2.RIGHT
var speed: float = 250.0
var max_range: float = 200.0
var travelled: float = 0.0


## Creates a projectile under `parent`. `hurtbox_layer` is the layer it damages
## (CollisionLayers.ENEMY_HURTBOX or PLAYER_HURTBOX); it is also stopped by the world.
static func spawn(parent: Node, at: Vector2, p_direction: Vector2, p_speed: float, p_range: float,
		pierce: int, p_hit: HitInfo, own_layer: int, hurtbox_layer: int, p_color: Color) -> Projectile:
	var projectile: Projectile = (load(SCENE_PATH) as PackedScene).instantiate()
	projectile.direction = p_direction.normalized()
	projectile.speed = p_speed
	projectile.max_range = p_range
	projectile.max_targets = maxi(0, pierce) + 1
	projectile.color = p_color
	projectile.collision_layer = own_layer
	projectile.collision_mask = hurtbox_layer | CollisionLayers.WORLD
	var hit: HitInfo = p_hit.with_direction(projectile.direction)
	parent.add_child(projectile)
	projectile.global_position = at
	projectile.activate(hit)
	return projectile


func _ready() -> void:
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	exhausted.connect(queue_free)


func _physics_process(delta: float) -> void:
	super(delta)
	var step: Vector2 = direction * speed * delta
	global_position += step
	travelled += step.length()
	if travelled >= max_range:
		queue_free()


func _on_body_entered(_body: Node2D) -> void:
	# Only the world layer reaches here (bodies of actors are on other layers).
	queue_free()


func _draw() -> void:
	draw_line(Vector2(-length, 0), Vector2(0, 0), color, 2.0)
	draw_rect(Rect2(-1, -1, 2, 2), Color.WHITE)
