class_name FishingRules
extends RefCounted
## The fishing timing bar: a marker bounces between 0 and 1; pressing while it is inside the
## green zone is a catch, outside is a miss. `catches_needed` catches win, `max_misses` misses lose.
## Each catch moves the zone and speeds the marker up.

enum Outcome { PLAYING, WON, LOST }

var speed: float
var speed_up: float
var zone_width: float
var catches_needed: int
var max_misses: int
var rng: RandomNumberGenerator

var marker: float = 0.0
var direction: float = 1.0
var zone_start: float = 0.4
var catches: int = 0
var misses: int = 0
var outcome: Outcome = Outcome.PLAYING


func _init(p_speed: float = 0.8, p_zone_width: float = 0.2, p_catches_needed: int = 3, p_max_misses: int = 3,
		p_speed_up: float = 0.15, p_rng: RandomNumberGenerator = null) -> void:
	speed = p_speed
	zone_width = clampf(p_zone_width, 0.02, 1.0)
	catches_needed = p_catches_needed
	max_misses = p_max_misses
	speed_up = p_speed_up
	rng = p_rng if p_rng != null else RandomNumberGenerator.new()
	place_zone()


func place_zone() -> void:
	zone_start = rng.randf_range(0.0, 1.0 - zone_width)


func in_zone() -> bool:
	return marker >= zone_start and marker <= zone_start + zone_width


## Moves the marker, bouncing off both ends.
func tick(delta: float) -> void:
	if outcome != Outcome.PLAYING:
		return
	marker += direction * speed * delta
	while marker > 1.0 or marker < 0.0:
		if marker > 1.0:
			marker = 2.0 - marker
			direction = -1.0
		elif marker < 0.0:
			marker = -marker
			direction = 1.0


## A press of the reel button. Returns true for a catch.
func press() -> bool:
	if outcome != Outcome.PLAYING:
		return false
	if in_zone():
		catches += 1
		speed *= 1.0 + speed_up
		if catches >= catches_needed:
			outcome = Outcome.WON
		else:
			place_zone()
		return true
	misses += 1
	if misses >= max_misses:
		outcome = Outcome.LOST
	return false
