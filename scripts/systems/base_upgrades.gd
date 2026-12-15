class_name BaseUpgrades
extends RefCounted
## Base upgrade levels (docs/BUILD_GUIDE.md phase 6, step 3) and what they add up to: storage
## containers, slots per container and unlocked crafting stations. Buying takes the exact cost:
## money from a Wallet and materials from the given inventories (carried first, then storage).

signal changed

var config: BaseConfig
var _tracks: Dictionary[StringName, BaseUpgradeData] = {}
var _levels: Dictionary[StringName, int] = {}


func _init(p_config: BaseConfig, tracks: Array[BaseUpgradeData]) -> void:
	config = p_config
	for track: BaseUpgradeData in tracks:
		_tracks[track.id] = track


func tracks() -> Array[BaseUpgradeData]:
	var result: Array[BaseUpgradeData] = []
	result.assign(_tracks.values())
	result.sort_custom(func(a: BaseUpgradeData, b: BaseUpgradeData) -> bool:
		return a.sort_order < b.sort_order if a.sort_order != b.sort_order else String(a.id) < String(b.id))
	return result


func get_track(track_id: StringName) -> BaseUpgradeData:
	return _tracks.get(track_id, null)


func level_of(track_id: StringName) -> int:
	return _levels.get(track_id, 0)


func is_maxed(track_id: StringName) -> bool:
	var track: BaseUpgradeData = get_track(track_id)
	return track == null or level_of(track_id) >= track.max_level()


func next_level(track_id: StringName) -> BaseUpgradeLevel:
	var track: BaseUpgradeData = get_track(track_id)
	return null if track == null else track.next_level(level_of(track_id))


func can_buy(track_id: StringName, wallet: Wallet, sources: Array[Inventory]) -> bool:
	var level: BaseUpgradeLevel = next_level(track_id)
	if level == null:
		return false
	if level.containers > 0 and container_count() + level.containers > config.max_containers:
		return false
	var cost: UpgradeCost = level.cost if level.cost != null else UpgradeCost.new()
	return wallet.can_afford(cost.money) and ItemSources.has_all(sources, cost.material_totals())


## Buys the next level, taking exactly its cost. Takes nothing and returns false if it cannot.
func buy(track_id: StringName, wallet: Wallet, sources: Array[Inventory]) -> bool:
	if not can_buy(track_id, wallet, sources):
		return false
	var level: BaseUpgradeLevel = next_level(track_id)
	var cost: UpgradeCost = level.cost if level.cost != null else UpgradeCost.new()
	wallet.spend(cost.money)
	ItemSources.take_all(sources, cost.material_totals())
	set_level(track_id, level_of(track_id) + 1)
	return true


func set_level(track_id: StringName, level: int) -> void:
	var track: BaseUpgradeData = get_track(track_id)
	if track == null:
		push_warning("BaseUpgrades: unknown upgrade '%s'" % track_id)
		return
	var clamped: int = clampi(level, 0, track.max_level())
	if clamped == 0:
		_levels.erase(track_id)
	else:
		_levels[track_id] = clamped
	changed.emit()


func container_count() -> int:
	return mini(config.start_containers + _sum(func(level: BaseUpgradeLevel) -> int: return level.containers), config.max_containers)


func slots_per_container() -> int:
	return config.start_slots_per_container + _sum(func(level: BaseUpgradeLevel) -> int: return level.storage_slots)


func unlocked_stations() -> Array[StringName]:
	var result: Array[StringName] = config.start_stations.duplicate()
	for track_id: StringName in _levels:
		var track: BaseUpgradeData = _tracks[track_id]
		for i: int in _levels[track_id]:
			var station: StringName = track.levels[i].unlock_station
			if station != &"" and not result.has(station):
				result.append(station)
	return result


## The inventory grid (empty station) is always available.
func is_station_unlocked(station: StringName) -> bool:
	return station == &"" or unlocked_stations().has(station)


func _sum(value_of: Callable) -> int:
	var total: int = 0
	for track_id: StringName in _levels:
		var track: BaseUpgradeData = _tracks[track_id]
		for i: int in _levels[track_id]:
			total += int(value_of.call(track.levels[i]))
	return total


func to_save_dict() -> Dictionary:
	var levels: Dictionary = {}
	for track_id: StringName in _levels:
		levels[String(track_id)] = _levels[track_id]
	return {"levels": levels}


func load_save_dict(data: Dictionary) -> void:
	_levels.clear()
	var levels: Variant = data.get("levels", {})
	if typeof(levels) == TYPE_DICTIONARY:
		for key: Variant in levels:
			var track_id := StringName(str(key))
			if not _tracks.has(track_id):
				push_warning("BaseUpgrades: skipping unknown upgrade '%s' in save" % track_id)
				continue
			_levels[track_id] = clampi(int(levels[key]), 0, _tracks[track_id].max_level())
	changed.emit()
