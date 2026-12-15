class_name UpgradeData
extends Resource
## One permanent character upgrade track. Content lives in res://data/upgrades/*.tres.
## Level N adds one modifier of `value_per_level * N` to `stat`, with source `upgrade_<id>`,
## on top of the base value, gear and accessories (formula in docs/BUILD_GUIDE.md section 5.3).
## `costs[i]` is the price of going from level i to level i + 1. Save files store `id`.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var stat: StringName = &""
@export var kind: StatModifier.Kind = StatModifier.Kind.FLAT
## PERCENT values are fractions: 0.1 means +10% per level.
@export var value_per_level: float = 0.0
@export var max_level: int = 10
## One entry per level: costs[0] buys level 1.
@export var costs: Array[UpgradeCost] = []
## Position in the Upgrades tab, lowest first.
@export var sort_order: int = 0


## The Stats source this upgrade's modifiers use.
func source() -> StringName:
	return StringName("upgrade_%s" % id)


func bonus_at(level: int) -> float:
	return value_per_level * clampi(level, 0, max_level)


## The modifiers this upgrade adds at `level` (none at level 0).
func modifiers_at(level: int) -> Array[StatModifier]:
	var result: Array[StatModifier] = []
	if clampi(level, 0, max_level) > 0:
		result.append(StatModifier.create(stat, kind, bonus_at(level), source()))
	return result


## The price of buying level `current_level + 1`, or null at max level or with no cost entry.
func cost_for_next(current_level: int) -> UpgradeCost:
	if current_level < 0 or current_level >= max_level or current_level >= costs.size():
		return null
	return costs[current_level]


## Just the amount at `level`, for example "+20%" or "+3". Level 0 is "-".
func describe_value(level: int) -> String:
	if clampi(level, 0, max_level) == 0:
		return "-"
	var value: float = bonus_at(level)
	if kind == StatModifier.Kind.PERCENT:
		return "%+d%%" % roundi(value * 100.0)
	return "%s%s" % ["+" if value >= 0.0 else "", StatModifier.format_number(value)]


## The bonus at `level` as text, for example "+20% melee damage" or "+3 defense". Level 0 is "none".
func describe_bonus(level: int) -> String:
	if clampi(level, 0, max_level) == 0:
		return "none"
	return StatModifier.create(stat, kind, bonus_at(level)).describe()
