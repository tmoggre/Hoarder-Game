extends GutTest


func test_keyboard_and_mouse_buttons() -> void:
	assert_eq(InputDeviceClassifier.classify(InputEventKey.new()), InputDeviceClassifier.KEYBOARD_MOUSE)
	assert_eq(InputDeviceClassifier.classify(InputEventMouseButton.new()), InputDeviceClassifier.KEYBOARD_MOUSE)


func test_mouse_motion_threshold() -> void:
	var small := InputEventMouseMotion.new()
	small.relative = Vector2(0.5, 0)
	assert_eq(InputDeviceClassifier.classify(small), InputDeviceClassifier.NONE)
	var big := InputEventMouseMotion.new()
	big.relative = Vector2(10, 0)
	assert_eq(InputDeviceClassifier.classify(big), InputDeviceClassifier.KEYBOARD_MOUSE)


func test_joypad() -> void:
	assert_eq(InputDeviceClassifier.classify(InputEventJoypadButton.new()), InputDeviceClassifier.CONTROLLER)
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.1
	assert_eq(InputDeviceClassifier.classify(drift), InputDeviceClassifier.NONE, "stick drift is ignored")
	var push := InputEventJoypadMotion.new()
	push.axis_value = -0.9
	assert_eq(InputDeviceClassifier.classify(push), InputDeviceClassifier.CONTROLLER)


func test_every_action_has_keyboard_or_mouse_and_controller_binding() -> void:
	# aim_* use the mouse position in code, so they only need a controller binding.
	var actions: Array[String] = ["move_up", "move_down", "move_left", "move_right", "sprint", "dash", "attack",
		"interact", "inventory", "hotbar_next", "hotbar_prev", "pause", "map", "ui_split_stack", "ui_quick_move", "ui_accept"]
	for action: String in actions:
		assert_true(InputMap.has_action(action), "action %s exists" % action)
		var has_km: bool = false
		var has_pad: bool = false
		for e: InputEvent in InputMap.action_get_events(action):
			var kind: StringName = InputDeviceClassifier.classify(e)
			if e is InputEventJoypadMotion or e is InputEventJoypadButton:
				has_pad = true
			elif kind == InputDeviceClassifier.KEYBOARD_MOUSE:
				has_km = true
		assert_true(has_km, "%s has a keyboard or mouse binding" % action)
		assert_true(has_pad, "%s has a controller binding" % action)
	for aim: String in ["aim_up", "aim_down", "aim_left", "aim_right"]:
		assert_true(InputMap.has_action(aim))
