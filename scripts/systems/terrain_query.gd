class_name TerrainQuery
extends RefCounted
## Reads tile custom data at world positions. Terrain TileMapLayers join the "terrain" group.

const TERRAIN_GROUP: StringName = &"terrain"
const IS_WATER: StringName = &"is_water"


## True if the tile at global_position on any terrain layer has is_water set.
static func is_water_at(tree: SceneTree, global_position: Vector2) -> bool:
	for node: Node in tree.get_nodes_in_group(TERRAIN_GROUP):
		var layer: TileMapLayer = node as TileMapLayer
		if layer != null and is_water_on_layer(layer, global_position):
			return true
	return false


static func is_water_on_layer(layer: TileMapLayer, global_position: Vector2) -> bool:
	if layer.tile_set == null or not layer.tile_set.has_custom_data_layer_by_name(IS_WATER):
		return false
	var cell: Vector2i = layer.local_to_map(layer.to_local(global_position))
	var data: TileData = layer.get_cell_tile_data(cell)
	return data != null and bool(data.get_custom_data(IS_WATER))
