extends GutTest
## Quest progress: gather objectives (items taken on turn-in), kill objectives (counted after accepting),
## rewards, repeatable quests, requirements and saves.

var quests: QuestLog
var inventory: PlayerInventory
var wallet: Wallet


func before_each() -> void:
	quests = QuestLog.new(WorldFixtures.quest_catalog())
	inventory = PlayerInventory.new(WorldFixtures.catalog())
	wallet = Wallet.new(0)


func test_accept_makes_a_quest_active() -> void:
	assert_eq(quests.status_of(&"gather"), QuestLog.Status.AVAILABLE)
	watch_signals(quests)
	assert_true(quests.accept(&"gather"))
	assert_signal_emitted_with_parameters(quests, "quest_accepted", [&"gather"])
	assert_eq(quests.status_of(&"gather", inventory), QuestLog.Status.ACTIVE)
	assert_false(quests.accept(&"gather"), "not twice")
	assert_false(quests.accept(&"missing"))


func test_gather_progress_follows_the_inventory() -> void:
	quests.accept(&"gather")
	inventory.add(&"ore", 3)
	assert_eq(quests.objective_progress(&"gather", 0, inventory), 3)
	assert_eq(quests.objective_progress(&"gather", 1, inventory), 0)
	assert_false(quests.is_ready(&"gather", inventory))
	inventory.add(&"ore", 10)
	inventory.add(&"gem", 1)
	assert_eq(quests.objective_progress(&"gather", 0, inventory), 5, "capped at the count")
	assert_true(quests.is_ready(&"gather", inventory))
	assert_eq(quests.status_of(&"gather", inventory), QuestLog.Status.READY)


func test_gather_turn_in_takes_items_and_gives_rewards() -> void:
	quests.accept(&"gather")
	inventory.add(&"ore", 7)
	inventory.add(&"gem", 1)
	watch_signals(quests)
	assert_true(quests.turn_in(&"gather", inventory, wallet))
	assert_eq(inventory.count_of(&"ore"), 2, "exactly 5 taken")
	assert_eq(inventory.count_of(&"gem"), 0)
	assert_eq(inventory.count_of(&"medal"), 1)
	assert_eq(wallet.amount, 50)
	assert_signal_emitted_with_parameters(quests, "quest_completed", [&"gather"])
	assert_eq(quests.status_of(&"gather"), QuestLog.Status.COMPLETED)
	assert_false(quests.accept(&"gather"), "not repeatable")


func test_turn_in_before_ready_changes_nothing() -> void:
	quests.accept(&"gather")
	inventory.add(&"ore", 5)
	assert_false(quests.turn_in(&"gather", inventory, wallet))
	assert_eq(inventory.count_of(&"ore"), 5)
	assert_eq(wallet.amount, 0)
	assert_true(quests.is_active(&"gather"))


func test_kills_count_only_after_accepting() -> void:
	quests.record_kill(&"wolf_t1")
	quests.accept(&"hunt")
	assert_eq(quests.objective_progress(&"hunt", 0, inventory), 0)
	quests.record_kill(&"wolf_t1")
	quests.record_kill(&"wolf_t2")
	quests.record_kill(&"bear")
	assert_eq(quests.objective_progress(&"hunt", 0, inventory), 2, "both wolf tiers count, bears do not")
	assert_false(quests.is_ready(&"hunt", inventory))
	quests.record_kill(&"wolf_t1")
	quests.record_kill(&"wolf_t1")
	assert_eq(quests.objective_progress(&"hunt", 0, inventory), 3, "capped")
	assert_true(quests.is_ready(&"hunt", inventory))


func test_kill_quest_turn_in_and_repeat() -> void:
	quests.accept(&"hunt")
	for i: int in 3:
		quests.record_kill(&"wolf_t2")
	assert_true(quests.turn_in(&"hunt", inventory, wallet))
	assert_eq(wallet.amount, 30)
	assert_eq(quests.times_completed(&"hunt"), 1)
	assert_true(quests.can_accept(&"hunt"), "repeatable")
	quests.accept(&"hunt")
	assert_eq(quests.objective_progress(&"hunt", 0, inventory), 0, "kills start over")


func test_requirements_and_mixed_objectives() -> void:
	assert_false(quests.can_accept(&"mixed"))
	assert_eq(quests.status_of(&"mixed"), QuestLog.Status.UNAVAILABLE)
	quests.accept(&"gather")
	inventory.add(&"ore", 5)
	inventory.add(&"gem", 1)
	quests.turn_in(&"gather", inventory, wallet)
	assert_true(quests.accept(&"mixed"))
	inventory.add(&"ore", 3)
	assert_false(quests.is_ready(&"mixed", inventory), "kills missing")
	quests.record_kill(&"bear")
	quests.record_kill(&"bear")
	assert_true(quests.turn_in(&"mixed", inventory, wallet))
	assert_eq(inventory.count_of(&"potion"), 2)
	assert_eq(inventory.count_of(&"ore"), 0)


func test_rewards_that_do_not_fit_are_returned() -> void:
	quests.accept(&"gather")
	inventory.add(&"ore", 5)
	inventory.add(&"gem", 1)
	for i: int in PlayerInventory.HOTBAR_SIZE + PlayerInventory.MAIN_SIZE:
		inventory.add(&"odd", 99)
	var leftovers: Array[ItemStack] = []
	assert_true(quests.turn_in(&"gather", inventory, wallet, leftovers))
	# Turning in frees the ore and gem slots, so the medal still fits; fill those first.
	assert_eq(leftovers.size() + inventory.count_of(&"medal"), 1)


func test_quests_from_npc() -> void:
	var ids: Array[StringName] = []
	for quest: QuestData in quests.quests_from(&"smith"):
		ids.append(quest.id)
	assert_eq(ids, [&"gather", &"mixed"] as Array[StringName])


func test_save_round_trip() -> void:
	quests.accept(&"hunt")
	quests.record_kill(&"wolf_t1")
	quests.accept(&"gather")
	inventory.add(&"ore", 5)
	inventory.add(&"gem", 1)
	quests.turn_in(&"gather", inventory, wallet)
	var data: Dictionary = JSON.parse_string(JSON.stringify(quests.to_save_dict()))
	var loaded := QuestLog.new(WorldFixtures.quest_catalog())
	loaded.load_save_dict(data)
	assert_true(loaded.is_active(&"hunt"))
	assert_eq(loaded.objective_progress(&"hunt", 0, inventory), 1)
	assert_eq(loaded.times_completed(&"gather"), 1)
	assert_true(loaded.can_accept(&"mixed"))


func test_load_skips_unknown_quests_and_clamps_counts() -> void:
	quests.load_save_dict({"active": {"hunt": [99], "ghost": [1]}, "completed": {"ghost": 2}})
	assert_eq(quests.active_ids(), [&"hunt"] as Array[StringName])
	assert_eq(quests.objective_progress(&"hunt", 0, inventory), 3)
	assert_eq(quests.times_completed(&"ghost"), 0)


func test_quest_manager_counts_player_kills_from_events() -> void:
	QuestManager.reset()
	Economy.reset()
	FactionManager.reset()
	var quest_id: StringName = &""
	var enemy_id: StringName = &""
	for resource: Resource in QuestManager.catalog.entries():
		var quest: QuestData = resource
		if quest.objectives.size() > 0 and quest.objectives[0] is KillObjective and quest.requires_quest_id == &"":
			quest_id = quest.id
			enemy_id = (quest.objectives[0] as KillObjective).enemy_ids[0]
			break
	assert_ne(quest_id, &"", "content has a kill quest")
	QuestManager.accept(quest_id)
	var player := Node.new()
	autofree(player)
	Events.enemy_killed.emit(null, enemy_id, &"")
	assert_eq(QuestManager.quest_log.objective_progress(quest_id, 0, null), 0, "kills nobody is credited with do not count")
	Events.enemy_killed.emit(player, enemy_id, &"")
	assert_eq(QuestManager.quest_log.objective_progress(quest_id, 0, null), 1)
	QuestManager.reset()
	Economy.reset()
	FactionManager.reset()
