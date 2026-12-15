class_name LeaderboardRules
extends Resource
## Anti-cheat rules for leaderboard submissions (docs/BUILD_GUIDE.md phase 6, step 8). A hosted
## backend should check the same rules on its side; the local board checks them too.
##   - Submissions are signed (HMAC-SHA256 of LeaderboardEntry.payload()).
##   - Net worth may rise at most `max_rise_per_hour` per hour of play time, on top of `start_allowance`,
##     both in total and since the save's previous submission. Play time may not go backwards.
##   - Banned save ids are refused.
## The key ships with the game, so signing only stops casual tampering with the request; the rate
## limit and ban list are the real protection.

@export var signing_key: String = "hoarder-local-leaderboard"
@export var max_rise_per_hour: int = 25000
@export var start_allowance: int = 2000
## A save may submit at most once per this many seconds of real time (0 = no limit).
@export var min_seconds_between_submissions: int = 0


func sign_entry(entry: LeaderboardEntry) -> void:
	entry.signature = signature_for(entry)


func signature_for(entry: LeaderboardEntry) -> String:
	var hmac := HMACContext.new()
	hmac.start(HashingContext.HASH_SHA256, signing_key.to_utf8_buffer())
	hmac.update(entry.payload().to_utf8_buffer())
	return hmac.finish().hex_encode()


## The most net worth allowed after `play_time` seconds of play.
func max_net_worth_for(play_time: float) -> int:
	return start_allowance + floori(max_rise_per_hour * maxf(play_time, 0.0) / 3600.0)


## Why a submission is refused, or "" if it is accepted.
func check(entry: LeaderboardEntry, previous: LeaderboardEntry, banned: Dictionary) -> String:
	if entry.save_id == "":
		return "missing save id"
	if banned.has(entry.save_id):
		return "banned"
	if entry.signature != signature_for(entry):
		return "bad signature"
	if entry.net_worth < 0 or entry.play_time < 0.0:
		return "invalid numbers"
	if entry.net_worth > max_net_worth_for(entry.play_time):
		return "net worth rose too fast"
	if previous != null:
		if entry.play_time < previous.play_time:
			return "play time went backwards"
		var allowed: int = previous.net_worth + start_allowance \
			+ floori(max_rise_per_hour * (entry.play_time - previous.play_time) / 3600.0)
		if entry.net_worth > allowed:
			return "net worth rose too fast"
		if min_seconds_between_submissions > 0 and entry.submitted_at - previous.submitted_at < min_seconds_between_submissions:
			return "too many submissions"
	return ""
