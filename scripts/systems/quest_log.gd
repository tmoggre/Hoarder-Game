class_name QuestLog
extends RefCounted
## Active and completed quests and their progress. Kill objectives count kills after the quest is
## accepted; gather objectives read the turning-in player's inventory. Saved by quest id.

signal changed
signal quest_accepted(quest_id: StringName)
signal quest_completed(quest_id: StringName)

enum Status { UNAVAILABLE, AVAILABLE, ACTIVE, READY, COMPLETED }

var catalog: ResourceCatalog
## quest_id -> kill count per objective index (0 for gather objectives).
var active: Dictionary[StringName, Array] = {}
## quest_id -> times completed.
var completed: Dictionary[StringName, int] = {}


func _init(p_catalog: ResourceCatalog) -> void:
	catalog = p_catalog


func get_quest(quest_id: StringName) -> QuestData:
	return catalog.get_entry(quest_id) as QuestData


func is_active(quest_id: StringName) -> bool:
	return active.has(quest_id)


func times_completed(quest_id: StringName) -> int:
	return completed.get(quest_id, 0)


func can_accept(quest_id: StringName) -> bool:
	var quest: QuestData = get_quest(quest_id)
	if quest == null or is_active(quest_id):
		return false
	if times_completed(quest_id) > 0 and not quest.repeatable:
		return false
	return quest.requires_quest_id == &"" or times_completed(quest.requires_quest_id) > 0


## The quest's state for the player whose inventory is given (READY means it can be turned in).
func status_of(quest_id: StringName, inventory: PlayerInventory = null) -> Status:
	if is_active(quest_id):
		return Status.READY if inventory != null and is_ready(quest_id, inventory) else Status.ACTIVE
	if can_accept(quest_id):
		return Status.AVAILABLE
	if times_completed(quest_id) > 0:
		return Status.COMPLETED
	return Status.UNAVAILABLE


func accept(quest_id: StringName) -> bool:
	if not can_accept(quest_id):
		return false
	var counts: Array = []
	counts.resize(get_quest(quest_id).objectives.size())
	counts.fill(0)
	active[quest_id] = counts
	quest_accepted.emit(quest_id)
	changed.emit()
	return true


func abandon(quest_id: StringName) -> void:
	if active.erase(quest_id):
		changed.emit()


## Counts a kill for every active kill objective that matches and is not finished yet.
func record_kill(enemy_id: StringName) -> void:
	var any: bool = false
	for quest_id: StringName in active:
		var quest: QuestData = get_quest(quest_id)
		var counts: Array = active[quest_id]
		for i: int in quest.objectives.size():
			var kill: KillObjective = quest.objectives[i] as KillObjective
			if kill != null and kill.matches(enemy_id) and int(counts[i]) < kill.count:
				counts[i] = int(counts[i]) + 1
				any = true
	if any:
		changed.emit()


## Progress toward one objective, capped at its count.
func objective_progress(quest_id: StringName, index: int, inventory: PlayerInventory) -> int:
	var quest: QuestData = get_quest(quest_id)
	if quest == null or not is_active(quest_id) or index < 0 or index >= quest.objectives.size():
		return 0
	var objective: QuestObjective = quest.objectives[index]
	if objective is GatherObjective:
		var have: int = inventory.count_of((objective as GatherObjective).item_id) if inventory != null else 0
		return mini(have, objective.count)
	return mini(int(active[quest_id][index]), objective.count)


## True if every objective is met: kills counted and the inventory holds all gathered items.
func is_ready(quest_id: StringName, inventory: PlayerInventory) -> bool:
	var quest: QuestData = get_quest(quest_id)
	if quest == null or not is_active(quest_id):
		return false
	for i: int in quest.objectives.size():
		var objective: QuestObjective = quest.objectives[i]
		if objective.counts_kills() and int(active[quest_id][i]) < objective.count:
			return false
	var totals: Dictionary[StringName, int] = quest.gather_totals()
	for item_id: StringName in totals:
		if inventory == null or inventory.count_of(item_id) < totals[item_id]:
			return false
	return true


## Hands the quest in: takes the gathered items, gives the rewards and marks it completed.
## Reward items that do not fit are appended to `leftovers` for the caller to drop.
## Does nothing and returns false if the quest is not ready.
func turn_in(quest_id: StringName, inventory: PlayerInventory, wallet: Wallet, leftovers: Array[ItemStack] = []) -> bool:
	if not is_ready(quest_id, inventory):
		return false
	var quest: QuestData = get_quest(quest_id)
	var totals: Dictionary[StringName, int] = quest.gather_totals()
	for item_id: StringName in totals:
		inventory.remove(item_id, totals[item_id])
	if quest.reward_money > 0:
		wallet.add(quest.reward_money)
	for stack: ItemStack in quest.reward_stacks():
		var left: int = inventory.add(stack.item_id, stack.count)
		if left > 0:
			leftovers.append(ItemStack.new(stack.item_id, left))
	active.erase(quest_id)
	completed[quest_id] = times_completed(quest_id) + 1
	quest_completed.emit(quest_id)
	changed.emit()
	return true


## Quests this NPC gives, in id order.
func quests_from(npc_id: StringName) -> Array[QuestData]:
	var result: Array[QuestData] = []
	for resource: Resource in catalog.entries():
		var quest: QuestData = resource as QuestData
		if quest.giver_npc_id == npc_id:
			result.append(quest)
	return result


func active_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(active.keys())
	result.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return result


func reset() -> void:
	active.clear()
	completed.clear()
	changed.emit()


func to_save_dict() -> Dictionary:
	var active_out: Dictionary = {}
	for quest_id: StringName in active:
		active_out[String(quest_id)] = active[quest_id].duplicate()
	var completed_out: Dictionary = {}
	for quest_id: StringName in completed:
		completed_out[String(quest_id)] = completed[quest_id]
	return {"active": active_out, "completed": completed_out}


## Unknown quest ids are logged and skipped. Kill counts are fitted to the quest's current objectives.
func load_save_dict(data: Dictionary) -> void:
	active.clear()
	completed.clear()
	var saved_completed: Dictionary = data.get("completed", {})
	for key: Variant in saved_completed:
		var quest_id := StringName(str(key))
		if get_quest(quest_id) == null:
			push_warning("QuestLog: unknown quest '%s' in save" % quest_id)
			continue
		completed[quest_id] = maxi(0, int(saved_completed[key]))
	var saved_active: Dictionary = data.get("active", {})
	for key: Variant in saved_active:
		var quest_id := StringName(str(key))
		var quest: QuestData = get_quest(quest_id)
		if quest == null:
			push_warning("QuestLog: unknown quest '%s' in save" % quest_id)
			continue
		var saved_counts: Array = saved_active[key] if typeof(saved_active[key]) == TYPE_ARRAY else []
		var counts: Array = []
		for i: int in quest.objectives.size():
			var value: int = int(saved_counts[i]) if i < saved_counts.size() else 0
			counts.append(clampi(value, 0, quest.objectives[i].count) if quest.objectives[i].counts_kills() else 0)
		active[quest_id] = counts
	changed.emit()
