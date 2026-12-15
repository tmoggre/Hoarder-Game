extends GutTest
## NPCs and dialogue with content NPCs: talking, accepting a kill quest, completing it through
## Events.enemy_killed and turning it in for the special reward; shop and activity options.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const NPC_SCENE := preload("res://scenes/npc/npc.tscn")

var player: Player
var npc: Npc
var box: DialogueBox
var wallet_before: int


func before_each() -> void:
	QuestManager.reset()
	Economy.reset()
	FactionManager.reset()
	wallet_before = GameState.wallet
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(100, 100)
	add_child_autofree(player)
	npc = NPC_SCENE.instantiate()
	npc.data = WorldDB.get_npc(&"ranger_hale")
	npc.position = Vector2(110, 100)
	add_child_autofree(npc)
	box = DialogueBox.new()
	add_child_autofree(box)


func after_each() -> void:
	box.close_menu()
	get_tree().paused = false
	QuestManager.reset()
	Economy.reset()
	FactionManager.reset()
	GameState.wallet = wallet_before


func _talk() -> void:
	box.start(player, npc.data)
	while box.option_texts() == ["Next"]:
		box.choose("Next")
	box.choose("Continue")


func test_interact_opens_the_dialogue() -> void:
	await wait_physics_frames(2)
	assert_eq(player.nearest_interactable(), npc)
	assert_eq(npc.prompt(), "Talk to Ranger Hale")
	player.try_interact()
	assert_true(box.is_open, "Events.dialogue_requested opens the box")
	assert_true(get_tree().paused)
	assert_eq(box.text_label.text, npc.data.dialogue.pages[0])
	assert_eq(npc.marker_label.text, "!", "has a quest to give")


func test_take_a_kill_quest_complete_it_and_get_the_reward() -> void:
	_talk()
	assert_has(box.option_texts(), "New quest: Thin the Woods")
	box.choose("New quest: Thin the Woods")
	assert_eq(box.option_texts(), ["Accept", "Not now"] as Array[String])
	box.choose("Accept")
	assert_true(QuestManager.quest_log.is_active(&"thin_the_woods"))
	assert_has(box.option_texts(), "Quest: Thin the Woods")
	box.choose("Goodbye")
	assert_false(box.is_open)
	assert_eq(npc.marker_label.text, "?")
	for i: int in 6:
		Events.enemy_killed.emit(player, &"runner_t1" if i % 2 == 0 else &"brute_t1", &"wild")
	_talk()
	assert_has(box.option_texts(), "Turn in: Thin the Woods")
	box.choose("Turn in: Thin the Woods")
	assert_eq(player.inventory.count_of(&"hunters_badge"), 1, "special quest loot")
	assert_eq(GameState.wallet, wallet_before + 120)
	assert_eq(QuestManager.quest_log.times_completed(&"thin_the_woods"), 1)
	assert_has(box.option_texts(), "New quest: Pest Control", "follow-up unlocked")


func test_shop_option_closes_dialogue_and_requests_the_shop() -> void:
	watch_signals(Events)
	box.start(player, WorldDB.get_npc(&"brann"))
	box.show_menu("")
	assert_has(box.option_texts(), "Shop")
	box.choose("Shop")
	assert_false(box.is_open)
	assert_signal_emitted_with_parameters(Events, "shop_requested", [player, &"smithy"])


func test_activity_option_requests_the_activity() -> void:
	watch_signals(Events)
	box.start(player, WorldDB.get_npc(&"courier_tamsin"))
	box.show_menu("")
	box.choose("Run a delivery")
	assert_signal_emitted_with_parameters(Events, "activity_requested", [player, &"delivery_run"])


func test_dialogue_buttons_take_controller_focus() -> void:
	box.start(player, npc.data)
	await wait_frames(2)
	var focused: Control = box.get_viewport().gui_get_focus_owner()
	assert_not_null(focused)
	assert_true(box.options.is_ancestor_of(focused), "the first option has focus for ui_accept")
