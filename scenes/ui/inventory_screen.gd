class_name InventoryScreen
extends CanvasLayer
## Inventory screen, opened and closed with `inventory`. Pauses the game while open.
## Sections: main grid, hotbar row, ammo column, equipment, 3x3 crafting with output, stats,
## the Upgrades tab (UpgradesPanel), the Quests tab (QuestsPanel), the Recipes tab and the
## Factions tab (FactionsPanel, reputation). `hotbar_next` / `hotbar_prev` switch tabs.
## Mouse: left click picks up and places, right click splits or places one, shift + click quick-moves.
## Controller: the focused slot is the cursor (d-pad or left stick), ui_accept, ui_split_stack, ui_quick_move.

signal opened
signal closed

const OPEN_MENUS_GROUP: StringName = &"open_menus"
const PERCENT_STATS: Array[StringName] = [&"crit_chance", &"ammo_save_chance"]

@export var crafting_station: StringName = &""

var player: Player
var cursor := InventoryCursor.new()
var crafting_grid: Inventory
var is_open: bool = false

var _views: Array[ItemSlotView] = []
var _output_view: ItemSlotView
var _first_slot: ItemSlotView
var _detail_source: ItemSlotView

@onready var tabs: TabContainer = %Tabs
@onready var upgrades_panel: UpgradesPanel = %Upgrades
@onready var equipment_grid: GridContainer = %EquipmentGrid
@onready var main_grid: GridContainer = %MainGrid
@onready var hotbar_row: GridContainer = %HotbarRow
@onready var ammo_column: VBoxContainer = %AmmoColumn
@onready var crafting_cells: GridContainer = %CraftingGrid
@onready var output_holder: Control = %OutputHolder
@onready var stats_label: Label = %StatsLabel
@onready var details_label: Label = %DetailsLabel
@onready var held_view: ItemSlotView = ItemSlotView.new()
var quests_panel := QuestsPanel.new()
var recipe_browser := RecipeBrowser.new()
var factions_panel := FactionsPanel.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	held_view.focus_mode = Control.FOCUS_NONE
	held_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held_view.flat = true
	held_view.visible = false
	held_view.z_index = 10
	add_child(held_view)
	cursor.changed.connect(_refresh_held)
	tabs.add_child(quests_panel)
	recipe_browser.name = "Recipes"
	tabs.add_child(recipe_browser)
	tabs.add_child(factions_panel)
	tabs.tab_changed.connect(_on_tab_changed)


func bind_player(p_player: Player) -> void:
	player = p_player
	crafting_grid = Inventory.new(player.inventory.catalog, 9)
	_build_slots()
	upgrades_panel.bind_player(player)
	quests_panel.bind_player(player)
	recipe_browser.setup(RecipeBook.index(), player)
	player.inventory.changed.connect(_refresh_all)
	player.equipment.changed.connect(_refresh_all)
	crafting_grid.changed.connect(_refresh_all)
	player.stats.stat_changed.connect(func(_n: StringName, _v: float) -> void: _refresh_stats())
	_refresh_all()


func _unhandled_input(event: InputEvent) -> void:
	if player == null:
		return
	if event.is_action_pressed(&"inventory"):
		if is_open:
			close()
		elif get_tree().get_nodes_in_group(OPEN_MENUS_GROUP).is_empty():
			open()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"hotbar_next"):
		tabs.current_tab = posmod(tabs.current_tab + 1, tabs.get_tab_count())
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"hotbar_prev"):
		tabs.current_tab = posmod(tabs.current_tab - 1, tabs.get_tab_count())
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not is_open or not held_view.visible:
		return
	# The held stack follows the mouse, or sits on the focused slot with a controller.
	var focused: Control = get_viewport().gui_get_focus_owner()
	if InputDevice.is_controller() and focused != null:
		held_view.global_position = focused.global_position + Vector2(8, -8)
	else:
		held_view.global_position = held_view.get_global_mouse_position() + Vector2(4, 4)


func open() -> void:
	is_open = true
	visible = true
	add_to_group(OPEN_MENUS_GROUP)
	get_tree().paused = true
	tabs.current_tab = 0
	_refresh_all()
	if _first_slot != null:
		_first_slot.grab_focus()
	opened.emit()


## Closes the screen. The held stack and the crafting grid go back to the inventory;
## anything that does not fit is dropped at the player's feet.
func close() -> void:
	_drop_leftover(cursor.return_to(player.inventory))
	for i: int in crafting_grid.size():
		var stack: ItemStack = crafting_grid.stack_at(i)
		if stack != null:
			crafting_grid.set_stack(i, null)
			var left: int = player.inventory.add(stack.item_id, stack.count)
			_drop_leftover(null if left == 0 else ItemStack.new(stack.item_id, left))
	is_open = false
	visible = false
	remove_from_group(OPEN_MENUS_GROUP)
	get_tree().paused = false
	closed.emit()


func _drop_leftover(stack: ItemStack) -> void:
	if stack != null:
		Pickup.spawn(player.get_parent(), stack.item_id, stack.count, player.global_position)


## Moves the controller cursor into the tab that was switched to.
func _on_tab_changed(_tab: int) -> void:
	if not is_open:
		return
	if tabs.get_current_tab_control() == upgrades_panel:
		upgrades_panel.refresh()
		upgrades_panel.focus_first()
	elif tabs.get_current_tab_control() == quests_panel:
		quests_panel.refresh()
	elif tabs.get_current_tab_control() == factions_panel:
		factions_panel.refresh()
	elif tabs.get_current_tab_control() == recipe_browser:
		if recipe_browser.selected != &"":
			recipe_browser.select_item(recipe_browser.selected, false)
		recipe_browser.focus_first()
	elif _first_slot != null:
		_first_slot.grab_focus()


# --- building the slots ---

func _build_slots() -> void:
	for view: ItemSlotView in _views:
		view.queue_free()
	_views.clear()
	for i: int in Equipment.SLOT_NAMES.size():
		# Two columns: armor on the left, accessories on the right.
		@warning_ignore("integer_division")
		var slot: int = (i / 2) if i % 2 == 0 else 4 + i / 2
		_add_view(equipment_grid, player.equipment, slot, String(Equipment.SLOT_NAMES[slot]))
	for i: int in PlayerInventory.MAIN_SIZE:
		_add_view(main_grid, player.inventory.main, i)
	for i: int in PlayerInventory.HOTBAR_SIZE:
		var view: ItemSlotView = _add_view(hotbar_row, player.inventory.hotbar, i)
		if i == 0:
			_first_slot = view
	for i: int in PlayerInventory.AMMO_SIZE:
		_add_view(ammo_column, player.inventory.ammo, i, "ammo")
	for i: int in crafting_grid.size():
		_add_view(crafting_cells, crafting_grid, i)
	_output_view = ItemSlotView.new()
	_output_view.primary_pressed.connect(_on_output_take)
	_output_view.split_pressed.connect(_on_output_take)
	_output_view.quick_move_pressed.connect(_on_output_quick_move)
	_output_view.hovered.connect(_on_hovered)
	output_holder.add_child(_output_view)


func _add_view(parent: Control, inventory: Inventory, index: int, placeholder: String = "") -> ItemSlotView:
	var view: ItemSlotView = ItemSlotView.new().setup(inventory, index, placeholder)
	view.primary_pressed.connect(_on_primary)
	view.split_pressed.connect(_on_split)
	view.quick_move_pressed.connect(_on_quick_move)
	view.hovered.connect(_on_hovered)
	parent.add_child(view)
	_views.append(view)
	return view


# --- slot actions ---

func _on_primary(view: ItemSlotView) -> void:
	cursor.primary(view.inventory, view.index)


func _on_split(view: ItemSlotView) -> void:
	cursor.secondary(view.inventory, view.index)


func _on_quick_move(view: ItemSlotView) -> void:
	if cursor.is_holding():
		return
	InventoryCursor.quick_move(view.inventory, view.index, quick_move_targets(view.inventory, view.index))


## Where shift-click sends a slot's stack.
func quick_move_targets(from: Inventory, index: int) -> Array[Inventory]:
	var pinv: PlayerInventory = player.inventory
	var stack: ItemStack = from.stack_at(index)
	var targets: Array[Inventory] = []
	if stack == null:
		return targets
	if from == player.equipment or from == crafting_grid:
		return pinv.pickup_order(stack.item_id)
	var item: ItemData = pinv.catalog.get_item(stack.item_id)
	if item != null and item.is_equipment():
		targets.append(player.equipment)
	if from == pinv.hotbar:
		targets.append(pinv.main)
	elif from == pinv.main:
		if item != null and item.category == ItemData.Category.AMMO:
			targets.append(pinv.ammo)
		targets.append(pinv.hotbar)
	elif from == pinv.ammo:
		targets.append(pinv.main)
		targets.append(pinv.hotbar)
	return targets


## Taking the output crafts once onto the cursor.
func _on_output_take(_view: ItemSlotView) -> void:
	var recipe: Recipe = current_recipe()
	if recipe == null:
		return
	var max_stack: int = player.inventory.catalog.max_stack(recipe.output_id)
	if cursor.is_holding():
		if cursor.held.item_id != recipe.output_id or cursor.held.count + recipe.output_count > max_stack:
			return
	if not Crafting.consume(recipe, crafting_grid):
		return
	if cursor.is_holding():
		cursor.held.count += recipe.output_count
		cursor.changed.emit()
	else:
		cursor.held = ItemStack.new(recipe.output_id, recipe.output_count)
		cursor.changed.emit()
	Events.item_crafted.emit(player, recipe.output_id, recipe.output_count)


## Quick-move on the output crafts as many as possible into the inventory.
func _on_output_quick_move(_view: ItemSlotView) -> void:
	var recipe: Recipe = current_recipe()
	if recipe == null:
		return
	var crafted: int = Crafting.craft_max(recipe, crafting_grid, player.inventory)
	if crafted > 0:
		Events.item_crafted.emit(player, recipe.output_id, recipe.output_count * crafted)


func current_recipe() -> Recipe:
	return RecipeBook.find_match(crafting_grid, crafting_station)


# --- display ---

func _refresh_all() -> void:
	if player == null:
		return
	for view: ItemSlotView in _views:
		view.refresh()
	var recipe: Recipe = current_recipe()
	if recipe == null:
		_output_view.show_preview(null, 0)
	else:
		_output_view.show_preview(player.inventory.catalog.get_item(recipe.output_id), recipe.output_count)
	_refresh_stats()
	_refresh_details()
	_refresh_held()


func _refresh_stats() -> void:
	if player == null or stats_label == null:
		return
	var lines: PackedStringArray = []
	for stat_name: StringName in Stats.STAT_NAMES:
		var value: float = player.stats.get_stat(stat_name) if player.stats.has_stat(stat_name) else 0.0
		var shown: String = "%d%%" % roundi(value * 100.0) if stat_name in PERCENT_STATS else StatModifier.format_number(value)
		lines.append("%s: %s" % [String(stat_name).capitalize(), shown])
	stats_label.text = "\n".join(lines)


func _on_hovered(view: ItemSlotView) -> void:
	_detail_source = view
	_refresh_details()


func _refresh_details() -> void:
	if _detail_source == null:
		details_label.text = ""
		return
	if _detail_source == _output_view:
		var recipe: Recipe = current_recipe()
		details_label.text = "" if recipe == null else ItemSlotView.describe(
			player.inventory.catalog.get_item(recipe.output_id), recipe.output_count).replace("\n", "  |  ")
		return
	var stack: ItemStack = _detail_source.inventory.stack_at(_detail_source.index)
	var item: ItemData = null if stack == null else player.inventory.catalog.get_item(stack.item_id)
	details_label.text = _detail_source.placeholder.capitalize() if item == null else ItemSlotView.describe(item, stack.count).replace("\n", "  |  ")


func _refresh_held() -> void:
	held_view.visible = cursor.is_holding()
	if cursor.is_holding():
		held_view.show_stack(cursor.held, player.inventory.catalog)
