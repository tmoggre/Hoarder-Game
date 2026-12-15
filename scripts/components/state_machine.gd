class_name StateMachine
extends Node
## Runs one child State at a time. The owner calls physics_update() each physics frame,
## so it controls the order relative to its own logic.

signal state_changed(previous: StringName, current: StringName)

@export var initial_state: State

var current: State
var _states: Dictionary[StringName, State] = {}


func setup(actor: Node) -> void:
	for child: Node in get_children():
		var state: State = child as State
		if state != null:
			state.actor = actor
			_states[state.name] = state
	current = initial_state if initial_state != null else (_states.values()[0] as State if not _states.is_empty() else null)
	if current != null:
		current.enter(&"")


func physics_update(delta: float) -> void:
	if current == null:
		return
	var next: StringName = current.physics_update(delta)
	if next != &"":
		transition_to(next)


func transition_to(state_name: StringName) -> void:
	if not _states.has(state_name):
		push_error("StateMachine: no state named '%s'" % state_name)
		return
	var previous: StringName = current.name if current != null else &""
	if current != null:
		current.exit()
	current = _states[state_name]
	current.enter(previous)
	state_changed.emit(previous, current.name)


func current_name() -> StringName:
	return current.name if current != null else &""


func has_state(state_name: StringName) -> bool:
	return _states.has(state_name)
