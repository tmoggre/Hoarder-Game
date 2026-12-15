class_name MinigameReward
extends RefCounted
## What a finished minigame gives: money for the save's wallet and items for the player.

var success: bool = false
var money: int = 0
var items: Array[ItemStack] = []


static func create(p_success: bool, p_money: int = 0, p_items: Array[ItemStack] = []) -> MinigameReward:
	var reward := MinigameReward.new()
	reward.success = p_success
	reward.money = p_money
	reward.items = p_items
	return reward


func describe(catalog: ItemCatalog) -> String:
	if not success:
		return "No reward"
	var parts: PackedStringArray = []
	if money > 0:
		parts.append("%d money" % money)
	for stack: ItemStack in items:
		var item: ItemData = catalog.get_item(stack.item_id) if catalog != null else null
		parts.append("%d %s" % [stack.count, item.display_name if item != null else String(stack.item_id)])
	return ", ".join(parts) if not parts.is_empty() else "Nothing"
