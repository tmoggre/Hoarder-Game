extends SceneTree
## Draws placeholder enemy sprites into assets/sprites/enemies.png: one row per type
## (brute, runner, shooter, tank), two 16x16 animation frames per row.
## Tiers reuse the same sprite with a tint (EnemyData.tint).
## Run: godot --headless --path . --script res://tools/generate_enemy_art.gd

const SIZE: int = 16
const FRAMES: int = 2
const TYPES: Array[String] = ["brute", "runner", "shooter", "tank"]
const OUTLINE := Color("1b1b2a")
const EYE := Color("fff6d5")

var img: Image
var ox: int = 0
var oy: int = 0


func _init() -> void:
	img = Image.create(SIZE * FRAMES, SIZE * TYPES.size(), false, Image.FORMAT_RGBA8)
	for row: int in TYPES.size():
		for frame: int in FRAMES:
			ox = frame * SIZE
			oy = row * SIZE
			call("_draw_" + TYPES[row], frame)
	var path := "res://assets/sprites/enemies.png"
	print("%s: %s" % [path, error_string(img.save_png(path))])
	quit(0)


func _px(x: int, y: int, c: Color) -> void:
	if x >= 0 and x < SIZE and y >= 0 and y < SIZE:
		img.set_pixel(ox + x, oy + y, c)


func _ellipse(cx: float, cy: float, rx: float, ry: float, fill: Color) -> void:
	for py: int in SIZE:
		for px: int in SIZE:
			var d: float = Vector2((px + 0.5 - cx) / rx, (py + 0.5 - cy) / ry).length()
			if d <= 1.0:
				var edge: bool = Vector2((px + 0.5 - cx) / maxf(rx - 1.0, 0.5), (py + 0.5 - cy) / maxf(ry - 1.0, 0.5)).length() > 1.0
				_px(px, py, OUTLINE if edge else fill)


func _rect(x: int, y: int, w: int, h: int, c: Color) -> void:
	for py: int in range(y, y + h):
		for px: int in range(x, x + w):
			_px(px, py, c)


func _eyes(y: int, left: int, right: int) -> void:
	_px(left, y, EYE)
	_px(right, y, EYE)
	_px(left, y + 1, OUTLINE)
	_px(right, y + 1, OUTLINE)


## Big green bruiser with fists.
func _draw_brute(frame: int) -> void:
	var bob: int = frame
	_ellipse(8.0, 9.0 + bob, 6.0, 6.0, Color("6a9a3c"))
	_ellipse(2.5, 10.0 + bob, 2.0, 2.0, Color("4f7a2a"))
	_ellipse(13.5, 10.0 - bob + 1, 2.0, 2.0, Color("4f7a2a"))
	_eyes(7 + bob, 6, 10)
	_rect(6, 11 + bob, 4, 1, OUTLINE)


## Small, lean, long legs.
func _draw_runner(frame: int) -> void:
	_ellipse(8.0, 7.0, 4.5, 4.0, Color("d6a640"))
	_eyes(6, 6, 9)
	var spread: int = 2 if frame == 0 else 0
	_rect(6 - spread, 11, 1, 4, OUTLINE)
	_rect(9 + spread, 11, 1, 4, OUTLINE)
	_px(12, 5, Color("d6a640"))
	_px(13, 4, Color("d6a640"))


## Hooded caster with a glowing orb.
func _draw_shooter(frame: int) -> void:
	_ellipse(7.0, 9.0, 5.0, 6.5, Color("6b4f9e"))
	_ellipse(7.0, 6.0, 3.5, 3.0, Color("3d2d5c"))
	_eyes(6, 6, 8)
	var glow: Color = Color("e05a9a") if frame == 0 else Color("ff8fc4")
	_ellipse(13.0, 8.0, 2.5, 2.5, glow)


## Armored block.
func _draw_tank(frame: int) -> void:
	_ellipse(8.0, 9.0, 7.0, 6.5, Color("7d8191"))
	_rect(3, 6, 10, 2, Color("c9ccd6"))
	_rect(5, 9 + frame, 6, 1, OUTLINE)
	_eyes(10, 5, 10)
	for x: int in [3, 7, 11]:
		_px(x, 13, Color("c9ccd6"))
