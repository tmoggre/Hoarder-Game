class_name WorldMapView
extends Control
## Draws a WorldMapData: the overview image under fog of war (DiscoveryMap), markers for shops,
## towns, whirlpools and activities in discovered areas, active quest targets (the NPC to return to,
## areas with enemies to defeat), death bags and players. With `follow_player` it shows the area
## around the player at `tiles_per_pixel` (the minimap); otherwise the whole map fits the control.

const MARKER_COLORS: Dictionary[int, Color] = {
	MapMarkerData.Kind.TOWN: Color("f2e6c9"),
	MapMarkerData.Kind.SHOP: Color("f2c23d"),
	MapMarkerData.Kind.NPC: Color("8fd0ff"),
	MapMarkerData.Kind.WHIRLPOOL: Color("3fb7b0"),
	MapMarkerData.Kind.ENEMY_AREA: Color("d0453f"),
	MapMarkerData.Kind.ACTIVITY: Color("b58cff"),
	MapMarkerData.Kind.DELIVERY: Color("f08a2c"),
}
const QUEST_COLOR := Color("ff5ad0")
const PLAYER_COLOR := Color.WHITE
const BAG_COLOR := Color("8c5a36")

var world_map: WorldMapData
var discovery: DiscoveryMap
var player: Player
@export var follow_player: bool = false
## Minimap zoom: world tiles shown per screen pixel.
@export var tiles_per_pixel: float = 1.0
@export var tile_size: float = 16.0
@export var show_labels: bool = false
@export var fog_color: Color = Color(0.06, 0.06, 0.1, 1.0)

var _fog_texture: ImageTexture


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_map: WorldMapData, p_discovery: DiscoveryMap, p_player: Player) -> void:
	world_map = p_map
	if discovery != null and discovery.changed.is_connected(_refresh_fog):
		discovery.changed.disconnect(_refresh_fog)
	discovery = p_discovery
	player = p_player
	if discovery != null:
		discovery.changed.connect(_refresh_fog)
	_refresh_fog()


func _refresh_fog() -> void:
	if discovery == null:
		_fog_texture = null
	else:
		_fog_texture = ImageTexture.create_from_image(discovery.fog_image(fog_color))
	queue_redraw()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## Screen pixels per world pixel.
func map_scale() -> float:
	if world_map == null or world_map.size_pixels.x <= 0.0:
		return 1.0
	if follow_player:
		return 1.0 / (tiles_per_pixel * tile_size)
	return minf(size.x / world_map.size_pixels.x, size.y / world_map.size_pixels.y)


## Where world position `world` is drawn in this control.
func to_screen(world: Vector2) -> Vector2:
	var scale_factor: float = map_scale()
	if follow_player and player != null:
		return size * 0.5 + (world - _player_world_position()) * scale_factor
	var drawn: Vector2 = world_map.size_pixels * scale_factor if world_map != null else Vector2.ZERO
	return (size - drawn) * 0.5 + world * scale_factor


func _player_world_position() -> Vector2:
	return player.level_return_position if player.in_sublevel else player.global_position


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.08, 0.85))
	if world_map == null:
		return
	if player != null and player.in_sublevel:
		draw_string(get_theme_default_font(), Vector2(4, size.y * 0.5), "Underwater", HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
		return
	var scale_factor: float = map_scale()
	var map_rect := Rect2(to_screen(Vector2.ZERO), world_map.size_pixels * scale_factor)
	if world_map.texture != null:
		draw_texture_rect(world_map.texture, map_rect, false)
	if _fog_texture != null:
		draw_texture_rect(_fog_texture, map_rect, false)
	var targets: Dictionary[StringName, bool] = quest_target_markers()
	for marker: MapMarkerData in world_map.markers:
		var point: Vector2 = to_screen(marker.position)
		if not Rect2(Vector2.ZERO, size).grow(4).has_point(point):
			continue
		var is_target: bool = targets.has(marker.id)
		if not is_target and not _is_discovered(marker.position):
			continue
		var color: Color = MARKER_COLORS.get(marker.kind, Color.WHITE)
		if marker.kind == MapMarkerData.Kind.ENEMY_AREA and not is_target:
			continue
		draw_rect(Rect2(point - Vector2(2, 2), Vector2(4, 4)), Color("1b1b2a"))
		draw_rect(Rect2(point - Vector2(1, 1), Vector2(2, 2)), color)
		if is_target:
			draw_arc(point, 4.0, 0.0, TAU, 12, QUEST_COLOR, 1.0)
		if show_labels and marker.label != "":
			draw_string(get_theme_default_font(), point + Vector2(5, 3), marker.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
	for node: Node in get_tree().get_nodes_in_group(DeathBag.GROUP):
		var bag: Node2D = node as Node2D
		if bag != null and bag.is_visible_in_tree():
			var point: Vector2 = to_screen(bag.global_position)
			draw_rect(Rect2(point - Vector2(2, 2), Vector2(4, 4)), BAG_COLOR)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var other: Player = node as Player
		if other != null:
			var point: Vector2 = to_screen(other.level_return_position if other.in_sublevel else other.global_position)
			draw_circle(point, 2.5, Color("1b1b2a"))
			draw_circle(point, 1.5, PLAYER_COLOR)


func _is_discovered(world: Vector2) -> bool:
	return discovery == null or discovery.is_discovered(discovery.cell_of(world))


## Marker ids of active quest targets: the giver of each active quest, and enemy areas with enemies
## that active kill objectives still need.
func quest_target_markers() -> Dictionary[StringName, bool]:
	var result: Dictionary[StringName, bool] = {}
	if world_map == null:
		return result
	var quests: QuestLog = QuestManager.quest_log
	var givers: Dictionary[StringName, bool] = {}
	var wanted: Dictionary[StringName, bool] = {}
	for quest_id: StringName in quests.active_ids():
		var quest: QuestData = quests.get_quest(quest_id)
		givers[quest.giver_npc_id] = true
		for i: int in quest.objectives.size():
			var kill: KillObjective = quest.objectives[i] as KillObjective
			if kill != null and quests.objective_progress(quest_id, i, null) < kill.count:
				for enemy_id: StringName in kill.enemy_ids:
					wanted[enemy_id] = true
	for marker: MapMarkerData in world_map.markers:
		if marker.kind == MapMarkerData.Kind.NPC and givers.has(marker.ref_id):
			result[marker.id] = true
		elif marker.kind == MapMarkerData.Kind.ENEMY_AREA:
			for enemy_id: StringName in marker.enemy_ids:
				if wanted.has(enemy_id):
					result[marker.id] = true
	return result
