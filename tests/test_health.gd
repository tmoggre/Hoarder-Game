extends GutTest
## Health: damage, invincibility frames, dodging, healing, death.

var health: Health


func before_each() -> void:
	health = Health.new()
	health.max_hp = 50
	health.invincibility_time = 0.5
	add_child_autofree(health)


func test_damage_and_invincibility_frames() -> void:
	watch_signals(health)
	assert_eq(health.take_damage(10), 10)
	assert_eq(health.current, 40)
	assert_signal_emitted(health, "damaged")
	assert_true(health.is_invincible())
	assert_eq(health.take_damage(10), 0, "blocked during invincibility")
	health.tick(0.49)
	assert_eq(health.take_damage(10), 0)
	health.tick(0.02)
	assert_eq(health.take_damage(10), 10, "hit again after 0.5 s")
	assert_eq(health.current, 30)


func test_dodging_blocks_damage() -> void:
	health.dodging = true
	assert_eq(health.take_damage(10), 0)
	health.dodging = false
	assert_eq(health.take_damage(10), 10)


func test_death_is_signalled_once() -> void:
	watch_signals(health)
	health.invincibility_time = 0.0
	assert_eq(health.take_damage(80), 50, "damage is capped at current HP")
	assert_true(health.is_dead())
	assert_eq(health.take_damage(5), 0)
	assert_signal_emit_count(health, "died", 1)


func test_heal_is_capped_and_needs_life() -> void:
	health.take_damage(20)
	assert_eq(health.heal(100), 20)
	assert_eq(health.current, 50)
	health.invincibility_time = 0.0
	health.invincible_left = 0.0
	health.take_damage(50)
	assert_eq(health.heal(10), 0, "no healing when dead")


func test_set_maximum() -> void:
	health.take_damage(10)
	health.set_maximum(70)
	assert_eq(health.max_hp, 70)
	assert_eq(health.current, 60, "raising the maximum adds the difference")
	health.set_maximum(30)
	assert_eq(health.current, 30, "lowering it clamps")
