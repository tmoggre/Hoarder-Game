class_name FishingMinigame
extends Minigame
## Fishing (FishingActivity): press `interact` when the marker is in the green zone. Enough catches
## win one roll of the activity's loot table per catch; too many misses lose. `pause` gives up.

var rules: FishingRules
var rng := RandomNumberGenerator.new()
var bar: _FishingBar
var info_label: Label


func _init() -> void:
	super()
	var panel: PanelContainer = make_panel(Vector2(240, 80))
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(make_label("Fishing", Color("f2c23d")))
	bar = _FishingBar.new()
	bar.custom_minimum_size = Vector2(228, 14)
	box.add_child(bar)
	info_label = make_label()
	box.add_child(info_label)


func _on_start() -> void:
	rng.randomize()
	var fishing: FishingActivity = activity as FishingActivity
	if fishing == null:
		fishing = FishingActivity.new()
	rules = FishingRules.new(fishing.marker_speed, fishing.zone_width, fishing.catches_needed, fishing.max_misses, fishing.speed_up, rng)
	bar.rules = rules
	_refresh()


func _process(delta: float) -> void:
	if not is_running:
		return
	rules.tick(delta)
	bar.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if is_running and event.is_action_pressed(&"interact"):
		reel()
		get_viewport().set_input_as_handled()
	else:
		super(event)


## One press of the reel button.
func reel() -> bool:
	var caught: bool = rules.press()
	_refresh()
	match rules.outcome:
		FishingRules.Outcome.WON:
			finish(MinigameReward.create(true, 0, catch_loot()))
		FishingRules.Outcome.LOST:
			finish(MinigameReward.create(false))
	return caught


## One roll of the loot table per catch, merged.
func catch_loot() -> Array[ItemStack]:
	var fishing: FishingActivity = activity as FishingActivity
	if fishing == null or fishing.loot_table == null:
		return []
	return fishing.loot_table.roll(rng, rules.catches)


func _refresh() -> void:
	info_label.text = "Catches %d/%d   Misses %d/%d   [interact] reel" % [rules.catches, rules.catches_needed, rules.misses, rules.max_misses]


class _FishingBar:
	extends Control
	var rules: FishingRules

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("1b1b2a"))
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color("24508f"))
		if rules == null:
			return
		var inner: float = size.x - 2.0
		draw_rect(Rect2(1.0 + rules.zone_start * inner, 1, rules.zone_width * inner, size.y - 2.0), Color("5bb04a"))
		var x: float = 1.0 + rules.marker * inner
		draw_rect(Rect2(x - 1.0, 0, 2, size.y), Color("f2e6c9"))
