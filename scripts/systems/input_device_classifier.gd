class_name InputDeviceClassifier
extends RefCounted
## Decides which kind of device an input event came from.

const KEYBOARD_MOUSE: StringName = &"keyboard_mouse"
const CONTROLLER: StringName = &"controller"
const NONE: StringName = &""

## Stick or trigger movement below this is treated as noise, not a device switch.
const JOYPAD_MOTION_THRESHOLD: float = 0.35
## Mouse movement (in pixels per event) below this is ignored, so a bumped desk does not switch devices.
const MOUSE_MOTION_THRESHOLD: float = 2.0


## Returns KEYBOARD_MOUSE, CONTROLLER, or NONE when the event should not change the device.
static func classify(event: InputEvent) -> StringName:
	if event is InputEventKey or event is InputEventMouseButton:
		return KEYBOARD_MOUSE
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		return KEYBOARD_MOUSE if motion.relative.length() >= MOUSE_MOTION_THRESHOLD else NONE
	if event is InputEventJoypadButton:
		return CONTROLLER
	if event is InputEventJoypadMotion:
		var joy_motion: InputEventJoypadMotion = event
		return CONTROLLER if absf(joy_motion.axis_value) >= JOYPAD_MOTION_THRESHOLD else NONE
	return NONE
