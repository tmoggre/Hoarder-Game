extends Node
## Active and completed quests (docs/BUILD_GUIDE.md phase 5, step 7). Loads every QuestData from
## res://data/quests/, counts kills from Events.enemy_killed and saves progress. Quests are shared by
## the save: any player's kill counts, and the player who turns a quest in gives the items.

signal changed

const QUESTS_PATH: String = "res://data/quests"

var catalog := ResourceCatalog.new("QuestManager")
var quest_log: QuestLog


func _init() -> void:
	catalog.load_folder(QUESTS_PATH, QuestData)
	quest_log = QuestLog.new(catalog)
	quest_log.changed.connect(changed.emit)


func _ready() -> void:
	Events.enemy_killed.connect(_on_enemy_killed)
	quest_log.quest_completed.connect(_on_quest_completed)


func _on_enemy_killed(player: Node, enemy_id: StringName, _faction_id: StringName) -> void:
	# Only kills credited to a player count.
	if player != null:
		quest_log.record_kill(enemy_id)


## Phase 7: reputation rewards and the quest's world event, then Events.quest_completed.
func _on_quest_completed(quest_id: StringName) -> void:
	var quest: QuestData = get_quest(quest_id)
	if quest != null:
		FactionManager.apply_rewards(quest.reward_reputation)
		if quest.world_event_id != &"":
			Events.world_event.emit(quest.world_event_id)
	Events.quest_completed.emit(quest_id)


func get_quest(quest_id: StringName) -> QuestData:
	return quest_log.get_quest(quest_id)


func accept(quest_id: StringName) -> bool:
	return quest_log.accept(quest_id)


## Turns a quest in for `player`: their items, the save's wallet. Rewards that do not fit drop at their feet.
func turn_in(quest_id: StringName, player: Player, wallet: Wallet = GameState.money) -> bool:
	var leftovers: Array[ItemStack] = []
	if not quest_log.turn_in(quest_id, player.inventory, wallet, leftovers):
		return false
	for stack: ItemStack in leftovers:
		Pickup.spawn(player.get_parent(), stack.item_id, stack.count, player.global_position, 1.0)
	return true


func reset() -> void:
	quest_log.reset()


func to_save_dict() -> Dictionary:
	return quest_log.to_save_dict()


func load_save_dict(data: Dictionary) -> void:
	quest_log.load_save_dict(data)
