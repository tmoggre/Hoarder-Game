extends GutTest
## Leaderboard: signed entries, the rate limit, bans, wipes, ranks and the local file.

const PATH: String = "user://test_leaderboard.json"

var rules: LeaderboardRules
var board: LocalLeaderboardService


func before_each() -> void:
	_remove_file()
	rules = LeaderboardRules.new()
	rules.max_rise_per_hour = 3600
	rules.start_allowance = 100
	board = LocalLeaderboardService.new(PATH, rules)


func after_each() -> void:
	_remove_file()


func _remove_file() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)


func _entry(save_id: String, net_worth: int, play_time: float, submitted_at: int = 1000) -> LeaderboardEntry:
	var entry: LeaderboardEntry = LeaderboardEntry.create(save_id, save_id.capitalize(), net_worth, play_time, submitted_at)
	rules.sign_entry(entry)
	return entry


func test_accepts_signed_entries_and_ranks_them() -> void:
	assert_true(board.submit(_entry("a", 500, 600.0)).ok)
	assert_true(board.submit(_entry("b", 900, 900.0)).ok)
	assert_true(board.submit(_entry("c", 300, 600.0)).ok)
	var top: Array[LeaderboardEntry] = board.fetch_top(2)
	assert_eq(top.size(), 2)
	assert_eq(top[0].save_id, "b")
	assert_eq(top[1].save_id, "a")
	assert_eq(board.rank_of("c"), 3)
	assert_eq(board.rank_of("nobody"), 0)


func test_one_entry_per_save_is_replaced() -> void:
	board.submit(_entry("a", 100, 60.0))
	board.submit(_entry("a", 400, 600.0, 2000))
	assert_eq(board.entry_count(), 1)
	assert_eq(board.fetch_top(1)[0].net_worth, 400)


func test_tampered_entries_are_refused() -> void:
	var entry: LeaderboardEntry = _entry("a", 100, 60.0)
	entry.net_worth = 99999
	assert_eq(board.submit(entry).reason, "bad signature")


func test_net_worth_may_not_rise_faster_than_the_limit() -> void:
	# 100 allowance + 1 per second of play.
	assert_eq(board.submit(_entry("a", 5000, 60.0)).reason, "net worth rose too fast")
	assert_true(board.submit(_entry("a", 160, 60.0)).ok)
	assert_eq(board.submit(_entry("a", 1000, 120.0, 2000)).reason, "net worth rose too fast")
	assert_true(board.submit(_entry("a", 210, 120.0, 2000)).ok)
	assert_eq(board.submit(_entry("a", 150, 100.0, 3000)).reason, "play time went backwards")


func test_ban_list_and_wipe() -> void:
	board.submit(_entry("cheater", 150, 60.0))
	board.submit(_entry("honest", 120, 60.0))
	board.ban("cheater")
	assert_eq(board.rank_of("cheater"), 0)
	assert_eq(board.submit(_entry("cheater", 150, 120.0, 2000)).reason, "banned")
	board.wipe()
	assert_eq(board.entry_count(), 0)
	assert_true(board.is_banned("cheater"), "wiping keeps the ban list")


func test_entries_survive_a_restart_and_edits_in_the_file_are_dropped() -> void:
	board.submit(_entry("a", 150, 60.0))
	board.submit(_entry("b", 120, 60.0))
	board.ban("x")
	var data: Dictionary = SaveFile.read(PATH)
	data["entries"][0]["net_worth"] = 999999
	SaveFile.write_atomic(PATH, data)
	var reloaded := LocalLeaderboardService.new(PATH, rules)
	assert_eq(reloaded.entry_count(), 1)
	assert_true(reloaded.is_banned("x"))


func test_leaderboard_autoload_signs_the_current_save() -> void:
	var entry: LeaderboardEntry = Leaderboard.make_entry()
	assert_eq(entry.save_id, GameState.save_id)
	assert_eq(entry.signature, Leaderboard.rules.signature_for(entry))
	assert_ne(GameState.save_id, "")
