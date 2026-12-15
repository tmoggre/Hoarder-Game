extends GutTest
## Upgrades on the player scene: buying through the player, the bonus staying across weapon swaps,
## the stamina bar growing, and upgrades surviving death and save/load. Uses the content tracks.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const TEST_DIR: String = "user://test_player_upgrades"

var world: Node2D
var player: Player
var wallet: Wallet


func before_each() -> void:
	world = Node2D.new()
	add_child_autofree(world)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(100, 100)
	world.add_child(player)
	wallet = Wallet.new(100000)


## Covers every material the next level of `upgrade_id` needs.
func _stock_materials(upgrade_id: StringName) -> void:
	var cost: UpgradeCost = player.upgrades.next_cost(upgrade_id)
	var totals: Dictionary[StringName, int] = cost.material_totals()
	for item_id: StringName in totals:
		player.inventory.add(item_id, totals[item_id])


func _buy(upgrade_id: StringName, levels: int) -> void:
	for i: int in levels:
		_stock_materials(upgrade_id)
		assert_true(player.buy_upgrade(upgrade_id, wallet), "bought %s level %d" % [upgrade_id, i + 1])


func test_buy_emits_events_and_charges_the_wallet() -> void:
	watch_signals(Events)
	var cost: int = player.upgrades.next_cost(&"melee_damage").money
	assert_true(player.buy_upgrade(&"melee_damage", wallet))
	assert_eq(wallet.amount, 100000 - cost)
	assert_signal_emitted_with_parameters(Events, "upgrade_bought", [player, &"melee_damage", 1])


func test_buy_uses_the_game_wallet_by_default() -> void:
	var saved: int = GameState.wallet
	GameState.wallet = 0
	assert_false(player.can_buy_upgrade(&"melee_damage"))
	GameState.wallet = 5000
	assert_true(player.buy_upgrade(&"melee_damage"))
	assert_lt(GameState.wallet, 5000)
	GameState.wallet = saved


func test_melee_bonus_stays_when_swapping_weapons() -> void:
	player.inventory.hotbar.set_stack(0, ItemStack.new(&"iron_sword", 1))
	player.inventory.hotbar.set_stack(1, ItemStack.new(&"wooden_bow", 1))
	player.inventory.selected = -1
	player.inventory.select(0)
	var sword_only: float = player.stats.get_stat(&"melee_damage")
	_buy(&"melee_damage", 2)
	var upgrade: UpgradeData = UpgradeDB.get_upgrade(&"melee_damage")
	var bonus: float = upgrade.bonus_at(2)
	assert_almost_eq(player.stats.get_stat(&"melee_damage"), sword_only * (1.0 + bonus), 0.0001)
	player.inventory.select(1)
	player.inventory.select(0)
	assert_almost_eq(player.stats.get_stat(&"melee_damage"), sword_only * (1.0 + bonus), 0.0001, "bonus stays")
	assert_eq(player.upgrades.level_of(&"melee_damage"), 2)


func test_stamina_upgrade_grows_max_stamina_and_the_bar() -> void:
	var hud: Hud = HUD_SCENE.instantiate()
	add_child_autofree(hud)
	hud.bind_player(player)
	var old_max: float = player.stamina.maximum
	var old_width: float = hud.stamina_bar.custom_minimum_size.x
	_buy(&"max_stamina", 1)
	var gain: float = UpgradeDB.get_upgrade(&"max_stamina").value_per_level
	assert_almost_eq(player.stamina.maximum, old_max + gain, 0.0001)
	assert_eq(hud.stamina_bar.max_value, old_max + gain)
	assert_gt(hud.stamina_bar.custom_minimum_size.x, old_width, "the bar is longer")


func test_hp_upgrade_raises_max_hp() -> void:
	var old_max: int = player.health.max_hp
	_buy(&"max_hp", 1)
	assert_eq(player.health.max_hp, old_max + roundi(UpgradeDB.get_upgrade(&"max_hp").value_per_level))
	assert_eq(player.health.current, player.health.max_hp, "the new HP is filled")


func test_upgrades_survive_death() -> void:
	player.respawn_delay = 0.1
	_buy(&"armor", 2)
	_buy(&"max_hp", 1)
	var defense: float = player.stats.get_stat(&"defense")
	player.hurtbox.receive(HitInfo.create(100000.0, 0.0, null))
	assert_eq(player.state_machine.current_name(), Player.STATE_DEAD)
	await wait_seconds(0.3)
	assert_eq(player.state_machine.current_name(), Player.STATE_IDLE)
	assert_eq(player.upgrades.level_of(&"armor"), 2)
	assert_eq(player.stats.get_stat(&"defense"), defense)
	assert_eq(player.health.current, player.health.max_hp)
	assert_eq(player.health.max_hp, roundi(player.stats.get_stat(&"max_hp")))


func test_upgrades_survive_save_and_load() -> void:
	var original_dir: String = SaveManager.save_dir
	var original_state: Dictionary = GameState.to_save_dict()
	SaveManager.save_dir = TEST_DIR
	_buy(&"ranged_damage", 3)
	_buy(&"max_stamina", 2)
	var stamina_max: float = player.stamina.maximum
	assert_eq(SaveManager.save_slot(3), OK)
	player.upgrades.reset()
	assert_eq(player.upgrades.level_of(&"ranged_damage"), 0)
	assert_eq(SaveManager.load_slot(3), OK)
	assert_eq(player.upgrades.level_of(&"ranged_damage"), 3)
	assert_eq(player.upgrades.level_of(&"max_stamina"), 2)
	assert_almost_eq(player.stamina.maximum, stamina_max, 0.0001)
	assert_eq(player.stats.block.modifiers_from(&"upgrade_ranged_damage").size(), 1)
	SaveManager.save_dir = original_dir
	GameState.load_save_dict(original_state)
	for file: String in DirAccess.get_files_at(TEST_DIR):
		DirAccess.remove_absolute(TEST_DIR.path_join(file))
	DirAccess.remove_absolute(TEST_DIR)
