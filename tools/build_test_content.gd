extends SceneTree
## Builds resources that are tedious to write by hand from the placeholder PNGs:
##   assets/sprites/player_frames.tres  (SpriteFrames for the player)
##   assets/tilesets/terrain_tileset.tres  (TileSet with collision and the is_water / is_deep custom data)
##   scenes/world/test_map.tscn  (60x40 test map with grass, walls and a lake)
## Run after generate_placeholder_art.gd and an import:
##   godot --headless --path . --script res://tools/build_test_content.gd

const PLAYER_SHEET := "res://assets/sprites/player.png"
const TERRAIN_SHEET := "res://assets/tilesets/terrain.png"
const FRAMES_PATH := "res://assets/sprites/player_frames.tres"
const TILESET_PATH := "res://assets/tilesets/terrain_tileset.tres"
const MAP_PATH := "res://scenes/world/test_map.tscn"

const FRAME_SIZE := Vector2i(16, 24)
const ANIMATIONS: Array[String] = ["idle", "walk", "sprint", "dash", "swim"]
const FACINGS: Array[String] = ["down", "up", "left", "right"]
const FRAME_COUNTS: Dictionary[String, int] = {"idle": 2, "walk": 4, "sprint": 4, "dash": 2, "swim": 2}
const FPS: Dictionary[String, float] = {"idle": 2.0, "walk": 8.0, "sprint": 12.0, "dash": 16.0, "swim": 4.0}

# Atlas coordinates in terrain.png (same order as generate_placeholder_art.gd).
const GRASS := Vector2i(0, 0)
const GRASS_FLOWERS := Vector2i(1, 0)
const WALL := Vector2i(2, 0)
const WATER := Vector2i(3, 0)
const SAND := Vector2i(4, 0)
const FLOOR := Vector2i(5, 0)
const DEEP_WATER := Vector2i(6, 0)
const SEABED := Vector2i(7, 0)
const PATH := Vector2i(8, 0)

const MAP_SIZE := Vector2i(60, 40)
## item id, count. Placed in two rows south of the spawn point, west of the long wall.
const DEMO_PICKUPS: Array = [
	["wood", 150], ["arrow", 6000], ["iron_ore", 12], ["stone", 20], ["herb", 9],
	["iron_sword", 1], ["wooden_bow", 1], ["iron_helmet", 1], ["leather_chest", 1],
	["leather_legs", 1], ["leather_boots", 1], ["lucky_charm", 1], ["gold_nugget", 2], ["old_map", 1],
]
const TERRAIN_SOURCE_ID: int = 0
const WORLD_LAYER_BIT: int = 1  # collision layer 1, "world"


func _initialize() -> void:
	_build_frames()
	_build_tileset()
	_build_map()
	quit(0)


func _build_frames() -> void:
	var sheet: Texture2D = load(PLAYER_SHEET)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for a: int in ANIMATIONS.size():
		for f: int in FACINGS.size():
			var anim_name := StringName("%s_%s" % [ANIMATIONS[a], FACINGS[f]])
			frames.add_animation(anim_name)
			frames.set_animation_speed(anim_name, FPS[ANIMATIONS[a]])
			frames.set_animation_loop(anim_name, true)
			for i: int in FRAME_COUNTS[ANIMATIONS[a]]:
				var atlas := AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2(i * FRAME_SIZE.x, (a * FACINGS.size() + f) * FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y)
				frames.add_frame(anim_name, atlas)
	print("%s: %s" % [FRAMES_PATH, error_string(ResourceSaver.save(frames, FRAMES_PATH))])


func _build_tileset() -> void:
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(16, 16)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, WORLD_LAYER_BIT)
	tileset.set_physics_layer_collision_mask(0, 0)
	tileset.add_custom_data_layer()
	tileset.set_custom_data_layer_name(0, "is_water")
	tileset.set_custom_data_layer_type(0, TYPE_BOOL)
	# Deep water: whirlpools may only be placed there (phase 5).
	tileset.add_custom_data_layer()
	tileset.set_custom_data_layer_name(1, "is_deep")
	tileset.set_custom_data_layer_type(1, TYPE_BOOL)

	var source := TileSetAtlasSource.new()
	source.texture = load(TERRAIN_SHEET)
	source.texture_region_size = Vector2i(16, 16)
	tileset.add_source(source, TERRAIN_SOURCE_ID)
	for coords: Vector2i in [GRASS, GRASS_FLOWERS, WALL, WATER, SAND, FLOOR, DEEP_WATER, SEABED, PATH]:
		source.create_tile(coords)
	var wall_data: TileData = source.get_tile_data(WALL, 0)
	wall_data.add_collision_polygon(0)
	wall_data.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]))
	source.get_tile_data(WATER, 0).set_custom_data("is_water", true)
	source.get_tile_data(DEEP_WATER, 0).set_custom_data("is_water", true)
	source.get_tile_data(DEEP_WATER, 0).set_custom_data("is_deep", true)
	print("%s: %s" % [TILESET_PATH, error_string(ResourceSaver.save(tileset, TILESET_PATH))])


func _build_map() -> void:
	var root := Node2D.new()
	root.name = "TestMap"
	root.set_script(load("res://scenes/world/test_map.gd"))

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = load(TILESET_PATH)
	ground.add_to_group(&"terrain", true)
	root.add_child(ground)
	ground.owner = root

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var lake_center := Vector2(42.0, 20.0)
	var lake_radius := Vector2(11.0, 8.0)
	for y: int in MAP_SIZE.y:
		for x: int in MAP_SIZE.x:
			var cell := Vector2i(x, y)
			var tile: Vector2i = GRASS_FLOWERS if rng.randf() < 0.06 else GRASS
			var d: float = ((Vector2(x, y) - lake_center) / lake_radius).length()
			if d < 1.0:
				tile = WATER
			elif d < 1.2:
				tile = SAND
			if x == 0 or y == 0 or x == MAP_SIZE.x - 1 or y == MAP_SIZE.y - 1:
				tile = WALL
			ground.set_cell(cell, TERRAIN_SOURCE_ID, tile)

	# A wall across the left part of the map with a 1-tile gap (dash test) and a 3-tile gap.
	for y: int in range(1, MAP_SIZE.y - 1):
		if y == 12 or (y >= 26 and y <= 28):
			continue
		ground.set_cell(Vector2i(20, y), TERRAIN_SOURCE_ID, WALL)
	# A small room with a 1-tile door.
	for x: int in range(5, 13):
		ground.set_cell(Vector2i(x, 28), TERRAIN_SOURCE_ID, WALL)
		ground.set_cell(Vector2i(x, 34), TERRAIN_SOURCE_ID, WALL)
	for y: int in range(28, 35):
		ground.set_cell(Vector2i(5, y), TERRAIN_SOURCE_ID, WALL)
		if y != 31:
			ground.set_cell(Vector2i(12, y), TERRAIN_SOURCE_ID, WALL)

	var player: Node2D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = Vector2(10 * 16 + 8, 10 * 16 + 8)
	root.add_child(player)
	player.owner = root

	var hud: Node = (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	hud.name = "HUD"
	root.add_child(hud)
	hud.owner = root

	for ui_path: String in ["res://scenes/ui/inventory_screen.tscn", "res://scenes/ui/pause_menu.tscn"]:
		var ui: Node = (load(ui_path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		root.add_child(ui)
		ui.owner = root

	# Phase 2 demo pickups in two rows south of the spawn point.
	var pickups := Node2D.new()
	pickups.name = "Pickups"
	root.add_child(pickups)
	pickups.owner = root
	var pickup_scene: PackedScene = load("res://scenes/items/pickup.tscn")
	for i: int in DEMO_PICKUPS.size():
		var pickup: Node2D = pickup_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		pickup.name = "Pickup_%s" % DEMO_PICKUPS[i][0]
		pickup.set(&"item_id", StringName(DEMO_PICKUPS[i][0]))
		pickup.set(&"count", DEMO_PICKUPS[i][1])
		@warning_ignore("integer_division")
		pickup.position = Vector2((3 + (i % 7) * 2) * 16 + 8, (15 + (i / 7) * 3) * 16 + 8)
		pickups.add_child(pickup)
		pickup.owner = root

	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, MAP_PATH)
	print("%s: %s" % [MAP_PATH, error_string(err)])
	root.free()
