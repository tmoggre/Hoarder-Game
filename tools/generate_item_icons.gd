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
	# Phase 6: drawn from SHAPES below (shape, main color, accent color).
	"copper_ore", "coal", "sand", "clay", "plant_fiber", "raw_hide",
	"bone", "slime_gel", "feather", "flint", "silver_ore", "crystal_shard",
	"mushroom", "resin", "ancient_coin", "silver_goblet", "jade_figurine", "fossil",
	"amber", "meteorite_fragment", "plank", "stick", "copper_ingot", "silver_ingot",
	"gold_ingot", "steel_ingot", "glass", "brick", "leather", "rope",
	"cloth", "glue", "bone_meal", "crystal_dust", "herbal_paste", "glass_vial",
	"nails", "copper_wire", "iron_plate", "steel_plate", "iron_gear", "spring",
	"lens", "wooden_frame", "handle", "bowstring", "circuit", "padded_cloth",
	"silver_filigree", "cut_crystal", "stained_glass", "bolt", "steel_sword", "silver_rapier",
	"bone_club", "crossbow", "steel_helmet", "steel_chestplate", "steel_greaves", "steel_boots",
	"greater_health_potion", "hearty_stew", "mushroom_skewer", "silver_ring", "crystal_amulet", "clockwork_spur",
	"clockwork_core", "crystal_lantern", "spyglass", "music_box", "golden_pocket_watch", "automaton",
	"pearl_necklace", "fine_chair", "ornate_vase", "stained_glass_window", "brick_oven",
]
## Phase 6 items: id -> [shape, main color, accent color]. Each shape is a _shape_<name>(main, accent) function.
const SHAPES: Dictionary = {
	"copper_ore": ["ore", "d9894a", "d9894a"],
	"coal": ["lump", "3a3a46", "3a3a46"],
	"sand": ["pile", "e0c98a", "e0c98a"],
	"clay": ["pile", "b5735a", "b5735a"],
	"plant_fiber": ["fiber", "8bbf5a", "8bbf5a"],
	"raw_hide": ["sheet", "b08060", "b08060"],
	"bone": ["bone", "f0ead8", "f0ead8"],
	"slime_gel": ["blob", "7fd07a", "7fd07a"],
	"feather": ["feather", "f4f1e8", "f4f1e8"],
	"flint": ["shard", "5e5a66", "5e5a66"],
	"silver_ore": ["ore", "dfe6ee", "dfe6ee"],
	"crystal_shard": ["shard", "9ad8f0", "9ad8f0"],
	"mushroom": ["mushroom", "c8503c", "c8503c"],
	"resin": ["drop", "e8a33a", "e8a33a"],
	"ancient_coin": ["coin", "e0b53a", "e0b53a"],
	"silver_goblet": ["goblet", "dfe6ee", "dfe6ee"],
	"jade_figurine": ["idol", "4fbf7a", "4fbf7a"],
	"fossil": ["bone", "b8a888", "b8a888"],
	"amber": ["drop", "f0a020", "f0a020"],
	"meteorite_fragment": ["lump", "6a3a8a", "6a3a8a"],
	"plank": ["plank", "c08a4a", "c08a4a"],
	"stick": ["stick", "9a6532", "9a6532"],
	"copper_ingot": ["ingot", "d9894a", "d9894a"],
	"silver_ingot": ["ingot", "dfe6ee", "dfe6ee"],
	"gold_ingot": ["ingot", "f2c23d", "f2c23d"],
	"steel_ingot": ["ingot", "8a95a8", "8a95a8"],
	"glass": ["pane", "bfe8f0", "bfe8f0"],
	"brick": ["brick", "b5533a", "b5533a"],
	"leather": ["sheet", "8c5a36", "8c5a36"],
	"rope": ["coil", "c8a868", "c8a868"],
	"cloth": ["roll", "d8d0b8", "d8d0b8"],
	"glue": ["jar", "e8e0a0", "e8e0a0"],
	"bone_meal": ["pile", "f0ead8", "f0ead8"],
	"crystal_dust": ["pile", "9ad8f0", "9ad8f0"],
	"herbal_paste": ["jar", "6aa84a", "6aa84a"],
	"glass_vial": ["vial", "bfe8f0", "bfe8f0"],
	"nails": ["nails", "c9ccd6", "c9ccd6"],
	"copper_wire": ["coil", "d9894a", "d9894a"],
	"iron_plate": ["plate", "c9ccd6", "c9ccd6"],
	"steel_plate": ["plate", "8a95a8", "8a95a8"],
	"iron_gear": ["gear", "c9ccd6", "c9ccd6"],
	"spring": ["spring", "8a95a8", "8a95a8"],
	"lens": ["lens", "bfe8f0", "bfe8f0"],
	"wooden_frame": ["frame", "c08a4a", "c08a4a"],
	"handle": ["handle", "8c5a36", "8c5a36"],
	"bowstring": ["coil", "e8e0c0", "e8e0c0"],
	"circuit": ["chip", "3f8a5a", "f2c23d"],
	"padded_cloth": ["roll", "b8a888", "b8a888"],
	"silver_filigree": ["coil", "dfe6ee", "dfe6ee"],
	"cut_crystal": ["gem", "9ad8f0", "9ad8f0"],
	"stained_glass": ["pane", "d06a9a", "d06a9a"],
	"bolt": ["bolt", "8a95a8", "8a95a8"],
	"steel_sword": ["sword", "8a95a8", "8a95a8"],
	"silver_rapier": ["sword", "dfe6ee", "dfe6ee"],
	"bone_club": ["club", "f0ead8", "f0ead8"],
	"crossbow": ["crossbow", "8a5a36", "8a5a36"],
	"steel_helmet": ["helmet", "8a95a8", "8a95a8"],
	"steel_chestplate": ["chest", "8a95a8", "8a95a8"],
	"steel_greaves": ["legs", "8a95a8", "8a95a8"],
	"steel_boots": ["boots", "8a95a8", "8a95a8"],
	"greater_health_potion": ["potion", "e0306a", "e0306a"],
	"hearty_stew": ["bowl", "b07a4a", "b07a4a"],
	"mushroom_skewer": ["skewer", "c8503c", "c8503c"],
	"silver_ring": ["ring", "dfe6ee", "dfe6ee"],
	"crystal_amulet": ["amulet", "9ad8f0", "9ad8f0"],
	"clockwork_spur": ["spring", "f2c23d", "f2c23d"],
	"clockwork_core": ["gear", "f2c23d", "3f8a5a"],
	"crystal_lantern": ["lantern", "9ad8f0", "9ad8f0"],
	"spyglass": ["tube", "d9894a", "d9894a"],
	"music_box": ["box", "c08a4a", "f2c23d"],
	"golden_pocket_watch": ["watch", "f2c23d", "f2c23d"],
	"automaton": ["robot", "8a95a8", "f2c23d"],
	"pearl_necklace": ["necklace", "f4f1e8", "f4f1e8"],
	"fine_chair": ["chair", "c08a4a", "c08a4a"],
	"ornate_vase": ["vase", "bfe8f0", "f2c23d"],
	"stained_glass_window": ["pane", "d06a9a", "c08a4a"],
	"brick_oven": ["box", "b5533a", "b5533a"],
}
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
		if SHAPES.has(ICONS[i]):
			var spec: Array = SHAPES[ICONS[i]]
			call("_shape_" + str(spec[0]), Color(str(spec[1])), Color(str(spec[2])))
		else:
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


# --- Phase 6 shapes: generic drawings tinted per item (see SHAPES) ---------------------------

func _shape_ore(c: Color, _a: Color) -> void:
	_disc(8.0, 9.0, 5.5, STONE)
	for p: Vector2i in [Vector2i(6, 7), Vector2i(9, 9), Vector2i(7, 11), Vector2i(10, 6), Vector2i(5, 10)]:
		_px(p.x, p.y, c)


func _shape_ingot(c: Color, _a: Color) -> void:
	_box(2, 6, 12, 6, c)
	_line(Vector2i(3, 7), Vector2i(12, 7), c.lightened(0.5))


func _shape_lump(c: Color, _a: Color) -> void:
	_disc(7.0, 9.0, 4.5, c)
	_disc(10.5, 10.0, 3.5, c)
	_px(6, 7, c.lightened(0.4))


func _shape_pile(c: Color, _a: Color) -> void:
	for y: int in range(7, 14):
		var half: int = (y - 6)
		_line(Vector2i(8 - half, y), Vector2i(7 + half, y), c)
	_line(Vector2i(1, 14), Vector2i(14, 14), OUTLINE)
	_px(7, 9, c.lightened(0.4))


func _shape_fiber(c: Color, _a: Color) -> void:
	for x: int in [4, 6, 8, 10, 12]:
		_line(Vector2i(x, 14), Vector2i(x + (1 if x % 4 == 0 else -1), 3), c)
	_line(Vector2i(3, 9), Vector2i(12, 9), c.darkened(0.4))


func _shape_sheet(c: Color, _a: Color) -> void:
	_box(2, 3, 12, 10, c)
	_px(2, 3, Color.TRANSPARENT)
	_px(13, 12, Color.TRANSPARENT)
	_line(Vector2i(4, 6), Vector2i(10, 6), c.darkened(0.25))


func _shape_bone(c: Color, _a: Color) -> void:
	_line(Vector2i(4, 12), Vector2i(12, 4), c)
	_line(Vector2i(4, 11), Vector2i(11, 4), c)
	_disc(3.5, 12.5, 2.0, c)
	_disc(12.5, 3.5, 2.0, c)


func _shape_blob(c: Color, _a: Color) -> void:
	_disc(8.0, 10.0, 5.0, c)
	_box(5, 13, 6, 2, c)
	_px(6, 8, Color.WHITE)


func _shape_feather(c: Color, _a: Color) -> void:
	_line(Vector2i(3, 14), Vector2i(12, 2), c.darkened(0.4))
	for i: int in range(3, 11):
		_line(Vector2i(3 + i, 13 - i), Vector2i(1 + i, 10 - i), c)


func _shape_shard(c: Color, _a: Color) -> void:
	for y: int in range(2, 15):
		var half: int = mini(y - 2, 14 - y) / 2
		_line(Vector2i(8 - half, y), Vector2i(8 + half, y), c)
	_line(Vector2i(8, 3), Vector2i(8, 12), c.lightened(0.4))


func _shape_mushroom(c: Color, _a: Color) -> void:
	_box(6, 8, 4, 6, BONE)
	_disc(8.0, 7.0, 5.5, c)
	_box(2, 8, 12, 2, c)
	_px(6, 5, Color.WHITE)
	_px(10, 6, Color.WHITE)


func _shape_drop(c: Color, _a: Color) -> void:
	_disc(8.0, 10.0, 4.5, c)
	_line(Vector2i(8, 2), Vector2i(8, 6), c)
	_line(Vector2i(7, 4), Vector2i(9, 4), c)
	_px(6, 9, Color.WHITE)


func _shape_coin(c: Color, _a: Color) -> void:
	_disc(8.0, 8.0, 6.0, c)
	_disc(8.0, 8.0, 3.5, c.darkened(0.2))
	_px(6, 5, Color.WHITE)


func _shape_goblet(c: Color, _a: Color) -> void:
	_box(3, 2, 10, 6, c)
	_line(Vector2i(8, 8), Vector2i(8, 12), c.darkened(0.3))
	_box(4, 12, 8, 3, c)


func _shape_idol(c: Color, _a: Color) -> void:
	_disc(8.0, 5.0, 3.5, c)
	_box(4, 7, 8, 8, c)
	_px(7, 4, OUTLINE)
	_px(9, 4, OUTLINE)


func _shape_pane(c: Color, a: Color) -> void:
	_box(2, 2, 12, 12, a)
	_box(3, 3, 5, 5, c)
	_box(8, 3, 5, 5, c.lightened(0.3))
	_box(3, 8, 5, 5, c.lightened(0.3))
	_box(8, 8, 5, 5, c)


func _shape_brick(c: Color, _a: Color) -> void:
	_box(1, 5, 14, 7, c)
	_line(Vector2i(2, 8), Vector2i(13, 8), c.darkened(0.3))
	_line(Vector2i(7, 6), Vector2i(7, 7), c.darkened(0.3))


func _shape_coil(c: Color, _a: Color) -> void:
	for r: float in [5.5, 3.5, 1.5]:
		for a: int in range(0, 360, 8):
			var rad: float = deg_to_rad(a)
			_px(roundi(8.0 + cos(rad) * r), roundi(8.0 + sin(rad) * r), c)


func _shape_roll(c: Color, _a: Color) -> void:
	_box(2, 4, 12, 8, c)
	_disc(3.0, 8.0, 3.0, c.darkened(0.2))
	_line(Vector2i(5, 6), Vector2i(12, 6), c.lightened(0.3))


func _shape_jar(c: Color, _a: Color) -> void:
	_box(4, 2, 8, 3, WOOD)
	_box(3, 5, 10, 10, c)
	_px(5, 7, Color.WHITE)


func _shape_vial(c: Color, _a: Color) -> void:
	_box(6, 1, 4, 3, WOOD)
	_box(5, 4, 6, 11, c)
	_px(7, 6, Color.WHITE)


func _shape_nails(c: Color, _a: Color) -> void:
	for x: int in [4, 8, 12]:
		_line(Vector2i(x, 4), Vector2i(x - 1, 14), c)
		_line(Vector2i(x - 2, 3), Vector2i(x + 1, 3), c.darkened(0.3))


func _shape_plate(c: Color, _a: Color) -> void:
	_box(2, 3, 12, 10, c)
	_line(Vector2i(3, 4), Vector2i(12, 4), c.lightened(0.5))
	for p: Vector2i in [Vector2i(4, 6), Vector2i(11, 6), Vector2i(4, 11), Vector2i(11, 11)]:
		_px(p.x, p.y, c.darkened(0.4))


func _shape_gear(c: Color, a: Color) -> void:
	for t: int in 8:
		var rad: float = TAU * t / 8.0
		_box(roundi(8.0 + cos(rad) * 5.5) - 1, roundi(8.0 + sin(rad) * 5.5) - 1, 3, 3, c)
	_disc(8.0, 8.0, 5.0, c)
	_disc(8.0, 8.0, 2.0, a.darkened(0.3))


func _shape_spring(c: Color, _a: Color) -> void:
	for y: int in range(2, 15, 3):
		_line(Vector2i(4, y), Vector2i(12, y + 1), c)
		_line(Vector2i(12, y + 1), Vector2i(4, y + 3), c.darkened(0.3))


func _shape_lens(c: Color, _a: Color) -> void:
	_disc(8.0, 8.0, 6.0, IRON_DARK)
	_disc(8.0, 8.0, 4.5, c)
	_px(6, 6, Color.WHITE)


func _shape_frame(c: Color, _a: Color) -> void:
	_box(2, 2, 12, 12, c)
	_box(5, 5, 6, 6, OUTLINE)
	_px(3, 3, IRON)
	_px(12, 12, IRON)


func _shape_handle(c: Color, _a: Color) -> void:
	_line(Vector2i(3, 13), Vector2i(12, 4), WOOD)
	for i: int in range(5, 11, 2):
		_line(Vector2i(i, 12 - i + 3), Vector2i(i + 1, 12 - i + 3), c)
	_box(4, 10, 5, 3, c)


func _shape_chip(c: Color, a: Color) -> void:
	_box(3, 3, 10, 10, c)
	for i: int in range(5, 12, 2):
		_px(i, 2, a)
		_px(i, 13, a)
	_line(Vector2i(5, 6), Vector2i(10, 6), a)
	_line(Vector2i(5, 9), Vector2i(10, 9), a)


func _shape_gem(c: Color, _a: Color) -> void:
	_box(3, 4, 10, 3, c.lightened(0.3))
	for y: int in range(7, 14):
		var half: int = 13 - y
		_line(Vector2i(8 - half, y), Vector2i(7 + half, y), c)


func _shape_sword(c: Color, _a: Color) -> void:
	_line(Vector2i(4, 11), Vector2i(13, 2), c)
	_line(Vector2i(5, 11), Vector2i(13, 3), c.darkened(0.3))
	_line(Vector2i(2, 9), Vector2i(6, 13), GOLD)
	_line(Vector2i(1, 14), Vector2i(4, 11), LEATHER)


func _shape_club(c: Color, _a: Color) -> void:
	_line(Vector2i(2, 14), Vector2i(8, 8), WOOD)
	_disc(10.5, 5.5, 4.0, c)
	_px(9, 4, OUTLINE)


func _shape_crossbow(c: Color, _a: Color) -> void:
	_line(Vector2i(8, 3), Vector2i(8, 14), c)
	_line(Vector2i(2, 6), Vector2i(14, 6), IRON_DARK)
	_line(Vector2i(2, 6), Vector2i(8, 10), Color.WHITE)
	_line(Vector2i(14, 6), Vector2i(8, 10), Color.WHITE)


func _shape_bolt(c: Color, _a: Color) -> void:
	_line(Vector2i(3, 13), Vector2i(12, 4), WOOD_DARK)
	_box(10, 2, 4, 4, c)
	_line(Vector2i(2, 12), Vector2i(4, 14), Color.WHITE)


func _shape_helmet(c: Color, _a: Color) -> void:
	_disc(8.0, 10.0, 6.5, c)
	_box(1, 10, 14, 3, c.darkened(0.3))
	_line(Vector2i(8, 4), Vector2i(8, 9), c.lightened(0.4))


func _shape_chest(c: Color, _a: Color) -> void:
	_box(3, 3, 10, 11, c)
	_box(1, 3, 3, 6, c)
	_box(12, 3, 3, 6, c)
	_line(Vector2i(8, 4), Vector2i(8, 12), c.lightened(0.3))


func _shape_legs(c: Color, _a: Color) -> void:
	_box(4, 2, 8, 4, c)
	_box(4, 5, 4, 10, c)
	_box(8, 5, 4, 10, c)


func _shape_boots(c: Color, _a: Color) -> void:
	_box(3, 3, 5, 10, c)
	_box(3, 10, 10, 4, c)
	_line(Vector2i(4, 5), Vector2i(6, 5), c.lightened(0.4))


func _shape_potion(c: Color, _a: Color) -> void:
	_box(6, 1, 4, 4, PAPER)
	_disc(8.0, 10.0, 5.5, c)
	_px(6, 8, Color.WHITE)
	_px(8, 3, GOLD)


func _shape_bowl(c: Color, _a: Color) -> void:
	_box(2, 6, 12, 3, c.lightened(0.2))
	for y: int in range(8, 14):
		_line(Vector2i(2 + (y - 8), y), Vector2i(13 - (y - 8), y), WOOD)
	_px(6, 6, RED)
	_px(10, 7, Color.WHITE)


func _shape_skewer(c: Color, _a: Color) -> void:
	_line(Vector2i(2, 14), Vector2i(14, 2), WOOD)
	_disc(6.0, 10.0, 2.5, c)
	_disc(10.0, 6.0, 2.5, c)


func _shape_ring(c: Color, _a: Color) -> void:
	for a: int in range(0, 360, 8):
		var rad: float = deg_to_rad(a)
		_px(roundi(8.0 + cos(rad) * 4.5), roundi(10.0 + sin(rad) * 4.0), c)
		_px(roundi(8.0 + cos(rad) * 3.5), roundi(10.0 + sin(rad) * 3.0), c.darkened(0.3))
	_disc(8.0, 5.0, 2.5, RED)


func _shape_amulet(c: Color, _a: Color) -> void:
	_line(Vector2i(3, 2), Vector2i(8, 8), PAPER)
	_line(Vector2i(13, 2), Vector2i(8, 8), PAPER)
	_shape_gem_small(c, 8, 11)


func _shape_gem_small(c: Color, cx: int, cy: int) -> void:
	for y: int in range(-3, 4):
		var half: int = 3 - absi(y)
		_line(Vector2i(cx - half, cy + y), Vector2i(cx + half, cy + y), c)
	_px(cx - 1, cy - 1, Color.WHITE)


func _shape_necklace(c: Color, _a: Color) -> void:
	for a: int in range(20, 161, 20):
		var rad: float = deg_to_rad(a)
		_disc(8.0 + cos(rad) * 5.5, 4.0 + sin(rad) * 8.0, 1.6, c)


func _shape_lantern(c: Color, _a: Color) -> void:
	_box(6, 1, 4, 2, IRON_DARK)
	_box(4, 3, 8, 11, IRON_DARK)
	_box(5, 4, 6, 9, c)
	_px(7, 6, Color.WHITE)


func _shape_tube(c: Color, _a: Color) -> void:
	_box(1, 6, 6, 5, c)
	_box(6, 5, 5, 7, c.darkened(0.2))
	_box(10, 4, 5, 9, c)
	_px(14, 8, Color("bfe8f0"))


func _shape_box(c: Color, a: Color) -> void:
	_box(2, 5, 12, 9, c)
	_box(2, 3, 12, 3, c.lightened(0.2))
	_box(7, 7, 3, 3, a)


func _shape_watch(c: Color, _a: Color) -> void:
	_box(7, 1, 2, 2, c)
	_disc(8.0, 9.0, 6.0, c)
	_disc(8.0, 9.0, 4.5, BONE)
	_line(Vector2i(8, 9), Vector2i(8, 6), OUTLINE)
	_line(Vector2i(8, 9), Vector2i(10, 9), OUTLINE)


func _shape_robot(c: Color, a: Color) -> void:
	_box(4, 1, 8, 6, c)
	_px(6, 3, a)
	_px(9, 3, a)
	_box(3, 7, 10, 6, c.darkened(0.15))
	_box(4, 13, 3, 3, c)
	_box(9, 13, 3, 3, c)
	_px(8, 9, a)


func _shape_chair(c: Color, _a: Color) -> void:
	_box(3, 1, 3, 13, c)
	_box(3, 7, 10, 3, Color("b8a888"))
	_box(11, 9, 2, 6, c)


func _shape_vase(c: Color, a: Color) -> void:
	_box(5, 1, 6, 3, a)
	_disc(8.0, 9.5, 5.5, c)
	_line(Vector2i(4, 9), Vector2i(12, 9), a)


func _shape_plank(c: Color, _a: Color) -> void:
	_box(1, 4, 14, 4, c)
	_box(1, 8, 14, 4, c.darkened(0.15))
	_px(4, 6, WOOD_DARK)
	_px(11, 10, WOOD_DARK)


func _shape_stick(c: Color, _a: Color) -> void:
	_line(Vector2i(3, 13), Vector2i(12, 2), c)
	_line(Vector2i(4, 13), Vector2i(13, 2), c.darkened(0.3))
