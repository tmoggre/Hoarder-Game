class_name LeaderboardService
extends RefCounted
## The leaderboard backend interface (docs/BUILD_GUIDE.md phase 6, step 8). Swap the backend by
## giving the Leaderboard autoload another subclass: LocalLeaderboardService now, a hosted
## service or Steam leaderboards later. Online backends may make these coroutines, so callers
## always `await` them.


## Sends a signed entry. Returns {"ok": bool, "reason": String}.
func submit(_entry: LeaderboardEntry) -> Dictionary:
	return {"ok": false, "reason": "not implemented"}


## The best `count` entries, highest net worth first.
func fetch_top(_count: int) -> Array[LeaderboardEntry]:
	return []


## 1-based rank of a save, or 0 if it has no entry.
func rank_of(_save_id: String) -> int:
	return 0


## Shown on the board so players know where scores live.
func display_name() -> String:
	return "Leaderboard"
