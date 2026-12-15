class_name Minigame
extends MenuScreen
## Base for minigames (docs/BUILD_GUIDE.md phase 5, step 9). The MinigameHost instances the activity's
## scene, calls start(player, activity) and waits for `finished(reward)`; then it gives the reward and
## frees the minigame, returning the player to the world. finish() closes the overlay first.

signal finished(reward: MinigameReward)

var player: Player
var activity: ActivityData
var is_running: bool = false


## Starts the minigame for `p_player`. Returns false if it cannot start (another menu is open).
func start(p_player: Player, p_activity: ActivityData) -> bool:
	player = p_player
	activity = p_activity
	if not open_menu():
		return false
	is_running = true
	_on_start()
	return true


## Ends the minigame with a reward (use MinigameReward.create(false) for a loss).
func finish(reward: MinigameReward) -> void:
	if not is_running:
		return
	is_running = false
	close_menu()
	finished.emit(reward)


## Gives up: a loss.
func abort() -> void:
	finish(MinigameReward.create(false))


func _on_start() -> void:
	pass


func close_menu() -> void:
	super()
	if is_running:
		abort()
