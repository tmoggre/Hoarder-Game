class_name CombatFixtures
extends RefCounted
## Builders for combat tests: hurtboxes, hitboxes and enemy data that do not depend on content files.


## A Node2D actor with Health and a Hurtbox on `layer`, at `at`.
static func target(parent: Node, at: Vector2, hp: int, layer: int, defense: float = 0.0) -> Node2D:
	var actor := Node2D.new()
	actor.name = "Target"
	var health := Health.new()
	health.name = "Health"
	health.max_hp = hp
	health.invincibility_time = 0.0
	actor.add_child(health)
	var hurtbox := Hurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = layer
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.health = health
	hurtbox.defense = defense
	hurtbox.add_child(_circle(6.0))
	actor.add_child(hurtbox)
	parent.add_child(actor)
	actor.global_position = at
	return actor


static func hitbox(parent: Node, at: Vector2, radius: float, layer: int, mask: int) -> Hitbox:
	var box := Hitbox.new()
	box.collision_layer = layer
	box.collision_mask = mask
	box.monitorable = false
	box.add_child(_circle(radius))
	parent.add_child(box)
	box.global_position = at
	return box


static func enemy_data(behavior: EnemyData.Behavior = EnemyData.Behavior.MELEE) -> EnemyData:
	var data := EnemyData.new()
	data.id = &"test_brute" if behavior == EnemyData.Behavior.MELEE else &"test_shooter"
	data.display_name = "Test enemy"
	data.behavior = behavior
	data.faction_id = &"wild"
	data.max_hp = 20
	data.damage = 10.0
	data.speed = 60.0
	data.detection_range = 120.0
	data.attack_range = 18.0 if behavior == EnemyData.Behavior.MELEE else 100.0
	data.attack_windup = 0.1
	data.attack_cooldown = 0.5
	data.knockback = 0.0
	data.hframes = 1
	return data


static func _circle(radius: float) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	return shape
