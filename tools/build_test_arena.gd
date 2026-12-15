extends SceneTree
## Builds scenes/world/test_arena.tscn: a walled arena with one EnemySpawner per enemy type
## (columns: brute, runner, shooter, tank) and tier (rows: tier 1 nearest the spawn point,
## tier 3 farthest), a pond, and combat gear to pick up next to the spawn point.
## Run after build_combat_content.gd:
##   godot --headless --path . --script res://tools/build_test_arena.gd
## Re-running overwrites the arena, so hand edits made in the editor are lost.

const TILESET_PATH := "res://assets/tilesets/terrain_tileset.tres"
const ARENA_PATH := "res://scenes/world/test_arena.tscn"
const GRASS := Vector2i(0, 0)
const GRASS_FLOWERS := Vector2i(1, 0)
const WALL := Vector2i(2, 0)
const WATER := Vector2i(3, 0)
const SAND := Vector2i(4, 0)
const SOURCE_ID: int = 0

const MAP_SIZE := Vector2i(64, 48)
const TYPES: Array[String] = ["brute", "runner", "shooter", "tank"]
const TYPE_COLUMNS: Array[int] = [10, 24, 38, 52]
## Tile row of tiers 1, 2 and 3.
const TIER_ROWS: Array[int] = [31, 19, 7]
## Horizontal walls between the tiers, with gaps at each column.
const DIVIDER_ROWS: Array[int] = [25, 13]
const SPAWN := Vector2i(31, 42)
const GEAR: Array = [
	["iron_sword", 1], ["wooden_bow", 1], ["arrow", 300], ["health_potion", 5],
	["lucky_charm", 1], ["vampire_fang", 1], ["ember_anklet", 1], ["swim_fins", 1],
	["quiver_clasp", 1], ["thorn_bracelet", 1], ["iron_helmet", 1], ["leather_chest", 1],
]


func _initialize() -> void:
	var root := Node2D.new()
	root.name = "TestArena"
	root.set_script(load("res://scenes/world/test_map.gd"))

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = load(TILESET_PATH)
	ground.add_to_group(&"terrain", true)
	root.add_child(ground)
	ground.owner = root

	var rng := RandomNumberGenerator.new()
	rng.seed = 3003
	var pond_center := Vector2(55.0, 41.0)
	var pond_radius := Vector2(5.0, 3.5)
	for y: int in MAP_SIZE.y:
		for x: int in MAP_SIZE.x:
			var tile: Vector2i = GRASS_FLOWERS if rng.randf() < 0.05 else GRASS
			var d: float = ((Vector2(x, y) - pond_center) / pond_radius).length()
			if d < 1.0:
				tile = WATER
			elif d < 1.3:
				tile = SAND
			if x == 0 or y == 0 or x == MAP_SIZE.x - 1 or y == MAP_SIZE.y - 1:
				tile = WALL
			ground.set_cell(Vector2i(x, y), SOURCE_ID, tile)
	for wall_y: int in DIVIDER_ROWS:
		for x: int in range(1, MAP_SIZE.x - 1):
			var in_gap: bool = false
			for column: int in TYPE_COLUMNS:
				if absi(x - column) <= 2:
					in_gap = true
			if not in_gap:
				ground.set_cell(Vector2i(x, wall_y), SOURCE_ID, WALL)

	var spawn_marker := Marker2D.new()
	spawn_marker.name = "PlayerSpawn"
	spawn_marker.position = _cell_center(SPAWN)
	spawn_marker.add_to_group(&"player_spawn", true)
	root.add_child(spawn_marker)
	spawn_marker.owner = root

	var spawners := Node2D.new()
	spawners.name = "Spawners"
	root.add_child(spawners)
	spawners.owner = root
	var spawner_script: Script = load("res://scenes/enemies/enemy_spawner.gd")
	for t: int in TYPES.size():
		for tier: int in range(1, 4):
			var spawner := Marker2D.new()
			spawner.set_script(spawner_script)
			spawner.name = "%s_t%d" % [TYPES[t].capitalize(), tier]
			spawner.set(&"enemy_data", load("res://data/enemies/%s_t%d.tres" % [TYPES[t], tier]))
			spawner.position = _cell_center(Vector2i(TYPE_COLUMNS[t], TIER_ROWS[tier - 1]))
			spawners.add_child(spawner)
			spawner.owner = root

	var player: Node2D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = _cell_center(SPAWN)
	root.add_child(player)
	player.owner = root

	for ui_path: String in ["res://scenes/ui/hud.tscn", "res://scenes/ui/inventory_screen.tscn", "res://scenes/ui/pause_menu.tscn"]:
		var ui: Node = (load(ui_path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		root.add_child(ui)
		ui.owner = root

	var pickups := Node2D.new()
	pickups.name = "Pickups"
	root.add_child(pickups)
	pickups.owner = root
	var pickup_scene: PackedScene = load("res://scenes/items/pickup.tscn")
	for i: int in GEAR.size():
		var pickup: Node2D = pickup_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		pickup.name = "Pickup_%s" % GEAR[i][0]
		pickup.set(&"item_id", StringName(GEAR[i][0]))
		pickup.set(&"count", GEAR[i][1])
		@warning_ignore("integer_division")
		pickup.position = _cell_center(Vector2i(SPAWN.x - 11 + (i % 6) * 2, SPAWN.y - 1 + (i / 6) * 2))
		pickups.add_child(pickup)
		pickup.owner = root

	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, ARENA_PATH)
	print("%s: %s" % [ARENA_PATH, error_string(err)])
	root.free()
	quit(0)


func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 16 + 8, cell.y * 16 + 8)
