extends GutTest
## Player combat with simulated input: melee, ranged, ammo, dash, hurt, consumables, death and the bag.
## Aiming uses the controller's right stick (aim_* actions), so no mouse is needed.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ACTIONS: Array[StringName] = [&"attack", &"aim_right", &"aim_left", &"move_right", &"dash", &"interact"]

var world: Node2D
var player: Player
var _device: StringName


func before_each() -> void:
	_device = InputDevice.current
	InputDevice.current = InputDeviceClassifier.CONTROLLER
	world = Node2D.new()
	add_child_autofree(world)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(200, 200)
	world.add_child(player)
	player.rng.seed = 1


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	InputDevice.current = _device


func _hold(slot: int, item_id: StringName, count: int = 1) -> void:
	player.inventory.hotbar.set_stack(slot, ItemStack.new(item_id, count))
	player.inventory.selected = -1
	player.inventory.select(slot)


func _enemy_target(offset: Vector2, hp: int = 50) -> Node2D:
	return CombatFixtures.target(world, player.aim_origin() + offset, hp, CollisionLayers.ENEMY_HURTBOX)


func _hp(actor: Node) -> int:
	return (actor.get_node(^"Health") as Health).current


func _click_attack(frames: int = 2) -> void:
	Input.action_press(&"attack")
	await wait_physics_frames(frames)
	Input.action_release(&"attack")


func test_holding_a_weapon_adds_its_damage() -> void:
	_hold(0, &"iron_sword")
	assert_eq(player.stats.get_stat(&"melee_damage"), 8.0)
	player.inventory.select(1)
	assert_eq(player.stats.get_stat(&"melee_damage"), 0.0)
	_hold(2, &"wooden_bow")
	assert_eq(player.stats.get_stat(&"ranged_damage"), 7.0)


func test_aim_follows_right_stick_and_falls_back_to_facing() -> void:
	Input.action_press(&"aim_left")
	assert_almost_eq(player.get_aim_direction(), Vector2.LEFT, Vector2(0.001, 0.001))
	Input.action_release(&"aim_left")
	player.facing = MovementMath.FACING_UP
	assert_eq(player.get_aim_direction(), Vector2.UP, "centered stick uses facing")


func test_melee_swing_hits_only_in_front() -> void:
	_hold(0, &"iron_sword")
	var front: Node2D = _enemy_target(Vector2(14, 0))
	var behind: Node2D = _enemy_target(Vector2(-14, 0))
	Input.action_press(&"aim_right")
	await _click_attack()
	await wait_physics_frames(6)
	assert_eq(_hp(front), 42, "8 damage in front")
	assert_eq(_hp(behind), 50, "nothing behind")
	assert_eq(player.facing, MovementMath.FACING_RIGHT, "facing follows the aim")


func test_one_swing_hits_each_enemy_once() -> void:
	_hold(0, &"iron_sword")
	var front: Node2D = _enemy_target(Vector2(12, 0))
	Input.action_press(&"aim_right")
	await _click_attack(1)
	await wait_physics_frames(10)
	assert_eq(_hp(front), 42)


func test_ranged_shot_uses_one_arrow() -> void:
	_hold(0, &"wooden_bow")
	player.inventory.ammo.set_stack(0, ItemStack.new(&"arrow", 10))
	var target: Node2D = _enemy_target(Vector2(60, 0))
	Input.action_press(&"aim_right")
	await _click_attack(1)
	await wait_seconds(0.4)
	assert_eq(player.inventory.ammo.count_of(&"arrow"), 9)
	assert_eq(_hp(target), 43, "7 damage")


func test_no_ammo_means_no_shot() -> void:
	_hold(0, &"wooden_bow")
	player.inventory.main.set_stack(0, ItemStack.new(&"arrow", 10))
	watch_signals(player)
	var target: Node2D = _enemy_target(Vector2(40, 0))
	Input.action_press(&"aim_right")
	await _click_attack(2)
	await wait_seconds(0.3)
	assert_signal_emitted(player, "out_of_ammo")
	assert_signal_not_emitted(player, "attacked")
	assert_eq(_hp(target), 50)
	assert_eq(player.inventory.count_of(&"arrow"), 10, "arrows outside the ammo slots are not used")


func test_ammo_saver_keeps_ammo() -> void:
	_hold(0, &"wooden_bow")
	player.inventory.ammo.set_stack(0, ItemStack.new(&"arrow", 10))
	player.stats.add_modifier(StatModifier.create(&"ammo_save_chance", StatModifier.Kind.FLAT, 1.0, &"test"))
	Input.action_press(&"aim_right")
	await _click_attack(1)
	await wait_physics_frames(3)
	assert_eq(player.inventory.ammo.count_of(&"arrow"), 10)


func test_dash_avoids_hits() -> void:
	Input.action_press(&"move_right")
	await wait_physics_frames(2)
	Input.action_press(&"dash")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_name(), Player.STATE_DASH)
	assert_eq(player.hurtbox.receive(HitInfo.create(30.0, 100.0, null, Vector2.LEFT)), 0)
	assert_eq(player.health.current, 100)
	Input.action_release(&"dash")
	await wait_seconds(0.3)
	assert_gt(player.hurtbox.receive(HitInfo.create(30.0, 100.0, null, Vector2.LEFT)), 0, "hit after the dash")


func test_hit_knocks_back_and_gives_invincibility() -> void:
	assert_eq(player.hurtbox.receive(HitInfo.create(10.0, 150.0, null, Vector2.RIGHT)), 10)
	assert_eq(player.health.current, 90)
	assert_eq(player.state_machine.current_name(), Player.STATE_HURT)
	assert_gt(player.velocity.x, 0.0)
	assert_eq(player.hurtbox.receive(HitInfo.create(10.0, 0.0, null)), 0, "0.5 s invincibility")
	await wait_seconds(0.6)
	assert_ne(player.state_machine.current_name(), Player.STATE_HURT)
	assert_eq(player.hurtbox.receive(HitInfo.create(10.0, 0.0, null)), 10)


func test_armor_defense_reduces_damage() -> void:
	player.equipment.set_stack(0, ItemStack.new(&"iron_helmet", 1))
	player.equipment.set_stack(1, ItemStack.new(&"leather_chest", 1))
	# defense 7: 20 * 100 / 107 = 18.7
	assert_eq(player.hurtbox.receive(HitInfo.create(20.0, 0.0, null)), 19)


func test_potion_heals_and_is_used_up() -> void:
	_hold(0, &"health_potion", 3)
	await _click_attack(2)
	assert_eq(player.inventory.count_of(&"health_potion"), 3, "not used at full HP")
	player.hurtbox.receive(HitInfo.create(60.0, 0.0, null))
	await wait_seconds(0.6)
	await _click_attack(2)
	assert_eq(player.health.current, 80)
	assert_eq(player.inventory.count_of(&"health_potion"), 2)


func test_death_drops_a_bag_and_respawns_with_full_hp() -> void:
	var spawn := Marker2D.new()
	spawn.add_to_group(Player.SPAWN_GROUP)
	world.add_child(spawn)
	spawn.global_position = Vector2(40, 40)
	player.respawn_delay = 0.2
	_hold(0, &"iron_sword")
	player.inventory.hotbar.set_stack(1, ItemStack.new(&"wood", 30))
	player.inventory.main.set_stack(0, ItemStack.new(&"lucky_charm", 1))
	player.inventory.ammo.set_stack(0, ItemStack.new(&"arrow", 200))
	player.equipment.set_stack(0, ItemStack.new(&"iron_helmet", 1))
	watch_signals(Events)
	var death_position: Vector2 = player.global_position
	player.hurtbox.receive(HitInfo.create(1000.0, 0.0, null))
	assert_eq(player.state_machine.current_name(), Player.STATE_DEAD)
	assert_signal_emitted_with_parameters(Events, "player_died", [player, death_position])
	var bags: Array[Node] = get_tree().get_nodes_in_group(DeathBag.GROUP)
	assert_eq(bags.size(), 1)
	var bag: DeathBag = bags[0]
	assert_eq(bag.global_position, death_position)
	assert_eq(bag.item_count(), 230)
	assert_eq(player.inventory.count_of(&"iron_sword"), 1, "weapons are kept")
	assert_eq(player.inventory.count_of(&"lucky_charm"), 1, "accessories are kept")
	assert_eq(player.equipment.count_of(&"iron_helmet"), 1, "equipment is kept")
	assert_eq(player.inventory.count_of(&"wood"), 0)
	await wait_seconds(0.4)
	assert_eq(player.state_machine.current_name(), Player.STATE_IDLE)
	assert_eq(player.health.current, player.health.max_hp)
	assert_eq(player.global_position, Vector2(40, 40))


func test_interact_recovers_the_bag() -> void:
	player.inventory.hotbar.set_stack(1, ItemStack.new(&"wood", 30))
	player.inventory.ammo.set_stack(0, ItemStack.new(&"arrow", 200))
	player.respawn_delay = 0.1
	player.hurtbox.receive(HitInfo.create(1000.0, 0.0, null))
	var bag: DeathBag = get_tree().get_nodes_in_group(DeathBag.GROUP)[0]
	await wait_seconds(0.3)
	player.global_position = bag.global_position
	await wait_physics_frames(3)
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	Input.parse_input_event(press)
	await wait_physics_frames(2)
	assert_eq(player.inventory.count_of(&"wood"), 30)
	assert_eq(player.inventory.ammo.count_of(&"arrow"), 200)
	assert_true(not is_instance_valid(bag) or bag.is_queued_for_deletion(), "the empty bag is gone")


func test_bag_expires_after_its_play_time() -> void:
	var bag: DeathBag = DeathBag.spawn(world, Vector2(10, 10), [ItemStack.new(&"wood", 5)] as Array[ItemStack])
	assert_eq(bag.time_left, 300.0, "5 minutes")
	watch_signals(bag)
	bag.tick(299.0)
	assert_true(is_instance_valid(bag) and not bag.is_queued_for_deletion())
	bag.tick(1.5)
	assert_signal_emitted(bag, "expired")
	assert_true(bag.is_queued_for_deletion())


func test_bag_time_format() -> void:
	assert_eq(DeathBag.format_time(300.0), "5:00")
	assert_eq(DeathBag.format_time(61.2), "1:02")
	assert_eq(DeathBag.format_time(0.0), "0:00")


func test_bag_with_no_room_keeps_leftovers() -> void:
	for section: Inventory in player.inventory.sections():
		for i: int in section.size():
			section.set_stack(i, ItemStack.new(&"arrow" if section == player.inventory.ammo else &"stone", 99))
	var bag: DeathBag = DeathBag.spawn(world, Vector2(10, 10), [ItemStack.new(&"wood", 5)] as Array[ItemStack])
	bag.interact(player)
	assert_false(bag.is_queued_for_deletion())
	assert_eq(bag.item_count(), 5)
