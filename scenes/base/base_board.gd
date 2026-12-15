class_name BaseBoard
extends Interactable
## The board in the base: base upgrades, the net worth breakdown and the leaderboard.

@export var color: Color = Color("6b4423")
@export var paper_color: Color = Color("e8d7a8")


func prompt() -> String:
	return "Base board"


func interact(player: Player) -> void:
	Events.board_requested.emit(player)


func _draw() -> void:
	draw_rect(Rect2(-14, -22, 28, 18), color)
	draw_rect(Rect2(-14, -22, 28, 18), MenuScreen.OUTLINE, false, 1.0)
	draw_rect(Rect2(-11, -19, 10, 7), paper_color)
	draw_rect(Rect2(1, -19, 10, 12), paper_color)
	draw_rect(Rect2(-2, -4, 4, 6), color)
