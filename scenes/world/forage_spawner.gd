class_name ForageSpawner
extends Node
## Spawns forage pickups around players from the region they stand in (docs/BUILD_GUIDE.md phase 6,
## step 9): every region's `forage_interval` seconds, while fewer than its `forage_max` forage
## pickups lie within `spawn_radius_max` of the player, one more item is rolled from the region's
## forage table and placed on open ground. Regions further from the base have better tables.
## Forage pickups far from every player are removed again.

const GROUP: StringName = &"forage"

@export var regions_path: String = "res://data/regions"
@export var tile_size: int = 16
## Where forage pickups go (the overworld's entities node).
@export var entities: Node2D
@export var spawn_radius_min: float = 72.0
@export var spawn_radius_max: float = 180.0
@export var despawn_distance: float = 640.0
@export var placement_attempts: int = 8
## Collision layers that block placement (walls).
@export_flags_2d_physics var blocking_mask: int = 1

var region_map: RegionMap
var rng := RandomNumberGenerator.new()
var _timers: Dictionary[Node, float] = {}


func _ready() -> void:
	rng.randomize()
	if region_map == null:
		region_map = RegionMap.load_folder(regions_path, tile_size)


func _physics_process(delta: float) -> void:
	if entities == null:
		return
	var players: Array[Player] = _overworld_players()
	for key: Node in _timers.keys():
		if not is_instance_valid(key) or not players.has(key):
			_timers.erase(key)
	for player: Player in players:
		var region: RegionData = region_map.region_at(player.global_position)
		if region == null or region.forage_table == null:
			continue
		var left: float = _timers.get(player, region.forage_interval) - delta
		if left <= 0.0:
			left = region.forage_interval
			if count_near(player.global_position) < region.forage_max:
				spawn_near(player.global_position, region)
		_timers[player] = left
	_despawn_far(players)


## Rolls the region's table once and drops the result on open ground near `center`.
## Returns the pickup, or null if the roll gave nothing or no open spot was found.
func spawn_near(center: Vector2, region: RegionData) -> Pickup:
	var stacks: Array[ItemStack] = region.forage_table.roll(rng)
	if stacks.is_empty():
		return null
	var at: Vector2 = Vector2.INF
	for attempt: int in placement_attempts:
		var candidate: Vector2 = center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(spawn_radius_min, spawn_radius_max)
		if is_open_ground(candidate) and region_map.region_at(candidate) == region:
			at = candidate
			break
	if at == Vector2.INF:
		return null
	var pickup: Pickup = Pickup.spawn(entities, stacks[0].item_id, stacks[0].count, at, 0.0)
	pickup.add_to_group(GROUP)
	return pickup


func is_open_ground(world_position: Vector2) -> bool:
	if TerrainQuery.is_water_at(get_tree(), world_position):
		return false
	var space: PhysicsDirectSpaceState2D = entities.get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.position = world_position
	query.collision_mask = blocking_mask
	query.collide_with_areas = false
	return space.intersect_point(query, 1).is_empty()


func count_near(center: Vector2) -> int:
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var pickup: Node2D = node as Node2D
		if pickup != null and not pickup.is_queued_for_deletion() and pickup.global_position.distance_to(center) <= spawn_radius_max:
			count += 1
	return count


func _despawn_far(players: Array[Player]) -> void:
	if players.is_empty():
		return
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var pickup: Node2D = node as Node2D
		if pickup == null or pickup.is_queued_for_deletion():
			continue
		var near: bool = false
		for player: Player in players:
			if player.global_position.distance_to(pickup.global_position) <= despawn_distance:
				near = true
				break
		if not near:
			pickup.queue_free()


func _overworld_players() -> Array[Player]:
	var result: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.in_sublevel and player.is_alive():
			result.append(player)
	return result
