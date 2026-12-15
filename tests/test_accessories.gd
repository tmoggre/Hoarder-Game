extends GutTest
## Accessories: stat modifiers, abilities and the ability hooks.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const TILESET := preload("res://assets/tilesets/terrain_tileset.tres")
const ACTIONS: Array[StringName] = [&"move_right", &"dash"]


## Counts every hook call.
class CountingAbility:
	extends AccessoryAbility
	var calls: Dictionary[String, int] = {}

	func _count(hook: String) -> void:
		calls[hook] = calls.get(hook, 0) + 1

	func on_hit(_target: Node, _damage: int) -> void:
		_count("hit")

	func on_kill(_target: Node) -> void:
		_count("kill")

	func on_dash() -> void:
		_count("dash")

	func on_damaged(_amount: int, _attacker: Node) -> void:
		_count("damaged")

	func on_enter_water() -> void:
		_count("water")

	func on_tick(_delta: float) -> void:
		_count("tick")


var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	add_child_autofree(world)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(200, 200)
	world.add_child(player)


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)


func _equip(slot: int, item_id: StringName) -> void:
	player.equipment.set_stack(player.equipment.slot_index(StringName("accessory_%d" % slot)), ItemStack.new(item_id, 1))


func _counting() -> CountingAbility:
	var ability := CountingAbility.new()
	ability.player = player
	player.abilities.append(ability)
	return ability


func test_four_accessories_apply_stats_and_abilities() -> void:
	_equip(1, &"lucky_charm")
	_equip(2, &"swim_fins")
	_equip(3, &"quiver_clasp")
	_equip(4, &"thorn_bracelet")
	assert_almost_eq(player.stats.get_stat(&"crit_chance"), 0.15, 0.0001)
	assert_almost_eq(player.stats.get_stat(&"swim_speed"), 75.0, 0.0001)
	assert_almost_eq(player.stats.get_stat(&"ammo_save_chance"), 0.2, 0.0001)
	assert_almost_eq(player.stats.get_stat(&"defense"), 2.0, 0.0001)
	assert_eq(player.abilities.size(), 1, "only the thorn bracelet has an ability")
	assert_true(player.abilities[0] is ThornsAbility)
	assert_ne(player.abilities[0], ItemDB.get_item(&"thorn_bracelet").ability, "the player gets its own copy")
	player.equipment.set_stack(player.equipment.slot_index(&"accessory_4"), null)
	assert_eq(player.abilities.size(), 0)
	assert_almost_eq(player.stats.get_stat(&"defense"), 0.0, 0.0001)


func test_only_four_accessory_slots() -> void:
	var accessory_slots: int = 0
	for i: int in player.equipment.size():
		if Equipment.SLOT_CATEGORIES[i] == ItemData.Category.ACCESSORY:
			accessory_slots += 1
	assert_eq(accessory_slots, 4)


func test_life_steal_heals_on_kill() -> void:
	_equip(1, &"vampire_fang")
	player.health.set_current(50)
	player.report_hit(null, 10, false)
	assert_eq(player.health.current, 50, "no heal without a kill")
	player.report_hit(null, 10, true)
	assert_eq(player.health.current, 56)


func test_thorns_hurt_the_attacker() -> void:
	_equip(1, &"thorn_bracelet")
	var attacker: Node2D = CombatFixtures.target(world, Vector2(230, 200), 50, CollisionLayers.ENEMY_HURTBOX)
	# 20 attack against 2 defense = 20 damage; 40% reflected = 8.
	assert_eq(player.hurtbox.receive(HitInfo.create(20.0, 0.0, attacker)), 20)
	assert_eq((attacker.get_node(^"Health") as Health).current, 42)


func test_dash_trail_burns_enemies_in_its_path() -> void:
	_equip(1, &"ember_anklet")
	var target: Node2D = CombatFixtures.target(world, Vector2(225, 200), 50, CollisionLayers.ENEMY_HURTBOX)
	Input.action_press(&"move_right")
	await wait_physics_frames(2)
	Input.action_press(&"dash")
	await wait_seconds(0.5)
	var trails: int = 0
	for child: Node in world.get_children():
		if child is DashTrail:
			trails += 1
	assert_eq(trails, 1)
	assert_lt((target.get_node(^"Health") as Health).current, 50)


func test_hooks_are_called() -> void:
	var ability: CountingAbility = _counting()
	await wait_physics_frames(3)
	assert_gt(ability.calls.get("tick", 0), 0, "on_tick")
	player.report_hit(null, 5, true)
	assert_eq(ability.calls.get("hit", 0), 1, "on_hit")
	assert_eq(ability.calls.get("kill", 0), 1, "on_kill")
	player.hurtbox.receive(HitInfo.create(5.0, 0.0, null))
	assert_eq(ability.calls.get("damaged", 0), 1, "on_damaged")
	await wait_seconds(0.6)
	Input.action_press(&"move_right")
	await wait_physics_frames(2)
	Input.action_press(&"dash")
	await wait_physics_frames(2)
	assert_eq(ability.calls.get("dash", 0), 1, "on_dash")


func test_enter_water_hook() -> void:
	var ground := TileMapLayer.new()
	ground.tile_set = TILESET
	ground.add_to_group(TerrainQuery.TERRAIN_GROUP)
	world.add_child(ground)
	for y: int in 30:
		for x: int in 30:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 0) if x >= 14 else Vector2i(0, 0))
	var ability: CountingAbility = _counting()
	player.global_position = Vector2(12 * 16 + 8, 12 * 16 + 8)
	await wait_physics_frames(2)
	assert_eq(ability.calls.get("water", 0), 0)
	player.global_position = Vector2(16 * 16 + 8, 12 * 16 + 8)
	await wait_physics_frames(2)
	assert_eq(ability.calls.get("water", 0), 1)
