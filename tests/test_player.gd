extends GutTest
## Scene tests for the player: input is simulated through the Input Map actions.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const TILESET := preload("res://assets/tilesets/terrain_tileset.tres")
const GRASS := Vector2i(0, 0)
const WATER := Vector2i(3, 0)
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"sprint", &"dash"]

var ground: TileMapLayer
var player: Player


func before_each() -> void:
	ground = TileMapLayer.new()
	ground.tile_set = TILESET
	ground.add_to_group(TerrainQuery.TERRAIN_GROUP)
	add_child_autofree(ground)
	# 40x40 grass with water in the columns x >= 30.
	for y: int in 40:
		for x: int in 40:
			ground.set_cell(Vector2i(x, y), 0, WATER if x >= 30 else GRASS)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(10 * 16 + 8, 20 * 16 + 8)
	add_child_autofree(player)


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)


func _press(action: StringName) -> void:
	Input.action_press(action)


func test_player_is_in_players_group() -> void:
	assert_true(player.is_in_group(&"players"))
	assert_eq(player.state_machine.current_name(), Player.STATE_IDLE)


func test_walk_diagonal_speed_equals_straight_speed() -> void:
	_press(&"move_right")
	await wait_physics_frames(30)
	var straight: float = player.velocity.length()
	_press(&"move_down")
	await wait_physics_frames(30)
	assert_eq(player.state_machine.current_name(), Player.STATE_WALK)
	assert_almost_eq(straight, 80.0, 0.01)
	assert_almost_eq(player.velocity.length(), 80.0, 0.01, "diagonal is not faster")


func test_sprint_is_faster_and_drains_stamina() -> void:
	_press(&"move_right")
	_press(&"sprint")
	await wait_physics_frames(30)
	assert_eq(player.state_machine.current_name(), Player.STATE_SPRINT)
	assert_almost_eq(player.velocity.length(), 80.0 * 1.6, 0.01)
	assert_lt(player.stamina.current, player.stamina.maximum)


func test_sprinting_in_place_uses_no_stamina() -> void:
	_press(&"sprint")
	await wait_physics_frames(20)
	assert_eq(player.stamina.current, player.stamina.maximum)


func test_dash_is_invincible_then_on_cooldown() -> void:
	_press(&"move_right")
	await wait_physics_frames(2)
	_press(&"dash")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_name(), Player.STATE_DASH)
	assert_true(player.is_invincible)
	assert_eq(player.stamina.current, player.stamina.maximum, "dash costs no stamina")
	Input.action_release(&"dash")
	await wait_seconds(0.4)
	assert_ne(player.state_machine.current_name(), Player.STATE_DASH)
	assert_false(player.is_invincible)
	assert_false(player.dash_cooldown.is_ready(), "dash is on cooldown")
	_press(&"dash")
	await wait_physics_frames(2)
	assert_ne(player.state_machine.current_name(), Player.STATE_DASH, "cannot dash during cooldown")


func test_swimming_blocks_sprint_and_dash() -> void:
	player.position = Vector2(34 * 16 + 8, 20 * 16 + 8)
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_name(), Player.STATE_SWIM)
	_press(&"move_down")
	_press(&"sprint")
	await wait_physics_frames(30)
	assert_eq(player.state_machine.current_name(), Player.STATE_SWIM)
	assert_eq(player.stamina.current, player.stamina.maximum, "swimming uses no stamina")
	assert_almost_eq(player.velocity.length(), 50.0, 0.01, "swim speed")
	_press(&"dash")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_name(), Player.STATE_SWIM, "no dash in water")
	assert_true(player.dash_cooldown.is_ready())


func test_leaving_water_returns_to_land_state() -> void:
	player.position = Vector2(30 * 16 + 2, 20 * 16 + 8)
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_name(), Player.STATE_SWIM)
	_press(&"move_left")
	await wait_seconds(0.5)
	assert_eq(player.state_machine.current_name(), Player.STATE_WALK)


func test_held_weapon_adds_modifiers() -> void:
	var base: float = player.stats.get_stat(&"melee_damage")
	player.inventory.hotbar.set_stack(1, ItemStack.new(&"iron_sword", 1))
	assert_eq(player.stats.get_stat(&"melee_damage"), base, "not selected yet")
	var press := InputEventAction.new()
	press.action = &"hotbar_2"
	press.pressed = true
	Input.parse_input_event(press)
	await wait_physics_frames(2)
	assert_eq(player.inventory.selected, 1)
	assert_eq(player.stats.get_stat(&"melee_damage"), base + 8.0)
	player.inventory.select(0)
	assert_eq(player.stats.get_stat(&"melee_damage"), base, "removed when the selection changes")


func test_equipping_armor_changes_defense() -> void:
	var slot: int = player.equipment.slot_index(&"helmet")
	player.equipment.set_stack(slot, ItemStack.new(&"iron_helmet", 1))
	assert_eq(player.stats.get_stat(&"defense"), 3.0)
	player.equipment.set_stack(slot, null)
	assert_eq(player.stats.get_stat(&"defense"), 0.0)


func test_player_save_round_trip() -> void:
	player.inventory.add(&"wood", 150)
	player.equipment.set_stack(player.equipment.slot_index(&"boots"), ItemStack.new(&"leather_boots", 1))
	player.global_position = Vector2(123, 45)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(player.to_save_dict()))
	player.inventory.hotbar.clear()
	player.equipment.clear()
	player.global_position = Vector2.ZERO
	player.load_save_dict(saved)
	assert_eq(player.global_position, Vector2(123, 45))
	assert_eq(player.inventory.count_of(&"wood"), 150)
	assert_eq(player.stats.get_stat(&"defense"), 1.0, "equipment modifiers come back")
