class_name Chest
extends Interactable
## A chest placed in the world. `interact` opens it once and drops its loot. Placed chests have a
## `persist_id`, so the ChunkManager remembers that they were opened.

signal opened(chest: Chest)
signal persist_changed(chest: Chest)

@export var loot_table: LootTable
@export var loot_rolls: int = 2
@export var persist_id: String = ""
@export var loot_scatter: float = 10.0
@export var body_color: Color = Color("8c5a36")
@export var band_color: Color = Color("f2c23d")

var is_open: bool = false
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	if persist_id != "":
		add_to_group(ChunkManager.PERSISTENT_GROUP)
	queue_redraw()


func prompt() -> String:
	return "" if is_open else "Open chest"


func interact(player: Player) -> void:
	if is_open:
		return
	set_open(true)
	if loot_table != null:
		for stack: ItemStack in loot_table.roll(rng, loot_rolls):
			var offset := Vector2(rng.randf_range(-loot_scatter, loot_scatter), rng.randf_range(4.0, loot_scatter))
			Pickup.spawn(player.get_parent(), stack.item_id, stack.count, global_position + offset, 0.4)
	opened.emit(self)
	persist_changed.emit(self)


func set_open(value: bool) -> void:
	is_open = value
	queue_redraw()


func capture_chunk_state() -> Dictionary:
	return {"opened": true} if is_open else {}


func apply_chunk_state(saved: Dictionary) -> void:
	set_open(bool(saved.get("opened", false)))


func _draw() -> void:
	var outline := Color("1b1b2a")
	draw_rect(Rect2(-7, -10, 14, 10), outline)
	draw_rect(Rect2(-6, -9, 12, 8), body_color.darkened(0.3) if is_open else body_color)
	if is_open:
		draw_rect(Rect2(-6, -13, 12, 3), body_color.lightened(0.1))
	else:
		draw_rect(Rect2(-6, -7, 12, 1), band_color)
		draw_rect(Rect2(-1, -7, 2, 3), band_color)


func is_available() -> bool:
	return not is_open
