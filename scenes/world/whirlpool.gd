class_name Whirlpool
extends Interactable
## A whirlpool in deep water (docs/BUILD_GUIDE.md phase 5, step 3). `interact` dives into
## `level_scene`; the level's exit brings the players back here.

@export_file("*.tscn") var level_scene: String = ""
@export var radius: float = 12.0
@export var spin_speed: float = 3.0
## Where players come back, relative to the whirlpool.
@export var return_offset: Vector2 = Vector2(0, 0)

var _angle: float = 0.0


func prompt() -> String:
	return "Dive"


func interact(_player: Player) -> void:
	var switcher: LevelSwitcher = get_tree().get_first_node_in_group(LevelSwitcher.GROUP) as LevelSwitcher
	if switcher == null or level_scene == "":
		push_warning("Whirlpool: no LevelSwitcher or level scene")
		return
	switcher.enter_level(level_scene, global_position + return_offset)


func _process(delta: float) -> void:
	_angle += spin_speed * delta
	queue_redraw()


func _draw() -> void:
	for ring: int in 3:
		var r: float = radius * (1.0 - ring * 0.3)
		var color := Color("8cc4f0").lerp(Color("24508f"), ring * 0.35)
		draw_arc(Vector2.ZERO, r, _angle + ring, _angle + ring + PI * 1.4, 16, color, 2.0)
	draw_circle(Vector2.ZERO, 2.5, Color("10284a"))
