class_name RegionData
extends Resource
## A part of the overworld (docs/BUILD_GUIDE.md phase 6, step 9): what grows or lies around there
## and which enemy tiers live there. Regions further from the base have better loot.
## Content lives in res://data/regions/*.tres.

@export var id: StringName = &""
@export var display_name: String = ""
## Area in tiles. Where regions overlap, the smaller one wins.
@export var rect_tiles: Rect2i = Rect2i()
## Rolled for each forage pickup spawned in the region.
@export var forage_table: LootTable
## Forage pickups kept around each player in the region.
@export var forage_max: int = 6
## Seconds between forage spawns near a player.
@export var forage_interval: float = 8.0
@export var enemy_min_tier: int = 1
@export var enemy_max_tier: int = 1


func contains_tile(tile: Vector2i) -> bool:
	return rect_tiles.has_point(tile)
