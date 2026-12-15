extends Node
## In-game clock (docs/BUILD_GUIDE.md phase 5, step 5) for restocks, timers and economy ticks.
## 1 real minute = 1 in-game hour by default. Stops while the game is paused.

signal hour_passed(total_hours: int)
signal day_passed(day: int)

@export var minutes_per_second: float = 1.0
@export var start_hour: int = 8

var clock: WorldClock


func _init() -> void:
	clock = WorldClock.new(minutes_per_second, start_hour)
	clock.hour_passed.connect(hour_passed.emit)
	clock.day_passed.connect(day_passed.emit)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	clock.minutes_per_second = minutes_per_second


func _process(delta: float) -> void:
	clock.advance(delta)


func format() -> String:
	return clock.format()


func total_hours() -> int:
	return clock.total_hours()


func reset() -> void:
	clock.total_minutes = float(start_hour * WorldClock.MINUTES_PER_HOUR)


func to_save_dict() -> Dictionary:
	return clock.to_save_dict()


func load_save_dict(data: Dictionary) -> void:
	clock.load_save_dict(data)
