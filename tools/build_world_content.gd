extends Node
## Writes the phase 5 content once: new items (fish, sea loot and quest-only rewards), underwater
## enemies and loot tables, shops, NPCs with dialogue, quests and activities.
## Like the other build_* tools this only bootstraps content: edit the .tres files afterwards.
## Re-running overwrites them. Runs as a scene so content scripts can use the autoloads:
##   godot --headless --path . res://tools/build_world_content.tscn

const ICON_SHEET := "res://assets/sprites/items.png"
const C := ItemData.Category
const R := ItemData.Rarity
const FLAT := StatModifier.Kind.FLAT
const PERCENT := StatModifier.Kind.PERCENT

## id, name, category, rarity, value, description, modifiers, heal, quest_only.
var items: Array = [
	["minnow", "Minnow", C.CONSUMABLE, R.COMMON, 6, "A small fish. Eat it for a little health.", [], 8, false],
	["bass", "Bass", C.CONSUMABLE, R.UNCOMMON, 18, "A good meal.", [], 20, false],
	["golden_carp", "Golden Carp", C.VALUABLE, R.RARE, 140, "Collectors love these.", [], 0, false],
	["pearl", "Pearl", C.VALUABLE, R.UNCOMMON, 60, "Found deep under the lake.", [], 0, false],
	["coral", "Coral", C.MATERIAL, R.COMMON, 10, "Pretty and brittle.", [], 0, false],
	["sea_glass", "Sea Glass", C.MATERIAL, R.COMMON, 7, "Smoothed by the water.", [], 0, false],
	["captains_compass", "Captain's Compass", C.ACCESSORY, R.EPIC, 400, "Always points somewhere better. Quest reward.",
		[["move_speed", PERCENT, 0.12]], 0, true],
	["tidecaller_ring", "Tidecaller Ring", C.ACCESSORY, R.EPIC, 350, "The lake listens to you. Quest reward.",
		[["swim_speed", PERCENT, 0.4], ["max_hp", FLAT, 15.0]], 0, true],
	["hunters_badge", "Hunter's Badge", C.ACCESSORY, R.EPIC, 380, "Given by the ranger to proven hunters. Quest reward.",
		[["melee_damage", PERCENT, 0.15], ["crit_chance", FLAT, 0.05]], 0, true],
]

## id, entries [item, weight, min, max], nothing weight.
var loot_tables: Array = [
	["fishing", [["minnow", 6.0, 1, 1], ["bass", 3.0, 1, 1], ["golden_carp", 0.6, 1, 1], ["sea_glass", 1.0, 1, 2]], 0.0],
	["sea_creature", [["coral", 4.0, 1, 2], ["sea_glass", 4.0, 1, 3], ["pearl", 1.5, 1, 1]], 2.0],
	["chest_common", [["wood", 3.0, 3, 8], ["stone", 3.0, 3, 8], ["herb", 3.0, 2, 4], ["arrow", 2.0, 10, 30], ["health_potion", 1.0, 1, 2]], 0.0],
	["chest_rare", [["iron_ingot", 3.0, 1, 3], ["gold_nugget", 1.5, 1, 1], ["health_potion", 2.0, 1, 3], ["lucky_charm", 0.3, 1, 1]], 0.0],
	["chest_sunken", [["pearl", 3.0, 1, 2], ["coral", 2.0, 2, 4], ["gold_nugget", 1.0, 1, 1]], 0.0],
]

## id, name, base enemy file, tint, max_hp per tier, damage per tier.
var sea_enemies: Array = [
	["crab", "Crab", "brute_t1", Color(1.5, 0.7, 0.45), [26, 48], [7.0, 12.0]],
	["eel", "Eel", "runner_t1", Color(0.5, 1.4, 0.8), [14, 28], [5.0, 9.0]],
	["puffer", "Puffer", "shooter_t1", Color(1.5, 1.4, 0.5), [18, 34], [6.0, 10.0]],
]

## id, name, stock [item, count, restock hours], category multipliers.
var shops: Array = [
	["general_store", "Pip's General Store",
		[["wood", 50, 6], ["stone", 50, 6], ["herb", 20, 8], ["arrow", 500, 4], ["health_potion", 6, 12], ["minnow", 10, 6]],
		{C.MATERIAL: 1.2}],
	["smithy", "Brann's Smithy",
		[["iron_ingot", 10, 12], ["iron_sword", 2, 24], ["wooden_bow", 2, 24], ["iron_helmet", 1, 24], ["leather_chest", 2, 24], ["leather_boots", 2, 24]],
		{C.MELEE_WEAPON: 1.6, C.RANGED_WEAPON: 1.6, C.HELMET: 1.5, C.CHEST: 1.5, C.LEGS: 1.5, C.BOOTS: 1.5}],
	["curio_shop", "Marina's Curios",
		[["lucky_charm", 1, 48], ["swim_fins", 1, 48], ["bass", 5, 8]],
		{C.VALUABLE: 1.6, C.ACCESSORY: 1.4, C.CONSUMABLE: 1.3}],
]

## id, name, tint, pages, shop, activity.
var npcs: Array = [
	["pip", "Pip", Color(1.2, 1.0, 0.6), ["Welcome to Pip's! Wood, stone, arrows, the basics.", "I pay a bit extra for raw materials."], "general_store", ""],
	["brann", "Brann", Color(0.9, 0.7, 0.6), ["Brann's the name, iron's the game.", "Bring me weapons and armor, I pay well for them."], "smithy", ""],
	["marina", "Marina", Color(0.8, 1.0, 1.4), ["Shiny things, rare things, fishy things.", "Gold, pearls and charms fetch the best price here."], "curio_shop", ""],
	["mayor_odette", "Mayor Odette", Color(1.3, 0.8, 1.2), ["Ah, a new face! This town could use a hand.", "Our roads are full of monsters and our storehouse is empty."], "", ""],
	["ranger_hale", "Ranger Hale", Color(0.6, 1.2, 0.6), ["The western woods are crawling with brutes and runners.", "Thin them out and I'll make it worth your while."], "", ""],
	["fisher_wen", "Old Wen", Color(0.8, 0.9, 1.0), ["Nothing like a quiet day on the dock.", "They say the whirlpool in the middle of the lake leads somewhere. Bring me pearls from down there."], "", "fishing"],
	["courier_tamsin", "Tamsin", Color(1.3, 1.1, 0.8), ["I run parcels to the farm up north.", "Want to try? Get there before the timer runs out."], "", "delivery_run"],
]

## id, name, giver, description, objectives, money, items, repeatable, requires, completion text.
## Objectives: ["gather", item, count] or ["kill", [enemy ids], count, target name].
var quests: Array = [
	["stock_the_storehouse", "Stock the Storehouse", "mayor_odette",
		"Bring 20 wood and 10 stone for the town storehouse.",
		[["gather", "wood", 20], ["gather", "stone", 10]], 150, [["captains_compass", 1]], false, "",
		"Splendid! Take my old compass, it served me well."],
	["clear_the_east_road", "Clear the East Road", "mayor_odette",
		"Shooters and tanks block the east road. Defeat 4 of them.",
		[["kill", ["shooter_t2", "tank_t2"], 4, "East road shooters or tanks"]], 400, [["gold_nugget", 1]], false, "stock_the_storehouse",
		"The road is open again. The town owes you."],
	["thin_the_woods", "Thin the Woods", "ranger_hale",
		"Defeat 6 brutes or runners in the western woods.",
		[["kill", ["brute_t1", "runner_t1"], 6, "Brutes or runners"]], 120, [["hunters_badge", 1]], false, "",
		"Good hunting. Wear this badge with pride."],
	["pest_control", "Pest Control", "ranger_hale",
		"Runners keep coming back. Defeat 3 more. (Repeatable)",
		[["kill", ["runner_t1", "runner_t2"], 3, "Runners"]], 60, [], true, "thin_the_woods",
		"Thanks. Come back any time."],
	["pearls_from_the_deep", "Pearls from the Deep", "fisher_wen",
		"Dive through the whirlpool and bring back 3 pearls, plus 2 coral for luck.",
		[["gather", "pearl", 3], ["gather", "coral", 2]], 100, [["tidecaller_ring", 1]], false, "",
		"Real pearls! Here, this ring belonged to my mother."],
	["fresh_fish", "Fresh Fish", "fisher_wen",
		"My old hands are slow. Bring me 2 bass. (Repeatable)",
		[["gather", "bass", 2]], 40, [["health_potion", 1]], true, "",
		"Lovely. Dinner is sorted."],
]


func _ready() -> void:
	var icon_names: Array[String] = load("res://tools/generate_item_icons.gd").ICONS
	var sheet: Texture2D = load(ICON_SHEET)
	for entry: Array in items:
		var item := ItemData.new()
		item.id = StringName(entry[0])
		item.display_name = entry[1]
		item.category = entry[2]
		item.rarity = entry[3]
		item.base_value = entry[4]
		item.description = entry[5]
		for m: Array in entry[6]:
			item.modifiers.append(StatModifier.create(StringName(m[0]), m[1], m[2]))
		item.heal_amount = entry[7]
		item.quest_only = entry[8]
		var icon := AtlasTexture.new()
		icon.atlas = sheet
		icon.region = Rect2(icon_names.find(String(entry[0])) * 16, 0, 16, 16)
		item.icon = icon
		_save(item, "res://data/items/%s.tres" % entry[0])

	for entry: Array in loot_tables:
		var table := LootTable.new()
		table.id = StringName(entry[0])
		for e: Array in entry[1]:
			table.entries.append(LootEntry.create(StringName(e[0]), e[1], e[2], e[3]))
		table.nothing_weight = entry[2]
		_save(table, "res://data/loot_tables/%s.tres" % entry[0])

	var sea_loot: LootTable = load("res://data/loot_tables/sea_creature.tres")
	for entry: Array in sea_enemies:
		for tier: int in [1, 2]:
			var base: EnemyData = load("res://data/enemies/%s.tres" % entry[2])
			var data: EnemyData = base.duplicate(true)
			data.id = StringName("%s_t%d" % [entry[0], tier])
			data.display_name = ("Big " if tier == 2 else "") + entry[1]
			data.tier = tier
			data.faction_id = &"sea"
			data.tint = entry[3] if tier == 1 else (entry[3] as Color).darkened(0.25)
			data.max_hp = entry[4][tier - 1]
			data.damage = entry[5][tier - 1]
			data.loot_table = sea_loot
			data.loot_rolls = tier
			_save(data, "res://data/enemies/%s_t%d.tres" % [entry[0], tier])

	for entry: Array in shops:
		var shop := ShopData.new()
		shop.id = StringName(entry[0])
		shop.display_name = entry[1]
		for s: Array in entry[2]:
			shop.stock.append(ShopStockEntry.create(StringName(s[0]), s[1], s[2]))
		var multipliers: Dictionary[int, float] = {}
		for category: int in entry[3]:
			multipliers[category] = entry[3][category]
		shop.category_multipliers = multipliers
		_save(shop, "res://data/shops/%s.tres" % entry[0])

	for entry: Array in npcs:
		var npc := NpcData.new()
		npc.id = StringName(entry[0])
		npc.display_name = entry[1]
		npc.tint = entry[2]
		var dialogue := DialogueData.new()
		dialogue.id = StringName(entry[0])
		var pages: Array[String] = []
		pages.assign(entry[3])
		dialogue.pages = pages
		npc.dialogue = dialogue
		npc.shop_id = StringName(entry[4])
		npc.activity_id = StringName(entry[5])
		_save(npc, "res://data/npcs/%s.tres" % entry[0])

	for entry: Array in quests:
		var quest := QuestData.new()
		quest.id = StringName(entry[0])
		quest.display_name = entry[1]
		quest.giver_npc_id = StringName(entry[2])
		quest.description = entry[3]
		for o: Array in entry[4]:
			if o[0] == "gather":
				quest.objectives.append(GatherObjective.create(StringName(o[1]), o[2]))
			else:
				var ids: Array[StringName] = []
				for enemy_id: String in o[1]:
					ids.append(StringName(enemy_id))
				quest.objectives.append(KillObjective.create(ids, o[2], o[3]))
		quest.reward_money = entry[5]
		for r: Array in entry[6]:
			quest.reward_items.append(QuestData.reward(StringName(r[0]), r[1]))
		quest.repeatable = entry[7]
		quest.requires_quest_id = StringName(entry[8])
		quest.completion_text = entry[9]
		_save(quest, "res://data/quests/%s.tres" % entry[0])

	var fishing := FishingActivity.new()
	fishing.id = &"fishing"
	fishing.display_name = "Go fishing"
	fishing.description = "Press interact when the marker is in the green zone. 3 catches win, 3 misses lose."
	fishing.scene_path = "res://scenes/minigames/fishing_minigame.tscn"
	fishing.loot_table = load("res://data/loot_tables/fishing.tres")
	_save(fishing, "res://data/activities/fishing.tres")
	var delivery := DeliveryActivity.new()
	delivery.id = &"delivery_run"
	delivery.display_name = "Run a delivery"
	delivery.description = "Take a parcel to the farm north-west of town before the time runs out."
	delivery.scene_path = "res://scenes/minigames/delivery_minigame.tscn"
	delivery.destination_marker_id = &"farm"
	delivery.time_limit = 50.0
	delivery.base_reward = 60
	delivery.time_bonus = 90
	delivery.cooldown_hours = 1
	_save(delivery, "res://data/activities/delivery_run.tres")
	get_tree().quit(0)


func _save(resource: Resource, path: String) -> void:
	print("%s: %s" % [path, error_string(ResourceSaver.save(resource, path))])
