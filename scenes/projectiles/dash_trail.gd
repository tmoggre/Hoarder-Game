class_name DashTrail
extends Hitbox
## A burning trail left behind a dashing player (DashTrailAbility). It adds a round patch every
## `spacing` pixels while the dash lasts, burns enemies inside every `rehit_interval` seconds,
## and disappears after `lifetime`.

@export var color: Color = Color(1.0, 0.55, 0.15, 0.7)

var follow: Node2D
var emit_left: float = 0.0
var lifetime: float = 1.5
var life_left: float = 1.5
var radius: float = 7.0
var spacing: float = 8.0
var patches: PackedVector2Array = PackedVector2Array()


static func spawn(player: Player, damage: float, emit_time: float, p_lifetime: float, burn_interval: float,
		p_radius: float, p_spacing: float) -> DashTrail:
	var trail := DashTrail.new()
	trail.name = "DashTrail"
	trail.collision_layer = CollisionLayers.PLAYER_HITBOX
	trail.collision_mask = CollisionLayers.ENEMY_HURTBOX
	trail.monitorable = false
	trail.rehit_interval = burn_interval
	trail.follow = player
	trail.emit_left = emit_time
	trail.lifetime = p_lifetime
	trail.life_left = p_lifetime
	trail.radius = p_radius
	trail.spacing = p_spacing
	player.get_parent().add_child(trail)
	trail.global_position = Vector2.ZERO
	trail.z_index = -1
	player.register_hitbox(trail)
	trail.activate(HitInfo.create(damage, 0.0, player))
	trail.add_patch(player.global_position)
	return trail


func add_patch(at_global: Vector2) -> void:
	var local: Vector2 = to_local(at_global)
	patches.append(local)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	shape.position = local
	add_child(shape)
	queue_redraw()


func _physics_process(delta: float) -> void:
	super(delta)
	if emit_left > 0.0:
		emit_left -= delta
		if is_instance_valid(follow) and (patches.is_empty() or to_local(follow.global_position).distance_to(patches[-1]) >= spacing):
			add_patch(follow.global_position)
	life_left -= delta
	if life_left <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var alpha: float = clampf(life_left / lifetime, 0.0, 1.0)
	var c := Color(color, color.a * alpha)
	for p: Vector2 in patches:
		draw_circle(p, radius * 0.8, c)
