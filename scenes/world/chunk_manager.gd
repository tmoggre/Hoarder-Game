class_name ChunkManager
extends Node2D
## World streaming (docs/BUILD_GUIDE.md phase 5, step 1). The overworld is split into chunks of
## chunk_tiles x chunk_tiles tiles, one scene per chunk. Chunks within `load_radius` of any player are
## loaded and active; chunks out to `keep_radius` stay loaded but paused (their enemies stop); the rest
## are freed. Persistent objects (group PERSISTENT_GROUP, with `persist_id`) report their changes, which
## are kept in a ChunkWorldState and saved with the game.

signal chunk_loaded(coord: Vector2i)
signal chunk_unloaded(coord: Vector2i)

## Objects in this group have `persist_id: String`, signal `persist_changed(node)`,
## `capture_chunk_state() -> Dictionary` and `apply_chunk_state(state: Dictionary)`.
const PERSISTENT_GROUP: StringName = &"chunk_persistent"

@export var chunk_tiles: int = 64
@export var tile_size: int = 16
@export var world_chunks: Vector2i = Vector2i(4, 3)
@export var load_radius: int = 1
@export var keep_radius: int = 2
## Chunk scene path with %d for x and y. A missing scene is an empty chunk.
@export var chunk_scene_pattern: String = "res://scenes/world/chunks/chunk_%d_%d.tscn"
## While walking, at most this many chunks are instanced per physics frame (the player's own chunk
## always loads at once). Chunk scenes one ring beyond keep_radius are read from disk on a thread
## ahead of time, so crossing into a new chunk does not stall the frame.
@export var max_loads_per_frame: int = 1
@export var save_key_name: String = "overworld_chunks"

var state := ChunkWorldState.new()
var loaded: Dictionary[Vector2i, Node2D] = {}
var _scenes: Dictionary[Vector2i, PackedScene] = {}
var _requested: Dictionary[Vector2i, String] = {}


func _ready() -> void:
	add_to_group(SaveManager.WORLD_GROUP)
	update_chunks()


func _physics_process(_delta: float) -> void:
	update_chunks(max_loads_per_frame)


func chunk_pixels() -> float:
	return float(chunk_tiles * tile_size)


func world_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(world_chunks) * chunk_pixels())


func player_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Node2D = node as Node2D
		if player != null and player.is_inside_tree():
			positions.append(player.global_position - global_position)
	return positions


## Loads, pauses and frees chunks for the current player positions. `max_loads` limits how many
## chunks are instanced in this call (-1: all); chunks players stand in always load.
func update_chunks(max_loads: int = -1) -> void:
	var positions: Array[Vector2] = player_positions()
	if positions.is_empty():
		return
	var active: Array[Vector2i] = ChunkMath.chunks_near(positions, load_radius, chunk_pixels(), world_chunks)
	var kept: Array[Vector2i] = ChunkMath.chunks_near(positions, maxi(keep_radius, load_radius), chunk_pixels(), world_chunks)
	var occupied: Array[Vector2i] = ChunkMath.chunks_near(positions, 0, chunk_pixels(), world_chunks)
	for coord: Vector2i in ChunkMath.chunks_near(positions, maxi(keep_radius, load_radius) + 1, chunk_pixels(), world_chunks):
		_request_scene(coord)
	for coord: Vector2i in loaded.keys():
		if not coord in kept:
			unload_chunk(coord)
	var loads_left: int = max_loads
	for coord: Vector2i in kept:
		var is_active: bool = coord in active
		if not loaded.has(coord):
			if not is_active:
				continue  # Only load chunks players come near; keep them while they are within keep_radius.
			if not coord in occupied:
				if loads_left == 0 or not _scene_ready(coord):
					continue
				loads_left -= 1
			load_chunk(coord)
		var chunk: Node2D = loaded[coord]
		var mode: ProcessMode = Node.PROCESS_MODE_INHERIT if is_active else Node.PROCESS_MODE_DISABLED
		if chunk.process_mode != mode:
			chunk.process_mode = mode


func is_active(coord: Vector2i) -> bool:
	return loaded.has(coord) and loaded[coord].process_mode != Node.PROCESS_MODE_DISABLED


func load_chunk(coord: Vector2i) -> Node2D:
	if loaded.has(coord):
		return loaded[coord]
	var chunk: Node2D
	var scene: PackedScene = _chunk_scene(coord)
	if scene != null:
		chunk = scene.instantiate()
	else:
		chunk = Node2D.new()
	chunk.name = "Chunk_%d_%d" % [coord.x, coord.y]
	chunk.position = Vector2(coord) * chunk_pixels()
	add_child(chunk)
	loaded[coord] = chunk
	for node: Node in persistent_objects(chunk):
		var saved: Dictionary = state.object_state(coord, str(node.get(&"persist_id")))
		if not saved.is_empty():
			node.call(&"apply_chunk_state", saved)
		node.connect(&"persist_changed", _on_persist_changed.bind(coord))
	chunk_loaded.emit(coord)
	return chunk


func unload_chunk(coord: Vector2i) -> void:
	if not loaded.has(coord):
		return
	var chunk: Node2D = loaded[coord]
	capture_chunk(coord)
	loaded.erase(coord)
	remove_child(chunk)
	chunk.queue_free()
	chunk_unloaded.emit(coord)


## Records the state of every persistent object of a loaded chunk.
func capture_chunk(coord: Vector2i) -> void:
	if not loaded.has(coord):
		return
	for node: Node in persistent_objects(loaded[coord]):
		var captured: Dictionary = node.call(&"capture_chunk_state")
		if not captured.is_empty():
			state.set_object_state(coord, str(node.get(&"persist_id")), captured)


func persistent_objects(chunk: Node) -> Array[Node]:
	var result: Array[Node] = []
	for node: Node in get_tree().get_nodes_in_group(PERSISTENT_GROUP):
		if chunk.is_ancestor_of(node) and not node.is_queued_for_deletion() and str(node.get(&"persist_id")) != "":
			result.append(node)
	return result


func _on_persist_changed(node: Node, coord: Vector2i) -> void:
	state.set_object_state(coord, str(node.get(&"persist_id")), node.call(&"capture_chunk_state"))


func _chunk_scene(coord: Vector2i) -> PackedScene:
	if _scenes.has(coord):
		return _scenes[coord]
	var path: String = chunk_scene_pattern % [coord.x, coord.y]
	var scene: PackedScene = null
	if _requested.has(coord):
		scene = ResourceLoader.load_threaded_get(path) as PackedScene
		_requested.erase(coord)
	elif ResourceLoader.exists(path):
		scene = load(path) as PackedScene
	_scenes[coord] = scene
	return scene


## Starts reading a chunk scene on a thread, once.
func _request_scene(coord: Vector2i) -> void:
	if _scenes.has(coord) or _requested.has(coord):
		return
	var path: String = chunk_scene_pattern % [coord.x, coord.y]
	if not ResourceLoader.exists(path):
		_scenes[coord] = null
		return
	if ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
		_requested[coord] = path
	else:
		_scenes[coord] = load(path) as PackedScene


## True when the chunk scene can be instanced without waiting for the disk.
func _scene_ready(coord: Vector2i) -> bool:
	if _scenes.has(coord):
		return true
	if not _requested.has(coord):
		return false
	return ResourceLoader.load_threaded_get_status(_requested[coord]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


func save_key() -> String:
	return save_key_name


func to_save_dict() -> Dictionary:
	for coord: Vector2i in loaded:
		capture_chunk(coord)
	return {"chunks": state.to_save_dict()}


## Replaces the chunk state and reloads the loaded chunks so they show it.
func load_save_dict(data: Dictionary) -> void:
	state.load_save_dict(data.get("chunks", {}))
	for coord: Vector2i in loaded.keys():
		var chunk: Node2D = loaded[coord]
		loaded.erase(coord)
		remove_child(chunk)
		chunk.queue_free()
	update_chunks()
