class_name LevelExit
extends Interactable
## A rising bubble column in a sublevel: `interact` swims back up to the whirlpool.

@export var bubble_color: Color = Color("cfeeff")

var _time: float = 0.0


func prompt() -> String:
	return "Swim up"


func interact(_player: Player) -> void:
	var switcher: LevelSwitcher = get_tree().get_first_node_in_group(LevelSwitcher.GROUP) as LevelSwitcher
	if switcher != null:
		switcher.exit_level()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 10.0, Color(0.6, 0.85, 1.0, 0.25))
	for i: int in 6:
		var y: float = -fmod(_time * 20.0 + i * 7.0, 40.0)
		var x: float = sin(_time * 3.0 + i) * 4.0
		draw_arc(Vector2(x, y), 1.5 + (i % 2), 0.0, TAU, 8, bubble_color, 1.0)
