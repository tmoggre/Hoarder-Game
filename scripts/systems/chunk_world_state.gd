class_name ChunkWorldState
extends RefCounted
## What changed in each chunk: per chunk key ("x,y"), per persistent object id, a state Dictionary
## (for example {"count": 0} for a picked-up item or {"opened": true} for a chest).
## Objects with no entry are as the chunk scene placed them.

var chunks: Dictionary[String, Dictionary] = {}


func set_object_state(coord: Vector2i, object_id: String, state: Dictionary) -> void:
	var key: String = ChunkMath.key(coord)
	if not chunks.has(key):
		chunks[key] = {}
	chunks[key][object_id] = state.duplicate(true)


## The saved state of an object, or an empty Dictionary if it was never changed.
func object_state(coord: Vector2i, object_id: String) -> Dictionary:
	var chunk: Dictionary = chunks.get(ChunkMath.key(coord), {})
	return (chunk.get(object_id, {}) as Dictionary).duplicate(true)


func has_changes(coord: Vector2i) -> bool:
	return not (chunks.get(ChunkMath.key(coord), {}) as Dictionary).is_empty()


func clear() -> void:
	chunks.clear()


func to_save_dict() -> Dictionary:
	var result: Dictionary = {}
	for key: String in chunks:
		result[key] = chunks[key].duplicate(true)
	return result


func load_save_dict(data: Dictionary) -> void:
	chunks.clear()
	for key: Variant in data:
		if typeof(data[key]) != TYPE_DICTIONARY:
			continue
		var objects: Dictionary = {}
		for object_id: Variant in data[key]:
			if typeof(data[key][object_id]) == TYPE_DICTIONARY:
				objects[str(object_id)] = (data[key][object_id] as Dictionary).duplicate(true)
		chunks[str(key)] = objects
