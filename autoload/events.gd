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
@warning_ignore_restore("unused_signal")
