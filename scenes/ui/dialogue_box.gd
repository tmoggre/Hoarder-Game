class_name DialogueBox
extends MenuScreen
## Talking to an NPC (Events.dialogue_requested): their dialogue pages, then a menu of their quests
## (offer, progress, turn in), shop and activity. Buttons work with mouse and controller (ui_accept).

var player: Player
var npc: NpcData
var page: int = 0

var name_label: Label
var text_label: Label
var options: VBoxContainer


func _init() -> void:
	super()
	var panel: PanelContainer = make_panel(Vector2(300, 150))
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	panel.add_child(box)
	name_label = make_label("", Color("f2c23d"))
	box.add_child(name_label)
	text_label = make_label()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(286, 0)
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(text_label)
	options = VBoxContainer.new()
	options.add_theme_constant_override(&"separation", 2)
	box.add_child(options)


func _ready() -> void:
	super()
	Events.dialogue_requested.connect(func(p: Node, data: Resource) -> void: start(p as Player, data as NpcData))


func start(p_player: Player, p_npc: NpcData) -> bool:
	if p_player == null or p_npc == null or not open_menu():
		return false
	player = p_player
	npc = p_npc
	page = 0
	name_label.text = npc.display_name
	if npc.dialogue != null and not npc.dialogue.pages.is_empty():
		_show_page()
	else:
		show_menu("What do you need?")
	return true


func _show_page() -> void:
	text_label.text = npc.dialogue.pages[page]
	_set_options([["Next" if page < npc.dialogue.pages.size() - 1 else "Continue", _next_page]])


func _next_page() -> void:
	page += 1
	if npc.dialogue != null and page < npc.dialogue.pages.size():
		_show_page()
	else:
		show_menu("")


## The NPC's options: quests, shop, activity, goodbye.
func show_menu(text: String) -> void:
	if text != "":
		text_label.text = text
	var entries: Array = []
	for quest: QuestData in QuestManager.quest_log.quests_from(npc.id):
		match QuestManager.quest_log.status_of(quest.id, player.inventory):
			QuestLog.Status.AVAILABLE:
				entries.append(["New quest: %s" % quest.display_name, _show_offer.bind(quest)])
			QuestLog.Status.READY:
				entries.append(["Turn in: %s" % quest.display_name, _turn_in.bind(quest)])
			QuestLog.Status.ACTIVE:
				entries.append(["Quest: %s" % quest.display_name, _show_progress.bind(quest)])
	if npc.shop_id != &"":
		entries.append(["Shop", _open_shop])
	if npc.activity_id != &"":
		var activity: ActivityData = WorldDB.get_activity(npc.activity_id)
		if activity != null:
			entries.append([activity.display_name, _start_activity])
	entries.append(["Goodbye", close_menu])
	_set_options(entries)


func _show_offer(quest: QuestData) -> void:
	text_label.text = "%s\n%s\nReward: %s" % [quest.description, describe_objectives(quest, null), describe_rewards(quest)]
	_set_options([["Accept", _accept.bind(quest)], ["Not now", show_menu.bind("")]])


func _accept(quest: QuestData) -> void:
	if QuestManager.accept(quest.id):
		Events.quest_accepted.emit(quest.id)
	show_menu("Good luck!")


func _show_progress(quest: QuestData) -> void:
	text_label.text = "%s\n%s" % [quest.display_name, describe_objectives(quest, player.inventory)]
	_set_options([["Back", show_menu.bind("")]])


func _turn_in(quest: QuestData) -> void:
	if QuestManager.turn_in(quest.id, player):
		var thanks: String = quest.completion_text if quest.completion_text != "" else "Thank you!"
		show_menu("%s\nYou got: %s" % [thanks, describe_rewards(quest)])
	else:
		show_menu("You don't have everything yet.")


func _open_shop() -> void:
	var p: Player = player
	var shop_id: StringName = npc.shop_id
	close_menu()
	Events.shop_requested.emit(p, shop_id)


func _start_activity() -> void:
	var p: Player = player
	var activity_id: StringName = npc.activity_id
	close_menu()
	Events.activity_requested.emit(p, activity_id)


func option_texts() -> Array[String]:
	var texts: Array[String] = []
	for child: Node in options.get_children():
		if not child.is_queued_for_deletion():
			texts.append((child as Button).text)
	return texts


## Presses the option with this text (tests and scripted input).
func choose(text: String) -> bool:
	for child: Node in options.get_children():
		var button: Button = child as Button
		if button != null and not button.is_queued_for_deletion() and button.text == text:
			button.pressed.emit()
			return true
	return false


func _set_options(entries: Array) -> void:
	for child: Node in options.get_children():
		options.remove_child(child)
		child.queue_free()
	for entry: Array in entries:
		var button: Button = make_button(entry[0])
		button.pressed.connect(entry[1])
		options.add_child(button)
	if is_open:
		_focus_first.call_deferred()


## Gives the first option controller focus (deferred, after the options are rebuilt).
func _focus_first() -> void:
	if is_open and options.get_child_count() > 0:
		(options.get_child(0) as Control).grab_focus()


static func describe_objectives(quest: QuestData, inventory: PlayerInventory) -> String:
	var lines: PackedStringArray = []
	for i: int in quest.objectives.size():
		var objective: QuestObjective = quest.objectives[i]
		var progress: int = QuestManager.quest_log.objective_progress(quest.id, i, inventory)
		lines.append("- %s %d/%d" % [objective.describe(ItemDB.catalog), progress, objective.count])
	return "\n".join(lines)


static func describe_rewards(quest: QuestData) -> String:
	var parts: PackedStringArray = []
	if quest.reward_money > 0:
		parts.append("%d money" % quest.reward_money)
	for stack: ItemStack in quest.reward_stacks():
		var item: ItemData = ItemDB.get_item(stack.item_id)
		parts.append("%d %s" % [stack.count, item.display_name if item != null else String(stack.item_id)])
	for faction_id: StringName in quest.reward_reputation:
		var faction: FactionData = FactionManager.get_faction(faction_id)
		parts.append("%+d %s reputation" % [roundi(quest.reward_reputation[faction_id]), faction.display_name if faction != null else String(faction_id)])
	return ", ".join(parts) if not parts.is_empty() else "nothing"
