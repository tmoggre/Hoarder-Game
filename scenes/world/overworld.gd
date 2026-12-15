class_name Overworld
extends Node2D
## The open world (docs/BUILD_GUIDE.md phase 5). Streams chunks through its ChunkManager, binds the
## HUD and menus to the local player, reveals the map around players and saves what was discovered.
## Players live under World/Entities; sublevels (underwater) are added under Levels by the LevelSwitcher.

@export var world_map: WorldMapData
## Pixels around each player revealed on the map.
@export var reveal_radius: float = 176.0
@export var discovery_cell_tiles: int = 4
## Money put in an empty wallet at the start (loading a save replaces it). 0 in the real game.
@export var starting_money: int = 100
## The base scene, loaded by the base entrance and when a player respawns (locked decision "Death").
@export_file("*.tscn") var base_scene: String = "res://scenes/base/base.tscn"
## Arrival point in the base for respawned players.
@export var respawn_arrival: StringName = &"respawn"

var discovery: DiscoveryMap

@onready var world: Node2D = $World
@onready var chunks: ChunkManager = $World/Chunks
@onready var entities: Node2D = $World/Entities
@onready var hud: Hud = $HUD
@onready var inventory_screen: InventoryScreen = $InventoryScreen
@onready var map_screen: MapScreen = $MapScreen
@onready var level_switcher: LevelSwitcher = $LevelSwitcher
@onready var minigame_host: MinigameHost = $MinigameHost


func _enter_tree() -> void:
	# Faction territory follows the overworld's regions while it is loaded (phase 7).
	FactionManager.use_regions = true


func _exit_tree() -> void:
	FactionManager.use_regions = false


func _ready() -> void:
	add_to_group(&"world_map")
	add_to_group(SaveManager.WORLD_GROUP)
	add_to_group(BaseScene.GROUP_GAME_SCENES)
	add_to_group(Player.RESPAWN_HANDLER_GROUP)
	var bounds: Rect2i = camera_bounds()
	var cell_pixels: float = float(discovery_cell_tiles * chunks.tile_size)
	discovery = DiscoveryMap.new(Vector2i((Vector2(bounds.size) / cell_pixels).ceil()), cell_pixels)
	level_switcher.world_camera_bounds = bounds
	minigame_host.world_map = world_map
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null:
			continue
		player.set_camera_limits(bounds)
		# Single local HUD for now; split-screen co-op will give each local player its own.
		if hud.player == null:
			hud.bind_player(player)
			hud.bind_world(world_map, discovery)
			inventory_screen.bind_player(player)
			map_screen.setup(world_map, discovery, player)
	reveal()
	if not SaveManager.arrive():
		BaseScene.give_starting_money(starting_money)


## Players who died here wake up in the base. Death bags stay in the overworld (and come up
## from an underwater level first).
func on_player_respawned(_player: Player) -> void:
	if SaveManager.is_traveling() or base_scene == "" or not ResourceLoader.exists(base_scene):
		return
	if level_switcher.in_level():
		level_switcher.exit_level(false)
	Events.message_posted.emit("You wake up in your base.")
	SaveManager.travel_to(base_scene, respawn_arrival)


func camera_bounds() -> Rect2i:
	return Rect2i(chunks.world_rect())


func _physics_process(_delta: float) -> void:
	reveal()


## Reveals the map around every player in the overworld.
func reveal() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.in_sublevel:
			discovery.reveal(player.global_position, reveal_radius)


func save_key() -> String:
	return "discovery"


func to_save_dict() -> Dictionary:
	return discovery.to_save_dict()


func load_save_dict(data: Dictionary) -> void:
	discovery.load_save_dict(data)
