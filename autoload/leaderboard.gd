extends Node
## The net worth leaderboard (docs/BUILD_GUIDE.md phase 6, step 8). Holds the LeaderboardService
## backend; set `service` to another implementation to change it. The owner chose an offline board
## for now, so the default is LocalLeaderboardService. Saving a game submits its net worth.

const RULES_PATH: String = "res://data/base/leaderboard_rules.tres"

@export var local_path: String = "user://leaderboard.json"
@export var top_count: int = 10

var rules: LeaderboardRules
var service: LeaderboardService


func _ready() -> void:
	rules = load(RULES_PATH) as LeaderboardRules
	if rules == null:
		rules = LeaderboardRules.new()
	if service == null:
		service = LocalLeaderboardService.new(local_path, rules)
	SaveManager.saved.connect(_on_saved)


## Saving from the game (the base or the overworld) submits the save's net worth.
func _on_saved(_slot: int) -> void:
	var scene: Node = get_tree().current_scene
	if scene != null and scene.is_in_group(BaseScene.GROUP_GAME_SCENES):
		submit_current()


## A signed entry for the current save and its net worth.
func make_entry() -> LeaderboardEntry:
	var entry: LeaderboardEntry = LeaderboardEntry.create(GameState.save_id, GameState.player_name,
		BaseManager.recalculate(), GameState.play_time)
	rules.sign_entry(entry)
	return entry


func submit_current() -> Dictionary:
	var result: Dictionary = await service.submit(make_entry())
	Events.leaderboard_submitted.emit(bool(result.get("ok", false)), str(result.get("reason", "")))
	return result


func fetch_top(count: int = top_count) -> Array[LeaderboardEntry]:
	return await service.fetch_top(count)


func current_rank() -> int:
	return await service.rank_of(GameState.save_id)
