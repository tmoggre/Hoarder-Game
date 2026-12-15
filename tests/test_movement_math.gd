extends GutTest

const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)


func test_diagonal_input_has_length_one() -> void:
	for raw: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		assert_almost_eq(MovementMath.clamp_input(raw).length(), 1.0, 0.0001, "diagonal %s" % raw)


func test_straight_input_has_length_one() -> void:
	for raw: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		assert_almost_eq(MovementMath.clamp_input(raw).length(), 1.0, 0.0001)


func test_partial_stick_tilt_is_kept() -> void:
	assert_almost_eq(MovementMath.clamp_input(Vector2(0.5, 0.0)).length(), 0.5, 0.0001)


func test_input_map_diagonal_has_length_one() -> void:
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	var v: Vector2 = MovementMath.clamp_input(Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down"))
	assert_almost_eq(v.length(), 1.0, 0.0001)
	assert_almost_eq(v.x, v.y, 0.0001)


func test_diagonal_top_speed_equals_straight_top_speed() -> void:
	var straight := Vector2.ZERO
	var diagonal := Vector2.ZERO
	var dir_diag: Vector2 = MovementMath.clamp_input(Vector2(1, 1))
	for i: int in 120:
		straight = MovementMath.step_velocity(straight, Vector2.RIGHT, 80.0, 800.0, 1000.0, 1.0 / 60.0)
		diagonal = MovementMath.step_velocity(diagonal, dir_diag, 80.0, 800.0, 1000.0, 1.0 / 60.0)
	assert_almost_eq(straight.length(), 80.0, 0.001)
	assert_almost_eq(diagonal.length(), 80.0, 0.001)


func test_acceleration_and_friction() -> void:
	var v: Vector2 = MovementMath.step_velocity(Vector2.ZERO, Vector2.RIGHT, 80.0, 800.0, 1000.0, 0.05)
	assert_almost_eq(v.x, 40.0, 0.001, "800 px/s^2 for 0.05 s")
	v = MovementMath.step_velocity(Vector2(80, 0), Vector2.ZERO, 80.0, 800.0, 1000.0, 0.05)
	assert_almost_eq(v.x, 30.0, 0.001, "1000 px/s^2 friction for 0.05 s")


func test_facing() -> void:
	var f: StringName = MovementMath.FACING_DOWN
	assert_eq(MovementMath.facing_from(Vector2.RIGHT, f), MovementMath.FACING_RIGHT)
	assert_eq(MovementMath.facing_from(Vector2(-0.2, -1), f), MovementMath.FACING_UP)
	assert_eq(MovementMath.facing_from(Vector2.ZERO, MovementMath.FACING_LEFT), MovementMath.FACING_LEFT)
	assert_eq(MovementMath.facing_from(Vector2(1, 1), MovementMath.FACING_DOWN), MovementMath.FACING_DOWN, "diagonal keeps a matching facing")
	assert_eq(MovementMath.facing_from(Vector2(1, 1), MovementMath.FACING_UP), MovementMath.FACING_RIGHT)
