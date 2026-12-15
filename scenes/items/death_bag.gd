class_name DeathBag
extends Interactable
## The items a player dropped on death (locked decision "Death" and "Dropped items").
## Lasts `lifetime` seconds of play time (it pauses with the game), then disappears.
## Interacting gives everything back; whatever does not fit stays in the bag.

signal emptied
signal expired

const SCENE_PATH: String = "res://scenes/items/death_bag.tscn"
const GROUP: StringName = &"death_bags"

@export var lifetime: float = 300.0
@export var bag_color: Color = Color("8c5a36")
@export var tie_color: Color = Color("f2c23d")
## Seconds left at which the countdown turns red.
@export var warning_time: float = 30.0

var items: Array[ItemStack] = []
## Seconds left. Set before adding to the tree to restore a saved bag.
var time_left: float = -1.0

@onready var timer_label: Label = $TimerLabel


static func spawn(parent: Node, at: Vector2, p_items: Array[ItemStack], p_time_left: float = -1.0) -> DeathBag:
	var bag: DeathBag = (load(SCENE_PATH) as PackedScene).instantiate()
	bag.items = p_items
	bag.time_left = p_time_left
	parent.add_child(bag)
	bag.global_position = at
	return bag


## Restores a bag saved with to_save_dict(). Returns null if it held nothing known or had no time left.
static func from_save_dict(parent: Node, data: Dictionary, catalog: ItemCatalog) -> DeathBag:
	var stacks: Array[ItemStack] = DeathDrop.stacks_from_save(data.get("items", []), catalog)
	var seconds: float = float(data.get("time_left", 0.0))
	if stacks.is_empty() or seconds <= 0.0:
		return null
	var saved_position: Array = data.get("position", [0.0, 0.0])
	var at := Vector2(float(saved_position[0]), float(saved_position[1])) if saved_position.size() == 2 else Vector2.ZERO
	return spawn(parent, at, stacks, seconds)


## "m:ss", rounded up.
static func format_time(seconds: float) -> String:
	var total: int = ceili(maxf(seconds, 0.0))
	@warning_ignore("integer_division")
	return "%d:%02d" % [total / 60, total % 60]


func _ready() -> void:
	add_to_group(GROUP)
	if time_left < 0.0:
		time_left = lifetime
	_refresh_label()


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if is_queued_for_deletion():
		return
	time_left -= delta
	if time_left <= 0.0:
		expired.emit()
		queue_free()
		return
	_refresh_label()


func interact(player: Player) -> void:
	items = DeathDrop.return_items(items, player.inventory)
	if items.is_empty():
		emptied.emit()
		queue_free()


func prompt() -> String:
	return "Recover items"


func item_count() -> int:
	var total: int = 0
	for stack: ItemStack in items:
		total += stack.count
	return total


func to_save_dict() -> Dictionary:
	return {
		"position": [global_position.x, global_position.y],
		"time_left": time_left,
		"items": DeathDrop.stacks_to_save(items),
	}


func _refresh_label() -> void:
	if timer_label == null:
		return
	timer_label.text = format_time(time_left)
	timer_label.modulate = Color("d0453f") if time_left <= warning_time else Color.WHITE


func _draw() -> void:
	draw_circle(Vector2(0, -5), 5.0, bag_color)
	draw_rect(Rect2(-2, -11, 4, 2), tie_color)
