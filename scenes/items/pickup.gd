class_name Pickup
extends Area2D
## An item stack lying in the world. It drifts toward the nearest player who has room for it,
## and is added to that player's inventory on touch. Whatever does not fit stays on the ground.

const SCENE_PATH: String = "res://scenes/items/pickup.tscn"

@export var item_id: StringName = &""
@export var count: int = 1
@export var magnet_radius: float = 48.0
@export var magnet_speed: float = 140.0
## Seconds before a freshly dropped pickup can be collected (so dropped items do not jump back).
@export var pickup_delay: float = 0.0
## Set on pickups placed in a world chunk, so the ChunkManager remembers they were taken.
@export var persist_id: String = ""

## The count changed (ChunkManager saves it for placed pickups).
signal persist_changed(pickup: Pickup)

@onready var sprite: Sprite2D = $Sprite2D
@onready var count_label: Label = $CountLabel


## Creates a pickup under `parent` at a global position.
static func spawn(parent: Node, p_item_id: StringName, p_count: int, at: Vector2, delay: float = 1.0) -> Pickup:
	var pickup: Pickup = (load(SCENE_PATH) as PackedScene).instantiate()
	pickup.item_id = p_item_id
	pickup.count = p_count
	pickup.pickup_delay = delay
	parent.add_child(pickup)
	pickup.global_position = at
	return pickup


func _ready() -> void:
	if persist_id != "":
		add_to_group(ChunkManager.PERSISTENT_GROUP)
	_refresh()


func capture_chunk_state() -> Dictionary:
	return {"count": count}


func apply_chunk_state(saved: Dictionary) -> void:
	count = int(saved.get("count", count))
	if count <= 0:
		queue_free()
	elif is_node_ready():
		_refresh()


func _physics_process(delta: float) -> void:
	if pickup_delay > 0.0:
		pickup_delay -= delta
		return
	for body: Node2D in get_overlapping_bodies():
		if body.is_in_group(&"players") and _try_collect(body):
			return
	var target: Node2D = _nearest_player_with_room()
	if target != null:
		global_position = global_position.move_toward(target.global_position, magnet_speed * delta)


func _try_collect(player: Node) -> bool:
	var inventory: PlayerInventory = player.get(&"inventory")
	if inventory == null:
		return false
	var left: int = inventory.add(item_id, count)
	var taken: int = count - left
	if taken > 0:
		Events.item_picked_up.emit(player, item_id, taken)
	count = left
	if taken > 0:
		persist_changed.emit(self)
	if count <= 0:
		queue_free()
		return true
	_refresh()
	return false


func _nearest_player_with_room() -> Node2D:
	var best: Node2D = null
	var best_distance: float = magnet_radius
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Node2D = node as Node2D
		if player == null:
			continue
		var distance: float = player.global_position.distance_to(global_position)
		if distance > best_distance:
			continue
		var inventory: PlayerInventory = player.get(&"inventory")
		if inventory != null and inventory.space_for(item_id) > 0:
			best = player
			best_distance = distance
	return best


func _refresh() -> void:
	var item: ItemData = ItemDB.get_item(item_id)
	if item == null:
		push_warning("Pickup: unknown item '%s'" % item_id)
		queue_free()
		return
	sprite.texture = item.icon
	count_label.text = str(count) if count > 1 else ""
