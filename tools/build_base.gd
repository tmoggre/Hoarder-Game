extends Node
## Builds scenes/base/base.tscn: the base room (floor and walls), the player, the gate to the
## overworld, the storage chests, crafting stations, the base board and the menus.
## Re-running overwrites it.
##   godot --headless --path . res://tools/build_base.tscn

const TILESET_PATH := "res://assets/tilesets/terrain_tileset.tres"
const BASE_PATH := "res://scenes/base/base.tscn"
const OVERWORLD_PATH := "res://scenes/world/overworld.tscn"
const SOURCE_ID: int = 0
const TILE: int = 16
const SIZE := Vector2i(32, 20)
const WALL: int = 2
const FLOOR: int = 5
const PATH: int = 8
const SPAWN := Vector2i(16, 9)
## Gap in the bottom wall.
const GATE := Vector2i(16, 19)
const INTERACTABLE_LAYER: int = 1 << 8

## Chest tiles, in container order.
var chests: Array[Vector2i] = [Vector2i(3, 3), Vector2i(5, 3), Vector2i(7, 3), Vector2i(9, 3)]
## station id, name, tile, color, accent
var stations: Array = [
	["workbench", "Workbench", Vector2i(24, 4), Color("9a6532"), Color("c9ccd6")],
	["forge", "Forge", Vector2i(28, 4), Color("5e5a66"), Color("f08a2c")],
	["workshop", "Workshop", Vector2i(24, 9), Color("6b4f9e"), Color("f2c23d")],
	["alchemy_table", "Alchemy Table", Vector2i(28, 9), Color("3f8a5a"), Color("e0306a")],
]
var board_tile := Vector2i(16, 3)


func _ready() -> void:
	var root := Node2D.new()
	root.name = "Base"
	root.set_script(load("res://scenes/base/base_scene.gd"))
	root.set(&"bounds", Rect2i(0, 0, SIZE.x * TILE, SIZE.y * TILE))
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = load(TILESET_PATH)
	ground.add_to_group(&"terrain", true)
	ground.z_index = -10
	_add(root, ground)
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var edge: bool = x == 0 or y == 0 or x == SIZE.x - 1 or y == SIZE.y - 1
			var tile: int = WALL if edge else FLOOR
			if Vector2i(x, y) == GATE or Vector2i(x + 1, y) == GATE:
				tile = PATH
			ground.set_cell(Vector2i(x, y), SOURCE_ID, Vector2i(tile, 0))
	var entities := Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	_add(root, entities)
	var spawn := Marker2D.new()
	spawn.name = "PlayerSpawn"
	spawn.position = _center(SPAWN)
	spawn.add_to_group(&"player_spawn", true)
	_add(entities, spawn)
	_add(entities, _arrival("ArrivalRespawn", &"respawn", _center(SPAWN)))
	_add(entities, _arrival("ArrivalGate", &"gate", _center(GATE + Vector2i(0, -2))))
	var player: Node2D = _instance("res://scenes/player/player.tscn")
	player.name = "Player"
	player.position = _center(SPAWN)
	_add(entities, player)
	var gate: Node2D = _interactable("Gate", "res://scenes/base/travel_door.gd", Vector2(_center(GATE).x - TILE * 0.5, _center(GATE).y), Vector2(32, 16))
	gate.set(&"target_scene", OVERWORLD_PATH)
	gate.set(&"arrival_id", &"base_entrance")
	gate.set(&"prompt_text", "Go out")
	_add(entities, gate)
	for i: int in chests.size():
		var chest: Node2D = _interactable("Chest_%d" % (i + 1), "res://scenes/base/storage_chest.gd", _center(chests[i]), Vector2(16, 14))
		chest.set(&"container_index", i)
		_add(entities, chest)
	for entry: Array in stations:
		var station: Node2D = _interactable(String(entry[1]).replace(" ", ""), "res://scenes/base/crafting_station.gd", _center(entry[2]), Vector2(24, 16))
		station.set(&"station_id", StringName(entry[0]))
		station.set(&"display_name", entry[1])
		station.set(&"color", entry[3])
		station.set(&"accent", entry[4])
		_add(entities, station)
	_add(entities, _interactable("Board", "res://scenes/base/base_board.gd", _center(board_tile), Vector2(28, 16)))
	for ui_path: String in ["res://scenes/ui/hud.tscn", "res://scenes/ui/inventory_screen.tscn", "res://scenes/ui/pause_menu.tscn"]:
		_add(root, _instance(ui_path))
	for entry: Array in [
		["StorageScreen", "res://scenes/ui/storage_screen.gd"],
		["CraftingScreen", "res://scenes/ui/crafting_screen.gd"],
		["BoardScreen", "res://scenes/ui/base_board_screen.gd"],
	]:
		var screen := CanvasLayer.new()
		screen.name = entry[0]
		screen.set_script(load(entry[1]))
		_add(root, screen)
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, BASE_PATH)
	print("%s: %s" % [BASE_PATH, error_string(err)])
	root.free()
	get_tree().quit(0)


func _arrival(node_name: String, arrival_id: StringName, at: Vector2) -> Marker2D:
	var marker := Marker2D.new()
	marker.name = node_name
	marker.position = at
	marker.set_meta(&"arrival_id", arrival_id)
	marker.add_to_group(&"arrivals", true)
	return marker


func _interactable(node_name: String, script_path: String, at: Vector2, size: Vector2) -> Area2D:
	var area := Area2D.new()
	area.name = node_name
	area.set_script(load(script_path))
	area.position = at
	area.collision_layer = INTERACTABLE_LAYER
	area.collision_mask = 0
	area.monitoring = false
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	area.add_child(shape)
	area.set_meta(&"_shape", shape)
	return area


func _center(tile: Vector2i) -> Vector2:
	return Vector2(tile * TILE) + Vector2(TILE, TILE) * 0.5


func _instance(path: String) -> Node:
	return (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)


func _add(parent: Node, child: Node) -> void:
	parent.add_child(child)
	var owner_node: Node = parent if parent.owner == null else parent.owner
	child.owner = owner_node
	if child.has_meta(&"_shape"):
		var shape: Node = child.get_meta(&"_shape")
		child.remove_meta(&"_shape")
		shape.owner = owner_node
