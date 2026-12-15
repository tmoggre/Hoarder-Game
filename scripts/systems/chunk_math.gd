class_name ChunkMath
extends RefCounted
## Chunk coordinates for world streaming. A chunk is chunk_tiles x chunk_tiles tiles.


static func chunk_of(position: Vector2, chunk_pixels: float) -> Vector2i:
	return Vector2i(floori(position.x / chunk_pixels), floori(position.y / chunk_pixels))


## Chunks within `radius` (in chunks, a square) of any position, clipped to the world.
## Sorted by y then x so loading order is stable.
static func chunks_near(positions: Array[Vector2], radius: int, chunk_pixels: float, world_chunks: Vector2i) -> Array[Vector2i]:
	var seen: Dictionary[Vector2i, bool] = {}
	for position: Vector2 in positions:
		var center: Vector2i = chunk_of(position, chunk_pixels)
		for y: int in range(center.y - radius, center.y + radius + 1):
			for x: int in range(center.x - radius, center.x + radius + 1):
				if x >= 0 and y >= 0 and x < world_chunks.x and y < world_chunks.y:
					seen[Vector2i(x, y)] = true
	var result: Array[Vector2i] = []
	result.assign(seen.keys())
	result.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x if a.y == b.y else a.y < b.y)
	return result


static func key(coord: Vector2i) -> String:
	return "%d,%d" % [coord.x, coord.y]
