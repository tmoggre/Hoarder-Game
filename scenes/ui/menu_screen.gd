class_name MenuScreen
extends CanvasLayer
## Base for full-screen menus built in code (dialogue, shop, map, minigames): opening joins the
## open-menus group and pauses the game, closing undoes both. `pause` closes the menu.
## Only one menu is open at a time (the inventory and pause menu check the same group).

signal opened
signal closed

const THEME: Theme = preload("res://scenes/ui/ui_theme.tres")
const OUTLINE := Color("1b1b2a")

@export var pauses_game: bool = true
@export var close_on_pause_action: bool = true
## False for overlays that run during play (the delivery run): no pause, no open-menus group.
@export var exclusive: bool = true

var is_open: bool = false
var root: Control


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	root = Control.new()
	root.name = "Root"
	root.theme = THEME
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)


func _ready() -> void:
	visible = false


func can_open() -> bool:
	return is_open or get_tree().get_nodes_in_group(InventoryScreen.OPEN_MENUS_GROUP).is_empty()


func open_menu() -> bool:
	if is_open:
		return true
	if exclusive and not can_open():
		return false
	is_open = true
	visible = true
	if not exclusive:
		opened.emit()
		return true
	add_to_group(InventoryScreen.OPEN_MENUS_GROUP)
	if pauses_game:
		get_tree().paused = true
	opened.emit()
	return true


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	if not exclusive:
		closed.emit()
		return
	remove_from_group(InventoryScreen.OPEN_MENUS_GROUP)
	if pauses_game and get_tree().get_nodes_in_group(InventoryScreen.OPEN_MENUS_GROUP).is_empty():
		get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_open and exclusive and close_on_pause_action and event.is_action_pressed(&"pause"):
		close_menu()
		get_viewport().set_input_as_handled()


## A centered panel of `size`, added to the root.
func make_panel(size: Vector2) -> PanelContainer:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = size
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = -size * 0.5
	panel.size = size
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -size.x * 0.5
	panel.offset_top = -size.y * 0.5
	panel.offset_right = size.x * 0.5
	panel.offset_bottom = size.y * 0.5
	root.add_child(panel)
	return panel


## Focuses a control on the next frame, if it is still in the tree then.
static func focus_later(control: Control) -> void:
	if control == null:
		return
	var id: int = control.get_instance_id()
	(func() -> void:
		var target: Control = instance_from_id(id) as Control
		if target != null and target.is_inside_tree():
			target.grab_focus()).call_deferred()


static func make_label(text: String = "", color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", OUTLINE)
	label.add_theme_constant_override(&"outline_size", 2)
	return label


static func make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0, 14)
	return button
