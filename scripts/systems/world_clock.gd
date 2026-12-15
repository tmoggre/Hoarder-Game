class_name WorldClock
extends RefCounted
## In-game time as total in-game minutes since the start of day 1 at `start_hour`.
## advance() takes real seconds; by default 1 real minute is 1 in-game hour (1 real second = 1 in-game minute).
## Emits hour_passed once for every whole in-game hour crossed, so restocks and economy ticks never skip.

signal hour_passed(total_hours: int)
signal day_passed(day: int)

const MINUTES_PER_HOUR: int = 60
const HOURS_PER_DAY: int = 24
const MINUTES_PER_DAY: int = MINUTES_PER_HOUR * HOURS_PER_DAY

## In-game minutes per real second.
var minutes_per_second: float = 1.0
var total_minutes: float = 0.0


func _init(p_minutes_per_second: float = 1.0, start_hour: int = 8) -> void:
	minutes_per_second = p_minutes_per_second
	total_minutes = float(start_hour * MINUTES_PER_HOUR)


func advance(real_seconds: float) -> void:
	if real_seconds <= 0.0:
		return
	advance_minutes(real_seconds * minutes_per_second)


func advance_minutes(minutes: float) -> void:
	if minutes <= 0.0:
		return
	var hours_before: int = total_hours()
	var days_before: int = day()
	total_minutes += minutes
	for h: int in range(hours_before + 1, total_hours() + 1):
		hour_passed.emit(h)
	for d: int in range(days_before + 1, day() + 1):
		day_passed.emit(d)


## Whole in-game hours since the start.
func total_hours() -> int:
	return floori(total_minutes / MINUTES_PER_HOUR)


## Day number, starting at 1.
func day() -> int:
	return floori(total_minutes / MINUTES_PER_DAY) + 1


func hour() -> int:
	return total_hours() % HOURS_PER_DAY


func minute() -> int:
	return floori(total_minutes) % MINUTES_PER_HOUR


## For example "Day 2 07:30".
func format() -> String:
	return "Day %d %02d:%02d" % [day(), hour(), minute()]


func to_save_dict() -> Dictionary:
	return {"total_minutes": total_minutes}


func load_save_dict(data: Dictionary) -> void:
	total_minutes = maxf(0.0, float(data.get("total_minutes", total_minutes)))
