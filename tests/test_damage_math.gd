extends GutTest
## Damage formula: damage = max(1, round(attack * (100 / (100 + defense)))).


func test_no_defense_deals_full_attack() -> void:
	assert_eq(DamageMath.damage(10.0, 0.0), 10)
	assert_eq(DamageMath.damage(37.0, 0.0), 37)


func test_100_defense_halves_damage() -> void:
	assert_eq(DamageMath.damage(10.0, 100.0), 5)
	assert_eq(DamageMath.damage(30.0, 100.0), 15)


func test_rounds_to_nearest() -> void:
	# 8 * 100 / 118 = 6.78
	assert_eq(DamageMath.damage(8.0, 18.0), 7)
	# 10 * 100 / 300 = 3.33
	assert_eq(DamageMath.damage(10.0, 200.0), 3)


func test_minimum_damage_is_one() -> void:
	assert_eq(DamageMath.damage(1.0, 1000.0), 1)
	assert_eq(DamageMath.damage(0.0, 0.0), 1)
	assert_eq(DamageMath.damage(0.2, 50.0), 1)


func test_negative_defense_counts_as_zero() -> void:
	assert_eq(DamageMath.damage(10.0, -50.0), 10)


func test_crit_roll_and_multiplier() -> void:
	assert_true(DamageMath.is_crit(0.25, 0.1))
	assert_false(DamageMath.is_crit(0.25, 0.25))
	assert_false(DamageMath.is_crit(0.0, 0.0))
	assert_eq(DamageMath.with_crit(8.0, true, 2.0), 16.0)
	assert_eq(DamageMath.with_crit(8.0, false, 2.0), 8.0)


func test_knockback_resistance() -> void:
	assert_eq(DamageMath.knockback(Vector2(2, 0), 100.0, 0.0), Vector2(100, 0))
	assert_eq(DamageMath.knockback(Vector2(0, 1), 100.0, 0.75), Vector2(0, 25))
	assert_eq(DamageMath.knockback(Vector2(1, 0), 100.0, 1.0), Vector2.ZERO)
	assert_eq(DamageMath.knockback(Vector2.ZERO, 100.0, 0.0), Vector2.ZERO)
