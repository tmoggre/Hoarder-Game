class_name LevelSwitcher
extends Node
## Moves the players between the overworld and a sublevel (an underwater level) without a scene change:
## the overworld is hidden and paused, the sublevel is instanced next to it and the players are
## moved into it. Leaving puts them back at the whirlpool they used. Saves made in a sublevel store
## the return position, and loading a save leaves the sublevel.

signal level_entered(level: Node2D)
signal level_exited

const GROUP: StringName = &"level_switcher"

## The overworld content (chunks, entities); hidden and paused while in a sublevel.
@export var world: Node2D
## Where players live in the overworld.
@export var world_entities: Node2D
## Where sublevels are added.
@export var level_parent: Node2D
@export var fade: ScreenFade
@export var fade_time: float = 0.35
## Camera limits restored when players come back to the overworld.
@export var world_camera_bounds: Rect2i = Rect2i()

var current_level: Node2D
var return_position: Vector2
var busy: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(SaveManager.WORLD_GROUP)


func in_level() -> bool:
	return current_level != null


## Fades out, loads the level scene and moves every player to its entry point.
func enter_level(scene_path: String, p_return_position: Vector2) -> bool:
	if busy or in_level():
		return false
	var scene: PackedScene = load(scene_path) as PackedScene
	if scene == null:
		push_error("LevelSwitcher: cannot load %s" % scene_path)
		return false
	busy = true
	if fade != null:
		await fade.fade_out(fade_time)
	return_position = p_return_position
	current_level = scene.instantiate()
	level_parent.add_child(current_level)
	world.visible = false
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var entry: Vector2 = current_level.call(&"entry_position")
	var bounds: Rect2i = current_level.call(&"camera_bounds")
	var entities: Node2D = current_level.call(&"entities")
	for player: Player in _players():
		player.in_sublevel = true
		player.level_return_position = return_position
		player.reparent(entities)
		player.global_position = entry
		player.velocity = Vector2.ZERO
		player.set_camera_limits(bounds)
		player.get_node(^"Camera2D").reset_smoothing()
	Events.level_changed.emit(StringName(current_level.get(&"level_id")))
	level_entered.emit(current_level)
	if fade != null:
		await fade.fade_in(fade_time)
	busy = false
	return true


## Fades out, moves the players back to the overworld (at the return position if `teleport`)
## and frees the level.
func exit_level(teleport: bool = true) -> void:
	if busy or not in_level():
		return
	busy = true
	if fade != null and teleport:
		await fade.fade_out(fade_time)
	world.visible = true
	world.process_mode = Node.PROCESS_MODE_INHERIT
	var bounds: Rect2i = world_camera_bounds
	for player: Player in _players():
		player.in_sublevel = false
		player.reparent(world_entities)
		if teleport:
			player.global_position = return_position
		player.velocity = Vector2.ZERO
		if bounds.has_area():
			player.set_camera_limits(bounds)
		player.get_node(^"Camera2D").reset_smoothing()
	# Items dropped on death down there come up with the players, so they are not lost.
	for node: Node in get_tree().get_nodes_in_group(DeathBag.GROUP):
		var bag: Node2D = node as Node2D
		if bag != null and current_level.is_ancestor_of(bag):
			bag.reparent(world_entities)
			bag.global_position = return_position
	level_parent.remove_child(current_level)
	current_level.queue_free()
	current_level = null
	Events.level_changed.emit(&"overworld")
	level_exited.emit()
	if fade != null and teleport:
		await fade.fade_in(fade_time)
	busy = false


func _players() -> Array[Player]:
	var result: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node is Player:
			result.append(node as Player)
	return result


func save_key() -> String:
	return "level_switcher"


func to_save_dict() -> Dictionary:
	return {}


## Loading a save puts everyone back in the overworld (the save holds overworld positions).
func load_save_dict(_data: Dictionary) -> void:
	if in_level():
		busy = false
		exit_level(false)
