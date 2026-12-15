class_name EconomyDebugPanel
extends MenuScreen
## Developer-only overlay (docs/BUILD_GUIDE.md phase 7, step 9): supply, target, price and 3-day
## average per item, active world events, and fast-forward buttons. Toggled with `debug_economy`
## (F3, or Share on a controller). The Economy autoload adds it only in debug builds. It does not
## pause the game and is not an exclusive menu.

## Seconds between table refreshes while open.
@export var refresh_interval: float = 0.5
## Fast-forward buttons: label -> in-game hours.
@export var fast_forward_steps: Dictionary[String, int] = {"+1 h": 1, "+6 h": 6, "+1 day": 24, "+7 days": 168}

var table_label: Label
var summary_label: Label
var filter_edit: LineEdit
var first_button: Button
var only_changed: CheckBox

var _refresh_left: float = 0.0


func _init() -> void:
	super()
	pauses_game = false
	exclusive = false
	layer = 20
	var panel := PanelContainer.new()
	panel.position = Vector2(4, 4)
	panel.custom_minimum_size = Vector2(300, 300)
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	panel.add_child(box)
	box.add_child(make_label("Economy debug (F3)", Color("f2c23d")))
	summary_label = make_label("", Color("c9ccd6"))
	box.add_child(summary_label)
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	for label: String in fast_forward_steps:
		var button: Button = make_button(" %s " % label)
		var hours: int = fast_forward_steps[label]
		button.pressed.connect(func() -> void:
			Economy.fast_forward_hours(hours)
			refresh())
		buttons.add_child(button)
		if first_button == null:
			first_button = button
	var filters := HBoxContainer.new()
	box.add_child(filters)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "filter items"
	filter_edit.custom_minimum_size = Vector2(120, 12)
	filter_edit.text_changed.connect(func(_text: String) -> void: refresh())
	filters.add_child(filter_edit)
	only_changed = CheckBox.new()
	only_changed.text = "moved only"
	only_changed.toggled.connect(func(_on: bool) -> void: refresh())
	filters.add_child(only_changed)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(290, 220)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	table_label = make_label()
	scroll.add_child(table_label)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_economy"):
		toggle()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_open:
		return
	_refresh_left -= delta
	if _refresh_left <= 0.0:
		_refresh_left = refresh_interval
		refresh()


func toggle() -> void:
	if is_open:
		close_menu()
	else:
		open_menu()
		refresh()
		MenuScreen.focus_later(first_button)


func refresh() -> void:
	var market: Market = Economy.market
	var disabled: PackedStringArray = []
	for source_id: StringName in market.sources:
		if not market.is_source_enabled(source_id):
			disabled.append(String(source_id))
	var fired: PackedStringArray = []
	for event_id: StringName in market.fired_events:
		fired.append(String(event_id))
	summary_label.text = "%s   days recorded %d\nEvents: %s\nDisabled sources: %s" % [WorldTime.format(), market.days_recorded,
		", ".join(fired) if not fired.is_empty() else "none", ", ".join(disabled) if not disabled.is_empty() else "none"]
	table_label.text = describe(market, filter_edit.text, only_changed.button_pressed)


## One line per item: id, supply/target, net production per hour, price (x multiplier), 3-day average.
static func describe(market: Market, filter: String = "", moved_only: bool = false) -> String:
	var lines: PackedStringArray = ["%-18s %9s %6s %8s %7s" % ["item", "supply", "/h", "price", "avg"]]
	for item_id: StringName in market.item_ids():
		if filter != "" and not String(item_id).contains(filter):
			continue
		var target: int = market.target_of(item_id)
		var current: float = market.supply_of(item_id)
		if moved_only and absf(current - target) < 0.5 and is_zero_approx(market.net_production(item_id)):
			continue
		lines.append("%-18s %4d/%-4d %+6.1f %8.1f %7.1f  x%.2f" % [String(item_id).left(18), roundi(current), target,
			market.net_production(item_id), market.price(item_id), market.smoothed_price(item_id), market.multiplier_of(item_id)])
	return "\n".join(lines)
