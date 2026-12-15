class_name PauseMenu
extends CanvasLayer
## Pause menu, toggled with `pause`: Resume, Save, Load and Quit. Uses GameState.current_slot.

@onready var resume_button: Button = %ResumeButton
@onready var save_button: Button = %SaveButton
@onready var load_button: Button = %LoadButton
@onready var quit_button: Button = %QuitButton
@onready var status_label: Label = %StatusLabel

var is_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	resume_button.pressed.connect(close)
	save_button.pressed.connect(_on_save)
	load_button.pressed.connect(_on_load)
	quit_button.pressed.connect(func() -> void: get_tree().quit())


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	if is_open:
		close()
		get_viewport().set_input_as_handled()
	elif get_tree().get_nodes_in_group(InventoryScreen.OPEN_MENUS_GROUP).is_empty():
		open()
		get_viewport().set_input_as_handled()


func open() -> void:
	is_open = true
	visible = true
	add_to_group(InventoryScreen.OPEN_MENUS_GROUP)
	get_tree().paused = true
	status_label.text = "Slot %d" % GameState.current_slot
	load_button.disabled = not SaveManager.has_save(GameState.current_slot)
	resume_button.grab_focus()


func close() -> void:
	is_open = false
	visible = false
	remove_from_group(InventoryScreen.OPEN_MENUS_GROUP)
	get_tree().paused = false


func _on_save() -> void:
	var err: Error = SaveManager.save_slot(GameState.current_slot)
	status_label.text = "Saved to slot %d" % GameState.current_slot if err == OK else "Save failed: %s" % error_string(err)
	load_button.disabled = not SaveManager.has_save(GameState.current_slot)


func _on_load() -> void:
	var err: Error = SaveManager.load_slot(GameState.current_slot)
	status_label.text = "Loaded slot %d" % GameState.current_slot if err == OK else "Load failed: %s" % error_string(err)
