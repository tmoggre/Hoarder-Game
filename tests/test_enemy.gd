extends GutTest
## Enemy scene: targeting, melee and ranged attacks, stagger, death, kill events and loot.

const ENEMY_SCENE := preload("res://scenes/enemies/enemy.tscn")
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	add_child_autofree(world)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(200, 200)
	world.add_child(player)


func _spawn(data: EnemyData, at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.data = data
	enemy.position = at
	world.add_child(enemy)
	return enemy


func test_enemy_uses_its_data() -> void:
	var data: EnemyData = CombatFixtures.enemy_data()
	data.defense = 10.0
	var enemy: Enemy = _spawn(data, Vector2(500, 500))
	assert_eq(enemy.health.max_hp, 20)
	assert_eq(enemy.health.current, 20)
	assert_eq(enemy.hurtbox.current_defense(), 10.0)
	assert_true(enemy.is_in_group(Enemy.GROUP))


func test_ignores_players_out_of_range() -> void:
	var enemy: Enemy = _spawn(CombatFixtures.enemy_data(), Vector2(600, 600))
	await wait_physics_frames(5)
	assert_null(enemy.target)
	assert_eq(enemy.state_machine.current_name(), Enemy.STATE_IDLE)


func test_melee_enemy_chases_and_hits_the_player() -> void:
	var enemy: Enemy = _spawn(CombatFixtures.enemy_data(), Vector2(260, 200))
	await wait_physics_frames(3)
	assert_eq(enemy.target, player)
	await wait_seconds(1.5)
	assert_lt(enemy.global_position.distance_to(player.global_position), 30.0, "closed in")
	assert_lt(player.health.current, 100, "hit at least once")
	assert_eq(player.health.current % 10, 0, "in hits of 10")


func test_ranged_enemy_shoots_the_player() -> void:
	var enemy: Enemy = _spawn(CombatFixtures.enemy_data(EnemyData.Behavior.RANGED), Vector2(280, 200))
	enemy.data.projectile_speed = 300.0
	await wait_seconds(1.0)
	assert_lt(player.health.current, 100)
	assert_gt(enemy.global_position.distance_to(player.global_position), 40.0, "keeps its distance")


func test_hits_stagger_light_enemies_but_not_tanks() -> void:
	var light: Enemy = _spawn(CombatFixtures.enemy_data(), Vector2(600, 200))
	var tank_data: EnemyData = CombatFixtures.enemy_data()
	tank_data.knockback_resistance = 0.9
	var tank: Enemy = _spawn(tank_data, Vector2(600, 400))
	await wait_physics_frames(2)
	light.hurtbox.receive(HitInfo.create(5.0, 100.0, player, Vector2.RIGHT))
	tank.hurtbox.receive(HitInfo.create(5.0, 100.0, player, Vector2.RIGHT))
	assert_eq(light.state_machine.current_name(), Enemy.STATE_HURT)
	assert_ne(tank.state_machine.current_name(), Enemy.STATE_HURT)
	assert_almost_eq(tank.knockback_velocity.x, 10.0, 0.01, "90% knockback resistance")
	assert_eq(light.target, player, "a hit makes the enemy chase its attacker")


func test_death_reports_the_kill_drops_loot_and_frees() -> void:
	var data: EnemyData = CombatFixtures.enemy_data()
	var table := LootTable.new()
	table.guaranteed = [LootEntry.create(&"iron_ore", 1.0, 3, 3)]
	data.loot_table = table
	var enemy: Enemy = _spawn(data, Vector2(600, 600))
	watch_signals(Events)
	enemy.hurtbox.receive(HitInfo.create(100.0, 0.0, player))
	assert_signal_emitted_with_parameters(Events, "enemy_killed", [player, &"test_brute", &"wild"])
	assert_eq(enemy.state_machine.current_name(), Enemy.STATE_DEAD)
	var pickups: Array[Pickup] = []
	for child: Node in world.get_children():
		if child is Pickup:
			pickups.append(child)
	assert_eq(pickups.size(), 1)
	assert_eq(pickups[0].item_id, &"iron_ore")
	assert_eq(pickups[0].count, 3)
	await wait_seconds(0.5)
	assert_false(is_instance_valid(enemy), "fades out and is freed")


func test_killing_with_a_projectile_credits_the_shooter() -> void:
	var enemy: Enemy = _spawn(CombatFixtures.enemy_data(), Vector2(600, 600))
	watch_signals(Events)
	Projectile.spawn(world, enemy.aim_point() + Vector2(-30, 0), Vector2.RIGHT, 400.0, 100.0, 0,
		HitInfo.create(100.0, 0.0, player), CollisionLayers.PLAYER_HITBOX, CollisionLayers.ENEMY_HURTBOX, Color.WHITE)
	await wait_seconds(0.3)
	assert_signal_emitted_with_parameters(Events, "enemy_killed", [player, &"test_brute", &"wild"])


func test_dead_players_are_not_targeted() -> void:
	player.respawn_delay = 100.0
	player.hurtbox.receive(HitInfo.create(1000.0, 0.0, null))
	var enemy: Enemy = _spawn(CombatFixtures.enemy_data(), Vector2(240, 200))
	await wait_physics_frames(5)
	assert_null(enemy.target)


func test_spawner_respawns_after_a_kill() -> void:
	var spawner := EnemySpawner.new()
	spawner.enemy_data = CombatFixtures.enemy_data()
	spawner.respawn_delay = 0.2
	spawner.position = Vector2(700, 700)
	world.add_child(spawner)
	await wait_physics_frames(2)
	var first: Enemy = spawner.enemy
	assert_not_null(first)
	first.hurtbox.receive(HitInfo.create(100.0, 0.0, player))
	await wait_seconds(0.6)
	assert_ne(spawner.enemy, first)
	assert_true(is_instance_valid(spawner.enemy) and spawner.enemy.is_alive())
