extends GutTest


func test_ready_at_start() -> void:
	assert_true(Cooldown.new(4.0).is_ready())


func test_trigger_blocks_until_duration_passes() -> void:
	var cd := Cooldown.new(4.0)
	assert_true(cd.trigger())
	assert_false(cd.trigger(), "cannot trigger while cooling down")
	cd.tick(3.9)
	assert_false(cd.is_ready())
	cd.tick(0.2)
	assert_true(cd.is_ready())
	assert_eq(cd.progress(), 0.0)


func test_progress() -> void:
	var cd := Cooldown.new(4.0)
	cd.trigger()
	assert_eq(cd.progress(), 1.0)
	cd.tick(1.0)
	assert_almost_eq(cd.progress(), 0.75, 0.0001)


func test_ready_again_signal() -> void:
	var cd := Cooldown.new(1.0)
	watch_signals(cd)
	cd.trigger()
	cd.tick(1.5)
	assert_signal_emit_count(cd, "ready_again", 1)
