extends SceneTree
## Writes the Input Map from docs/BUILD_GUIDE.md section 4.3 into project.godot.
## Run: godot --headless --path . --script res://tools/setup_input_map.gd
## Edit the table here and re-run instead of editing project.godot by hand.

const DEADZONE: float = 0.2
const STICK_DEADZONE: float = 0.25


func _init() -> void:
	_action("move_up", [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1.0)], STICK_DEADZONE)
	_action("move_down", [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1.0)], STICK_DEADZONE)
	_action("move_left", [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1.0)], STICK_DEADZONE)
	_action("move_right", [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1.0)], STICK_DEADZONE)
	# Keyboard/mouse aiming uses the mouse position in code, so these are controller only.
	_action("aim_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)], STICK_DEADZONE)
	_action("aim_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)], STICK_DEADZONE)
	_action("aim_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)], STICK_DEADZONE)
	_action("aim_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)], STICK_DEADZONE)
	_action("sprint", [_key(KEY_SHIFT), _button(JOY_BUTTON_LEFT_STICK)])
	_action("dash", [_key(KEY_SPACE), _button(JOY_BUTTON_A)])
	_action("attack", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)], 0.5)
	_action("interact", [_key(KEY_F), _button(JOY_BUTTON_X)])
	_action("inventory", [_key(KEY_E), _key(KEY_TAB), _button(JOY_BUTTON_Y)])
	_action("hotbar_next", [_mouse(MOUSE_BUTTON_WHEEL_DOWN), _button(JOY_BUTTON_RIGHT_SHOULDER)])
	_action("hotbar_prev", [_mouse(MOUSE_BUTTON_WHEEL_UP), _button(JOY_BUTTON_LEFT_SHOULDER)])
	for i: int in range(1, 10):
		_action("hotbar_%d" % i, [_key(KEY_0 + i)])
	_action("pause", [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)])
	_action("map", [_key(KEY_M), _button(JOY_BUTTON_BACK)])
	_action("ui_split_stack", [_mouse(MOUSE_BUTTON_RIGHT), _button(JOY_BUTTON_B)])
	var shift_click: InputEventMouseButton = _mouse(MOUSE_BUTTON_LEFT)
	shift_click.shift_pressed = true
	_action("ui_quick_move", [shift_click, _button(JOY_BUTTON_RIGHT_STICK)])
	# Developer-only economy overlay (phase 7); ignored in release builds.
	_action("debug_economy", [_key(KEY_F3), _button(JOY_BUTTON_MISC1)])
	# Godot's default ui_accept has no controller button; menus confirm with A.
	_action("ui_accept", [_key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE), _button(JOY_BUTTON_A)])

	var err: Error = ProjectSettings.save()
	print("Input map saved: ", error_string(err))
	quit(0 if err == OK else 1)


func _action(action_name: String, events: Array, deadzone: float = DEADZONE) -> void:
	for e: InputEvent in events:
		e.device = -1  # any device, like actions made in the editor
	ProjectSettings.set_setting("input/" + action_name, {"deadzone": deadzone, "events": events})


func _key(keycode: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = keycode
	return e


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e


func _button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e
