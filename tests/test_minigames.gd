extends GutTest
## Minigames through the MinigameHost: fishing pays fish from the loot table, the delivery run pays
## money for reaching the destination in time; both return cleanly to the world.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

var player: Player
var host: MinigameHost
var wallet: Wallet


func before_each() -> void:
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(100, 100)
	add_child_autofree(player)
	host = MinigameHost.new()
	wallet = Wallet.new(0)
	host.wallet = wallet
	host.world_map = load("res://data/world/overworld_map.tres")
	add_child_autofree(host)


func after_each() -> void:
	get_tree().paused = false


func test_fishing_win_gives_fish() -> void:
	var minigame: FishingMinigame = host.start_activity(player, &"fishing") as FishingMinigame
	assert_not_null(minigame)
	assert_true(get_tree().paused, "fishing pauses the world")
	watch_signals(host)
	for i: int in minigame.rules.catches_needed:
		minigame.rules.marker = minigame.rules.zone_start + minigame.rules.zone_width * 0.5
		assert_true(minigame.reel())
	assert_signal_emitted(host, "activity_ended")
	assert_false(get_tree().paused, "back to the world")
	assert_null(host.current)
	var fish: int = 0
	for item_id: StringName in [&"minnow", &"bass", &"golden_carp", &"sea_glass"]:
		fish += player.inventory.count_of(item_id)
	assert_gte(fish, minigame.rules.catches_needed)


func test_fishing_loss_gives_nothing() -> void:
	var minigame: FishingMinigame = host.start_activity(player, &"fishing") as FishingMinigame
	minigame.rules.zone_start = 0.7
	minigame.rules.zone_width = 0.1
	for i: int in minigame.rules.max_misses:
		minigame.rules.marker = 0.0
		minigame.reel()
	assert_null(host.current)
	assert_eq(player.inventory.count_of(&"minnow") + player.inventory.count_of(&"bass"), 0)


func test_pause_action_gives_up() -> void:
	var minigame: Minigame = host.start_activity(player, &"fishing")
	var event := InputEventAction.new()
	event.action = &"pause"
	event.pressed = true
	minigame._unhandled_input(event)
	assert_null(host.current)
	assert_false(get_tree().paused)


func test_delivery_pays_for_reaching_the_destination() -> void:
	var minigame: DeliveryMinigame = host.start_activity(player, &"delivery_run") as DeliveryMinigame
	assert_not_null(minigame)
	assert_false(get_tree().paused, "the delivery runs in the world")
	var destination: Vector2 = minigame.rules.destination
	assert_ne(destination, Vector2(100, 100), "the destination comes from the map marker")
	player.global_position = destination
	await wait_physics_frames(2)
	assert_null(host.current)
	assert_gt(wallet.amount, 60, "base reward plus a time bonus")


func test_delivery_fails_when_time_runs_out() -> void:
	var minigame: DeliveryMinigame = host.start_activity(player, &"delivery_run") as DeliveryMinigame
	minigame.rules.time_left = 0.01
	await wait_physics_frames(3)
	assert_null(host.current)
	assert_eq(wallet.amount, 0)


func test_cooldown_blocks_replaying_right_away() -> void:
	var minigame: DeliveryMinigame = host.start_activity(player, &"delivery_run") as DeliveryMinigame
	minigame.abort()
	assert_null(host.start_activity(player, &"delivery_run"), "delivery has a 1 h cooldown")
	host.last_played.clear()
	assert_not_null(host.start_activity(player, &"delivery_run"))
