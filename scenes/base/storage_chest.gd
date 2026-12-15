class_name StorageChest
extends Interactable
## One storage chest in the base (docs/BUILD_GUIDE.md phase 6, step 2). Shows container
## `container_index` of BaseManager.storage; chests beyond the current container count are hidden
## until the "More Chests" upgrade adds them.

@export var container_index: int = 0
@export var color: Color = Color("8c5a36")
@export var band_color: Color = Color("c9ccd6")


func _ready() -> void:
	BaseManager.upgrades.changed.connect(_refresh)
	_refresh()


func is_available() -> bool:
	return container_index < BaseManager.storage.container_count()


func prompt() -> String:
	return "Open chest %d" % (container_index + 1)


func interact(player: Player) -> void:
	if is_available():
		Events.storage_requested.emit(player, container_index)


func _refresh() -> void:
	visible = is_available()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-8, -10, 16, 12), color)
	draw_rect(Rect2(-8, -10, 16, 12), MenuScreen.OUTLINE, false, 1.0)
	draw_rect(Rect2(-8, -6, 16, 2), band_color)
	draw_rect(Rect2(-1, -7, 2, 3), Color("f2c23d"))
