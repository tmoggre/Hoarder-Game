class_name Stats
extends Node
## Holds an actor's stats: base values from the exported dictionary plus modifiers.
## Formula (docs/BUILD_GUIDE.md section 5.3): final = (base + sum(flat)) * (1 + sum(percent)).
## The math lives in StatBlock so it can be unit tested. Read stats only through get_stat().

signal stat_changed(stat_name: StringName, value: float)

## Stat names used by the game (section 5.3). Add more only when a feature needs one.
const STAT_NAMES: Array[StringName] = [
	&"max_hp", &"max_stamina", &"stamina_regen", &"defense", &"melee_damage", &"ranged_damage",
	&"move_speed", &"sprint_multiplier", &"swim_speed", &"attack_speed", &"crit_chance",
	&"ammo_save_chance",
]

@export var base_values: Dictionary[StringName, float] = {}

var block: StatBlock:
	get:
		if _block == null:
			_block = StatBlock.new(base_values)
			_block.stat_changed.connect(stat_changed.emit)
		return _block

var _block: StatBlock


func get_stat(stat_name: StringName) -> float:
	if not block.has_stat(stat_name):
		push_warning("Stats: unknown stat '%s' on %s" % [stat_name, get_path() if is_inside_tree() else name])
		return 0.0
	return block.get_stat(stat_name)


func set_base(stat_name: StringName, value: float) -> void:
	base_values[stat_name] = value
	block.set_base(stat_name, value)


func has_stat(stat_name: StringName) -> bool:
	return block.has_stat(stat_name)


func add_modifier(modifier: StatModifier) -> void:
	block.add_modifier(modifier)


func remove_modifiers_from(source: StringName) -> int:
	return block.remove_modifiers_from(source)


## Replaces every modifier from `source` with copies of `modifiers` tagged with that source.
func replace_source(source: StringName, modifiers: Array[StatModifier]) -> void:
	block.replace_source(source, modifiers)
