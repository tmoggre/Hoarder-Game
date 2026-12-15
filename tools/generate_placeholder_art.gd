extends SceneTree
## Draws placeholder pixel art PNGs. Replace them with real art later; keep the layout.
## Run: godot --headless --path . --script res://tools/generate_placeholder_art.gd
##
## assets/sprites/player.png: 16x24 frames, 4 columns (frames), one row per animation and facing,
## in the order of ANIMATIONS x FACINGS below.
## assets/tilesets/terrain.png: 16x16 tiles in one row, in the order of TILES below.

const FRAME_W: int = 16
const FRAME_H: int = 24
const TILE: int = 16
const COLUMNS: int = 4
const ANIMATIONS: Array[String] = ["idle", "walk", "sprint", "dash", "swim"]
const FACINGS: Array[String] = ["down", "up", "left", "right"]
const TILES: Array[String] = ["grass", "grass_flowers", "wall", "water", "sand", "floor", "deep_water", "seabed", "path"]

const OUTLINE := Color("1b1b2a")
const SKIN := Color("f2c79b")
const HAIR := Color("5a3a22")
const SHIRT := Color("3d7dca")
const SHIRT_SPRINT := Color("d0573f")
const PANTS := Color("3b3b5c")
const BOOTS := Color("2a2030")
const EYE := Color("1b1b2a")
const WATER := Color("3a78c2")
const WATER_LIGHT := Color("8cc4f0")


func _init() -> void:
	_save(_player_sheet(), "res://assets/sprites/player.png")
	_save(_terrain_sheet(), "res://assets/tilesets/terrain.png")
	quit(0)


func _save(img: Image, path: String) -> void:
	var err: Error = img.save_png(path)
	print("%s: %s" % [path, error_string(err)])


func _player_sheet() -> Image:
	var img := Image.create(FRAME_W * COLUMNS, FRAME_H * ANIMATIONS.size() * FACINGS.size(), false, Image.FORMAT_RGBA8)
	for a: int in ANIMATIONS.size():
		for f: int in FACINGS.size():
			for frame: int in COLUMNS:
				var origin := Vector2i(frame * FRAME_W, (a * FACINGS.size() + f) * FRAME_H)
				_draw_player(img, origin, ANIMATIONS[a], FACINGS[f], frame)
	return img


func _rect(img: Image, origin: Vector2i, x: int, y: int, w: int, h: int, color: Color) -> void:
	for py: int in range(y, y + h):
		for px: int in range(x, x + w):
			if px >= 0 and px < FRAME_W and py >= 0 and py < FRAME_H:
				img.set_pixel(origin.x + px, origin.y + py, color)


func _draw_player(img: Image, o: Vector2i, anim: String, facing: String, frame: int) -> void:
	var bob: int = 0
	var step: int = 0  # -1 / 0 / 1: which leg is forward
	var shirt: Color = SHIRT
	match anim:
		"idle":
			bob = 1 if frame % 2 == 1 else 0
		"walk":
			step = [0, 1, 0, -1][frame]
			bob = frame % 2
		"sprint":
			step = [1, -1, 1, -1][frame]
			bob = frame % 2
			shirt = SHIRT_SPRINT
		"dash":
			bob = 1
		"swim":
			bob = frame % 2

	var top: int = 2 + bob
	# Head with outline.
	_rect(img, o, 4, top, 8, 8, OUTLINE)
	_rect(img, o, 5, top + 1, 6, 6, SKIN)
	# Hair and eyes show the facing direction.
	match facing:
		"down":
			_rect(img, o, 5, top + 1, 6, 2, HAIR)
			_rect(img, o, 6, top + 4, 1, 2, EYE)
			_rect(img, o, 9, top + 4, 1, 2, EYE)
		"up":
			_rect(img, o, 5, top + 1, 6, 6, HAIR)
		"left":
			_rect(img, o, 5, top + 1, 6, 2, HAIR)
			_rect(img, o, 8, top + 1, 3, 5, HAIR)
			_rect(img, o, 5, top + 4, 1, 2, EYE)
		"right":
			_rect(img, o, 5, top + 1, 6, 2, HAIR)
			_rect(img, o, 5, top + 1, 3, 5, HAIR)
			_rect(img, o, 10, top + 4, 1, 2, EYE)

	var body_top: int = top + 8
	if anim == "swim":
		# Shoulders above a band of water.
		_rect(img, o, 3, body_top, 10, 4, OUTLINE)
		_rect(img, o, 4, body_top, 8, 3, shirt)
		_rect(img, o, 1, body_top + 3, 14, 3, WATER)
		var wave: int = frame % 2
		_rect(img, o, 2 + wave * 2, body_top + 3, 3, 1, WATER_LIGHT)
		_rect(img, o, 9 - wave * 2, body_top + 4, 3, 1, WATER_LIGHT)
		return

	# Body.
	_rect(img, o, 3, body_top, 10, 7, OUTLINE)
	_rect(img, o, 4, body_top, 8, 6, shirt)
	# Legs: left leg x=5, right leg x=9, each 2 wide. step moves one up.
	var legs_top: int = body_top + 6
	var left_len: int = 6 - bob - (1 if step == 1 else 0)
	var right_len: int = 6 - bob - (1 if step == -1 else 0)
	_rect(img, o, 4, legs_top, 4, left_len, OUTLINE)
	_rect(img, o, 8, legs_top, 4, right_len, OUTLINE)
	_rect(img, o, 5, legs_top, 2, left_len - 1, PANTS)
	_rect(img, o, 9, legs_top, 2, right_len - 1, PANTS)
	_rect(img, o, 5, legs_top + left_len - 2, 2, 1, BOOTS)
	_rect(img, o, 9, legs_top + right_len - 2, 2, 1, BOOTS)

	if anim == "dash":
		# Speed lines behind the body, and a pale tint for the invincibility frames.
		for y: int in FRAME_H:
			for x: int in FRAME_W:
				var c: Color = img.get_pixel(o.x + x, o.y + y)
				if c.a > 0.0:
					img.set_pixel(o.x + x, o.y + y, c.lerp(Color.WHITE, 0.45 if frame % 2 == 0 else 0.25))
		var trail_x: int = 0 if facing != "left" else 13
		if facing == "left" or facing == "right":
			_rect(img, o, trail_x, body_top + 1, 3, 1, Color(1, 1, 1, 0.7))
			_rect(img, o, trail_x, body_top + 4, 2, 1, Color(1, 1, 1, 0.5))


func _terrain_sheet() -> Image:
	var img := Image.create(TILE * TILES.size(), TILE, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for i: int in TILES.size():
		var ox: int = i * TILE
		for y: int in TILE:
			for x: int in TILE:
				img.set_pixel(ox + x, y, _terrain_pixel(TILES[i], x, y, rng))
	return img


func _terrain_pixel(kind: String, x: int, y: int, rng: RandomNumberGenerator) -> Color:
	match kind:
		"grass", "grass_flowers":
			var c := Color("4f9e4a")
			if rng.randf() < 0.18:
				c = Color("3f8a3e")
			elif rng.randf() < 0.08:
				c = Color("6cb85c")
			if kind == "grass_flowers" and ((x == 3 and y == 4) or (x == 11 and y == 9) or (x == 6 and y == 12)):
				c = Color("f4e46a") if x != 11 else Color("f08ab0")
			return c
		"wall":
			# Stone bricks with offset rows.
			var row: int = y / 4
			var shift: int = 4 if row % 2 == 1 else 0
			if y % 4 == 3 or (x + shift) % 8 == 7:
				return Color("4a4652")
			return Color("8a8494") if rng.randf() > 0.15 else Color("7a7484")
		"water":
			var c := Color("3a78c2")
			if (x + y * 3) % 11 == 0 or (x * 2 + y) % 13 == 0:
				c = Color("4f8fd6")
			if y % 8 == 2 and x % 8 < 3:
				c = Color("8cc4f0")
			return c
		"sand":
			return Color("e0c98a") if rng.randf() > 0.12 else Color("cdb375")
		"floor":
			# Wooden planks: building floors and docks.
			if y % 5 == 4:
				return Color("5e3b20")
			if (x + (y / 5) * 7) % 16 == 0:
				return Color("6b4423")
			return Color("a8743f") if rng.randf() > 0.15 else Color("98683a")
		"deep_water":
			var c := Color("24508f")
			if (x * 3 + y) % 13 == 0 or (x + y * 5) % 17 == 0:
				c = Color("2e5fa3")
			if y % 8 == 5 and x % 8 < 2:
				c = Color("5a8fd0")
			return c
		"seabed":
			var c := Color("3d6f86") if rng.randf() > 0.15 else Color("35617a")
			if rng.randf() < 0.03:
				c = Color("8fb9c4")
			return c
		"path":
			return Color("b08a5a") if rng.randf() > 0.2 else Color("9c784c")
	return Color.MAGENTA
