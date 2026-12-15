extends Node
## Save slots, saving and loading. One JSON file per slot at user://saves/slot_N.json.
## Every saveable system has to_save_dict() and load_save_dict(); this only gathers them.
## World nodes join the WORLD_GROUP group and also have save_key(): their data is saved under "world".

const WORLD_GROUP: StringName = &"world_saveables"

signal saved(slot: int)
signal loaded(slot: int)

@export var save_dir: String = "user://saves"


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
	apply_save_data(data)
	GameState.current_slot = slot
	loaded.emit(slot)
	return OK


func build_save_data() -> Dictionary:
	var players: Array = []
	for player: Node in _players():
		players.append(player.call(&"to_save_dict"))
	return {
		"version": SaveFile.CURRENT_VERSION,
		"game_state": GameState.to_save_dict(),
		"players": players,
		"death_bags": _death_bags_to_save(),
		"world_time": WorldTime.to_save_dict(),
		"quests": QuestManager.to_save_dict(),
		"shops": ShopDB.to_save_dict(),
		"world": _world_to_save(),
	}


## Applies a save to GameState and to the players, matched by their order in the `players` group.
func apply_save_data(data: Dictionary) -> void:
	GameState.load_save_dict(data.get("game_state", {}))
	var saved_players: Array = data.get("players", [])
	var players: Array[Node] = _players()
	for i: int in mini(players.size(), saved_players.size()):
		if typeof(saved_players[i]) == TYPE_DICTIONARY:
			players[i].call(&"load_save_dict", saved_players[i])
	_load_death_bags(data.get("death_bags", []))
	WorldTime.load_save_dict(data.get("world_time", {}))
	QuestManager.load_save_dict(data.get("quests", {}))
	ShopDB.load_save_dict(data.get("shops", {}))
	_load_world(data.get("world", {}))


func _world_to_save() -> Dictionary:
	var result: Dictionary = {}
	for node: Node in get_tree().get_nodes_in_group(WORLD_GROUP):
		result[str(node.call(&"save_key"))] = node.call(&"to_save_dict")
	return result


func _load_world(saved: Dictionary) -> void:
	for node: Node in get_tree().get_nodes_in_group(WORLD_GROUP):
		var key: String = str(node.call(&"save_key"))
		if saved.has(key) and typeof(saved[key]) == TYPE_DICTIONARY:
			node.call(&"load_save_dict", saved[key])


func _death_bags_to_save() -> Array:
	var bags: Array = []
	for node: Node in get_tree().get_nodes_in_group(DeathBag.GROUP):
		var bag: DeathBag = node as DeathBag
		if bag != null and not bag.is_queued_for_deletion():
			bags.append(bag.to_save_dict())
	return bags


## Replaces the death bags in the world with the saved ones.
func _load_death_bags(saved: Array) -> void:
	for node: Node in get_tree().get_nodes_in_group(DeathBag.GROUP):
		node.remove_from_group(DeathBag.GROUP)
		node.queue_free()
	var parent: Node = _world_parent()
	if parent == null:
		return
	for entry: Variant in saved:
		if typeof(entry) == TYPE_DICTIONARY:
			DeathBag.from_save_dict(parent, entry, ItemDB.catalog)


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
