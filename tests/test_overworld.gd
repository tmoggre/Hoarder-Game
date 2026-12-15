extends GutTest
## The overworld scene: chunk streaming around the player, walking into a shop with no scene change,
## the map and minimap, and saving world progress (quests, shops, chunks, discovery, clock).

const OVERWORLD := preload("res://scenes/world/overworld.tscn")
const TEST_DIR: String = "user://test_overworld"

var overworld: Overworld
var player: Player
var original_dir: String
var original_state: Dictionary


func before_each() -> void:
	original_dir = SaveManager.save_dir
	original_state = GameState.to_save_dict()
	SaveManager.save_dir = TEST_DIR
	QuestManager.reset()
	ShopDB.reset()
	Economy.reset()
	FactionManager.reset()
	overworld = OVERWORLD.instantiate()
	add_child_autofree(overworld)
	player = overworld.entities.get_node(^"Player")
	await wait_physics_frames(2)


func after_each() -> void:
	get_tree().paused = false
	SaveManager.save_dir = original_dir
	GameState.load_save_dict(original_state)
	QuestManager.reset()
	ShopDB.reset()
	Economy.reset()
	FactionManager.reset()
	if DirAccess.dir_exists_absolute(TEST_DIR):
		for file: String in DirAccess.get_files_at(TEST_DIR):
			DirAccess.remove_absolute(TEST_DIR.path_join(file))
		DirAccess.remove_absolute(TEST_DIR)


func _teleport(world_position: Vector2) -> void:
	player.global_position = world_position
	player.get_node(^"Camera2D").reset_smoothing()


func test_starts_in_town_with_nine_chunks_or_fewer_loaded() -> void:
	assert_true(overworld.chunks.loaded.has(Vector2i(1, 1)), "the town chunk is loaded")
	assert_lte(overworld.chunks.loaded.size(), 9)
	assert_true(overworld.hud.minimap.visible)
	assert_gt(overworld.discovery.discovered_count(), 0, "the start area is discovered")


func test_walking_across_the_map_streams_chunks() -> void:
	_teleport(Vector2(3800, 1500))
	await wait_physics_frames(2)
	assert_true(overworld.chunks.loaded.has(Vector2i(3, 1)))
	assert_false(overworld.chunks.loaded.has(Vector2i(0, 1)), "the far west is freed")
	assert_lte(overworld.chunks.loaded.size(), 9)


func test_walk_from_the_street_into_a_shop_with_no_scene_change() -> void:
	var scene_before: Node = get_tree().current_scene
	# The general store is at tiles (68, 82), 12x9, with its door in the middle of the bottom wall.
	_teleport(Vector2(74 * 16, 92 * 16 + 8))
	await wait_physics_frames(2)
	var store: Building = overworld.chunks.loaded[Vector2i(1, 1)].get_node(^"Building_1")
	assert_eq(store.label_text, "Pip's General Store")
	assert_false(store.is_occupied())
	Input.action_press(&"move_up")
	for i: int in 90:
		await wait_physics_frames(1)
		if store.is_occupied():
			break
	Input.action_release(&"move_up")
	assert_true(store.is_occupied(), "walked in through the door")
	assert_eq(get_tree().current_scene, scene_before)
	assert_true(overworld.chunks.loaded.has(Vector2i(1, 1)))


func test_map_action_opens_the_full_map() -> void:
	var event := InputEventAction.new()
	event.action = &"map"
	event.pressed = true
	overworld.map_screen._unhandled_input(event)
	assert_true(overworld.map_screen.is_open)
	assert_true(get_tree().paused)
	overworld.map_screen._unhandled_input(event)
	assert_false(overworld.map_screen.is_open)


func test_active_quest_targets_show_on_the_map() -> void:
	QuestManager.accept(&"thin_the_woods")
	var targets: Dictionary[StringName, bool] = overworld.map_screen.view.quest_target_markers()
	assert_true(targets.has(&"npc_ranger_hale"), "the giver to return to")
	assert_true(targets.has(&"west_woods"), "where the enemies are")
	assert_false(targets.has(&"east_road"))


func test_save_and_load_world_progress() -> void:
	QuestManager.accept(&"thin_the_woods")
	Events.enemy_killed.emit(player, &"runner_t1", &"wild")
	var shop: ShopState = ShopDB.state(&"general_store")
	shop.buy(&"wood", 5, player.inventory, Wallet.new(1000))
	WorldTime.clock.advance_minutes(90.0)
	var chest: Chest = overworld.chunks.loaded[Vector2i(1, 1)].get_node(^"Chest_1")
	chest.interact(player)
	var discovered: int = overworld.discovery.discovered_count()
	var clock: String = WorldTime.format()
	assert_eq(SaveManager.save_slot(3), OK)

	QuestManager.reset()
	ShopDB.reset()
	Economy.reset()
	FactionManager.reset()
	WorldTime.clock.advance_minutes(600.0)
	assert_eq(SaveManager.load_slot(3), OK)
	assert_eq(QuestManager.quest_log.objective_progress(&"thin_the_woods", 0, null), 1)
	assert_eq(ShopDB.state(&"general_store").stock_of(&"wood"), shop.data.stock_entry(&"wood").count - 5)
	assert_eq(WorldTime.format(), clock)
	assert_eq(overworld.discovery.discovered_count(), discovered)
	await wait_physics_frames(1)
	var reloaded: Chest = overworld.chunks.loaded[Vector2i(1, 1)].get_node(^"Chest_1")
	assert_true(reloaded.is_open, "the opened chest is still open")


func test_frame_time_with_nine_chunks_loaded() -> void:
	_teleport(Vector2(2048 - 512, 1536))
	await wait_physics_frames(2)
	var start: int = Time.get_ticks_usec()
	for i: int in 60:
		await wait_physics_frames(1)
	var per_frame_ms: float = (Time.get_ticks_usec() - start) / 60000.0
	gut.p("%.2f ms per physics frame with %d chunks loaded (headless)" % [per_frame_ms, overworld.chunks.loaded.size()])
	assert_lt(per_frame_ms, 50.0, "loose headless bound; the 60 fps check is manual")
