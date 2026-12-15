extends GutTest
## Chunk math, chunk save state and the discovery map.


func test_chunk_of() -> void:
	assert_eq(ChunkMath.chunk_of(Vector2(0, 0), 1024.0), Vector2i(0, 0))
	assert_eq(ChunkMath.chunk_of(Vector2(1023, 1024), 1024.0), Vector2i(0, 1))
	assert_eq(ChunkMath.chunk_of(Vector2(-1, 5000), 1024.0), Vector2i(-1, 4))


func test_chunks_near_one_player_is_a_clipped_square() -> void:
	var middle: Array[Vector2i] = ChunkMath.chunks_near([Vector2(1500, 1500)], 1, 1024.0, Vector2i(4, 3))
	assert_eq(middle.size(), 9)
	var corner: Array[Vector2i] = ChunkMath.chunks_near([Vector2(10, 10)], 1, 1024.0, Vector2i(4, 3))
	assert_eq(corner, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)] as Array[Vector2i])


func test_chunks_near_two_players_merge() -> void:
	var both: Array[Vector2i] = ChunkMath.chunks_near([Vector2(10, 10), Vector2(3000, 10)], 0, 1024.0, Vector2i(4, 3))
	assert_eq(both, [Vector2i(0, 0), Vector2i(2, 0)] as Array[Vector2i])


func test_chunk_state_round_trip() -> void:
	var state := ChunkWorldState.new()
	assert_eq(state.object_state(Vector2i(1, 2), "Chest_1"), {})
	state.set_object_state(Vector2i(1, 2), "Chest_1", {"opened": true})
	state.set_object_state(Vector2i(1, 2), "Pickup_wood", {"count": 0})
	state.set_object_state(Vector2i(0, 0), "Pickup_ore", {"count": 3})
	var loaded := ChunkWorldState.new()
	loaded.load_save_dict(JSON.parse_string(JSON.stringify(state.to_save_dict())))
	assert_eq(loaded.object_state(Vector2i(1, 2), "Chest_1"), {"opened": true})
	assert_eq(int(loaded.object_state(Vector2i(1, 2), "Pickup_wood")["count"]), 0)
	assert_eq(int(loaded.object_state(Vector2i(0, 0), "Pickup_ore")["count"]), 3)
	assert_false(loaded.has_changes(Vector2i(3, 3)))


func test_discovery_reveal_and_save() -> void:
	var map := DiscoveryMap.new(Vector2i(10, 10), 32.0)
	assert_eq(map.discovered_count(), 0)
	assert_true(map.reveal(Vector2(48, 48), 40.0))
	assert_true(map.is_discovered(Vector2i(1, 1)))
	assert_false(map.is_discovered(Vector2i(5, 5)))
	assert_false(map.reveal(Vector2(48, 48), 40.0), "nothing new")
	var count: int = map.discovered_count()
	var loaded := DiscoveryMap.new(Vector2i(10, 10), 32.0)
	loaded.load_save_dict(JSON.parse_string(JSON.stringify(map.to_save_dict())))
	assert_eq(loaded.discovered_count(), count)
	assert_true(loaded.is_discovered(Vector2i(1, 1)))
	var other := DiscoveryMap.new(Vector2i(5, 5), 32.0)
	other.load_save_dict(map.to_save_dict())
	assert_eq(other.discovered_count(), 0, "a save for another map size is ignored")


func test_fog_image() -> void:
	var map := DiscoveryMap.new(Vector2i(4, 2), 16.0)
	map.reveal(Vector2(8, 8), 4.0)
	var image: Image = map.fog_image(Color.BLACK)
	assert_eq(image.get_size(), Vector2i(4, 2))
	assert_eq(image.get_pixel(0, 0).a, 0.0)
	assert_eq(image.get_pixel(3, 1), Color.BLACK)
