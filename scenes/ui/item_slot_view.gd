class_name ItemSlotView
extends Button
## One inventory slot on screen: icon, count and a selection frame.
## Mouse: left click = primary, right click = split, shift + click = quick-move.
## Controller: ui_accept = primary, ui_split_stack = split, ui_quick_move = quick-move.
## The owner decides what each action does through the signals.

signal primary_pressed(view: ItemSlotView)
signal split_pressed(view: ItemSlotView)
signal quick_move_pressed(view: ItemSlotView)
signal hovered(view: ItemSlotView)

@export var slot_size: Vector2 = Vector2(20, 20)

## The inventory and slot this view shows. The crafting output slot has no inventory.
var inventory: Inventory
var index: int = -1
## Shown when the slot is empty, for example "helmet" on equipment slots.
var placeholder: String = ""

var _icon: TextureRect
var _count: Label


func _init() -> void:
	custom_minimum_size = slot_size
	focus_mode = Control.FOCUS_ALL
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button_mask = MOUSE_BUTTON_MASK_LEFT
	clip_contents = true
	_icon = TextureRect.new()
	_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon.offset_left = 2
	_icon.offset_top = 2
	_icon.offset_right = -2
	_icon.offset_bottom = -2
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	_count = Label.new()
	_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_count.offset_bottom = 2
	_count.add_theme_font_size_override(&"font_size", 8)
	_count.add_theme_constant_override(&"outline_size", 2)
	_count.add_theme_color_override(&"font_outline_color", Color("1b1b2a"))
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_count)
	pressed.connect(func() -> void: primary_pressed.emit(self))
	gui_input.connect(_on_gui_input)
	mouse_entered.connect(func() -> void: hovered.emit(self))
	focus_entered.connect(func() -> void: hovered.emit(self))


func setup(p_inventory: Inventory, p_index: int, p_placeholder: String = "") -> ItemSlotView:
	inventory = p_inventory
	index = p_index
	placeholder = p_placeholder
	return self


## Shows the slot's stack from its inventory.
func refresh() -> void:
	if inventory == null:
		return
	show_stack(inventory.stack_at(index), inventory.catalog)


func show_stack(stack: ItemStack, catalog: ItemCatalog) -> void:
	var item: ItemData = null if stack == null else catalog.get_item(stack.item_id)
	_icon.texture = null if item == null else item.icon
	_count.text = "" if stack == null or stack.count <= 1 else str(stack.count)
	tooltip_text = placeholder.capitalize() if item == null else describe(item, stack.count)
	_icon.modulate = Color.WHITE


## Shows a faded preview (the crafting output before it is taken).
func show_preview(item: ItemData, count: int) -> void:
	_icon.texture = null if item == null else item.icon
	_icon.modulate = Color(1, 1, 1, 0.6)
	_count.text = "" if item == null or count <= 1 else str(count)
	tooltip_text = "" if item == null else describe(item, count)


func set_selected(value: bool) -> void:
	modulate = Color(1.0, 0.95, 0.55) if value else Color.WHITE


## Tooltip and details text: name, count, category, value and stats.
static func describe(item: ItemData, count: int) -> String:
	var lines: PackedStringArray = []
	lines.append(item.display_name + ("  x%d" % count if count > 1 else ""))
	lines.append("%s, %s" % [ItemData.rarity_name(item.rarity), ItemData.category_name(item.category)])
	var value: int = Economy.value_of(item)
	lines.append("Value: %d" % value + (" (stack %d)" % (value * count) if count > 1 else ""))
	for modifier: StatModifier in item.modifiers:
		lines.append(modifier.describe())
	if item.description != "":
		lines.append(item.description)
	return "\n".join(lines)


func _on_gui_input(event: InputEvent) -> void:
	# Checked before the Button handles the event, so shift + click does not also pick up.
	if event.is_action_pressed(&"ui_quick_move"):
		quick_move_pressed.emit(self)
		accept_event()
	elif event.is_action_pressed(&"ui_split_stack"):
		split_pressed.emit(self)
		accept_event()
