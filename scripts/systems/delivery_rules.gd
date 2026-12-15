class_name DeliveryRules
extends RefCounted
## A timed delivery run: reach `destination` (within `radius` pixels) before the time runs out.
## The reward is base_reward plus up to time_bonus, scaled by the fraction of time left.

enum Outcome { RUNNING, DELIVERED, FAILED }

var destination: Vector2
var radius: float
var time_limit: float
var time_left: float
var base_reward: int
var time_bonus: int
var outcome: Outcome = Outcome.RUNNING


func _init(p_destination: Vector2, p_time_limit: float, p_base_reward: int, p_time_bonus: int, p_radius: float = 24.0) -> void:
	destination = p_destination
	time_limit = maxf(0.01, p_time_limit)
	time_left = time_limit
	base_reward = p_base_reward
	time_bonus = p_time_bonus
	radius = p_radius


## Advances the timer and checks the runner's position. Returns the outcome.
func tick(delta: float, runner_position: Vector2) -> Outcome:
	if outcome != Outcome.RUNNING:
		return outcome
	if runner_position.distance_to(destination) <= radius:
		outcome = Outcome.DELIVERED
		return outcome
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		outcome = Outcome.FAILED
	return outcome


## Money for the run: 0 unless delivered.
func reward() -> int:
	if outcome != Outcome.DELIVERED:
		return 0
	return base_reward + roundi(time_bonus * time_left / time_limit)
