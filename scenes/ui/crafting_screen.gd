class_name CraftingScreen
extends MenuScreen
## A crafting station's screen (Events.station_requested): the recipe browser set to craft that
## station's recipes, from the carried inventory and base storage.

var player: Player
var station: StringName = &""
var title_label: Label
var browser: RecipeBrowser


func _init() -> void:
	super()
	var panel: PanelContainer = make_panel(Vector2(440, 280))
	var box := VBoxContainer.new()
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	title_label = make_label("", Color("f2c23d"))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	var close_button: Button = make_button(" Close ")
	close_button.pressed.connect(close_menu)
	header.add_child(close_button)
	browser = RecipeBrowser.new()
	browser.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(browser)


func _ready() -> void:
	super()
	Events.station_requested.connect(func(p: Node, station_id: StringName) -> void: open_station(p as Player, station_id))


func open_station(p_player: Player, station_id: StringName) -> bool:
	if p_player == null or not open_menu():
		return false
	player = p_player
	station = station_id
	title_label.text = RecipeBrowser.station_name(station_id)
	browser.setup(RecipeBook.index(), player, station_id)
	browser.focus_first.call_deferred()
	return true
