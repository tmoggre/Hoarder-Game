class_name Hud
extends CanvasLayer
## Phase 1 HUD: stamina bar (hidden when full) and dash cooldown bar (hidden when ready).

var player: Player

@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var dash_bar: ProgressBar = %DashBar


func _ready() -> void:
	stamina_bar.visible = false
	dash_bar.visible = false


func bind_player(p_player: Player) -> void:
	if player != null:
		player.stamina_changed.disconnect(_on_stamina_changed)
		player.dash_cooldown_changed.disconnect(_on_dash_cooldown_changed)
	player = p_player
	player.stamina_changed.connect(_on_stamina_changed)
	player.dash_cooldown_changed.connect(_on_dash_cooldown_changed)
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
