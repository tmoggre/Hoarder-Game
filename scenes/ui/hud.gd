class_name Hud
extends CanvasLayer
## HUD: stamina bar (hidden when full), dash cooldown bar (hidden when ready)
## and the hotbar with the selected slot.

var player: Player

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
		player.dash_cooldown_changed.disconnect(_on_dash_cooldown_changed)
		player.inventory.hotbar.changed.disconnect(_refresh_hotbar)
		player.inventory.selection_changed.disconnect(_on_selection_changed)
	player = p_player
	player.stamina_changed.connect(_on_stamina_changed)
	player.dash_cooldown_changed.connect(_on_dash_cooldown_changed)
	player.inventory.hotbar.changed.connect(_refresh_hotbar)
	player.inventory.selection_changed.connect(_on_selection_changed)
	for i: int in _hotbar_slots.size():
		_hotbar_slots[i].setup(player.inventory.hotbar, i)
	_refresh_hotbar()
	_on_stamina_changed(player.stamina.current, player.stamina.maximum)
	_on_dash_cooldown_changed(player.dash_cooldown.progress())


func _on_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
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
