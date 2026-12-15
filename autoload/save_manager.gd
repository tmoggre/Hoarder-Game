extends Node
## Save slots, saving and loading. One JSON file per slot at user://saves/slot_N.json.
## Every saveable system has to_save_dict() and load_save_dict(); this only gathers them.
## World nodes join the WORLD_GROUP group and also have save_key(): their data is saved under "world".
## Phase 6: the base and the overworld are separate scenes (locked decision "Base"). travel_to()
## carries the whole game state to the next scene in memory; the new scene's root calls
## arrive() in its _ready(). World data and death bags of scenes that are not loaded are kept
## (and saved) until their scene is loaded again. Loading a save made in another scene switches to it.

const WORLD_GROUP: StringName = &"world_saveables"
## Arrival points (Marker2D) have this group and an `arrival_id` meta value.
const ARRIVAL_GROUP: StringName = &"arrivals"

signal travel_started(scene_path: String)
signal arrived(scene_path: String)

signal saved(slot: int)
signal loaded(slot: int)

@export var save_dir: String = "user://saves"

## World data of every scene, including scenes that are not loaded right now.
var _world_cache: Dictionary = {}
## Death bags in scenes that are not loaded: saved dicts with "scene" and "cached_at" (play time).
var _other_bags: Array[Dictionary] = []
## Set by travel_to() until the next scene arrives.
var _pending: Dictionary = {}
var _pending_arrival: StringName = &""
var _has_pending: bool = false
## Changes the scene; tests replace it to stay in their own scene. Takes the scene path.
var scene_changer: Callable = func(path: String) -> void: get_tree().change_scene_to_file.call_deferred(path)


func slot_path(slot: int) -> String:
	return save_dir.path_join("slot_%d.json" % slot)


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func save_slot(slot: int) -> Error:
	var err: Error = SaveFile.write_atomic(slot_path(slot), build_save_data())
	if err == OK:
		GameState.current_slot = slot
		saved.emit(slot)
	else:
		push_error("SaveManager: saving slot %d failed: %s" % [slot, error_string(err)])
	return err


func load_slot(slot: int) -> Error:
	if not has_save(slot):
		return ERR_FILE_NOT_FOUND
	var data: Dictionary = SaveFile.migrate(SaveFile.read(slot_path(slot)))
	if data.is_empty():
		return ERR_FILE_CANT_READ
	GameState.current_slot = slot
	var scene: String = str(data.get("scene", ""))
	if scene != "" and scene != current_scene_path() and ResourceLoader.exists(scene):
		# Saved in the other scene: go there, and the players stand where they were saved.
		# `loaded` fires once the scene has arrived.
		arrived.connect(func(_scene: String) -> void: loaded.emit(slot), CONNECT_ONE_SHOT)
		_start_travel(scene, data, &"")
		return OK
	apply_save_data(data)
	loaded.emit(slot)
	return OK


func current_scene_path() -> String:
	var scene: Node = get_tree().current_scene
	return "" if scene == null else scene.scene_file_path


## Leaves this scene for another one (the base or the overworld), taking the players' state
## along. The players appear at the arrival point with this id (see arrive()).
func travel_to(scene_path: String, arrival_id: StringName) -> void:
	_start_travel(scene_path, build_save_data(), arrival_id)


func is_traveling() -> bool:
	return _has_pending


func _start_travel(scene_path: String, data: Dictionary, arrival_id: StringName) -> void:
	prepare_arrival(data, arrival_id)
	travel_started.emit(scene_path)
	get_tree().paused = false
	scene_changer.call(scene_path)


## The state the next scene applies in arrive(), and where the players appear.
func prepare_arrival(data: Dictionary, arrival_id: StringName) -> void:
	_pending = data
	_pending_arrival = arrival_id
	_has_pending = true


func cancel_arrival() -> void:
	_pending = {}
	_has_pending = false


## Called by a scene's root at the end of its _ready(). After a travel this applies the carried
## state and moves the players to the arrival point. Returns true if a travel arrived.
func arrive() -> bool:
	if not _has_pending:
		return false
	_has_pending = false
	var data: Dictionary = _pending
	_pending = {}
	apply_save_data(data)
	if _pending_arrival != &"":
		var arrival: Node2D = find_arrival(_pending_arrival)
		if arrival != null:
			for player: Node in _players():
				(player as Node2D).global_position = arrival.global_position
				player.set(&"velocity", Vector2.ZERO)
				var camera: Camera2D = player.get_node_or_null(^"Camera2D") as Camera2D
				if camera != null:
					camera.reset_smoothing()
	arrived.emit(current_scene_path())
	return true


func find_arrival(arrival_id: StringName) -> Node2D:
	for node: Node in get_tree().get_nodes_in_group(ARRIVAL_GROUP):
		if node is Node2D and StringName(node.get_meta(&"arrival_id", &"")) == arrival_id:
			return node as Node2D
	return null


## Forgets world data and bags of other scenes (a new game).
func clear_world_cache() -> void:
	_world_cache.clear()
	_other_bags.clear()


func build_save_data() -> Dictionary:
	var players: Array = []
	for player: Node in _players():
		players.append(player.call(&"to_save_dict"))
	return {
		"version": SaveFile.CURRENT_VERSION,
		"scene": current_scene_path(),
		"game_state": GameState.to_save_dict(),
		"base": BaseManager.to_save_dict(),
		"players": players,
		"death_bags": _death_bags_to_save(),
		"world_time": WorldTime.to_save_dict(),
		"quests": QuestManager.to_save_dict(),
		"shops": ShopDB.to_save_dict(),
		"economy": Economy.to_save_dict(),
		"factions": FactionManager.to_save_dict(),
		"world": _world_to_save(),
	}


## Applies a save to GameState and to the players, matched by their order in the `players` group.
func apply_save_data(data: Dictionary) -> void:
	GameState.load_save_dict(data.get("game_state", {}))
	BaseManager.load_save_dict(data.get("base", {}))
	var saved_players: Array = data.get("players", [])
	var players: Array[Node] = _players()
	for i: int in mini(players.size(), saved_players.size()):
		if typeof(saved_players[i]) == TYPE_DICTIONARY:
			players[i].call(&"load_save_dict", saved_players[i])
	_load_death_bags(data.get("death_bags", []))
	WorldTime.load_save_dict(data.get("world_time", {}))
	QuestManager.load_save_dict(data.get("quests", {}))
	Economy.load_save_dict(data.get("economy", {}))
	FactionManager.load_save_dict(data.get("factions", {}))
	ShopDB.load_save_dict(data.get("shops", {}))
	_load_world(data.get("world", {}))


func _world_to_save() -> Dictionary:
	var result: Dictionary = _world_cache.duplicate(true)
	for node: Node in get_tree().get_nodes_in_group(WORLD_GROUP):
		result[str(node.call(&"save_key"))] = node.call(&"to_save_dict")
	return result


func _load_world(saved: Dictionary) -> void:
	_world_cache = saved.duplicate(true)
	for node: Node in get_tree().get_nodes_in_group(WORLD_GROUP):
		var key: String = str(node.call(&"save_key"))
		if saved.has(key) and typeof(saved[key]) == TYPE_DICTIONARY:
			node.call(&"load_save_dict", saved[key])


## Bags in this scene, and bags left in other scenes with the play time since then taken off
## (dropped items keep expiring while the players are elsewhere).
func _death_bags_to_save() -> Array:
	var bags: Array = []
	var scene: String = current_scene_path()
	for node: Node in get_tree().get_nodes_in_group(DeathBag.GROUP):
		var bag: DeathBag = node as DeathBag
		if bag != null and not bag.is_queued_for_deletion():
			var saved: Dictionary = bag.to_save_dict()
			saved["scene"] = scene
			bags.append(saved)
	for other: Dictionary in _other_bags:
		var saved: Dictionary = other.duplicate(true)
		saved["time_left"] = float(other.get("time_left", 0.0)) - (GameState.play_time - float(other.get("cached_at", GameState.play_time)))
		saved.erase("cached_at")
		if float(saved["time_left"]) > 0.0:
			bags.append(saved)
	return bags


## Replaces the death bags in the world with the saved ones.
func _load_death_bags(saved: Array) -> void:
	for node: Node in get_tree().get_nodes_in_group(DeathBag.GROUP):
		node.remove_from_group(DeathBag.GROUP)
		node.queue_free()
	_other_bags.clear()
	var parent: Node = _world_parent()
	var scene: String = current_scene_path()
	for entry: Variant in saved:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var bag_scene: String = str((entry as Dictionary).get("scene", scene))
		if bag_scene == scene and parent != null:
			DeathBag.from_save_dict(parent, entry, ItemDB.catalog)
		elif bag_scene != scene:
			var other: Dictionary = (entry as Dictionary).duplicate(true)
			other["cached_at"] = GameState.play_time
			_other_bags.append(other)


## Where loaded world objects go: the parent of the first player, else the current scene.
func _world_parent() -> Node:
	var players: Array[Node] = _players()
	if not players.is_empty() and players[0].get_parent() != null:
		return players[0].get_parent()
	return get_tree().current_scene


func _players() -> Array[Node]:
	var result: Array[Node] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.has_method(&"to_save_dict"):
			result.append(node)
	return result
