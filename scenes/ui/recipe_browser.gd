class_name RecipeBrowser
extends VBoxContainer
## The recipe browser (docs/BUILD_GUIDE.md phase 6, step 6): search items, see how to make one
## (recipes and their station) and what it is used in, and jump between them. At a crafting
## station it also crafts that station's recipes from the carried inventory and base storage.
## Every control is a focusable button, so it works with a controller.

signal item_selected(item_id: StringName)
signal crafted(recipe: Recipe, times: int)

@export var list_width: float = 120.0
@export var have_color: Color = Color("6abe30")
@export var missing_color: Color = Color("d0453f")
@export var station_color: Color = Color("f2c23d")
## "Craft more" crafts this many at once.
@export var batch_size: int = 5

var index: RecipeIndex
var player: Player
## The station this browser crafts at; empty means browse only.
var station: StringName = &""
var selected: StringName = &""
var history: Array[StringName] = []

var search_edit: LineEdit
var station_only: CheckButton
var item_list: VBoxContainer
var detail_box: VBoxContainer
var back_button: Button
var status_label: Label


func _init() -> void:
	add_theme_constant_override(&"separation", 2)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 3)
	add_child(top)
	back_button = MenuScreen.make_button(" < ")
	back_button.pressed.connect(go_back)
	top.add_child(back_button)
	search_edit = LineEdit.new()
	search_edit.placeholder_text = "Search items"
	search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_edit.custom_minimum_size = Vector2(0, 14)
	search_edit.text_changed.connect(func(_text: String) -> void: refresh_list())
	top.add_child(search_edit)
	station_only = CheckButton.new()
	station_only.text = "This station"
	station_only.focus_mode = Control.FOCUS_ALL
	station_only.toggled.connect(func(_on: bool) -> void: refresh_list())
	top.add_child(station_only)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 6)
	add_child(body)
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(list_width, 0)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(list_scroll)
	item_list = VBoxContainer.new()
	item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(item_list)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(detail_scroll)
	detail_box = VBoxContainer.new()
	detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_box.add_theme_constant_override(&"separation", 1)
	detail_scroll.add_child(detail_box)
	status_label = MenuScreen.make_label("", Color("9fd8a0"))
	add_child(status_label)


func setup(p_index: RecipeIndex, p_player: Player, p_station: StringName = &"") -> void:
	index = p_index
	player = p_player
	station = p_station
	station_only.visible = station != &""
	station_only.set_pressed_no_signal(station != &"")
	status_label.text = ""
	history.clear()
	selected = &""
	refresh_list()
	var shown: Array[StringName] = listed_items()
	if not shown.is_empty():
		select_item(shown[0], false)


## Items in the list: the search results, only those made at this station if that is on.
func listed_items() -> Array[StringName]:
	var result: Array[StringName] = []
	if index == null:
		return result
	for item_id: StringName in index.search(search_edit.text):
		if station_only.button_pressed and station != &"" and not _made_here(item_id):
			continue
		result.append(item_id)
	return result


func refresh_list() -> void:
	for child: Node in item_list.get_children():
		item_list.remove_child(child)
		child.queue_free()
	for item_id: StringName in listed_items():
		var button: Button = _item_button(item_id, index.catalog.get_item(item_id).display_name)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item_list.add_child(button)


## Shows an item's details. `remember` puts the previous item on the back history.
func select_item(item_id: StringName, remember: bool = true) -> void:
	if index == null or index.catalog.get_item(item_id) == null:
		return
	if remember and selected != &"" and selected != item_id:
		history.append(selected)
	selected = item_id
	back_button.disabled = history.is_empty()
	_show_details()
	item_selected.emit(item_id)


func go_back() -> void:
	if history.is_empty():
		return
	select_item(history.pop_back(), false)


func focus_first() -> void:
	if item_list.get_child_count() > 0:
		MenuScreen.focus_later(item_list.get_child(0) as Control)


## The inventories ingredients come from: carried first, then base storage.
func sources() -> Array[Inventory]:
	return BaseManager.sources_for(player)


## Where crafted items go: the carried inventory, then base storage.
func targets(item_id: StringName) -> Array[Inventory]:
	var result: Array[Inventory] = player.inventory.pickup_order(item_id)
	result.append_array(BaseManager.storage.containers)
	return result


func can_craft_here(recipe: Recipe) -> bool:
	return station != &"" and recipe.required_station == station and player != null


func craft(recipe: Recipe, times: int = 1) -> bool:
	if not can_craft_here(recipe):
		return false
	if not StationCrafting.craft(recipe, sources(), targets(recipe.output_id), times):
		status_label.text = "Missing ingredients or no room."
		return false
	var made: int = recipe.output_count * times
	var item: ItemData = index.catalog.get_item(recipe.output_id)
	status_label.text = "Crafted %d %s." % [made, item.display_name]
	Events.item_crafted.emit(player, recipe.output_id, made)
	crafted.emit(recipe, times)
	_show_details()
	return true


func _made_here(item_id: StringName) -> bool:
	for recipe: Recipe in index.recipes_for(item_id):
		if recipe.required_station == station:
			return true
	return false


func _show_details() -> void:
	for child: Node in detail_box.get_children():
		detail_box.remove_child(child)
		child.queue_free()
	var item: ItemData = index.catalog.get_item(selected)
	var title := HBoxContainer.new()
	detail_box.add_child(title)
	var icon := TextureRect.new()
	icon.texture = item.icon
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	title.add_child(icon)
	title.add_child(MenuScreen.make_label(item.display_name, station_color))
	var owned: int = ItemSources.count_of(sources(), selected) if player != null else 0
	detail_box.add_child(MenuScreen.make_label("%s, %s. Worth %d. You have %d." % [
		ItemData.category_name(item.category), ItemData.rarity_name(item.rarity), Economy.value_of(item), owned]))
	if item.description != "":
		var description: Label = MenuScreen.make_label(item.description)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail_box.add_child(description)
	detail_box.add_child(MenuScreen.make_label("How to make", station_color))
	var recipes: Array[Recipe] = index.recipes_for(selected)
	if recipes.is_empty():
		detail_box.add_child(MenuScreen.make_label("  Found, dropped or bought, not crafted."))
	for recipe: Recipe in recipes:
		_add_recipe(recipe)
	detail_box.add_child(MenuScreen.make_label("Used in", station_color))
	var uses: Array[Recipe] = index.uses_of(selected)
	if uses.is_empty():
		detail_box.add_child(MenuScreen.make_label("  Nothing."))
	var flow := HFlowContainer.new()
	detail_box.add_child(flow)
	for recipe: Recipe in uses:
		flow.add_child(_item_button(recipe.output_id, "%s (%s)" % [
			index.catalog.get_item(recipe.output_id).display_name, station_name(recipe.required_station)]))


func _add_recipe(recipe: Recipe) -> void:
	detail_box.add_child(MenuScreen.make_label("  %s, makes %d:" % [station_name(recipe.required_station), recipe.output_count]))
	var flow := HFlowContainer.new()
	detail_box.add_child(flow)
	var totals: Dictionary[StringName, int] = StationCrafting.ingredient_totals(recipe)
	for item_id: StringName in totals:
		var have: int = ItemSources.count_of(sources(), item_id) if player != null else 0
		var button: Button = _item_button(item_id, "%dx %s (%d)" % [totals[item_id], index.catalog.get_item(item_id).display_name, have])
		button.add_theme_color_override(&"font_color", have_color if have >= totals[item_id] else missing_color)
		flow.add_child(button)
	if can_craft_here(recipe):
		var possible: int = StationCrafting.max_crafts(recipe, sources())
		var row := HBoxContainer.new()
		detail_box.add_child(row)
		var craft_one: Button = MenuScreen.make_button(" Craft ")
		craft_one.disabled = possible < 1
		craft_one.pressed.connect(func() -> void: craft(recipe, 1))
		row.add_child(craft_one)
		var craft_more: Button = MenuScreen.make_button(" Craft %d " % batch_size)
		craft_more.disabled = possible < batch_size
		craft_more.pressed.connect(func() -> void: craft(recipe, batch_size))
		row.add_child(craft_more)


func _item_button(item_id: StringName, text: String) -> Button:
	var button: Button = MenuScreen.make_button(text)
	button.icon = index.catalog.get_item(item_id).icon
	button.pressed.connect(func() -> void: select_item(item_id))
	return button


static func station_name(station_id: StringName) -> String:
	return "Inventory grid" if station_id == &"" else String(station_id).capitalize()
