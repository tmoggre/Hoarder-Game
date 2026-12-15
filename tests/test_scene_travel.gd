extends GutTest
## Travel between the base and the overworld: the carried state, arrival points, respawning in the
## base, world data and death bags of scenes that are not loaded.

const BASE := preload("res://scenes/base/base.tscn")
const OVERWORLD := preload("res://scenes/world/overworld.tscn")

var original_state: Dictionary
var original_base: Dictionary
var original_changer: Callable
var changed_to: Array[String] = []


func before_each() -> void:
	original_state = GameState.to_save_dict()
	original_base = BaseManager.to_save_dict()
	original_changer = SaveManager.scene_changer
	changed_to.clear()
	SaveManager.scene_changer = func(path: String) -> void: changed_to.append(path)
	QuestManager.reset()
	ShopDB.reset()


func after_each() -> void:
	SaveManager.cancel_arrival()
	SaveManager.scene_changer = original_changer
	SaveManager.clear_world_cache()
	get_tree().paused = false
	GameState.load_save_dict(original_state)
	BaseManager.load_save_dict(original_base)
	QuestManager.reset()
	ShopDB.reset()


func test_arriving_restores_the_players_and_uses_the_arrival_point() -> void:
	var first: BaseScene = BASE.instantiate()
	add_child(first)
	var player: Player = first.entities.get_node(^"Player")
	player.inventory.add(&"pearl", 3)
	player.health.set_current(10)
	var data: Dictionary = SaveManager.build_save_data()
	first.free()
	SaveManager.prepare_arrival(data, &"gate")
	var second: BaseScene = BASE.instantiate()
	add_child_autofree(second)
	var arrived: Player = second.entities.get_node(^"Player")
	assert_false(SaveManager.is_traveling())
	assert_eq(arrived.inventory.count_of(&"pearl"), 3)
	assert_eq(arrived.health.current, 10)
	assert_eq(arrived.global_position, (second.entities.get_node(^"ArrivalGate") as Node2D).global_position)


func test_gate_and_base_entrance_travel_both_ways() -> void:
	var base: BaseScene = BASE.instantiate()
	add_child_autofree(base)
	var player: Player = base.entities.get_node(^"Player")
	(base.entities.get_node(^"Gate") as TravelDoor).interact(player)
	assert_eq(changed_to, ["res://scenes/world/overworld.tscn"])
	assert_true(SaveManager.is_traveling())
	SaveManager.cancel_arrival()
	base.free()
	var overworld: Overworld = OVERWORLD.instantiate()
	add_child_autofree(overworld)
	var door: TravelDoor = overworld.entities.get_node(^"BaseEntrance")
	assert_eq(door.arrival_id, &"gate")
	assert_not_null(SaveManager.find_arrival(&"base_entrance"), "the overworld has the base door arrival")
	door.interact(overworld.entities.get_node(^"Player"))
	assert_eq(changed_to.back(), "res://scenes/base/base.tscn")


func test_dying_in_the_overworld_respawns_in_the_base() -> void:
	var overworld: Overworld = OVERWORLD.instantiate()
	add_child_autofree(overworld)
	var player: Player = overworld.entities.get_node(^"Player")
	await wait_physics_frames(1)
	player.inventory.add(&"wood", 5)
	player.health.take_damage(9999)
	await wait_seconds(player.respawn_delay + 0.3)
	assert_eq(changed_to, ["res://scenes/base/base.tscn"])
	assert_eq(get_tree().get_nodes_in_group(DeathBag.GROUP).size(), 1, "the bag stays in the overworld")
	var bags: Array = SaveManager.build_save_data()["death_bags"]
	assert_eq(bags.size(), 1)
	assert_eq(bags[0]["scene"], SaveManager.current_scene_path())


func test_bags_and_world_data_of_other_scenes_are_kept_and_keep_expiring() -> void:
	var data: Dictionary = SaveManager.build_save_data()
	data["death_bags"] = [{"scene": "res://elsewhere.tscn", "position": [1, 2], "time_left": 100.0, "items": [{"id": "wood", "count": 3}]}]
	data["world"] = {"elsewhere_thing": {"a": 1}}
	SaveManager.apply_save_data(data)
	assert_eq(get_tree().get_nodes_in_group(DeathBag.GROUP).size(), 0, "not spawned here")
	GameState.play_time += 30.0
	var saved: Dictionary = SaveManager.build_save_data()
	assert_eq(saved["death_bags"].size(), 1)
	assert_almost_eq(float(saved["death_bags"][0]["time_left"]), 70.0, 1.0)
	assert_eq(saved["world"]["elsewhere_thing"], {"a": 1})
	GameState.play_time += 100.0
	assert_eq(SaveManager.build_save_data()["death_bags"].size(), 0, "expired while away")


func test_saves_record_the_scene_and_the_base() -> void:
	BaseManager.storage.add(&"pearl", 2)
	BaseManager.upgrades.set_level(&"forge", 1)
	var data: Dictionary = SaveManager.build_save_data()
	assert_eq(data["scene"], SaveManager.current_scene_path())
	BaseManager.reset()
	SaveManager.apply_save_data(JSON.parse_string(JSON.stringify(data)))
	assert_eq(BaseManager.storage.count_of(&"pearl"), 2)
	assert_true(BaseManager.upgrades.is_station_unlocked(&"forge"))
	assert_eq(GameState.save_id, str(data["game_state"]["save_id"]))
