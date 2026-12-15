extends GutTest
## World pickups: magnet, collection into the inventory, leftovers stay on the ground.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

var player: Player
var picked: Array = []


func before_each() -> void:
	picked.clear()
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(100, 100)
	add_child_autofree(player)
	Events.item_picked_up.connect(_on_picked)


func after_each() -> void:
	Events.item_picked_up.disconnect(_on_picked)


func _on_picked(p: Node, item_id: StringName, count: int) -> void:
	picked.append([p, item_id, count])


func _spawn(item_id: StringName, count: int, at: Vector2) -> Pickup:
	var pickup: Pickup = Pickup.spawn(self, item_id, count, at, 0.0)
	autofree(pickup)
	return pickup


func test_pickup_of_150_makes_99_and_51() -> void:
	var pickup: Pickup = _spawn(&"wood", 150, Vector2(130, 100))
	await wait_physics_frames(40)
	assert_false(is_instance_valid(pickup) and not pickup.is_queued_for_deletion(), "collected and freed")
	assert_eq(player.inventory.hotbar.stack_at(0).count, 99)
	assert_eq(player.inventory.hotbar.stack_at(1).count, 51)
	assert_eq(picked.size(), 1)
	assert_eq(picked[0], [player, &"wood", 150])


func test_ammo_pickup_goes_to_ammo_slots() -> void:
	_spawn(&"arrow", 6000, Vector2(110, 100))
	await wait_physics_frames(30)
	assert_eq(player.inventory.ammo.stack_at(0).count, 5000)
	assert_eq(player.inventory.ammo.stack_at(1).count, 1000)


func test_out_of_range_is_not_pulled() -> void:
	var pickup: Pickup = _spawn(&"stone", 1, Vector2(300, 100))
	await wait_physics_frames(20)
	assert_eq(pickup.global_position, Vector2(300, 100))
	assert_eq(player.inventory.count_of(&"stone"), 0)


func test_leftover_stays_on_the_ground() -> void:
	player.inventory.add(&"wood", 99 * 36 - 10)
	var pickup: Pickup = _spawn(&"wood", 25, player.global_position)
	await wait_physics_frames(10)
	assert_true(is_instance_valid(pickup))
	assert_eq(pickup.count, 15)
	assert_eq(player.inventory.count_of(&"wood"), 99 * 36)
