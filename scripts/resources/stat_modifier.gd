class_name StatModifier
extends Resource
## One change to one stat. See docs/BUILD_GUIDE.md section 5.3:
##   final = (base + sum(flat)) * (1 + sum(percent))
## PERCENT values are fractions: 0.1 means +10%.

enum Kind { FLAT, PERCENT }

@export var stat: StringName = &""
@export var kind: Kind = Kind.FLAT
@export var value: float = 0.0
## Who added the modifier, for example `held`, `equip_helmet` or `upgrade_melee`.
## Items leave this empty; the system that applies them sets it on a copy.
@export var source: StringName = &""


static func create(p_stat: StringName, p_kind: Kind, p_value: float, p_source: StringName = &"") -> StatModifier:
	var modifier := StatModifier.new()
	modifier.stat = p_stat
	modifier.kind = p_kind
	modifier.value = p_value
	modifier.source = p_source
	return modifier


## A copy of this modifier with another source.
func with_source(p_source: StringName) -> StatModifier:
	return StatModifier.create(stat, kind, value, p_source)


func describe() -> String:
	var label: String = String(stat).replace("_", " ")
	if kind == Kind.PERCENT:
		return "%+d%% %s" % [roundi(value * 100.0), label]
	return "%s%s %s" % ["+" if value >= 0.0 else "", format_number(value), label]


## A number with up to 2 decimals and no trailing zeros: 8, 0.05, 1.5.
static func format_number(number: float) -> String:
	if absf(number - roundf(number)) < 0.005:
		return str(roundi(number))
	return ("%.2f" % number).rstrip("0")
