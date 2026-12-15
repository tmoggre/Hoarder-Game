extends GutTest
## ChunkManager streaming with small test chunks: loading near players, pausing and freeing far
## chunks, and remembering picked-up items and opened chests across unloads and saves.

const TEST_DIR := "user://test_chunks"
const PATTERN := "user://test_chunks/chunk_%d_%d.tscn"
const CHUNK_PIXELS: float = 8.0 * 16.0

var manager: ChunkManager
var walker: Node2D


func before_all() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	var root := Node2D.new()
	root.name = "TestChunk"
	var pickup: Node2D = (load("res://scenes/items/pickup.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	pickup.name = "Pickup_1"
	pickup.set(&"item_id", &"wood")
	pickup.set(&"count", 5)
	pickup.set(&"persist_id", "Pickup_1")
	pickup.position = Vector2(64, 64)
	root.add_child(pickup)
	pickup.owner = root
	var chest: Node2D = (load("res://scenes/world/chest.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	chest.name = "Chest_1"
	chest.set(&"persist_id", "Chest_1")
	chest.position = Vector2(32, 32)
	root.add_child(chest)
	chest.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, PATTERN % [0, 0])
	ResourceSaver.save(packed, PATTERN % [3, 0])
	root.free()


func after_all() -> void:
	for file: String in DirAccess.get_files_at(TEST_DIR):
		DirAccess.remove_absolute(TEST_DIR.path_join(file))
	DirAccess.remove_absolute(TEST_DIR)


func before_each() -> void:
	walker = Node2D.new()
	walker.add_to_group(&"players")
	walker.position = Vector2(10, 10)
	add_child_autofree(walker)
	manager = _new_manager()


func _new_manager() -> ChunkManager:
	var result := ChunkManager.new()
	result.chunk_tiles = 8
	result.world_chunks = Vector2i(6, 1)
	result.load_radius = 1
	result.keep_radius = 2
	result.chunk_scene_pattern = PATTERN
	add_child_autofree(result)
	return result


func _move_to_chunk(x: int) -> void:
	walker.position = Vector2(x * CHUNK_PIXELS + 10.0, 10.0)
	manager.update_chunks()


func _object(coord: Vector2i, object_name: String) -> Node:
	return manager.loaded[coord].get_node_or_null(object_name) if manager.loaded.has(coord) else null


func test_loads_chunks_near_players_only() -> void:
	assert_eq(manager.loaded.size(), 2, "chunks 0 and 1")
	assert_true(manager.loaded.has(Vector2i(0, 0)))
	assert_true(manager.loaded.has(Vector2i(1, 0)))
	assert_not_null(_object(Vector2i(0, 0), "Pickup_1"))


func test_far_chunks_are_paused_then_freed() -> void:
	_move_to_chunk(2)
	assert_true(manager.is_active(Vector2i(1, 0)))
	assert_true(manager.loaded.has(Vector2i(0, 0)), "kept within keep_radius")
	assert_false(manager.is_active(Vector2i(0, 0)), "paused outside load_radius")
	assert_eq(manager.loaded[Vector2i(0, 0)].process_mode, Node.PROCESS_MODE_DISABLED)
	_move_to_chunk(4)
	assert_false(manager.loaded.has(Vector2i(0, 0)), "freed beyond keep_radius")
	assert_true(manager.loaded.has(Vector2i(5, 0)))


func test_picked_up_item_stays_gone_after_reload() -> void:
	var pickup: Pickup = _object(Vector2i(0, 0), "Pickup_1")
	pickup.count = 0
	pickup.persist_changed.emit(pickup)
	pickup.queue_free()
	_move_to_chunk(4)
	_move_to_chunk(0)
	await wait_physics_frames(1)
	var reloaded: Node = _object(Vector2i(0, 0), "Pickup_1")
	assert_true(reloaded == null or reloaded.is_queued_for_deletion(), "the picked-up item is not back")


func test_partly_picked_up_item_keeps_its_count() -> void:
	var pickup: Pickup = _object(Vector2i(0, 0), "Pickup_1")
	pickup.count = 2
	pickup.persist_changed.emit(pickup)
	_move_to_chunk(4)
	_move_to_chunk(0)
	assert_eq((_object(Vector2i(0, 0), "Pickup_1") as Pickup).count, 2)


func test_opened_chest_stays_open_after_reload() -> void:
	var chest: Chest = _object(Vector2i(0, 0), "Chest_1")
	chest.set_open(true)
	chest.persist_changed.emit(chest)
	_move_to_chunk(4)
	_move_to_chunk(0)
	assert_true((_object(Vector2i(0, 0), "Chest_1") as Chest).is_open)


func test_chunk_state_survives_a_save() -> void:
	var chest: Chest = _object(Vector2i(0, 0), "Chest_1")
	chest.set_open(true)
	chest.persist_changed.emit(chest)
	var pickup: Pickup = _object(Vector2i(0, 0), "Pickup_1")
	pickup.count = 1
	var data: Dictionary = JSON.parse_string(JSON.stringify(manager.to_save_dict()))
	assert_eq(int(data["chunks"]["0,0"]["Pickup_1"]["count"]), 1, "unreported changes are captured on save")
	var other: ChunkManager = _new_manager()
	other.load_save_dict(data)
	assert_true((other.loaded[Vector2i(0, 0)].get_node(^"Chest_1") as Chest).is_open)
	assert_eq((other.loaded[Vector2i(0, 0)].get_node(^"Pickup_1") as Pickup).count, 1)


func test_other_chunks_are_untouched() -> void:
	var chest: Chest = _object(Vector2i(0, 0), "Chest_1")
	chest.set_open(true)
	chest.persist_changed.emit(chest)
	_move_to_chunk(3)
	assert_false((_object(Vector2i(3, 0), "Chest_1") as Chest).is_open, "same id in another chunk is separate")
