extends Node
## Tracks whether the last input came from keyboard/mouse or a controller,
## and emits Events.input_device_changed when it switches.

var current: StringName = InputDeviceClassifier.KEYBOARD_MOUSE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Input.get_connected_joypads().is_empty():
		current = InputDeviceClassifier.CONTROLLER


func _input(event: InputEvent) -> void:
	var device: StringName = InputDeviceClassifier.classify(event)
	if device != InputDeviceClassifier.NONE and device != current:
		current = device
		Events.input_device_changed.emit(current)


func is_controller() -> bool:
	return current == InputDeviceClassifier.CONTROLLER
