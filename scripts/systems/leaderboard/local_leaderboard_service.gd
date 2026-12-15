class_name LocalLeaderboardService
extends LeaderboardService
## Offline leaderboard stored in a JSON file on this machine: one entry per save id, checked with
## LeaderboardRules exactly like a server would. Supports wiping the board and a ban list.

var rules: LeaderboardRules
var path: String
var _entries: Dictionary[String, LeaderboardEntry] = {}
var _banned: Dictionary = {}


func _init(p_path: String = "user://leaderboard.json", p_rules: LeaderboardRules = LeaderboardRules.new()) -> void:
	path = p_path
	rules = p_rules
	_load()


func display_name() -> String:
	return "Local leaderboard (offline)"


func submit(entry: LeaderboardEntry) -> Dictionary:
	var reason: String = rules.check(entry, _entries.get(entry.save_id, null), _banned)
	if reason != "":
		return {"ok": false, "reason": reason}
	_entries[entry.save_id] = entry
	_save()
	return {"ok": true, "reason": ""}


func fetch_top(count: int) -> Array[LeaderboardEntry]:
	var sorted: Array[LeaderboardEntry] = _sorted()
	return sorted.slice(0, maxi(count, 0))


func rank_of(save_id: String) -> int:
	var sorted: Array[LeaderboardEntry] = _sorted()
	for i: int in sorted.size():
		if sorted[i].save_id == save_id:
			return i + 1
	return 0


func entry_count() -> int:
	return _entries.size()


## Removes every entry (keeps the ban list).
func wipe() -> void:
	_entries.clear()
	_save()


## Removes the save's entry and refuses its future submissions.
func ban(save_id: String) -> void:
	_banned[save_id] = true
	_entries.erase(save_id)
	_save()


func unban(save_id: String) -> void:
	_banned.erase(save_id)
	_save()


func is_banned(save_id: String) -> bool:
	return _banned.has(save_id)


func _sorted() -> Array[LeaderboardEntry]:
	var result: Array[LeaderboardEntry] = []
	result.assign(_entries.values())
	result.sort_custom(func(a: LeaderboardEntry, b: LeaderboardEntry) -> bool:
		if a.net_worth != b.net_worth:
			return a.net_worth > b.net_worth
		return a.submitted_at < b.submitted_at)
	return result


func _save() -> void:
	var entries: Array = []
	for entry: LeaderboardEntry in _entries.values():
		entries.append(entry.to_dict())
	var err: Error = SaveFile.write_atomic(path, {"entries": entries, "banned": _banned.keys()})
	if err != OK:
		push_warning("LocalLeaderboardService: cannot write %s: %s" % [path, error_string(err)])


func _load() -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Dictionary = SaveFile.read(path)
	for value: Variant in data.get("entries", []):
		if typeof(value) == TYPE_DICTIONARY:
			var entry: LeaderboardEntry = LeaderboardEntry.from_dict(value)
			# Entries edited in the file lose their place.
			if entry.save_id != "" and rules.signature_for(entry) == entry.signature:
				_entries[entry.save_id] = entry
	for save_id: Variant in data.get("banned", []):
		_banned[str(save_id)] = true
