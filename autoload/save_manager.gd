extends Node
## Save slots, saving and loading. One JSON file per slot at user://saves/slot_N.json.
## Every saveable system has to_save_dict() and load_save_dict(); this only gathers them.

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
	}


## Applies a save to GameState and to the players, matched by their order in the `players` group.
func apply_save_data(data: Dictionary) -> void:
	GameState.load_save_dict(data.get("game_state", {}))
	var saved_players: Array = data.get("players", [])
	var players: Array[Node] = _players()
	for i: int in mini(players.size(), saved_players.size()):
		if typeof(saved_players[i]) == TYPE_DICTIONARY:
			players[i].call(&"load_save_dict", saved_players[i])


func _players() -> Array[Node]:
	var result: Array[Node] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.has_method(&"to_save_dict"):
			result.append(node)
	return result
