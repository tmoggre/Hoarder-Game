extends GutTest
## The in-game clock: 1 real minute = 1 in-game hour, hour and day signals, formatting and saves.


func test_one_real_minute_is_one_in_game_hour() -> void:
	var clock := WorldClock.new(1.0, 0)
	clock.advance(60.0)
	assert_eq(clock.total_hours(), 1)
	assert_eq(clock.hour(), 1)
	assert_eq(clock.minute(), 0)


func test_starts_at_start_hour_on_day_one() -> void:
	var clock := WorldClock.new(1.0, 8)
	assert_eq(clock.day(), 1)
	assert_eq(clock.hour(), 8)
	assert_eq(clock.format(), "Day 1 08:00")


func test_emits_every_hour_crossed() -> void:
	var clock := WorldClock.new(1.0, 0)
	var hours: Array[int] = []
	clock.hour_passed.connect(func(h: int) -> void: hours.append(h))
	clock.advance(30.0)
	assert_eq(hours, [] as Array[int])
	clock.advance(60.0 * 3.0)
	assert_eq(hours, [1, 2, 3] as Array[int], "a big step still emits each hour")


func test_day_passes_after_24_hours() -> void:
	var clock := WorldClock.new(1.0, 23)
	watch_signals(clock)
	clock.advance(60.0)
	assert_signal_emitted_with_parameters(clock, "day_passed", [2])
	assert_eq(clock.format(), "Day 2 00:00")


func test_speed_setting() -> void:
	var clock := WorldClock.new(2.0, 0)
	clock.advance(30.0)
	assert_eq(clock.total_hours(), 1)


func test_save_round_trip() -> void:
	var clock := WorldClock.new(1.0, 8)
	clock.advance(125.0)
	var loaded := WorldClock.new(1.0, 0)
	loaded.load_save_dict(JSON.parse_string(JSON.stringify(clock.to_save_dict())))
	assert_eq(loaded.format(), clock.format())


func test_world_time_autoload_ticks_while_unpaused() -> void:
	var before: float = WorldTime.clock.total_minutes
	await wait_seconds(0.2)
	assert_gt(WorldTime.clock.total_minutes, before)
