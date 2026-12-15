class_name Hud
extends CanvasLayer
## HUD: health bar, stamina bar (hidden when full), dash cooldown bar (hidden when ready),
## the hotbar with the selected slot, and the countdown of the soonest-expiring death bag.
## Phase 5 adds the clock and money, the active quest tracker, the minimap, the interact prompt
## and short messages (Events.message_posted).

var player: Player

@export var bag_warning_time: float = 30.0
## The stamina bar is this many pixels wide per point of max stamina, so upgrades make it longer.
@export var stamina_bar_pixels_per_point: float = 0.8
@export var stamina_bar_max_width: float = 240.0
@export var message_time: float = 3.0
@export var minimap_size: Vector2 = Vector2(96, 72)
@export var tracker_max_quests: int = 3

@onready var health_bar: ProgressBar = %HealthBar
@onready var health_label: Label = %HealthLabel
@onready var bag_label: Label = %BagLabel
@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var dash_bar: ProgressBar = %DashBar
@onready var hotbar: HBoxContainer = %Hotbar

var _hotbar_slots: Array[ItemSlotView] = []
var clock_label: Label
var tracker_label: Label
var prompt_label: Label
var message_label: Label
var minimap: WorldMapView
var _message_left: float = 0.0


func _ready() -> void:
	stamina_bar.visible = false
	dash_bar.visible = false
	for i: int in PlayerInventory.HOTBAR_SIZE:
		var slot := ItemSlotView.new()
		slot.focus_mode = Control.FOCUS_NONE
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hotbar.add_child(slot)
		_hotbar_slots.append(slot)
	var top_left := VBoxContainer.new()
	top_left.position = Vector2(6, 4)
	top_left.add_theme_constant_override(&"separation", 1)
	add_child(top_left)
	clock_label = MenuScreen.make_label()
	clock_label.add_theme_font_size_override(&"font_size", 8)
	top_left.add_child(clock_label)
	tracker_label = MenuScreen.make_label("", Color("e8d7a8"))
	tracker_label.add_theme_font_size_override(&"font_size", 8)
	top_left.add_child(tracker_label)
	minimap = WorldMapView.new()
	minimap.follow_player = true
	minimap.visible = false
	minimap.size = minimap_size
	minimap.position = Vector2(get_viewport().get_visible_rect().size.x - minimap_size.x - 6, 6)
	add_child(minimap)
	prompt_label = MenuScreen.make_label()
	prompt_label.add_theme_font_size_override(&"font_size", 8)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.size = Vector2(240, 12)
	prompt_label.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - 120, get_viewport().get_visible_rect().size.y - 40)
	add_child(prompt_label)
	message_label = MenuScreen.make_label("", Color("f2c23d"))
	message_label.add_theme_font_size_override(&"font_size", 8)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.size = Vector2(400, 12)
	message_label.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - 200, 40)
	message_label.visible = false
	add_child(message_label)
	Events.message_posted.connect(show_message)
	Events.quest_completed.connect(func(quest_id: StringName) -> void:
		var quest: QuestData = QuestManager.get_quest(quest_id)
		show_message("Quest complete: %s" % (quest.display_name if quest != null else String(quest_id))))
	QuestManager.changed.connect(_refresh_tracker)


func bind_player(p_player: Player) -> void:
	if player != null:
		player.stamina_changed.disconnect(_on_stamina_changed)
		player.health_changed.disconnect(_on_health_changed)
		player.dash_cooldown_changed.disconnect(_on_dash_cooldown_changed)
		player.inventory.hotbar.changed.disconnect(_refresh_hotbar)
		player.inventory.selection_changed.disconnect(_on_selection_changed)
	player = p_player
	player.stamina_changed.connect(_on_stamina_changed)
	player.health_changed.connect(_on_health_changed)
	player.dash_cooldown_changed.connect(_on_dash_cooldown_changed)
	player.inventory.hotbar.changed.connect(_refresh_hotbar)
	player.inventory.selection_changed.connect(_on_selection_changed)
	for i: int in _hotbar_slots.size():
		_hotbar_slots[i].setup(player.inventory.hotbar, i)
	_refresh_hotbar()
	_on_stamina_changed(player.stamina.current, player.stamina.maximum)
	_on_health_changed(player.health.current, player.health.max_hp)
	_on_dash_cooldown_changed(player.dash_cooldown.progress())
	player.inventory.changed.connect(_refresh_tracker)
	_refresh_tracker()


## Shows the minimap for a world (overworld only).
func bind_world(world_map: WorldMapData, discovery: DiscoveryMap) -> void:
	minimap.setup(world_map, discovery, player)
	minimap.visible = world_map != null
	bag_label.position.y = minimap.position.y + minimap_size.y + 4.0


func show_message(text: String) -> void:
	message_label.text = text
	message_label.visible = true
	_message_left = message_time


## Up to tracker_max_quests active quests with their objectives.
func _refresh_tracker() -> void:
	if player == null:
		return
	var quests: QuestLog = QuestManager.quest_log
	var lines: PackedStringArray = []
	var ids: Array[StringName] = quests.active_ids()
	for i: int in mini(ids.size(), tracker_max_quests):
		var quest: QuestData = quests.get_quest(ids[i])
		lines.append(quest.display_name + ("  (turn in)" if quests.is_ready(ids[i], player.inventory) else ""))
		for j: int in quest.objectives.size():
			var objective: QuestObjective = quest.objectives[j]
			lines.append("  %s %d/%d" % [objective.describe(ItemDB.catalog), quests.objective_progress(ids[i], j, player.inventory), objective.count])
	tracker_label.text = "\n".join(lines)


func _process(delta: float) -> void:
	clock_label.text = "%s   Money %d   Net worth %d" % [WorldTime.format(), GameState.wallet, BaseManager.net_worth]
	if _message_left > 0.0:
		_message_left -= delta
		message_label.visible = _message_left > 0.0
	if player != null:
		var target: Interactable = player.nearest_interactable() if player.is_alive() else null
		var text: String = target.prompt() if target != null else ""
		prompt_label.text = "[%s] %s" % [_interact_key(), text] if text != "" else ""
	var soonest: DeathBag = null
	for node: Node in get_tree().get_nodes_in_group(DeathBag.GROUP):
		var bag: DeathBag = node as DeathBag
		if bag != null and not bag.is_queued_for_deletion() and (soonest == null or bag.time_left < soonest.time_left):
			soonest = bag
	bag_label.visible = soonest != null
	if soonest != null:
		bag_label.text = "Dropped items %s" % DeathBag.format_time(soonest.time_left)
		bag_label.modulate = Color("d0453f") if soonest.time_left <= bag_warning_time else Color.WHITE


func _on_health_changed(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current
	health_label.text = "%d/%d" % [current, maximum]


func _on_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.custom_minimum_size.x = minf(maximum * stamina_bar_pixels_per_point, stamina_bar_max_width)
	stamina_bar.value = current
	stamina_bar.visible = current < maximum


func _on_dash_cooldown_changed(progress: float) -> void:
	# The bar fills up as the dash recharges.
	dash_bar.value = 1.0 - progress
	dash_bar.visible = progress > 0.0


func _refresh_hotbar() -> void:
	for i: int in _hotbar_slots.size():
		_hotbar_slots[i].refresh()
		_hotbar_slots[i].set_selected(i == player.inventory.selected)


func _on_selection_changed(_index: int) -> void:
	_refresh_hotbar()


func _interact_key() -> String:
	return "X" if InputDevice.is_controller() else "F"
