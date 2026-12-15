class_name LeaderboardEntry
extends RefCounted
## One save slot's score on the net worth leaderboard. Each save has its own `save_id`.

var save_id: String = ""
var player_name: String = ""
var net_worth: int = 0
## Seconds of play time when submitted (used for the rate limit).
var play_time: float = 0.0
## Unix time of the submission.
var submitted_at: int = 0
var signature: String = ""


static func create(p_save_id: String, p_name: String, p_net_worth: int, p_play_time: float, p_submitted_at: int = 0) -> LeaderboardEntry:
	var entry := LeaderboardEntry.new()
	entry.save_id = p_save_id
	entry.player_name = p_name
	entry.net_worth = p_net_worth
	entry.play_time = p_play_time
	entry.submitted_at = p_submitted_at if p_submitted_at > 0 else int(Time.get_unix_time_from_system())
	return entry


## The signed text: every field except the signature.
func payload() -> String:
	return "%s|%s|%d|%d|%d" % [save_id, player_name, net_worth, int(play_time), submitted_at]


func to_dict() -> Dictionary:
	return {
		"save_id": save_id, "player_name": player_name, "net_worth": net_worth,
		"play_time": play_time, "submitted_at": submitted_at, "signature": signature,
	}


static func from_dict(data: Dictionary) -> LeaderboardEntry:
	var entry := LeaderboardEntry.new()
	entry.save_id = str(data.get("save_id", ""))
	entry.player_name = str(data.get("player_name", ""))
	entry.net_worth = int(data.get("net_worth", 0))
	entry.play_time = float(data.get("play_time", 0.0))
	entry.submitted_at = int(data.get("submitted_at", 0))
	entry.signature = str(data.get("signature", ""))
	return entry
