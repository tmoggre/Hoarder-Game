extends GutTest
## Seamless buildings: walking in fades the roof, dims the outside and limits the camera; leaving
## reverses it. No scene change.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

var world: Node2D
var building: Building
var player: Player


func before_each() -> void:
	world = Node2D.new()
	add_child_autofree(world)
	building = Building.new()
	building.position = Vector2(1600, 1600)
	building.footprint = Rect2(0, 0, 160, 128)
	building.interior = Rect2(16, 16, 128, 96)
	building.fade_time = 0.05
	world.add_child(building)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(1680, 1800)
	world.add_child(player)
	player.set_camera_limits(Rect2i(0, 0, 4096, 4096))


func _camera() -> Camera2D:
	return player.get_node(^"Camera2D")


func test_entering_fades_the_roof_dims_outside_and_limits_the_camera() -> void:
	var scene_before: Node = get_tree().current_scene
	assert_eq(building.roof.modulate.a, 1.0)
	player.global_position = Vector2(1680, 1660)
	await wait_physics_frames(3)
	assert_true(building.is_occupied())
	await wait_seconds(0.15)
	assert_almost_eq(building.roof.modulate.a, 0.0, 0.01, "roof faded out")
	assert_true(building.dim.visible)
	assert_almost_eq(building.dim.modulate.a, 1.0, 0.01, "outside dimmed")
	var view: Vector2 = player.get_viewport_rect().size
	var cam: Camera2D = _camera()
	assert_eq(cam.limit_right - cam.limit_left, int(maxf(160.0, view.x)), "limits span the building (widened to the view)")
	assert_almost_eq((cam.limit_left + cam.limit_right) * 0.5, 1680.0, 1.0, "centered on the building")
	assert_eq(get_tree().current_scene, scene_before, "no scene change")


func test_leaving_restores_roof_and_camera() -> void:
	player.global_position = Vector2(1680, 1660)
	await wait_physics_frames(3)
	player.global_position = Vector2(1680, 1800)
	await wait_physics_frames(3)
	assert_false(building.is_occupied())
	await wait_seconds(0.15)
	assert_almost_eq(building.roof.modulate.a, 1.0, 0.01)
	assert_false(building.dim.visible)
	assert_eq(_camera().limit_left, 0)
	assert_eq(_camera().limit_right, 4096)


func test_signals() -> void:
	watch_signals(building)
	player.global_position = Vector2(1680, 1660)
	await wait_physics_frames(3)
	assert_signal_emitted_with_parameters(building, "player_entered", [player])
