class_name MapScreen
extends MenuScreen
## The full map, toggled with `map` (docs/BUILD_GUIDE.md phase 5, step 4): discovered areas, the
## player, death bags, shops and other places, and active quest targets, with a legend.

var view: WorldMapView


func _init() -> void:
	super()
	var panel: PanelContainer = make_panel(Vector2(560, 320))
	var box := VBoxContainer.new()
	panel.add_child(box)
	view = WorldMapView.new()
	view.show_labels = true
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.custom_minimum_size = Vector2(548, 290)
	box.add_child(view)
	box.add_child(make_label("White: you   Gold: shop   Blue: person   Teal: whirlpool   Purple: activity   Pink ring: quest target   Brown: dropped items"))


func setup(world_map: WorldMapData, discovery: DiscoveryMap, player: Player) -> void:
	view.setup(world_map, discovery, player)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"map"):
		if is_open:
			close_menu()
		else:
			open_menu()
		get_viewport().set_input_as_handled()
	else:
		super(event)
