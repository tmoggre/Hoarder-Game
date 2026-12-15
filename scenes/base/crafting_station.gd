class_name CraftingStation
extends Interactable
## A crafting station in the base (workbench, forge, workshop, ...). Opens the crafting screen for
## its station's recipes once the matching base upgrade unlocked it; until then it is drawn faded.

@export var station_id: StringName = &"workbench"
@export var display_name: String = "Workbench"
@export var color: Color = Color("9a6532")
@export var accent: Color = Color("c9ccd6")
@export var locked_alpha: float = 0.35


func _ready() -> void:
	BaseManager.upgrades.changed.connect(queue_redraw)


func is_unlocked() -> bool:
	return BaseManager.upgrades.is_station_unlocked(station_id)


func prompt() -> String:
	return "Use %s" % display_name if is_unlocked() else "%s (locked)" % display_name


func interact(player: Player) -> void:
	if is_unlocked():
		Events.station_requested.emit(player, station_id)
	else:
		Events.message_posted.emit("Build the %s at the base board first." % display_name)


func _draw() -> void:
	var alpha: float = 1.0 if is_unlocked() else locked_alpha
	draw_rect(Rect2(-12, -14, 24, 14), Color(color, alpha))
	draw_rect(Rect2(-12, -14, 24, 14), Color(MenuScreen.OUTLINE, alpha), false, 1.0)
	draw_rect(Rect2(-8, -18, 16, 4), Color(accent, alpha))
