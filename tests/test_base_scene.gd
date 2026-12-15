extends GutTest
## The base scene: chests, stations and the board; the storage screen; base upgrades from the
## board; and a full hoarder run (craft a 3-level-deep item at a station and store it) raising
## net worth.

const BASE := preload("res://scenes/base/base.tscn")

var base: BaseScene
var player: Player
var original_state: Dictionary
var original_base: Dictionary


func before_each() -> void:
	original_state = GameState.to_save_dict()
	original_base = BaseManager.to_save_dict()
	BaseManager.reset()
	GameState.wallet = 0
	base = BASE.instantiate()
	add_child_autofree(base)
	player = base.entities.get_node(^"Player")
	await wait_physics_frames(2)


func after_each() -> void:
	get_tree().paused = false
	GameState.load_save_dict(original_state)
	BaseManager.load_save_dict(original_base)


func _node(path: String) -> Node:
	return base.get_node(NodePath(path))


func test_base_has_a_gate_chests_stations_and_a_board() -> void:
	var gate: TravelDoor = _node("Entities/Gate")
	assert_eq(gate.target_scene, "res://scenes/world/overworld.tscn")
	assert_true((_node("Entities/Chest_1") as StorageChest).is_available())
	for i: int in [2, 3, 4]:
		var chest: StorageChest = _node("Entities/Chest_%d" % i)
		assert_false(chest.is_available(), "chest %d needs an upgrade" % i)
		assert_false(chest.visible)
	for station_name: String in ["Workbench", "Forge", "Workshop", "AlchemyTable"]:
		var station: CraftingStation = _node("Entities/" + station_name)
		assert_false(station.is_unlocked(), "%s starts locked" % station_name)
	assert_not_null(_node("Entities/Board"))
	assert_eq(get_tree().get_nodes_in_group(Player.RESPAWN_HANDLER_GROUP).size(), 0, "players respawn in the base itself")


func test_hud_shows_net_worth() -> void:
	BaseManager.storage.add(&"gold_nugget", 1)
	BaseManager.recalculate()
	await wait_process_frames(3)
	assert_gte(BaseManager.net_worth, ItemDB.get_item(&"gold_nugget").base_value)
	assert_string_contains(base.hud.clock_label.text, "Net worth %d" % BaseManager.net_worth)


func test_storage_upgrade_from_the_board_adds_slots() -> void:
	var board: BaseBoardScreen = _node("BoardScreen")
	(_node("Entities/Board") as BaseBoard).interact(player)
	assert_true(board.is_open)
	GameState.wallet = 1000
	BaseManager.storage.add(&"plank", 20)
	var before: int = BaseManager.storage.container(0).size()
	assert_true(board.buy(&"storage_space"))
	assert_eq(BaseManager.storage.container(0).size(), before + 9)
	assert_eq(GameState.wallet, 850)
	assert_eq(BaseManager.storage.count_of(&"plank"), 0, "planks in storage pay for it")
	assert_false(board.buy(&"storage_space"), "the next level needs nails")
	board.close_menu()


func test_more_chests_upgrade_shows_the_next_chest() -> void:
	GameState.wallet = 1000
	player.inventory.add(&"wood", 40)
	player.inventory.add(&"iron_ingot", 4)
	assert_true(BaseManager.buy_upgrade(&"extra_chests", player))
	var chest: StorageChest = _node("Entities/Chest_2")
	assert_true(chest.is_available())
	assert_true(chest.visible)


func test_storage_screen_moves_stacks_and_deposits_materials() -> void:
	var screen: StorageScreen = _node("StorageScreen")
	player.inventory.add(&"wood", 20)
	player.inventory.add(&"gold_nugget", 2)
	player.inventory.add(&"iron_sword", 1)
	(_node("Entities/Chest_1") as StorageChest).interact(player)
	assert_true(screen.is_open)
	var hotbar: Inventory = player.inventory.hotbar
	var sword_slot: int = -1
	for i: int in hotbar.size():
		if hotbar.stack_at(i) != null and hotbar.stack_at(i).item_id == &"iron_sword":
			sword_slot = i
	assert_eq(screen.transfer(hotbar, sword_slot), 1)
	assert_eq(BaseManager.storage.count_of(&"iron_sword"), 1)
	assert_eq(screen.deposit_materials(), 22)
	assert_eq(player.inventory.count_of(&"wood"), 0)
	assert_eq(BaseManager.storage.count_of(&"gold_nugget"), 2)
	var chest: Inventory = screen.chest()
	for i: int in chest.size():
		if chest.stack_at(i) != null and chest.stack_at(i).item_id == &"iron_sword":
			screen.transfer(chest, i)
	assert_eq(player.inventory.count_of(&"iron_sword"), 1, "and back again")
	screen.close_menu()


func test_locked_station_says_so_and_opens_once_built() -> void:
	var forge: CraftingStation = _node("Entities/Forge")
	var screen: CraftingScreen = _node("CraftingScreen")
	watch_signals(Events)
	forge.interact(player)
	assert_false(screen.is_open)
	assert_signal_emitted(Events, "message_posted")
	BaseManager.upgrades.set_level(&"forge", 1)
	forge.interact(player)
	assert_true(screen.is_open)
	assert_eq(screen.station, &"forge")
	assert_true(screen.browser.listed_items().has(&"steel_ingot"), "lists forge recipes")
	assert_false(screen.browser.listed_items().has(&"copper_wire"), "not workshop ones")
	screen.close_menu()


## Manual check from the guide, as a test: loot, craft a 3-level-deep item at a station, store it,
## and net worth goes up.
func test_full_run_crafts_a_deep_item_stores_it_and_raises_net_worth() -> void:
	BaseManager.upgrades.set_level(&"forge", 1)
	player.inventory.add(&"iron_ore", 20)
	player.inventory.add(&"coal", 4)
	var start: int = BaseManager.recalculate()
	# Level 1: iron ingots in the inventory grid.
	var grid := Inventory.new(ItemDB.catalog, 9)
	var ingot: Recipe = null
	for recipe: Recipe in RecipeBook.recipes:
		if recipe.id == &"iron_ingot":
			ingot = recipe
	for i: int in 4:
		player.inventory.remove(&"iron_ore", 5)
		grid.set_stack(0, ItemStack.new(&"iron_ore", 5))
		assert_true(Crafting.craft_into(ingot, grid, player.inventory))
	assert_eq(player.inventory.count_of(&"iron_ingot"), 4)
	# Levels 2 and 3 at the forge, through the crafting screen.
	(_node("Entities/Forge") as CraftingStation).interact(player)
	var screen: CraftingScreen = _node("CraftingScreen")
	var browser: RecipeBrowser = screen.browser
	assert_true(browser.craft(RecipeBook.index().recipes_for(&"steel_ingot")[0], 2))
	assert_true(browser.craft(RecipeBook.index().recipes_for(&"steel_plate")[0], 1))
	assert_eq(player.inventory.count_of(&"steel_plate"), 1)
	assert_gte(RecipeBook.index().depth(&"steel_plate"), 3)
	screen.close_menu()
	# Store it.
	(_node("Entities/Chest_1") as StorageChest).interact(player)
	var storage_screen: StorageScreen = _node("StorageScreen")
	storage_screen.deposit_materials()
	storage_screen.close_menu()
	assert_eq(BaseManager.storage.count_of(&"steel_plate"), 1)
	assert_gt(BaseManager.recalculate(), start, "crafting and storing raised net worth")


func test_recipe_browser_jumps_between_items_and_back() -> void:
	var browser: RecipeBrowser = base.inventory_screen.recipe_browser
	browser.select_item(&"automaton")
	browser.select_item(&"clockwork_core")
	browser.select_item(&"spring")
	assert_eq(browser.selected, &"spring")
	browser.go_back()
	assert_eq(browser.selected, &"clockwork_core")
	browser.search_edit.text = "steel"
	browser.refresh_list()
	assert_true(browser.listed_items().has(&"steel_sword"))
	assert_false(browser.listed_items().has(&"wood"))
	assert_false(browser.craft(RecipeBook.index().recipes_for(&"steel_sword")[0]), "browsing from the inventory does not craft")
