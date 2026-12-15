class_name QuestsPanel
extends VBoxContainer
## The Quests tab of the inventory screen: active quests with objective progress (gather progress
## counts the bound player's items), then completed quests.

var player: Player
var text_label: Label


func _init() -> void:
	name = "Quests"
	text_label = MenuScreen.make_label()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(text_label)


func bind_player(p_player: Player) -> void:
	player = p_player
	if not QuestManager.changed.is_connected(refresh):
		QuestManager.changed.connect(refresh)
	refresh()


func refresh() -> void:
	text_label.text = describe(player.inventory if player != null else null)


static func describe(inventory: PlayerInventory) -> String:
	var quests: QuestLog = QuestManager.quest_log
	var lines: PackedStringArray = ["Active quests"]
	var active: Array[StringName] = quests.active_ids()
	if active.is_empty():
		lines.append("  None. Talk to people in town with a ! over their head.")
	for quest_id: StringName in active:
		var quest: QuestData = quests.get_quest(quest_id)
		var giver: NpcData = WorldDB.get_npc(quest.giver_npc_id)
		var ready: String = "  (ready to turn in)" if quests.is_ready(quest_id, inventory) else ""
		lines.append("%s - from %s%s" % [quest.display_name, giver.display_name if giver != null else String(quest.giver_npc_id), ready])
		for i: int in quest.objectives.size():
			var objective: QuestObjective = quest.objectives[i]
			lines.append("    %s %d/%d" % [objective.describe(ItemDB.catalog), quests.objective_progress(quest_id, i, inventory), objective.count])
	var done: PackedStringArray = []
	for resource: Resource in quests.catalog.entries():
		if quests.times_completed(resource.get(&"id")) > 0:
			done.append(String(resource.get(&"display_name")))
	lines.append("")
	lines.append("Completed: %s" % (", ".join(done) if not done.is_empty() else "none"))
	return "\n".join(lines)
