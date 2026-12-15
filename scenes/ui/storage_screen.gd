class_name StorageScreen
extends MenuScreen
## A storage chest in the base (Events.storage_requested). Left: what the player carries; right:
## the chest. Clicking a slot (or ui_accept / ui_quick_move on it) moves the whole stack to the
## other side; right click (ui_split_stack) moves half. "Deposit materials" moves every material
## and valuable the player carries into storage, this chest first.

## Categories moved by "Deposit materials".
const DEPOSIT_CATEGORIES: Array[int] = [ItemData.Category.MATERIAL, ItemData.Category.VALUABLE]

@export var storage_columns: int = 9

var player: Player
var storage: BaseStorage
var container_index: int = 0

var title_label: Label
var value_label: Label
var carried_grid: GridContainer
var chest_grid: GridContainer
var detail_label: Label
var deposit_button: Button
var _views: Array[ItemSlotView] = []
var _bound_inventories: Array[Inventory] = []


func _init() -> void:
	super()
	var panel: PanelContainer = make_panel(Vector2(420, 270))
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 3)
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	title_label = make_label("", Color("f2c23d"))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	value_label = make_label()
	header.add_child(value_label)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 8)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(columns)
	carried_grid = _make_grid(columns, "Carried")
	chest_grid = _make_grid(columns, "Chest")
	detail_label = make_label()
	box.add_child(detail_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	box.add_child(row)
	deposit_button = make_button(" Deposit materials ")
	deposit_button.pressed.connect(deposit_materials)
	row.add_child(deposit_button)
	var close_button: Button = make_button(" Close ")
	close_button.pressed.connect(close_menu)
	row.add_child(close_button)
	closed.connect(_unbind)


func _ready() -> void:
	super()
	Events.storage_requested.connect(func(p: Node, index: int) -> void: open_storage(p as Player, index))


func _make_grid(parent: Control, heading: String) -> GridContainer:
	var column := VBoxContainer.new()
	parent.add_child(column)
	column.add_child(make_label(heading))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(storage_columns * 21 + 8, 180)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = storage_columns
	grid.add_theme_constant_override(&"h_separation", 1)
	grid.add_theme_constant_override(&"v_separation", 1)
	scroll.add_child(grid)
	return grid


func open_storage(p_player: Player, index: int, p_storage: BaseStorage = BaseManager.storage) -> bool:
	if p_player == null or p_storage.container(index) == null or not open_menu():
		return false
	player = p_player
	storage = p_storage
	container_index = index
	_build()
	if not _views.is_empty():
		focus_later(_views[0])
	return true


func chest() -> Inventory:
	return storage.container(container_index)


func carried_sections() -> Array[Inventory]:
	return player.inventory.sections()


## Moves the stack in a slot to the other side. Returns how many items moved.
func transfer(from: Inventory, index: int, count: int = -1) -> int:
	var stack: ItemStack = from.stack_at(index)
	if stack == null:
		return 0
	var amount: int = stack.count if count < 0 else mini(count, stack.count)
	var left: int
	if from == chest():
		left = player.inventory.add(stack.item_id, amount)
	else:
		left = storage.add(stack.item_id, amount, container_index)
	var moved: int = amount - left
	if moved > 0:
		from.take(index, moved)
	return moved


func deposit_materials() -> int:
	var moved: int = storage.deposit_categories(carried_sections(), DEPOSIT_CATEGORIES, container_index)
	Events.message_posted.emit("Stored %d items." % moved if moved > 0 else "Nothing to store.")
	_refresh()
	return moved


func _build() -> void:
	_unbind()
	for view: ItemSlotView in _views:
		view.queue_free()
	_views.clear()
	for section: Inventory in carried_sections():
		for i: int in section.size():
			_add_view(carried_grid, section, i)
	for i: int in chest().size():
		_add_view(chest_grid, chest(), i)
	_bound_inventories = carried_sections()
	_bound_inventories.append(chest())
	for inventory: Inventory in _bound_inventories:
		inventory.changed.connect(_refresh)
	_refresh()


func _unbind() -> void:
	for inventory: Inventory in _bound_inventories:
		if inventory.changed.is_connected(_refresh):
			inventory.changed.disconnect(_refresh)
	_bound_inventories.clear()


func _add_view(parent: Control, inventory: Inventory, index: int) -> void:
	var view: ItemSlotView = ItemSlotView.new().setup(inventory, index)
	view.primary_pressed.connect(func(v: ItemSlotView) -> void: transfer(v.inventory, v.index))
	view.quick_move_pressed.connect(func(v: ItemSlotView) -> void: transfer(v.inventory, v.index))
	view.split_pressed.connect(func(v: ItemSlotView) -> void:
		var stack: ItemStack = v.inventory.stack_at(v.index)
		if stack != null:
			transfer(v.inventory, v.index, maxi(1, floori(stack.count / 2.0))))
	view.hovered.connect(_show_detail)
	parent.add_child(view)
	_views.append(view)


func _show_detail(view: ItemSlotView) -> void:
	var stack: ItemStack = view.inventory.stack_at(view.index)
	var item: ItemData = null if stack == null else storage.catalog.get_item(stack.item_id)
	detail_label.text = "" if item == null else "%s x%d  |  worth %d" % [item.display_name, stack.count, Economy.value_of(item) * stack.count]


func _refresh() -> void:
	if storage == null or player == null:
		return
	for view: ItemSlotView in _views:
		view.refresh()
	var used: int = 0
	for i: int in chest().size():
		if chest().stack_at(i) != null:
			used += 1
	title_label.text = "Chest %d  (%d/%d slots)" % [container_index + 1, used, chest().size()]
	value_label.text = "Stored worth %d" % NetWorth.items_value(storage.containers, storage.catalog, func(id: StringName) -> int: return Economy.value_of(storage.catalog.get_item(id)))
