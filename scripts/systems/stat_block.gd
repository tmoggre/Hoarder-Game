class_name StatBlock
extends RefCounted
## Stat values with modifiers, using the formula from docs/BUILD_GUIDE.md section 5.3:
##   final = (base + sum(flat modifiers)) * (1 + sum(percent modifiers))
## The Stats component node wraps one of these. No other system computes stats.

signal stat_changed(stat_name: StringName, value: float)

var base_values: Dictionary[StringName, float] = {}
var _modifiers: Array[StatModifier] = []


func _init(p_base_values: Dictionary[StringName, float] = {}) -> void:
	base_values = p_base_values.duplicate()


func has_stat(stat_name: StringName) -> bool:
	if base_values.has(stat_name):
		return true
	for modifier: StatModifier in _modifiers:
		if modifier.stat == stat_name:
			return true
	return false


func get_base(stat_name: StringName) -> float:
	return base_values.get(stat_name, 0.0)


func get_stat(stat_name: StringName) -> float:
	var flat: float = 0.0
	var percent: float = 0.0
	for modifier: StatModifier in _modifiers:
		if modifier.stat != stat_name:
			continue
		if modifier.kind == StatModifier.Kind.PERCENT:
			percent += modifier.value
		else:
			flat += modifier.value
	return (get_base(stat_name) + flat) * (1.0 + percent)


func set_base(stat_name: StringName, value: float) -> void:
	base_values[stat_name] = value
	stat_changed.emit(stat_name, get_stat(stat_name))


func add_modifier(modifier: StatModifier) -> void:
	_modifiers.append(modifier)
	stat_changed.emit(modifier.stat, get_stat(modifier.stat))


## Adds copies of `modifiers` tagged with `source`.
func add_modifiers(modifiers: Array[StatModifier], source: StringName) -> void:
	for modifier: StatModifier in modifiers:
		add_modifier(modifier.with_source(source))


## Removes every modifier from `source`. Returns how many were removed.
func remove_modifiers_from(source: StringName) -> int:
	var touched: Dictionary[StringName, bool] = {}
	var kept: Array[StatModifier] = []
	for modifier: StatModifier in _modifiers:
		if modifier.source == source:
			touched[modifier.stat] = true
		else:
			kept.append(modifier)
	var removed: int = _modifiers.size() - kept.size()
	_modifiers = kept
	for stat_name: StringName in touched:
		stat_changed.emit(stat_name, get_stat(stat_name))
	return removed


## Replaces every modifier from `source` with copies of `modifiers`.
func replace_source(source: StringName, modifiers: Array[StatModifier]) -> void:
	remove_modifiers_from(source)
	add_modifiers(modifiers, source)


func modifiers_from(source: StringName) -> Array[StatModifier]:
	var result: Array[StatModifier] = []
	for modifier: StatModifier in _modifiers:
		if modifier.source == source:
			result.append(modifier)
	return result
