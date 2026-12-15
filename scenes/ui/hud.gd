class_name Hud
extends CanvasLayer
## HUD: health bar, stamina bar (hidden when full), dash cooldown bar (hidden when ready),
## the hotbar with the selected slot, and the countdown of the soonest-expiring death bag.

var player: Player

@export var bag_warning_time: float = 30.0
## The stamina bar is this many pixels wide per point of max stamina, so upgrades make it longer.
@export var stamina_bar_pixels_per_point: float = 0.8
@export var stamina_bar_max_width: float = 240.0

@onready var health_bar: ProgressBar = %HealthBar
@onready var health_label: Label = %HealthLabel
@onready var bag_label: Label = %BagLabel
@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var dash_bar: ProgressBar = %DashBar
@onready var hotbar: HBoxContainer = %Hotbar

var _hotbar_slots: Array[ItemSlotView] = []


func _ready() -> void:
	stamina_bar.visible = false
	dash_bar.visible = false
	for i: int in PlayerInventory.HOTBAR_SIZE:
		var slot := ItemSlotView.new()
		slot.focus_mode = Control.FOCUS_NONE
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hotbar.add_child(slot)
		_hotbar_slots.append(slot)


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


func _process(_delta: float) -> void:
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
