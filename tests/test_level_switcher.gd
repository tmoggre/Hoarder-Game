extends GutTest
## Whirlpools: diving loads the underwater level next to the hidden, paused overworld; the exit
## brings players back to the same whirlpool. Saves made underwater store the overworld position.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const GROTTO := "res://scenes/world/underwater/sunken_grotto.tscn"

var root: Node2D
var world: Node2D
var entities: Node2D
var levels: Node2D
var switcher: LevelSwitcher
var whirlpool: Whirlpool
var player: Player


func before_each() -> void:
	root = Node2D.new()
	add_child_autofree(root)
	world = Node2D.new()
	world.name = "World"
	root.add_child(world)
	entities = Node2D.new()
	world.add_child(entities)
	levels = Node2D.new()
	root.add_child(levels)
	switcher = LevelSwitcher.new()
	switcher.world = world
	switcher.world_entities = entities
	switcher.level_parent = levels
	switcher.world_camera_bounds = Rect2i(0, 0, 4000, 3000)
	root.add_child(switcher)
	whirlpool = (load("res://scenes/world/whirlpool.tscn") as PackedScene).instantiate()
	whirlpool.level_scene = GROTTO
	whirlpool.position = Vector2(500, 400)
	world.add_child(whirlpool)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(505, 400)
	entities.add_child(player)


func test_whirlpool_dives_into_the_level() -> void:
	watch_signals(Events)
	assert_eq(player.nearest_interactable(), null, "physics has not run yet")
	await wait_physics_frames(2)
	assert_eq(player.nearest_interactable(), whirlpool)
	assert_true(player.try_interact())
	await wait_frames(3)
	assert_true(switcher.in_level())
	var level: UnderwaterLevel = switcher.current_level as UnderwaterLevel
	assert_not_null(level)
	assert_eq(player.get_parent(), level.entities())
	assert_eq(player.global_position, level.entry_position())
	assert_true(player.in_sublevel)
	assert_false(world.visible)
	assert_eq(world.process_mode, Node.PROCESS_MODE_DISABLED)
	assert_signal_emitted_with_parameters(Events, "level_changed", [&"sunken_grotto"])
	await wait_physics_frames(2)
	assert_false(player.in_water, "the seabed is walkable even where the overworld has water")


func test_exit_returns_to_the_same_whirlpool() -> void:
	await switcher.enter_level(GROTTO, whirlpool.global_position)
	var exit: LevelExit = switcher.current_level.get_node(^"Exit")
	exit.interact(player)
	await wait_frames(3)
	assert_false(switcher.in_level())
	assert_eq(player.get_parent(), entities)
	assert_eq(player.global_position, whirlpool.global_position)
	assert_false(player.in_sublevel)
	assert_true(world.visible)
	assert_eq(player.get_node(^"Camera2D").limit_right, 4000)
	assert_eq(levels.get_child_count(), 0, "level freed")


func test_level_has_its_own_enemies_and_loot() -> void:
	await switcher.enter_level(GROTTO, whirlpool.global_position)
	await wait_physics_frames(2)
	var level: Node = switcher.current_level
	var spawners: int = 0
	var chests: int = 0
	for child: Node in level.get_node(^"Entities").get_children():
		if child is EnemySpawner:
			spawners += 1
			assert_eq((child as EnemySpawner).enemy_data.faction_id, &"sea")
		elif child is Chest:
			chests += 1
	assert_gte(spawners, 3)
	assert_gte(chests, 1)


func test_save_underwater_stores_the_overworld_position_and_load_leaves() -> void:
	await switcher.enter_level(GROTTO, Vector2(500, 400))
	var saved: Dictionary = player.to_save_dict()
	assert_eq(saved["position"], [500.0, 400.0])
	switcher.load_save_dict({})
	await wait_frames(2)
	assert_false(switcher.in_level())
	assert_eq(player.get_parent(), entities)


func test_death_bag_dropped_underwater_comes_back_up() -> void:
	await switcher.enter_level(GROTTO, Vector2(500, 400))
	var stacks: Array[ItemStack] = [ItemStack.new(&"wood", 3)]
	var bag: DeathBag = DeathBag.spawn(switcher.current_level.call(&"entities"), Vector2(200, 200), stacks)
	switcher.exit_level(false)
	await wait_frames(2)
	assert_true(is_instance_valid(bag) and not bag.is_queued_for_deletion())
	assert_eq(bag.get_parent(), entities)
	assert_eq(bag.global_position, Vector2(500, 400))
