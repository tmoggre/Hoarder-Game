extends GutTest
## SaveManager with a player in the scene: everything comes back after save and load.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const TEST_DIR: String = "user://test_save_manager"

var player: Player
var original_dir: String
var original_state: Dictionary


func before_each() -> void:
	original_dir = SaveManager.save_dir
	original_state = GameState.to_save_dict()
	SaveManager.save_dir = TEST_DIR
	player = PLAYER_SCENE.instantiate()
	add_child_autofree(player)


func after_each() -> void:
	SaveManager.save_dir = original_dir
	GameState.load_save_dict(original_state)
	for file: String in DirAccess.get_files_at(TEST_DIR):
		DirAccess.remove_absolute(TEST_DIR.path_join(file))
	DirAccess.remove_absolute(TEST_DIR)


func test_save_and_load_slot() -> void:
	player.global_position = Vector2(200, 80)
	player.inventory.add(&"wood", 150)
	player.inventory.add(&"arrow", 6000)
	player.inventory.select(3)
	player.equipment.set_stack(player.equipment.slot_index(&"helmet"), ItemStack.new(&"iron_helmet", 1))
	GameState.wallet = 777
	GameState.play_time = 42.0
	assert_eq(SaveManager.save_slot(2), OK)
	assert_true(SaveManager.has_save(2))
	var saved: Dictionary = SaveFile.read(SaveManager.slot_path(2))
	assert_eq(int(saved["version"]), SaveFile.CURRENT_VERSION)

	player.global_position = Vector2.ZERO
	player.inventory.hotbar.clear()
	player.inventory.ammo.clear()
	player.inventory.select(0)
	player.equipment.clear()
	GameState.reset()

	assert_eq(SaveManager.load_slot(2), OK)
	assert_eq(player.global_position, Vector2(200, 80))
	assert_eq(player.inventory.hotbar.stack_at(0).count, 99)
	assert_eq(player.inventory.hotbar.stack_at(1).count, 51)
	assert_eq(player.inventory.ammo.count_of(&"arrow"), 6000)
	assert_eq(player.inventory.selected, 3)
	assert_eq(player.stats.get_stat(&"defense"), 3.0)
	assert_eq(GameState.wallet, 777)
	assert_almost_eq(GameState.play_time, 42.0, 0.01)
	assert_eq(GameState.current_slot, 2)


func test_load_missing_slot_fails() -> void:
	assert_eq(SaveManager.load_slot(9), ERR_FILE_NOT_FOUND)


func test_death_bags_and_hp_round_trip() -> void:
	var world: Node = player.get_parent()
	player.health.set_current(37)
	var bag: DeathBag = DeathBag.spawn(world, Vector2(48, 64), [ItemStack.new(&"wood", 12), ItemStack.new(&"arrow", 300)] as Array[ItemStack])
	bag.time_left = 123.0
	var data: Dictionary = SaveManager.build_save_data()
	assert_eq((data["death_bags"] as Array).size(), 1)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(data))
	bag.queue_free()
	await wait_physics_frames(1)
	SaveManager.apply_save_data(parsed)
	var bags: Array[Node] = get_tree().get_nodes_in_group(DeathBag.GROUP)
	assert_eq(bags.size(), 1)
	var loaded: DeathBag = bags[0]
	assert_eq(loaded.global_position, Vector2(48, 64))
	assert_almost_eq(loaded.time_left, 123.0, 0.5)
	assert_eq(loaded.item_count(), 312)
	assert_eq(player.health.current, 37)
	loaded.queue_free()
	await wait_physics_frames(1)
