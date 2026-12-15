class_name DisableSourceEffect
extends WorldEventEffect
## Turns a supply source off (or back on), for example a mine that collapses.

@export var source_id: StringName = &""
## False turns the source back on instead.
@export var disable: bool = true


func apply(market: Market, _shops: Callable) -> void:
	market.set_source_enabled(source_id, not disable)


func describe() -> String:
	return "%s source %s" % ["Disable" if disable else "Enable", source_id]
