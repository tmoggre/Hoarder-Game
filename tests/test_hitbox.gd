extends GutTest
## Hitbox and Hurtbox: one hit per activation, re-hits, target limits, defense, filters and dodging.

var world: Node2D


func before_each() -> void:
	world = Node2D.new()
	add_child_autofree(world)


func _hitbox_at(at: Vector2) -> Hitbox:
	return CombatFixtures.hitbox(world, at, 12.0, CollisionLayers.PLAYER_HITBOX, CollisionLayers.ENEMY_HURTBOX)


func _health(actor: Node) -> Health:
	return actor.get_node(^"Health")


func test_each_target_is_hit_once_per_activation() -> void:
	var target: Node2D = CombatFixtures.target(world, Vector2(100, 100), 100, CollisionLayers.ENEMY_HURTBOX)
	var box: Hitbox = _hitbox_at(Vector2(105, 100))
	watch_signals(box)
	box.activate(HitInfo.create(10.0, 0.0, null))
	await wait_physics_frames(6)
	assert_eq(_health(target).current, 90)
	assert_signal_emit_count(box, "hit_landed", 1)
	box.activate(HitInfo.create(10.0, 0.0, null))
	await wait_physics_frames(3)
	assert_eq(_health(target).current, 80, "a new activation hits again")


func test_rehit_interval() -> void:
	var target: Node2D = CombatFixtures.target(world, Vector2(100, 100), 100, CollisionLayers.ENEMY_HURTBOX)
	var box: Hitbox = _hitbox_at(Vector2(100, 100))
	box.rehit_interval = 0.1
	box.activate(HitInfo.create(5.0, 0.0, null))
	await wait_seconds(0.35)
	var hits: int = (100 - _health(target).current) / 5
	assert_between(hits, 3, 5, "hit every 0.1 s")


func test_defense_reduces_damage() -> void:
	var target: Node2D = CombatFixtures.target(world, Vector2(100, 100), 100, CollisionLayers.ENEMY_HURTBOX, 100.0)
	var box: Hitbox = _hitbox_at(Vector2(100, 100))
	box.activate(HitInfo.create(20.0, 0.0, null))
	await wait_physics_frames(4)
	assert_eq(_health(target).current, 90)


func test_max_targets_exhausts_the_hitbox() -> void:
	var a: Node2D = CombatFixtures.target(world, Vector2(100, 100), 50, CollisionLayers.ENEMY_HURTBOX)
	var b: Node2D = CombatFixtures.target(world, Vector2(104, 100), 50, CollisionLayers.ENEMY_HURTBOX)
	var box: Hitbox = _hitbox_at(Vector2(102, 100))
	box.max_targets = 1
	watch_signals(box)
	box.activate(HitInfo.create(10.0, 0.0, null))
	await wait_physics_frames(4)
	assert_eq(_health(a).current + _health(b).current, 90, "only one target hit")
	assert_signal_emitted(box, "exhausted")
	assert_false(box.active)


func test_filter_skips_targets() -> void:
	var left: Node2D = CombatFixtures.target(world, Vector2(92, 100), 50, CollisionLayers.ENEMY_HURTBOX)
	var right: Node2D = CombatFixtures.target(world, Vector2(108, 100), 50, CollisionLayers.ENEMY_HURTBOX)
	var box: Hitbox = _hitbox_at(Vector2(100, 100))
	box.filter = func(target: Hurtbox) -> bool:
		return AimMath.in_arc(box.global_position, Vector2.RIGHT, target.global_position, 90.0)
	box.activate(HitInfo.create(10.0, 0.0, null))
	await wait_physics_frames(4)
	assert_eq(_health(left).current, 50, "behind the swing")
	assert_eq(_health(right).current, 40, "in front of the swing")


func test_dodged_hit_does_not_land_later_in_the_same_activation() -> void:
	var target: Node2D = CombatFixtures.target(world, Vector2(100, 100), 50, CollisionLayers.ENEMY_HURTBOX)
	_health(target).dodging = true
	var box: Hitbox = _hitbox_at(Vector2(100, 100))
	box.activate(HitInfo.create(10.0, 0.0, null))
	await wait_physics_frames(3)
	_health(target).dodging = false
	await wait_physics_frames(3)
	assert_eq(_health(target).current, 50)


func test_wrong_layer_is_not_hit() -> void:
	var target: Node2D = CombatFixtures.target(world, Vector2(100, 100), 50, CollisionLayers.PLAYER_HURTBOX)
	var box: Hitbox = _hitbox_at(Vector2(100, 100))
	box.activate(HitInfo.create(10.0, 0.0, null))
	await wait_physics_frames(4)
	assert_eq(_health(target).current, 50)


func test_projectile_pierces_then_stops() -> void:
	var targets: Array[Node2D] = []
	for i: int in 3:
		targets.append(CombatFixtures.target(world, Vector2(140 + i * 30, 100), 50, CollisionLayers.ENEMY_HURTBOX))
	Projectile.spawn(world, Vector2(100, 100), Vector2.RIGHT, 300.0, 400.0, 1, HitInfo.create(10.0, 0.0, null),
		CollisionLayers.PLAYER_HITBOX, CollisionLayers.ENEMY_HURTBOX, Color.WHITE)
	await wait_seconds(0.6)
	assert_eq(targets[0].get_node(^"Health").current, 40)
	assert_eq(targets[1].get_node(^"Health").current, 40, "pierce 1 passes through one enemy")
	assert_eq(targets[2].get_node(^"Health").current, 50, "then stops")


func test_projectile_disappears_after_its_range() -> void:
	var projectile: Projectile = Projectile.spawn(world, Vector2(100, 100), Vector2.RIGHT, 600.0, 60.0, 0,
		HitInfo.create(10.0, 0.0, null), CollisionLayers.PLAYER_HITBOX, CollisionLayers.ENEMY_HURTBOX, Color.WHITE)
	await wait_seconds(0.3)
	assert_false(is_instance_valid(projectile))


func test_projectile_still_hits_after_its_shooter_is_freed() -> void:
	var shooter := Node2D.new()
	world.add_child(shooter)
	var target: Node2D = CombatFixtures.target(world, Vector2(160, 100), 50, CollisionLayers.PLAYER_HURTBOX)
	Projectile.spawn(world, Vector2(100, 100), Vector2.RIGHT, 300.0, 200.0, 0, HitInfo.create(10.0, 50.0, shooter),
		CollisionLayers.ENEMY_HITBOX, CollisionLayers.PLAYER_HURTBOX, Color.WHITE)
	shooter.free()
	await wait_seconds(0.4)
	assert_eq(target.get_node(^"Health").current, 40, "the hit lands with no source")


func test_with_direction_drops_a_freed_source() -> void:
	var source := Node.new()
	var hit: HitInfo = HitInfo.create(5.0, 0.0, source)
	source.free()
	assert_null(hit.with_direction(Vector2.UP).source)
