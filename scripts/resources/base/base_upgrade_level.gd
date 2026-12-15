class_name BaseUpgradeLevel
extends Resource
## One level of a base upgrade: its price and what it adds.

@export var cost: UpgradeCost
## Slots added to every storage container.
@export var storage_slots: int = 0
## Storage containers added.
@export var containers: int = 0
## Crafting station unlocked by this level (empty for none).
@export var unlock_station: StringName = &""


static func create(p_cost: UpgradeCost, p_slots: int = 0, p_containers: int = 0, p_station: StringName = &"") -> BaseUpgradeLevel:
	var level := BaseUpgradeLevel.new()
	level.cost = p_cost
	level.storage_slots = p_slots
	level.containers = p_containers
	level.unlock_station = p_station
	return level


func describe() -> String:
	var parts: PackedStringArray = []
	if storage_slots > 0:
		parts.append("+%d slots per chest" % storage_slots)
	if containers > 0:
		parts.append("+%d chest%s" % [containers, "" if containers == 1 else "s"])
	if unlock_station != &"":
		parts.append("unlocks the %s" % String(unlock_station).capitalize())
	return ", ".join(parts)
