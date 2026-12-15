class_name DeliveryMinigame
extends Minigame
## A timed delivery run (DeliveryActivity) played in the world: a timer and an arrow toward the
## destination marker of the world map. Reaching it in time pays base_reward plus a time bonus.

## The map whose markers hold destinations. Set by the MinigameHost; falls back to the
## WorldMapData of a node in group "world_map".
var world_map: WorldMapData
var rules: DeliveryRules
var timer_label: Label
var arrow: _Arrow


func _init() -> void:
	super()
	exclusive = false
	pauses_game = false
	layer = 5
	timer_label = make_label("", Color("f2c23d"))
	timer_label.position = Vector2(270, 24)
	timer_label.size = Vector2(100, 12)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(timer_label)
	arrow = _Arrow.new()
	arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(arrow)


func _on_start() -> void:
	var delivery: DeliveryActivity = activity as DeliveryActivity
	if delivery == null:
		delivery = DeliveryActivity.new()
	var map: WorldMapData = world_map if world_map != null else _find_world_map()
	var marker: MapMarkerData = map.marker(delivery.destination_marker_id) if map != null else null
	if marker == null:
		push_warning("DeliveryMinigame: no map marker '%s'" % delivery.destination_marker_id)
		rules = DeliveryRules.new(Vector2.INF, 0.01, 0, 0)
		return
	rules = DeliveryRules.new(marker.position, delivery.time_limit, delivery.base_reward, delivery.time_bonus, delivery.arrive_radius)
	Events.message_posted.emit("Deliver the parcel to %s before time runs out!" % marker.label)


func _find_world_map() -> WorldMapData:
	for node: Node in get_tree().get_nodes_in_group(&"world_map"):
		var map: WorldMapData = node.get(&"world_map") as WorldMapData
		if map != null:
			return map
	return null


func _physics_process(delta: float) -> void:
	if not is_running or not is_instance_valid(player):
		return
	match rules.tick(delta, player.global_position):
		DeliveryRules.Outcome.DELIVERED:
			finish(MinigameReward.create(true, rules.reward()))
			return
		DeliveryRules.Outcome.FAILED:
			finish(MinigameReward.create(false))
			return
	timer_label.text = "Delivery %d s  (%d m)" % [ceili(rules.time_left), roundi(player.global_position.distance_to(rules.destination) / 16.0)]
	var camera: Camera2D = player.get_viewport().get_camera_2d()
	arrow.direction = (rules.destination - player.global_position).normalized()
	arrow.visible = camera != null
	arrow.queue_redraw()


class _Arrow:
	extends Control
	var direction: Vector2 = Vector2.RIGHT

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var tip: Vector2 = center + direction * 60.0
		var side: Vector2 = direction.orthogonal() * 5.0
		draw_colored_polygon(PackedVector2Array([tip, tip - direction * 10.0 + side, tip - direction * 10.0 - side]), Color("f2c23d"))
