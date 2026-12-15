class_name Building
extends Node2D
## A walk-in building on the same map as the world (docs/BUILD_GUIDE.md phase 5, step 2).
## The walls and floor are terrain tiles; this node adds the roof, the dimming of everything outside,
## and an Area2D over the interior. When a player walks in, the roof fades out, the outside dims and
## that player's camera is limited to the building. Leaving reverses it. No scene change.

signal player_entered(player: Player)
signal player_exited(player: Player)

## The whole building, walls included, in local pixels. The roof covers it.
@export var footprint := Rect2(0, 0, 160, 128)
## The floor inside the walls, in local pixels. Entering it counts as being inside.
@export var interior := Rect2(16, 16, 128, 96)
@export var label_text: String = ""
@export var roof_color: Color = Color("8e3b3b")
@export var roof_overhang: float = 6.0
@export var fade_time: float = 0.25
@export_range(0.0, 1.0) var dim_alpha: float = 0.65
## How far the dimming reaches around the building, in pixels.
@export var dim_reach: float = 4000.0

var players_inside: Array[Player] = []
var roof: Node2D
var dim: Node2D
var interior_area: Area2D
var _tween: Tween


func _ready() -> void:
	roof = _BuildingRoof.new()
	roof.name = "Roof"
	roof.z_index = 20
	roof.set(&"building", self)
	add_child(roof)
	if label_text != "":
		var sign_label := Label.new()
		sign_label.text = label_text
		sign_label.add_theme_font_size_override(&"font_size", 8)
		sign_label.add_theme_color_override(&"font_outline_color", Color("1b1b2a"))
		sign_label.add_theme_constant_override(&"outline_size", 2)
		sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sign_label.position = Vector2(footprint.position.x, footprint.get_center().y - 6)
		sign_label.size = Vector2(footprint.size.x, 12)
		roof.add_child(sign_label)
	dim = _BuildingDim.new()
	dim.name = "Dim"
	dim.z_index = 19
	dim.set(&"building", self)
	dim.modulate.a = 0.0
	dim.visible = false
	add_child(dim)
	interior_area = Area2D.new()
	interior_area.name = "InteriorArea"
	interior_area.collision_layer = 0
	interior_area.collision_mask = CollisionLayers.PLAYER
	interior_area.monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = interior.size
	shape.shape = rect
	shape.position = interior.get_center()
	interior_area.add_child(shape)
	add_child(interior_area)
	interior_area.body_entered.connect(_on_body_entered)
	interior_area.body_exited.connect(_on_body_exited)


func is_occupied() -> bool:
	return not players_inside.is_empty()


## The footprint in global pixels (camera limits while inside).
func global_footprint() -> Rect2i:
	return Rect2i(Rect2(global_position + footprint.position, footprint.size))


func _on_body_entered(body: Node2D) -> void:
	var player: Player = body as Player
	if player == null or player in players_inside:
		return
	players_inside.append(player)
	player.push_camera_limits(self, global_footprint())
	if players_inside.size() == 1:
		_fade(true)
	player_entered.emit(player)


func _on_body_exited(body: Node2D) -> void:
	var player: Player = body as Player
	if player == null or not player in players_inside:
		return
	players_inside.erase(player)
	player.pop_camera_limits(self)
	if players_inside.is_empty():
		_fade(false)
	player_exited.emit(player)


func _exit_tree() -> void:
	for player: Player in players_inside:
		if is_instance_valid(player):
			player.pop_camera_limits(self)
	players_inside.clear()


func _fade(inside: bool) -> void:
	if _tween != null:
		_tween.kill()
	dim.visible = true
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(roof, ^"modulate:a", 0.0 if inside else 1.0, fade_time)
	_tween.tween_property(dim, ^"modulate:a", 1.0 if inside else 0.0, fade_time)
	if not inside:
		_tween.chain().tween_callback(func() -> void: dim.visible = false)


## Draws the roof over the footprint: a ridge, tiles and the overhang.
class _BuildingRoof:
	extends Node2D
	var building: Building

	func _draw() -> void:
		var rect: Rect2 = building.footprint.grow_individual(2, building.roof_overhang, 2, 0)
		var outline := Color("1b1b2a")
		draw_rect(rect.grow(1), outline)
		draw_rect(rect, building.roof_color)
		var y: float = rect.position.y + 6.0
		while y < rect.end.y:
			draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), building.roof_color.darkened(0.25))
			y += 6.0
		var ridge_y: float = rect.position.y + rect.size.y * 0.35
		draw_rect(Rect2(rect.position.x, ridge_y, rect.size.x, 3), building.roof_color.lightened(0.2))


## Draws dark rectangles around the footprint, leaving the building itself clear.
class _BuildingDim:
	extends Node2D
	var building: Building

	func _draw() -> void:
		var hole: Rect2 = building.footprint
		var reach: float = building.dim_reach
		var color := Color(0.02, 0.02, 0.06, building.dim_alpha)
		draw_rect(Rect2(hole.position.x - reach, hole.position.y - reach, hole.size.x + reach * 2.0, reach), color)
		draw_rect(Rect2(hole.position.x - reach, hole.end.y, hole.size.x + reach * 2.0, reach), color)
		draw_rect(Rect2(hole.position.x - reach, hole.position.y, reach, hole.size.y), color)
		draw_rect(Rect2(hole.end.x, hole.position.y, reach, hole.size.y), color)
