class_name QuestData
extends Resource
## A quest (docs/BUILD_GUIDE.md phase 5, step 7). Content lives in res://data/quests/*.tres.
## `reward_items` holds {"item_id": &"pearl", "count": 1} entries. Phase 7: `reward_reputation`
## (faction_id -> amount, negative to lower) and `world_event_id`, fired through Events.world_event on turn-in.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## The NpcData id of the NPC who gives the quest and takes it back.
@export var giver_npc_id: StringName = &""
@export var objectives: Array[QuestObjective] = []
@export var reward_money: int = 0
@export var reward_items: Array[Dictionary] = []
## faction_id -> reputation change on turn-in.
@export var reward_reputation: Dictionary[StringName, float] = {}
## A WorldEventData id fired on turn-in, or empty.
@export var world_event_id: StringName = &""
@export var repeatable: bool = false
## Another quest that must be completed first, or empty.
@export var requires_quest_id: StringName = &""
## What the giver says on turn-in.
@export_multiline var completion_text: String = ""


static func reward(item_id: StringName, count: int) -> Dictionary:
	return {"item_id": item_id, "count": count}


## Needed count per item over all gather objectives (repeated ids added together).
func gather_totals() -> Dictionary[StringName, int]:
	var totals: Dictionary[StringName, int] = {}
	for objective: QuestObjective in objectives:
		var gather: GatherObjective = objective as GatherObjective
		if gather != null and gather.item_id != &"" and gather.count > 0:
			totals[gather.item_id] = totals.get(gather.item_id, 0) + gather.count
	return totals


## Reward items as stacks, skipping empty entries.
func reward_stacks() -> Array[ItemStack]:
	var result: Array[ItemStack] = []
	for entry: Dictionary in reward_items:
		var item_id := StringName(entry.get("item_id", &""))
		var count: int = int(entry.get("count", 0))
		if item_id != &"" and count > 0:
			result.append(ItemStack.new(item_id, count))
	return result
