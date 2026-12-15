extends Node
## Builds the phase 5 world from the tables below:
##   scenes/world/chunks/chunk_X_Y.tscn  (one scene per 64x64-tile chunk: terrain and objects)
##   scenes/world/underwater/sunken_grotto.tscn  (the underwater level behind the whirlpool)
##   data/world/overworld_map.tres  (WorldMapData: overview image and map markers)
##   scenes/world/overworld.tscn  (the overworld: chunk manager, player, HUD and menus)
## Re-running overwrites them, so hand edits made in the editor are lost. Run after
## build_world_content.tscn (it places NPCs, shops and quests from data/):
##   godot --headless --path . res://tools/build_overworld.tscn

const TILESET_PATH := "res://assets/tilesets/terrain_tileset.tres"
const CHUNK_DIR := "res://scenes/world/chunks"
const MAP_PATH := "res://data/world/overworld_map.tres"
const OVERWORLD_PATH := "res://scenes/world/overworld.tscn"
const GROTTO_PATH := "res://scenes/world/underwater/sunken_grotto.tscn"
const SOURCE_ID: int = 0
const TILE: int = 16
const CHUNK: int = 64
const CHUNKS := Vector2i(4, 3)
const SIZE := Vector2i(CHUNK * 4, CHUNK * 3)

# Atlas columns in terrain.png.
const GRASS: int = 0
const FLOWERS: int = 1
const WALL: int = 2
const WATER: int = 3
const SAND: int = 4
const FLOOR: int = 5
const DEEP: int = 6
const SEABED: int = 7
const PATH: int = 8
const TILE_COLORS: Array[Color] = [
	Color("4f9e4a"), Color("5aa852"), Color("6f6a78"), Color("3a78c2"), Color("e0c98a"),
	Color("a8743f"), Color("24508f"), Color("3d6f86"), Color("b08a5a"),
]

const SPAWN := Vector2i(92, 101)
## The door to the base (phase 6), north of the town crossroads; players from the base arrive below it.
const BASE_ENTRANCE := Vector2i(92, 96)
const LAKE_CENTER := Vector2(165, 135)
const LAKE_RADIUS := Vector2(24, 18)

## id, label, top-left tile, size in tiles, roof color, NPC inside (or ""), map marker kind, shop id.
var buildings: Array = [
	["general_store", "Pip's General Store", Vector2i(68, 82), Vector2i(12, 9), Color("4f6fb0"), "pip", "general_store"],
	["smithy", "Brann's Smithy", Vector2i(82, 82), Vector2i(12, 9), Color("8e3b3b"), "brann", "smithy"],
	["curio_shop", "Marina's Curios", Vector2i(100, 82), Vector2i(12, 9), Color("6b4f9e"), "marina", "curio_shop"],
	["town_hall", "Town Hall", Vector2i(70, 106), Vector2i(14, 10), Color("9e7a3b"), "mayor_odette", ""],
	["cottage", "Cottage", Vector2i(100, 106), Vector2i(10, 8), Color("7a5a3a"), "", ""],
	["farmhouse", "Farm", Vector2i(24, 14), Vector2i(10, 8), Color("b05a3a"), "", ""],
]
## NPCs standing outside: id, tile.
var outdoor_npcs: Array = [
	["ranger_hale", Vector2i(64, 99)],
	["courier_tamsin", Vector2i(100, 98)],
	["fisher_wen", Vector2i(137, 132)],
]
## enemy data id, tile.
var spawners: Array = [
	["brute_t1", Vector2i(20, 80)], ["brute_t1", Vector2i(42, 92)], ["brute_t1", Vector2i(25, 140)],
	["runner_t1", Vector2i(32, 112)], ["runner_t1", Vector2i(50, 150)], ["runner_t1", Vector2i(14, 170)],
	["shooter_t2", Vector2i(215, 40)], ["shooter_t2", Vector2i(236, 150)],
	["tank_t2", Vector2i(225, 95)], ["tank_t2", Vector2i(210, 172)],
	["brute_t2", Vector2i(240, 62)], ["runner_t2", Vector2i(205, 120)],
]
## loot table id, tile.
var chests: Array = [
	["chest_common", Vector2i(10, 100)], ["chest_common", Vector2i(45, 172)], ["chest_common", Vector2i(104, 109)],
	["chest_common", Vector2i(150, 30)], ["chest_rare", Vector2i(246, 20)], ["chest_rare", Vector2i(248, 182)],
	["chest_common", Vector2i(28, 17)],
]
## item id, count, tile.
var pickups: Array = [
	["wood", 5, Vector2i(30, 60)], ["wood", 5, Vector2i(55, 70)], ["stone", 4, Vector2i(18, 120)],
	["herb", 3, Vector2i(40, 130)], ["stone", 6, Vector2i(60, 160)], ["wood", 8, Vector2i(120, 30)],
	["herb", 4, Vector2i(170, 40)], ["wood", 6, Vector2i(190, 20)], ["stone", 5, Vector2i(140, 60)],
	["iron_ore", 4, Vector2i(220, 70)], ["iron_ore", 5, Vector2i(245, 110)], ["iron_ore", 3, Vector2i(200, 160)],
	["herb", 3, Vector2i(120, 170)], ["wood", 5, Vector2i(80, 150)],
]
## Rock clusters (wall tiles): center tile, radius.
var rocks: Array = [
	[Vector2i(12, 70), 2], [Vector2i(48, 120), 2], [Vector2i(35, 160), 1], [Vector2i(58, 90), 1],
	[Vector2i(200, 50), 2], [Vector2i(230, 130), 2], [Vector2i(215, 160), 1], [Vector2i(250, 80), 1],
	[Vector2i(130, 20), 1], [Vector2i(175, 15), 2], [Vector2i(110, 150), 1], [Vector2i(150, 175), 2],
]

var tiles := PackedInt32Array()
## Objects: {"type", "tile" or "pos", ...}.
var objects: Array[Dictionary] = []
var markers: Array[MapMarkerData] = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 5005
	_lay_out_world()
	DirAccess.make_dir_recursive_absolute(CHUNK_DIR)
	for cy: int in CHUNKS.y:
		for cx: int in CHUNKS.x:
			_save_scene(_build_chunk(Vector2i(cx, cy)), CHUNK_DIR.path_join("chunk_%d_%d.tscn" % [cx, cy]))
	_save_resource(_build_map_data(), MAP_PATH)
	_save_scene(_build_grotto(), GROTTO_PATH)
	_save_scene(_build_overworld(), OVERWORLD_PATH)
	get_tree().quit(0)


# --- Layout -----------------------------------------------------------------

func _lay_out_world() -> void:
	tiles.resize(SIZE.x * SIZE.y)
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			_put(x, y, FLOWERS if rng.randf() < 0.05 else GRASS)
	# Lake: deep middle, shallow ring, sand shore.
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var d: float = ((Vector2(x, y) - LAKE_CENTER) / LAKE_RADIUS).length()
			if d < 0.5:
				_put(x, y, DEEP)
			elif d < 1.0:
				_put(x, y, WATER)
			elif d < 1.15:
				_put(x, y, SAND)
	# Paths: town crossroads, east to the lake, north and west to the farm.
	_fill(Vector2i(40, 100), Vector2i(100, 2), PATH)
	_fill(Vector2i(96, 22), Vector2i(2, 150), PATH)
	_fill(Vector2i(29, 22), Vector2i(69, 2), PATH)
	_fill(Vector2i(138, 100), Vector2i(2, 31), PATH)
	# Dock into the lake with the fishing spot at its end.
	_fill(Vector2i(138, 135), Vector2i(12, 2), FLOOR)
	for rock: Array in rocks:
		_blob(rock[0], rock[1], WALL)
	for building: Array in buildings:
		_lay_building(building)
	for npc: Array in outdoor_npcs:
		objects.append({"type": "npc", "id": npc[0], "pos": _center(npc[1])})
	for entry: Array in spawners:
		objects.append({"type": "spawner", "enemy": entry[0], "pos": _center(entry[1])})
	for entry: Array in chests:
		objects.append({"type": "chest", "loot": entry[0], "pos": _center(entry[1])})
	for entry: Array in pickups:
		objects.append({"type": "pickup", "item": entry[0], "count": entry[1], "pos": _center(entry[2])})
	objects.append({"type": "whirlpool", "pos": _center(Vector2i(LAKE_CENTER))})
	objects.append({"type": "activity", "id": "fishing", "pos": _center(Vector2i(149, 135))})
	# Borders.
	for x: int in SIZE.x:
		_put(x, 0, WALL)
		_put(x, SIZE.y - 1, WALL)
	for y: int in SIZE.y:
		_put(0, y, WALL)
		_put(SIZE.x - 1, y, WALL)

	markers.append(MapMarkerData.create(&"town", MapMarkerData.Kind.TOWN, "Town and base door", _center(Vector2i(92, 96))))
	markers.append(MapMarkerData.create(&"whirlpool", MapMarkerData.Kind.WHIRLPOOL, "Whirlpool", _center(Vector2i(LAKE_CENTER))))
	markers.append(MapMarkerData.create(&"fishing_dock", MapMarkerData.Kind.ACTIVITY, "Fishing", _center(Vector2i(149, 135)), &"fishing"))
	markers.append(MapMarkerData.create(&"farm", MapMarkerData.Kind.DELIVERY, "Farm", _center(Vector2i(29, 24))))
	for npc: Array in outdoor_npcs:
		markers.append(MapMarkerData.create(StringName("npc_" + npc[0]), MapMarkerData.Kind.NPC, _npc_name(npc[0]), _center(npc[1]), StringName(npc[0])))
	var west := MapMarkerData.create(&"west_woods", MapMarkerData.Kind.ENEMY_AREA, "Western woods", _center(Vector2i(32, 120)))
	west.enemy_ids = [&"brute_t1", &"runner_t1"]
	markers.append(west)
	var east := MapMarkerData.create(&"east_road", MapMarkerData.Kind.ENEMY_AREA, "East road", _center(Vector2i(222, 100)))
	east.enemy_ids = [&"shooter_t2", &"tank_t2", &"brute_t2", &"runner_t2"]
	markers.append(east)


func _lay_building(building: Array) -> void:
	var top_left: Vector2i = building[2]
	var size: Vector2i = building[3]
	for y: int in size.y:
		for x: int in size.x:
			var edge: bool = x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1
			_put(top_left.x + x, top_left.y + y, WALL if edge else FLOOR)
	@warning_ignore("integer_division")
	var door_x: int = top_left.x + size.x / 2 - 1
	_put(door_x, top_left.y + size.y - 1, FLOOR)
	_put(door_x + 1, top_left.y + size.y - 1, FLOOR)
	# A path tile in front of the door.
	_put(door_x, top_left.y + size.y, PATH)
	_put(door_x + 1, top_left.y + size.y, PATH)
	objects.append({"type": "building", "id": building[0], "label": building[1], "tile": top_left, "size": size, "roof": building[4]})
	var inside := Vector2(top_left.x + size.x * 0.5, top_left.y + 3.0) * TILE
	if building[5] != "":
		objects.append({"type": "npc", "id": building[5], "pos": inside})
		var kind: MapMarkerData.Kind = MapMarkerData.Kind.SHOP if building[6] != "" else MapMarkerData.Kind.NPC
		markers.append(MapMarkerData.create(StringName("npc_" + building[5]), MapMarkerData.Kind.NPC, _npc_name(building[5]), inside, StringName(building[5])))
		if kind == MapMarkerData.Kind.SHOP:
			markers.append(MapMarkerData.create(StringName("shop_" + building[6]), kind, building[1], inside + Vector2(0, 16), StringName(building[6])))


func _npc_name(npc_id: String) -> String:
	var npc: NpcData = load("res://data/npcs/%s.tres" % npc_id)
	return npc.display_name if npc != null else npc_id


func _put(x: int, y: int, tile: int) -> void:
	if x >= 0 and y >= 0 and x < SIZE.x and y < SIZE.y:
		tiles[y * SIZE.x + x] = tile


func _tile_at(x: int, y: int) -> int:
	return tiles[y * SIZE.x + x]


func _fill(top_left: Vector2i, size: Vector2i, tile: int) -> void:
	for y: int in size.y:
		for x: int in size.x:
			_put(top_left.x + x, top_left.y + y, tile)


func _blob(center: Vector2i, radius: int, tile: int) -> void:
	for y: int in range(-radius, radius + 1):
		for x: int in range(-radius, radius + 1):
			if Vector2(x, y).length() <= radius + 0.3:
				_put(center.x + x, center.y + y, tile)


func _center(tile: Vector2i) -> Vector2:
	return Vector2(tile.x * TILE + TILE * 0.5, tile.y * TILE + TILE * 0.5)


# --- Chunks -----------------------------------------------------------------

func _build_chunk(coord: Vector2i) -> Node2D:
	var root := Node2D.new()
	root.name = "Chunk_%d_%d" % [coord.x, coord.y]
	var origin_tile: Vector2i = coord * CHUNK
	var origin := Vector2(origin_tile * TILE)
	var ground := _ground_layer(root)
	for y: int in CHUNK:
		for x: int in CHUNK:
			ground.set_cell(Vector2i(x, y), SOURCE_ID, Vector2i(_tile_at(origin_tile.x + x, origin_tile.y + y), 0))
	var chunk_rect := Rect2(origin, Vector2(CHUNK, CHUNK) * TILE)
	var counts: Dictionary[String, int] = {}
	for object: Dictionary in objects:
		var pos: Vector2 = Vector2(object["tile"] * TILE) if object.has("tile") else object["pos"]
		if not chunk_rect.has_point(pos):
			continue
		var node: Node2D = _make_object(object)
		if node == null:
			continue
		var type: String = object["type"]
		counts[type] = counts.get(type, 0) + 1
		node.name = "%s_%d" % [type.capitalize().replace(" ", ""), counts[type]]
		if node.get(&"persist_id") != null:
			node.set(&"persist_id", String(node.name))
		node.position = pos - origin
		_add(root, node)
	return root


func _make_object(object: Dictionary) -> Node2D:
	match object["type"]:
		"building":
			var building := Node2D.new()
			building.set_script(load("res://scenes/world/building.gd"))
			var size: Vector2i = object["size"]
			building.set(&"footprint", Rect2(Vector2.ZERO, Vector2(size * TILE)))
			building.set(&"interior", Rect2(Vector2(TILE, TILE), Vector2((size - Vector2i(2, 2)) * TILE)))
			building.set(&"label_text", object["label"])
			building.set(&"roof_color", object["roof"])
			return building
		"npc":
			var npc: Node2D = _instance("res://scenes/npc/npc.tscn")
			npc.set(&"data", load("res://data/npcs/%s.tres" % object["id"]))
			return npc
		"spawner":
			var spawner := Marker2D.new()
			spawner.set_script(load("res://scenes/enemies/enemy_spawner.gd"))
			spawner.set(&"enemy_data", load("res://data/enemies/%s.tres" % object["enemy"]))
			spawner.set(&"respawn_delay", 30.0)
			return spawner
		"chest":
			var chest: Node2D = _instance("res://scenes/world/chest.tscn")
			chest.set(&"loot_table", load("res://data/loot_tables/%s.tres" % object["loot"]))
			return chest
		"pickup":
			var pickup: Node2D = _instance("res://scenes/items/pickup.tscn")
			pickup.set(&"item_id", StringName(object["item"]))
			pickup.set(&"count", object["count"])
			return pickup
		"whirlpool":
			var whirlpool: Node2D = _instance("res://scenes/world/whirlpool.tscn")
			whirlpool.set(&"level_scene", GROTTO_PATH)
			return whirlpool
		"activity":
			var spot: Node2D = _instance("res://scenes/world/activity_spot.tscn")
			spot.set(&"activity_id", StringName(object["id"]))
			return spot
	return null


func _ground_layer(root: Node) -> TileMapLayer:
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = load(TILESET_PATH)
	ground.add_to_group(&"terrain", true)
	# Behind every object, also those of neighboring chunks drawn later.
	ground.z_index = -10
	_add(root, ground)
	return ground


func _instance(path: String) -> Node:
	return (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)


func _add(parent: Node, child: Node) -> void:
	parent.add_child(child)
	var owner_node: Node = parent if parent.owner == null else parent.owner
	# Only the node itself: children that scripts build in _init must not be saved into the scene.
	child.owner = owner_node


# --- Map --------------------------------------------------------------------

func _build_map_data() -> WorldMapData:
	var image := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			image.set_pixel(x, y, TILE_COLORS[_tile_at(x, y)])
	for object: Dictionary in objects:
		if object["type"] != "building":
			continue
		var top_left: Vector2i = object["tile"]
		var size: Vector2i = object["size"]
		image.fill_rect(Rect2i(top_left, size), object["roof"])
	var map := WorldMapData.new()
	map.id = &"overworld"
	map.size_pixels = Vector2(SIZE * TILE)
	var texture := PortableCompressedTexture2D.new()
	# Keeps the PNG/WebP data so it is saved inside the .tres (the headless renderer keeps no texture).
	texture.keep_compressed_buffer = true
	texture.create_from_image(image, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	map.texture = texture
	map.markers = markers
	return map


# --- Underwater level -------------------------------------------------------

func _build_grotto() -> Node2D:
	var root := Node2D.new()
	root.name = "SunkenGrotto"
	root.set_script(load("res://scenes/world/underwater/underwater_level.gd"))
	root.set(&"level_id", &"sunken_grotto")
	var tint := CanvasModulate.new()
	tint.name = "Tint"
	tint.color = Color(0.62, 0.8, 1.0)
	_add(root, tint)
	var ground := _ground_layer(root)
	var size := Vector2i(48, 32)
	var grotto_rng := RandomNumberGenerator.new()
	grotto_rng.seed = 77
	for y: int in size.y:
		for x: int in size.x:
			var tile: int = SEABED if grotto_rng.randf() > 0.06 else SAND
			if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1:
				tile = WALL
			ground.set_cell(Vector2i(x, y), SOURCE_ID, Vector2i(tile, 0))
	for pillar: Vector2i in [Vector2i(14, 8), Vector2i(14, 24), Vector2i(27, 15), Vector2i(36, 6), Vector2i(36, 26)]:
		for y: int in range(-1, 2):
			for x: int in range(-1, 2):
				ground.set_cell(pillar + Vector2i(x, y), SOURCE_ID, Vector2i(WALL, 0))
	var entry := Marker2D.new()
	entry.name = "Entry"
	entry.position = _center(Vector2i(5, 16))
	_add(root, entry)
	var exit: Node2D = _instance("res://scenes/world/level_exit.tscn")
	exit.name = "Exit"
	exit.position = _center(Vector2i(3, 13))
	_add(root, exit)
	var entities := Node2D.new()
	entities.name = "Entities"
	_add(root, entities)
	var sea_spawners: Array = [
		["crab_t1", Vector2i(20, 8)], ["eel_t1", Vector2i(30, 21)], ["puffer_t1", Vector2i(38, 11)],
		["crab_t2", Vector2i(41, 25)], ["eel_t2", Vector2i(22, 27)], ["puffer_t2", Vector2i(44, 16)],
	]
	for i: int in sea_spawners.size():
		var spawner: Node2D = _make_object({"type": "spawner", "enemy": sea_spawners[i][0]})
		spawner.name = "Spawner_%d" % (i + 1)
		spawner.set(&"respawn_delay", 20.0)
		spawner.position = _center(sea_spawners[i][1])
		_add(entities, spawner)
	var sunken_chests: Array[Vector2i] = [Vector2i(45, 3), Vector2i(45, 28)]
	for i: int in sunken_chests.size():
		var chest: Node2D = _make_object({"type": "chest", "loot": "chest_sunken"})
		chest.name = "Chest_%d" % (i + 1)
		chest.position = _center(sunken_chests[i])
		_add(entities, chest)
	var sea_pickups: Array = [["coral", 2, Vector2i(10, 22)], ["pearl", 1, Vector2i(27, 19)], ["sea_glass", 3, Vector2i(32, 4)], ["coral", 2, Vector2i(40, 20)]]
	for i: int in sea_pickups.size():
		var pickup: Node2D = _make_object({"type": "pickup", "item": sea_pickups[i][0], "count": sea_pickups[i][1]})
		pickup.name = "Pickup_%d" % (i + 1)
		pickup.position = _center(sea_pickups[i][2])
		_add(entities, pickup)
	return root


# --- Overworld --------------------------------------------------------------

func _build_overworld() -> Node2D:
	var root := Node2D.new()
	root.name = "Overworld"
	root.set_script(load("res://scenes/world/overworld.gd"))
	root.set(&"world_map", load(MAP_PATH))
	var world := Node2D.new()
	world.name = "World"
	_add(root, world)
	var chunks := Node2D.new()
	chunks.name = "Chunks"
	chunks.set_script(load("res://scenes/world/chunk_manager.gd"))
	chunks.set(&"world_chunks", CHUNKS)
	chunks.set(&"chunk_tiles", CHUNK)
	_add(world, chunks)
	var entities := Node2D.new()
	entities.name = "Entities"
	_add(world, entities)
	var spawn := Marker2D.new()
	spawn.name = "PlayerSpawn"
	spawn.position = _center(SPAWN)
	spawn.add_to_group(&"player_spawn", true)
	_add(entities, spawn)
	var player: Node2D = _instance("res://scenes/player/player.tscn")
	player.name = "Player"
	player.position = _center(SPAWN)
	_add(entities, player)
	var arrival := Marker2D.new()
	arrival.name = "ArrivalBaseEntrance"
	arrival.position = _center(BASE_ENTRANCE + Vector2i(0, 2))
	arrival.set_meta(&"arrival_id", &"base_entrance")
	arrival.add_to_group(&"arrivals", true)
	_add(entities, arrival)
	var door := Area2D.new()
	door.name = "BaseEntrance"
	door.set_script(load("res://scenes/base/travel_door.gd"))
	door.position = _center(BASE_ENTRANCE)
	door.collision_layer = 1 << 8
	door.collision_mask = 0
	door.monitoring = false
	door.set(&"target_scene", "res://scenes/base/base.tscn")
	door.set(&"arrival_id", &"gate")
	door.set(&"prompt_text", "Go home to your base")
	door.set(&"size", Vector2(24, 16))
	door.set(&"color", Color("4f6fb0"))
	_add(entities, door)
	var door_shape := CollisionShape2D.new()
	door_shape.name = "CollisionShape2D"
	var door_rect := RectangleShape2D.new()
	door_rect.size = Vector2(24, 16)
	door_shape.shape = door_rect
	_add(door, door_shape)
	var levels := Node2D.new()
	levels.name = "Levels"
	_add(root, levels)
	for ui_path: String in ["res://scenes/ui/hud.tscn", "res://scenes/ui/inventory_screen.tscn", "res://scenes/ui/pause_menu.tscn"]:
		_add(root, _instance(ui_path))
	var named_scripts: Array = [
		["DialogueBox", CanvasLayer.new(), "res://scenes/ui/dialogue_box.gd"],
		["ShopScreen", CanvasLayer.new(), "res://scenes/ui/shop_screen.gd"],
		["MapScreen", CanvasLayer.new(), "res://scenes/ui/map_screen.gd"],
		["MinigameHost", Node.new(), "res://scenes/minigames/minigame_host.gd"],
		["ScreenFade", CanvasLayer.new(), "res://scenes/ui/screen_fade.gd"],
		["LevelSwitcher", Node.new(), "res://scenes/world/level_switcher.gd"],
	]
	var made: Dictionary[String, Node] = {}
	for entry: Array in named_scripts:
		var node: Node = entry[1]
		node.name = entry[0]
		node.set_script(load(entry[2]))
		_add(root, node)
		made[entry[0]] = node
	var forager := Node.new()
	forager.name = "ForageSpawner"
	forager.set_script(load("res://scenes/world/forage_spawner.gd"))
	_add(root, forager)
	forager.set(&"entities", entities)
	var switcher: Node = made["LevelSwitcher"]
	switcher.set(&"world", world)
	switcher.set(&"world_entities", entities)
	switcher.set(&"level_parent", levels)
	switcher.set(&"fade", made["ScreenFade"])
	return root


func _save_scene(root: Node, path: String) -> void:
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print("%s: %s" % [path, error_string(err)])
	root.free()


func _save_resource(resource: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	print("%s: %s" % [path, error_string(ResourceSaver.save(resource, path))])
