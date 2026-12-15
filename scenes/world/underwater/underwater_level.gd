class_name UnderwaterLevel
extends Node2D
## An underwater level reached through a whirlpool. Players walk on the seabed (no swimming), fight
## its own enemies and loot, and leave through the LevelExit. Needs children Ground (TileMapLayer),
## Entry (Marker2D) and Entities (Node2D).

@export var level_id: StringName = &"underwater"

@onready var ground: TileMapLayer = $Ground
@onready var entry: Marker2D = $Entry
@onready var entities_node: Node2D = $Entities


func entry_position() -> Vector2:
	return entry.global_position


func entities() -> Node2D:
	return entities_node


func camera_bounds() -> Rect2i:
	var used: Rect2i = ground.get_used_rect()
	var tile: Vector2i = ground.tile_set.tile_size
	return Rect2i(Vector2i(global_position) + used.position * tile, used.size * tile)
