extends SceneTree
## Draws placeholder 16x16 item icons into one row: assets/sprites/items.png.
## The order of ICONS is the atlas column used by build_item_content.gd.
## Run: godot --headless --path . --script res://tools/generate_item_icons.gd

const SIZE: int = 16
const ICONS: Array[String] = [
	"wood", "stone", "iron_ore", "iron_ingot", "herb", "health_potion", "arrow", "bullet",
	"iron_sword", "wooden_bow", "iron_helmet", "leather_chest", "leather_legs", "leather_boots",
	"lucky_charm", "old_map", "gold_nugget",
	"vampire_fang", "ember_anklet", "swim_fins", "quiver_clasp", "thorn_bracelet",
	"minnow", "bass", "golden_carp", "pearl", "coral", "sea_glass",
	"captains_compass", "tidecaller_ring", "hunters_badge",
]
const OUTLINE := Color("1b1b2a")
const WOOD := Color("9a6532")
const WOOD_DARK := Color("6b4423")
const STONE := Color("8a8d99")
const IRON := Color("c9ccd6")
const IRON_DARK := Color("7d8191")
const RUST := Color("b5653f")
const GREEN := Color("5bb04a")
const RED := Color("d0453f")
const LEATHER := Color("8c5a36")
const GOLD := Color("f2c23d")
const PAPER := Color("e8d7a8")
const BONE := Color("f0ead8")
const ORANGE := Color("f08a2c")
const TEAL := Color("3fb7b0")
const THORN := Color("4f8a3a")
const FISH := Color("8fb3c9")
const FISH_DARK := Color("4f7590")
const CORAL := Color("ef6f6c")
const GLASS := Color("7fe0c8")

var img: Image
var ox: int = 0


func _init() -> void:
	img = Image.create(SIZE * ICONS.size(), SIZE, false, Image.FORMAT_RGBA8)
	for i: int in ICONS.size():
		ox = i * SIZE
		call("_draw_" + ICONS[i])
	var path := "res://assets/sprites/items.png"
	print("%s: %s" % [path, error_string(img.save_png(path))])
	quit(0)


func _px(x: int, y: int, c: Color) -> void:
	if x >= 0 and x < SIZE and y >= 0 and y < SIZE:
		img.set_pixel(ox + x, y, c)


## Filled rectangle with a 1 px outline.
func _box(x: int, y: int, w: int, h: int, fill: Color) -> void:
	for py: int in range(y, y + h):
		for px: int in range(x, x + w):
			var edge: bool = px == x or py == y or px == x + w - 1 or py == y + h - 1
			_px(px, py, OUTLINE if edge else fill)


## Filled circle with a 1 px outline.
func _disc(cx: float, cy: float, r: float, fill: Color) -> void:
	for py: int in SIZE:
		for px: int in SIZE:
			var d: float = Vector2(px + 0.5 - cx, py + 0.5 - cy).length()
			if d <= r:
				_px(px, py, fill if d <= r - 1.0 else OUTLINE)


func _line(a: Vector2i, b: Vector2i, c: Color) -> void:
	var steps: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
	for s: int in steps + 1:
		var t: float = 0.0 if steps == 0 else float(s) / steps
		_px(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)), c)


func _draw_wood() -> void:
	_box(2, 5, 12, 6, WOOD)
	_disc(13.0, 8.0, 3.0, WOOD_DARK)


func _draw_stone() -> void:
	_disc(8.0, 9.0, 5.5, STONE)
	_px(6, 7, IRON)


func _draw_iron_ore() -> void:
	_disc(8.0, 9.0, 5.5, STONE)
	for p: Vector2i in [Vector2i(6, 7), Vector2i(9, 9), Vector2i(7, 11), Vector2i(10, 6)]:
		_px(p.x, p.y, RUST)


func _draw_iron_ingot() -> void:
	_box(2, 6, 12, 6, IRON)
	_line(Vector2i(3, 7), Vector2i(12, 7), Color.WHITE)


func _draw_herb() -> void:
	_line(Vector2i(8, 14), Vector2i(8, 6), GREEN.darkened(0.3))
	_disc(5.5, 7.0, 3.0, GREEN)
	_disc(10.5, 5.0, 3.0, GREEN)


func _draw_health_potion() -> void:
	_box(6, 2, 4, 4, PAPER)
	_disc(8.0, 10.0, 5.0, RED)
	_px(6, 8, Color.WHITE)


func _draw_arrow() -> void:
	_line(Vector2i(3, 13), Vector2i(12, 4), WOOD)
	_box(10, 2, 4, 4, IRON)
	_line(Vector2i(2, 12), Vector2i(4, 14), Color.WHITE)


func _draw_bullet() -> void:
	_box(5, 6, 6, 8, GOLD)
	_disc(8.0, 6.0, 3.0, IRON_DARK)


func _draw_iron_sword() -> void:
	_line(Vector2i(4, 11), Vector2i(13, 2), IRON)
	_line(Vector2i(5, 11), Vector2i(13, 3), IRON_DARK)
	_line(Vector2i(2, 9), Vector2i(6, 13), WOOD_DARK)
	_line(Vector2i(1, 14), Vector2i(4, 11), WOOD)


func _draw_wooden_bow() -> void:
	for a: int in range(-60, 61, 5):
		var r: float = deg_to_rad(a)
		_px(roundi(5.0 + cos(r) * 7.0), roundi(8.0 + sin(r) * 7.0), WOOD)
	_line(Vector2i(8, 2), Vector2i(8, 14), Color.WHITE)


func _draw_iron_helmet() -> void:
	_disc(8.0, 10.0, 6.5, IRON)
	_box(1, 10, 14, 3, IRON_DARK)


func _draw_leather_chest() -> void:
	_box(3, 3, 10, 11, LEATHER)
	_box(1, 3, 3, 6, LEATHER)
	_box(12, 3, 3, 6, LEATHER)


func _draw_leather_legs() -> void:
	_box(4, 2, 8, 4, LEATHER)
	_box(4, 5, 4, 10, LEATHER)
	_box(8, 5, 4, 10, LEATHER)


func _draw_leather_boots() -> void:
	_box(3, 3, 5, 10, LEATHER)
	_box(3, 10, 10, 4, LEATHER)


func _draw_lucky_charm() -> void:
	_line(Vector2i(4, 2), Vector2i(8, 7), PAPER)
	_line(Vector2i(12, 2), Vector2i(8, 7), PAPER)
	_disc(8.0, 10.5, 4.0, GREEN)


func _draw_old_map() -> void:
	_box(2, 3, 12, 10, PAPER)
	_line(Vector2i(4, 6), Vector2i(10, 10), RED)
	_px(10, 10, OUTLINE)


func _draw_gold_nugget() -> void:
	_disc(8.0, 9.0, 5.0, GOLD)
	_px(6, 7, Color.WHITE)


func _draw_vampire_fang() -> void:
	_line(Vector2i(3, 3), Vector2i(13, 3), RED.darkened(0.3))
	for x: int in range(5, 8):
		_line(Vector2i(x, 4), Vector2i(6, 13), BONE)
	for x: int in range(9, 12):
		_line(Vector2i(x, 4), Vector2i(10, 13), BONE)
	_px(6, 13, RED)
	_px(10, 13, RED)


func _draw_ember_anklet() -> void:
	for a: int in range(0, 360, 10):
		var r: float = deg_to_rad(a)
		_px(roundi(8.0 + cos(r) * 5.0), roundi(9.0 + sin(r) * 3.0), GOLD)
	_disc(8.0, 5.0, 3.0, ORANGE)
	_px(8, 3, GOLD)


func _draw_swim_fins() -> void:
	_box(2, 4, 5, 10, TEAL)
	_box(9, 4, 5, 10, TEAL)
	_line(Vector2i(4, 6), Vector2i(4, 12), TEAL.lightened(0.4))
	_line(Vector2i(11, 6), Vector2i(11, 12), TEAL.lightened(0.4))


func _draw_quiver_clasp() -> void:
	_box(5, 5, 6, 10, LEATHER)
	_line(Vector2i(6, 1), Vector2i(6, 5), WOOD)
	_line(Vector2i(9, 1), Vector2i(9, 5), WOOD)
	_disc(8.0, 9.0, 2.0, GOLD)


func _draw_thorn_bracelet() -> void:
	for a: int in range(0, 360, 10):
		var r: float = deg_to_rad(a)
		_px(roundi(8.0 + cos(r) * 5.0), roundi(8.0 + sin(r) * 5.0), THORN)
	for a: int in range(0, 360, 60):
		var r: float = deg_to_rad(a)
		_line(Vector2i(roundi(8.0 + cos(r) * 5.0), roundi(8.0 + sin(r) * 5.0)), Vector2i(roundi(8.0 + cos(r) * 7.0), roundi(8.0 + sin(r) * 7.0)), BONE)


## A fish facing left: oval body and a tail on the right.
func _fish(length: float, height: float, body: Color, belly: Color) -> void:
	var cx: float = 7.0
	for py: int in SIZE:
		for px: int in SIZE:
			var d: float = Vector2((px + 0.5 - cx) / length, (py + 0.5 - 8.0) / height).length()
			if d <= 1.0:
				_px(px, py, body if d < 0.8 else OUTLINE)
				if d < 0.8 and py > 8:
					_px(px, py, belly)
	for i: int in 4:
		_line(Vector2i(roundi(cx + length) - 1, 8), Vector2i(roundi(cx + length) + 3, 5 + i * 2), body.darkened(0.2))
	_px(roundi(cx - length * 0.6), 7, OUTLINE)


func _draw_minnow() -> void:
	_fish(4.0, 2.0, FISH, FISH.lightened(0.3))


func _draw_bass() -> void:
	_fish(5.5, 3.5, GREEN.darkened(0.2), PAPER)


func _draw_golden_carp() -> void:
	_fish(5.5, 3.5, GOLD, ORANGE)


func _draw_pearl() -> void:
	_disc(8.0, 8.5, 4.5, BONE)
	_px(6, 6, Color.WHITE)
	_px(7, 6, Color.WHITE)


func _draw_coral() -> void:
	_line(Vector2i(8, 14), Vector2i(8, 4), CORAL)
	_line(Vector2i(8, 10), Vector2i(4, 6), CORAL)
	_line(Vector2i(4, 6), Vector2i(4, 3), CORAL)
	_line(Vector2i(8, 9), Vector2i(12, 5), CORAL)
	_line(Vector2i(12, 5), Vector2i(12, 2), CORAL)
	_line(Vector2i(9, 14), Vector2i(9, 7), CORAL.darkened(0.25))


func _draw_sea_glass() -> void:
	_box(4, 5, 8, 7, GLASS)
	_px(6, 7, Color.WHITE)


func _draw_captains_compass() -> void:
	_disc(8.0, 8.0, 6.0, GOLD)
	_disc(8.0, 8.0, 4.0, PAPER)
	_line(Vector2i(8, 5), Vector2i(8, 8), RED)
	_line(Vector2i(8, 8), Vector2i(8, 11), IRON_DARK)


func _draw_tidecaller_ring() -> void:
	for a: int in range(0, 360, 10):
		var r: float = deg_to_rad(a)
		_px(roundi(8.0 + cos(r) * 4.5), roundi(9.0 + sin(r) * 4.5), IRON)
	_disc(8.0, 4.0, 2.5, TEAL)


func _draw_hunters_badge() -> void:
	_disc(8.0, 9.0, 5.0, IRON)
	_line(Vector2i(5, 9), Vector2i(11, 9), RED)
	_line(Vector2i(8, 6), Vector2i(8, 12), RED)
	_line(Vector2i(6, 1), Vector2i(8, 4), RED.darkened(0.3))
	_line(Vector2i(10, 1), Vector2i(8, 4), RED.darkened(0.3))
