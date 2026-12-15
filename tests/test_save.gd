extends GutTest

const TEST_DIR: String = "user://test_saves"

var catalog: ItemCatalog


func before_each() -> void:
	catalog = ItemFixtures.catalog()


func after_all() -> void:
	for file: String in DirAccess.get_files_at(TEST_DIR):
		DirAccess.remove_absolute(TEST_DIR.path_join(file))
	DirAccess.remove_absolute(TEST_DIR)


## Saves to JSON text and parses it back, like a real save file.
func _through_json(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data))


func test_inventory_round_trip() -> void:
	var inv := Inventory.new(catalog, 4)
	inv.set_stack(0, ItemStack.new(&"wood", 12))
	inv.set_stack(3, ItemStack.new(&"sword", 1))
	var copy := Inventory.new(catalog, 4)
	copy.load_save_dict(_through_json(inv.to_save_dict()))
	assert_null(copy.stack_at(1))
	assert_eq(copy.stack_at(0).item_id, &"wood")
	assert_eq(copy.stack_at(0).count, 12)
	assert_eq(copy.stack_at(3).item_id, &"sword")


func test_items_are_saved_as_id_and_count() -> void:
	var inv := Inventory.new(catalog, 1)
	inv.add(&"iron", 12)
	assert_eq(inv.to_save_dict()["slots"][0], {"id": "iron", "count": 12})


func test_unknown_ids_are_skipped() -> void:
	var inv := Inventory.new(catalog, 3)
	inv.load_save_dict({"slots": [{"id": "removed_item", "count": 3}, {"id": "wood", "count": 2}, null]})
	assert_null(inv.stack_at(0))
	assert_eq(inv.stack_at(1).count, 2)
	assert_push_warning("unknown item id")


func test_player_inventory_round_trip() -> void:
	var pinv := PlayerInventory.new(catalog)
	pinv.add(&"wood", 150)
	pinv.add(&"arrow", 6000)
	pinv.main.set_stack(26, ItemStack.new(&"stone", 3))
	pinv.select(4)
	var copy := PlayerInventory.new(catalog)
	copy.load_save_dict(_through_json(pinv.to_save_dict()))
	assert_eq(copy.hotbar.stack_at(0).count, 99)
	assert_eq(copy.hotbar.stack_at(1).count, 51)
	assert_eq(copy.ammo.stack_at(0).count, 5000)
	assert_eq(copy.ammo.stack_at(1).count, 1000)
	assert_eq(copy.main.stack_at(26).item_id, &"stone")
	assert_eq(copy.selected, 4)


func test_equipment_round_trip() -> void:
	var equipment := Equipment.new(catalog)
	equipment.set_stack(equipment.slot_index(&"helmet"), ItemStack.new(&"helmet", 1))
	equipment.set_stack(equipment.slot_index(&"accessory_3"), ItemStack.new(&"ring", 1))
	var copy := Equipment.new(catalog)
	copy.load_save_dict(_through_json(equipment.to_save_dict()))
	assert_eq(copy.item_in(copy.slot_index(&"helmet")).id, &"helmet")
	assert_eq(copy.item_in(copy.slot_index(&"accessory_3")).id, &"ring")
	assert_null(copy.item_in(copy.slot_index(&"boots")))


func test_game_state_round_trip() -> void:
	var before: Dictionary = GameState.to_save_dict()
	GameState.wallet = 1234
	GameState.play_time = 99.5
	GameState.flags = {"met_trader": true}
	var saved: Dictionary = _through_json(GameState.to_save_dict())
	GameState.reset()
	GameState.load_save_dict(saved)
	assert_eq(GameState.wallet, 1234)
	assert_almost_eq(GameState.play_time, 99.5, 0.001)
	assert_eq(GameState.flags, {"met_trader": true})
	GameState.load_save_dict(before)


func test_wallet_spend() -> void:
	var before: int = GameState.wallet
	GameState.wallet = 10
	assert_false(GameState.spend_money(11))
	assert_true(GameState.spend_money(4))
	assert_eq(GameState.wallet, 6)
	GameState.wallet = before


func test_write_atomic_and_read() -> void:
	var path: String = TEST_DIR.path_join("slot_1.json")
	var data: Dictionary = {"version": SaveFile.CURRENT_VERSION, "value": 3}
	assert_eq(SaveFile.write_atomic(path, data), OK)
	assert_false(FileAccess.file_exists(TEST_DIR.path_join("slot_1.tmp")), "temp file renamed")
	assert_eq(int(SaveFile.read(path)["value"]), 3)
	data["value"] = 4
	assert_eq(SaveFile.write_atomic(path, data), OK, "overwrites an existing save")
	assert_eq(int(SaveFile.read(path)["value"]), 4)


func test_read_missing_file_is_empty() -> void:
	assert_eq(SaveFile.read(TEST_DIR.path_join("nope.json")), {})


func test_migrate_current_version_is_unchanged() -> void:
	var data: Dictionary = {"version": SaveFile.CURRENT_VERSION, "players": []}
	assert_eq(SaveFile.migrate(data), data)


func test_migrate_rejects_newer_versions() -> void:
	assert_eq(SaveFile.migrate({"version": SaveFile.CURRENT_VERSION + 1}), {})
	assert_push_error("newer than this game")


func test_migrate_runs_steps_in_order() -> void:
	SaveFile.migrations[SaveFile.CURRENT_VERSION - 1] = func(d: Dictionary) -> Dictionary:
		d["migrated"] = true
		return d
	var result: Dictionary = SaveFile.migrate({"version": SaveFile.CURRENT_VERSION - 1})
	SaveFile.migrations.erase(SaveFile.CURRENT_VERSION - 1)
	assert_true(result.get("migrated", false))
	assert_eq(result["version"], SaveFile.CURRENT_VERSION)
