extends GutTest

const MAX: float = 100.0
const REGEN: float = 25.0
const DRAIN: float = 30.0
const DELAY: float = 1.0

var stamina: Stamina


func before_each() -> void:
	stamina = Stamina.new(MAX, REGEN, DRAIN, DELAY)


## Ticks in small steps, like physics frames.
func _run(seconds: float, sprint_held: bool, can_sprint: bool = true) -> bool:
	var sprinting: bool = false
	var step: float = 1.0 / 60.0
	var t: float = 0.0
	while t < seconds - 0.0001:
		sprinting = stamina.tick(step, sprint_held, can_sprint)
		t += step
	return sprinting


func test_starts_full() -> void:
	assert_eq(stamina.current, MAX)
	assert_true(stamina.is_full())


func test_sprinting_drains_at_drain_rate() -> void:
	var sprinting: bool = _run(1.0, true)
	assert_true(sprinting)
	assert_almost_eq(stamina.current, MAX - DRAIN, 0.01)


func test_no_drain_when_sprint_not_allowed() -> void:
	var sprinting: bool = _run(1.0, true, false)
	assert_false(sprinting)
	assert_eq(stamina.current, MAX)


func test_no_regen_before_delay() -> void:
	_run(1.0, true)
	var after_sprint: float = stamina.current
	_run(DELAY - 0.1, false)
	assert_almost_eq(stamina.current, after_sprint, 0.01, "no regen during the delay")


func test_regen_after_delay() -> void:
	_run(1.0, true)
	var after_sprint: float = stamina.current
	_run(DELAY + 1.0, false)
	assert_almost_eq(stamina.current, after_sprint + REGEN, 0.5, "one second of regen after the delay")


func test_regen_never_exceeds_max() -> void:
	_run(0.5, true)
	_run(30.0, false)
	assert_eq(stamina.current, MAX)


func test_sprint_use_resets_regen_delay() -> void:
	_run(1.0, true)
	_run(DELAY - 0.2, false)
	_run(0.1, true)  # sprint again briefly
	var value: float = stamina.current
	_run(DELAY - 0.2, false)
	assert_almost_eq(stamina.current, value, 0.01, "delay restarted after the second sprint")


func test_lockout_at_zero() -> void:
	var seconds_to_empty: float = MAX / DRAIN
	_run(seconds_to_empty + 0.1, true)
	assert_eq(stamina.current, 0.0)
	assert_true(stamina.is_locked_out)
	# Still holding sprint: no sprinting even after stamina regenerates.
	var sprinting: bool = _run(DELAY + 2.0, true)
	assert_false(sprinting, "holding sprint after running out does not sprint")
	assert_gt(stamina.current, 0.0, "stamina regenerates while locked out")


func test_lockout_cleared_by_release_and_press() -> void:
	_run(MAX / DRAIN + 0.1, true)
	_run(DELAY + 1.0, false)  # release
	assert_false(stamina.is_locked_out)
	assert_true(stamina.tick(1.0 / 60.0, true, true), "pressing sprint again sprints")


func test_depleted_signal() -> void:
	watch_signals(stamina)
	_run(MAX / DRAIN + 0.1, true)
	assert_signal_emitted(stamina, "depleted")


func test_set_maximum_clamps_current() -> void:
	stamina.set_maximum(50.0)
	assert_eq(stamina.current, 50.0)
	stamina.set_maximum(150.0)
	assert_eq(stamina.maximum, 150.0)
	assert_eq(stamina.current, 50.0, "raising max does not refill")
