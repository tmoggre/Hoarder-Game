extends GutTest
## Aiming: mouse cursor with keyboard and mouse, right stick on a controller, facing as fallback.

const ORIGIN := Vector2(100, 100)


func test_mouse_aims_from_player_to_cursor() -> void:
	var aim: Vector2 = AimMath.aim_direction(false, ORIGIN, Vector2(100, 40), Vector2.ZERO, Vector2.DOWN)
	assert_almost_eq(aim, Vector2.UP, Vector2(0.0001, 0.0001))
	aim = AimMath.aim_direction(false, ORIGIN, Vector2(130, 130), Vector2(1, 0), Vector2.DOWN)
	assert_almost_eq(aim, Vector2(1, 1).normalized(), Vector2(0.0001, 0.0001), "stick ignored with mouse")


func test_mouse_on_player_falls_back_to_facing() -> void:
	assert_eq(AimMath.aim_direction(false, ORIGIN, ORIGIN, Vector2.ZERO, Vector2.LEFT), Vector2.LEFT)


func test_controller_uses_right_stick() -> void:
	var aim: Vector2 = AimMath.aim_direction(true, ORIGIN, Vector2(500, 500), Vector2(-0.5, 0.0), Vector2.DOWN)
	assert_almost_eq(aim, Vector2.LEFT, Vector2(0.0001, 0.0001), "cursor ignored on controller")
	assert_almost_eq(aim.length(), 1.0, 0.0001)


func test_controller_centered_stick_falls_back_to_facing() -> void:
	assert_eq(AimMath.aim_direction(true, ORIGIN, Vector2(500, 500), Vector2.ZERO, Vector2.RIGHT), Vector2.RIGHT)
	assert_eq(AimMath.aim_direction(true, ORIGIN, Vector2(500, 500), Vector2(0.1, 0.0), Vector2.UP, 0.2), Vector2.UP)


func test_in_arc() -> void:
	assert_true(AimMath.in_arc(ORIGIN, Vector2.RIGHT, ORIGIN + Vector2(20, 0), 100.0))
	assert_true(AimMath.in_arc(ORIGIN, Vector2.RIGHT, ORIGIN + Vector2(20, 20), 100.0), "45 degrees is inside 100")
	assert_false(AimMath.in_arc(ORIGIN, Vector2.RIGHT, ORIGIN + Vector2(0, 20), 100.0), "90 degrees is outside 100")
	assert_false(AimMath.in_arc(ORIGIN, Vector2.RIGHT, ORIGIN + Vector2(-20, 0), 100.0), "behind")
	assert_true(AimMath.in_arc(ORIGIN, Vector2.RIGHT, ORIGIN, 100.0), "on top of the attacker")


func test_assist_bends_at_most_10_degrees() -> void:
	var target: Vector2 = ORIGIN + Vector2.RIGHT.rotated(deg_to_rad(15.0)) * 100.0
	var aim: Vector2 = AimMath.assist(Vector2.RIGHT, ORIGIN, [target], 40.0, 10.0, 200.0)
	assert_almost_eq(rad_to_deg(Vector2.RIGHT.angle_to(aim)), 10.0, 0.001)


func test_assist_aims_exactly_at_close_angles() -> void:
	var target: Vector2 = ORIGIN + Vector2.RIGHT.rotated(deg_to_rad(-4.0)) * 80.0
	var aim: Vector2 = AimMath.assist(Vector2.RIGHT, ORIGIN, [target], 40.0, 10.0, 200.0)
	assert_almost_eq(rad_to_deg(Vector2.RIGHT.angle_to(aim)), -4.0, 0.001)


func test_assist_ignores_targets_outside_cone_or_range() -> void:
	var outside_cone: Vector2 = ORIGIN + Vector2.RIGHT.rotated(deg_to_rad(30.0)) * 50.0
	var too_far: Vector2 = ORIGIN + Vector2(300, 5)
	assert_eq(AimMath.assist(Vector2.RIGHT, ORIGIN, [outside_cone, too_far], 40.0, 10.0, 200.0), Vector2.RIGHT)
	assert_eq(AimMath.assist(Vector2.RIGHT, ORIGIN, [], 40.0, 10.0, 200.0), Vector2.RIGHT)


func test_assist_picks_the_nearest_target() -> void:
	var near: Vector2 = ORIGIN + Vector2.RIGHT.rotated(deg_to_rad(5.0)) * 50.0
	var far: Vector2 = ORIGIN + Vector2.RIGHT.rotated(deg_to_rad(-5.0)) * 150.0
	var aim: Vector2 = AimMath.assist(Vector2.RIGHT, ORIGIN, [far, near], 40.0, 10.0, 200.0)
	assert_almost_eq(rad_to_deg(Vector2.RIGHT.angle_to(aim)), 5.0, 0.001)
