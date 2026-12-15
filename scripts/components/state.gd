class_name State
extends Node
## One state of a StateMachine. The state's node name is its id.
## physics_update() returns the name of the next state, or &"" to stay.

## The node the state machine drives. Set by StateMachine.setup().
var actor: Node


func enter(_previous: StringName) -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> StringName:
	return &""
