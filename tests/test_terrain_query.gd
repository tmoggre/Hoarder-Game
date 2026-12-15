extends GutTest

const TILESET := preload("res://assets/tilesets/terrain_tileset.tres")
const GRASS := Vector2i(0, 0)
const WATER := Vector2i(3, 0)

var layer: TileMapLayer


func before_each() -> void:
	layer = TileMapLayer.new()
	layer.tile_set = TILESET
	layer.add_to_group(TerrainQuery.TERRAIN_GROUP)
	add_child_autofree(layer)
	layer.set_cell(Vector2i(0, 0), 0, GRASS)
	layer.set_cell(Vector2i(1, 0), 0, WATER)


func test_water_tile_is_water() -> void:
	assert_true(TerrainQuery.is_water_at(get_tree(), Vector2(24, 8)))


func test_grass_and_empty_are_not_water() -> void:
	assert_false(TerrainQuery.is_water_at(get_tree(), Vector2(8, 8)))
	assert_false(TerrainQuery.is_water_at(get_tree(), Vector2(200, 200)))


func test_respects_layer_position() -> void:
	layer.position = Vector2(100, 0)
	assert_false(TerrainQuery.is_water_at(get_tree(), Vector2(24, 8)))
	assert_true(TerrainQuery.is_water_at(get_tree(), Vector2(124, 8)))
