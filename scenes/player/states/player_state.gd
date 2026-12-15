class_name PlayerState
extends State
## Base for player states. Gives typed access to the Player.

var player: Player:
	get:
		return actor as Player


## Shared transitions for states on land. Returns the next state, or &"" to stay.
func land_transition() -> StringName:
	if player.in_water:
		return Player.STATE_SWIM
	if player.wants_dash():
		return Player.STATE_DASH
	if player.wants_attack():
		return Player.STATE_ATTACK
	return &""
