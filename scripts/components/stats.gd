class_name Stats
extends Node
## Holds an actor's stats. Phase 1 version: base values only.
## Phase 2 adds StatModifier support with the formula in docs/BUILD_GUIDE.md section 5.3:
##   final = (base + sum(flat)) * (1 + sum(percent))
## Other systems must always read stats through get_stat().

signal stat_changed(stat_name: StringName, value: float)

@export var base_values: Dictionary[StringName, float] = {}


func get_stat(stat_name: StringName) -> float:
	if not base_values.has(stat_name):
		push_warning("Stats: unknown stat '%s' on %s" % [stat_name, get_path() if is_inside_tree() else name])
		return 0.0
	return base_values[stat_name]


func set_base(stat_name: StringName, value: float) -> void:
	base_values[stat_name] = value
	stat_changed.emit(stat_name, get_stat(stat_name))


func has_stat(stat_name: StringName) -> bool:
	return base_values.has(stat_name)
