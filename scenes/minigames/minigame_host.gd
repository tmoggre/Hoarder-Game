class_name MinigameHost
extends Node
## Runs activities (Events.activity_requested): instances the activity's Minigame scene, starts it,
## gives the reward when it finishes (money to the save's wallet, items to the player, leftovers
## dropped at their feet) and frees it. One activity at a time.

signal activity_started(minigame: Minigame)
signal activity_ended(activity_id: StringName, reward: MinigameReward)

## The world's map, handed to minigames that need its markers (the delivery destination).
@export var world_map: WorldMapData

var wallet: Wallet = null
var current: Minigame
## activity_id -> WorldTime hour when it was last finished (for cooldown_hours).
var last_played: Dictionary[StringName, int] = {}


func _ready() -> void:
	Events.activity_requested.connect(func(p: Node, activity_id: StringName) -> void: start_activity(p as Player, activity_id))


func the_wallet() -> Wallet:
	return wallet if wallet != null else GameState.money


func hours_until_ready(activity: ActivityData) -> int:
	if activity.cooldown_hours <= 0 or not last_played.has(activity.id):
		return 0
	return maxi(0, last_played[activity.id] + activity.cooldown_hours - WorldTime.total_hours())


func start_activity(player: Player, activity_id: StringName) -> Minigame:
	if current != null or player == null:
		return null
	var activity: ActivityData = WorldDB.get_activity(activity_id)
	if activity == null:
		push_warning("MinigameHost: unknown activity '%s'" % activity_id)
		return null
	var wait: int = hours_until_ready(activity)
	if wait > 0:
		Events.message_posted.emit("%s: come back in %d h" % [activity.display_name, wait])
		return null
	var scene: PackedScene = load(activity.scene_path) as PackedScene
	if scene == null:
		push_error("MinigameHost: cannot load %s" % activity.scene_path)
		return null
	var minigame: Minigame = scene.instantiate() as Minigame
	if &"world_map" in minigame:
		minigame.set(&"world_map", world_map)
	add_child(minigame)
	minigame.finished.connect(_on_finished.bind(minigame, player, activity))
	if not minigame.start(player, activity):
		minigame.queue_free()
		return null
	current = minigame
	activity_started.emit(minigame)
	return minigame


func _on_finished(reward: MinigameReward, minigame: Minigame, player: Player, activity: ActivityData) -> void:
	current = null
	last_played[activity.id] = WorldTime.total_hours()
	if reward.success:
		if reward.money > 0:
			the_wallet().add(reward.money)
		if is_instance_valid(player):
			for stack: ItemStack in reward.items:
				var left: int = player.inventory.add(stack.item_id, stack.count)
				if left > 0:
					Pickup.spawn(player.get_parent(), stack.item_id, left, player.global_position, 1.0)
	Events.message_posted.emit("%s: %s" % [activity.display_name, reward.describe(ItemDB.catalog) if reward.success else "failed"])
	Events.activity_finished.emit(player, activity.id, reward.success)
	activity_ended.emit(activity.id, reward)
	minigame.queue_free()
