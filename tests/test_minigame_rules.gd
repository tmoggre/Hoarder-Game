extends GutTest
## Fishing timing bar and delivery run rules.


func _fishing(catches: int = 3, misses: int = 3) -> FishingRules:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return FishingRules.new(1.0, 0.2, catches, misses, 0.5, rng)


func test_marker_bounces_between_the_ends() -> void:
	var rules := _fishing()
	rules.tick(0.75)
	assert_almost_eq(rules.marker, 0.75, 0.0001)
	rules.tick(0.5)
	assert_almost_eq(rules.marker, 0.75, 0.0001, "bounced off 1.0")
	assert_eq(rules.direction, -1.0)
	rules.tick(1.0)
	assert_almost_eq(rules.marker, 0.25, 0.0001, "bounced off 0.0")
	assert_eq(rules.direction, 1.0)


func test_press_in_zone_catches_and_speeds_up() -> void:
	var rules := _fishing()
	rules.marker = rules.zone_start + 0.1
	assert_true(rules.press())
	assert_eq(rules.catches, 1)
	assert_almost_eq(rules.speed, 1.5, 0.0001)


func test_press_outside_zone_misses() -> void:
	var rules := _fishing()
	rules.zone_start = 0.5
	rules.marker = 0.1
	assert_false(rules.press())
	assert_eq(rules.misses, 1)


func test_win_after_enough_catches() -> void:
	var rules := _fishing(2, 3)
	for i: int in 2:
		rules.marker = rules.zone_start + 0.05
		rules.press()
	assert_eq(rules.outcome, FishingRules.Outcome.WON)
	assert_false(rules.press(), "no more presses once over")


func test_lose_after_too_many_misses() -> void:
	var rules := _fishing(3, 2)
	rules.zone_start = 0.6
	rules.marker = 0.0
	rules.press()
	rules.press()
	assert_eq(rules.outcome, FishingRules.Outcome.LOST)


func test_zone_stays_inside_the_bar() -> void:
	var rules := _fishing()
	for i: int in 200:
		rules.place_zone()
		assert_true(rules.zone_start >= 0.0 and rules.zone_start + rules.zone_width <= 1.0)


func test_delivery_succeeds_at_the_destination_with_time_bonus() -> void:
	var rules := DeliveryRules.new(Vector2(100, 0), 10.0, 50, 100, 10.0)
	assert_eq(rules.tick(5.0, Vector2.ZERO), DeliveryRules.Outcome.RUNNING)
	assert_eq(rules.reward(), 0)
	assert_eq(rules.tick(0.1, Vector2(95, 0)), DeliveryRules.Outcome.DELIVERED)
	assert_eq(rules.reward(), 100, "50 + 100 * 5/10")


func test_delivery_fails_when_time_runs_out() -> void:
	var rules := DeliveryRules.new(Vector2(100, 0), 2.0, 50, 100)
	rules.tick(1.0, Vector2.ZERO)
	assert_eq(rules.tick(1.5, Vector2.ZERO), DeliveryRules.Outcome.FAILED)
	assert_eq(rules.reward(), 0)
	assert_eq(rules.tick(1.0, Vector2(100, 0)), DeliveryRules.Outcome.FAILED, "stays failed")
