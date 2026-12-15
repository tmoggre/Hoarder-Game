extends Node
## Global signal bus. Only signals live here, no logic.
## Add signals as phases need them (see docs/BUILD_GUIDE.md section 5.2).

@warning_ignore_start("unused_signal")
signal input_device_changed(device: StringName)
signal item_picked_up(player: Node, item_id: StringName, count: int)
signal item_crafted(player: Node, item_id: StringName, count: int)
signal item_sold(player: Node, item_id: StringName, count: int, shop_id: StringName)
signal item_bought(player: Node, item_id: StringName, count: int, shop_id: StringName)
signal enemy_killed(player: Node, enemy_id: StringName, faction_id: StringName)
signal player_died(player: Node, position: Vector2)
signal quest_completed(quest_id: StringName)
signal world_event(event_id: StringName)
signal wallet_changed(new_amount: int)
signal upgrade_bought(player: Node, upgrade_id: StringName, level: int)
# Phase 5: NPCs, shops, quests, activities and levels.
signal dialogue_requested(player: Node, npc: Resource)
signal shop_requested(player: Node, shop_id: StringName)
signal activity_requested(player: Node, activity_id: StringName)
signal activity_finished(player: Node, activity_id: StringName, success: bool)
signal quest_accepted(quest_id: StringName)
signal level_changed(level_id: StringName)
## A short message for the HUD, for example a minigame result.
signal message_posted(text: String)
# Phase 6: base, storage, stations, net worth and the leaderboard.
signal net_worth_changed(new_value: int)
signal base_upgrade_bought(upgrade_id: StringName, level: int)
signal storage_requested(player: Node, container_index: int)
signal station_requested(player: Node, station_id: StringName)
signal board_requested(player: Node)
signal leaderboard_submitted(ok: bool, reason: String)
# Phase 7: factions and the economy.
signal reputation_tier_changed(faction_id: StringName, tier: int)
@warning_ignore_restore("unused_signal")
