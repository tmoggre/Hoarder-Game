extends Node
## Writes the phase 3 content once: weapon data on the sword and bow, the potion's healing,
## the accessories, the loot tables (data/loot_tables/) and the 12 enemies (data/enemies/).
## Like build_item_content.gd, this only bootstraps content: edit the .tres files afterwards.
## Re-running overwrites them.
## It runs as a scene (not with --script) because the abilities depend on Player, which needs
## the autoloads. Run after generate_item_icons.gd, generate_enemy_art.gd and an import:
##   godot --headless --path . res://tools/build_combat_content.tscn

const ICON_SHEET := "res://assets/sprites/items.png"
const ENEMY_SHEET := "res://assets/sprites/enemies.png"
const ITEMS_DIR := "res://data/items"
const ENEMIES_DIR := "res://data/enemies"
const LOOT_DIR := "res://data/loot_tables"
const FLAT := StatModifier.Kind.FLAT
const PERCENT := StatModifier.Kind.PERCENT
const C := ItemData.Category
const R := ItemData.Rarity

const TIER_TINTS: Array[Color] = [Color(1, 1, 1), Color(0.75, 0.85, 1.35), Color(1.4, 0.65, 0.6)]
const TIER_NAMES: Array[String] = ["", "Veteran ", "Elite "]

## type, name, behavior, row in enemies.png, stats per tier and shared stats.
var enemy_types: Array[Dictionary] = [
	{
		"id": "brute", "name": "Brute", "behavior": EnemyData.Behavior.MELEE,
		"max_hp": [30, 55, 100], "damage": [8.0, 13.0, 21.0], "defense": [0.0, 2.0, 5.0],
		"speed": 45.0, "detection_range": 110.0, "attack_range": 18.0, "attack_cooldown": 1.2,
		"attack_windup": 0.4, "knockback": 140.0, "knockback_resistance": 0.2, "attack_radius": 10.0,
		"sprite_scale": 1.0, "body_radius": 5.0,
	},
	{
		"id": "runner", "name": "Runner", "behavior": EnemyData.Behavior.MELEE,
		"max_hp": [16, 30, 55], "damage": [5.0, 8.0, 13.0], "defense": [0.0, 0.0, 1.0],
		"speed": 95.0, "detection_range": 130.0, "attack_range": 14.0, "attack_cooldown": 0.8,
		"attack_windup": 0.25, "knockback": 80.0, "knockback_resistance": 0.0, "attack_radius": 8.0,
		"sprite_scale": 0.9, "body_radius": 4.0,
	},
	{
		"id": "shooter", "name": "Shooter", "behavior": EnemyData.Behavior.RANGED,
		"max_hp": [20, 36, 65], "damage": [6.0, 10.0, 16.0], "defense": [0.0, 1.0, 3.0],
		"speed": 40.0, "detection_range": 160.0, "attack_range": 120.0, "attack_cooldown": 1.6,
		"attack_windup": 0.45, "knockback": 60.0, "knockback_resistance": 0.1, "attack_radius": 8.0,
		"projectile_speed": [130.0, 150.0, 170.0], "projectile_range": 200.0, "leash_range": 260.0,
		"sprite_scale": 1.0, "body_radius": 5.0,
	},
	{
		"id": "tank", "name": "Tank", "behavior": EnemyData.Behavior.MELEE,
		"max_hp": [70, 125, 220], "damage": [12.0, 19.0, 30.0], "defense": [5.0, 10.0, 18.0],
		"speed": 28.0, "detection_range": 100.0, "attack_range": 22.0, "attack_cooldown": 1.8,
		"attack_windup": 0.6, "knockback": 200.0, "knockback_resistance": 0.85, "attack_radius": 13.0,
		"sprite_scale": 1.5, "body_radius": 7.0,
	},
]

## id -> [entries [item, weight, min, max]], nothing weight, guaranteed [[item, min, max]].
var loot_tables: Dictionary = {
	"brute": [[["iron_ore", 4.0, 1, 3], ["stone", 4.0, 2, 5], ["wood", 3.0, 1, 4], ["gold_nugget", 0.5, 1, 1]], 3.0, []],
	"runner": [[["herb", 4.0, 1, 3], ["arrow", 3.0, 5, 15], ["health_potion", 1.0, 1, 1]], 3.0, []],
	"shooter": [[["arrow", 5.0, 10, 25], ["bullet", 2.0, 5, 10], ["herb", 2.0, 1, 2]], 2.0, []],
	"tank": [[["iron_ore", 4.0, 2, 5], ["iron_ingot", 2.0, 1, 1], ["gold_nugget", 1.0, 1, 1]], 1.0, [["iron_ore", 1, 2]]],
}

## id, name, rarity, value, description, modifiers [stat, kind, value], ability.
var accessories: Array = [
	["vampire_fang", "Vampire Fang", R.RARE, 180, "Heal 6 HP for every kill.", [], "life_steal"],
	["ember_anklet", "Ember Anklet", R.RARE, 200, "Dashing leaves a burning trail.", [], "dash_trail"],
	["swim_fins", "Swim Fins", R.UNCOMMON, 90, "+50% swim speed.", [["swim_speed", PERCENT, 0.5]], ""],
	["quiver_clasp", "Quiver Clasp", R.UNCOMMON, 120, "20% chance not to use ammo.", [["ammo_save_chance", FLAT, 0.2]], ""],
	["thorn_bracelet", "Thorn Bracelet", R.RARE, 160, "+2 defense. Attackers take 40% of the damage they deal.", [["defense", FLAT, 2.0]], "thorns"],
]


func _ready() -> void:
	_update_weapons()
	_write_accessories()
	var tables: Dictionary = _write_loot_tables()
	_write_enemies(tables)
	get_tree().quit(0)


func _update_weapons() -> void:
	var sword: ItemData = load(ITEMS_DIR.path_join("iron_sword.tres"))
	var melee := WeaponData.new()
	melee.damage = 8.0
	melee.cooldown = 0.4
	melee.knockback = 140.0
	melee.arc_degrees = 110.0
	melee.reach = 22.0
	melee.active_time = 0.12
	sword.weapon = melee
	sword.modifiers.clear()
	sword.description = "A sturdy blade. 8 damage."
	_save(sword, sword.resource_path)

	var bow: ItemData = load(ITEMS_DIR.path_join("wooden_bow.tres"))
	var ranged := WeaponData.new()
	ranged.damage = 7.0
	ranged.cooldown = 0.45
	ranged.knockback = 60.0
	ranged.projectile_speed = 260.0
	ranged.max_range = 220.0
	ranged.pierce = 0
	ranged.ammo_id = &"arrow"
	bow.weapon = ranged
	bow.modifiers.clear()
	bow.description = "Shoots arrows. 7 damage."
	_save(bow, bow.resource_path)

	var potion: ItemData = load(ITEMS_DIR.path_join("health_potion.tres"))
	potion.heal_amount = 40
	potion.description = "Restores 40 HP. Select it and attack to drink."
	_save(potion, potion.resource_path)

	var charm: ItemData = load(ITEMS_DIR.path_join("lucky_charm.tres"))
	charm.modifiers[0].value = 0.15
	charm.description = "+15% crit chance."
	_save(charm, charm.resource_path)


func _write_accessories() -> void:
	var sheet: Texture2D = load(ICON_SHEET)
	var icon_names: Array[String] = load("res://tools/generate_item_icons.gd").ICONS
	for entry: Array in accessories:
		var item := ItemData.new()
		item.id = StringName(entry[0])
		item.display_name = entry[1]
		item.category = C.ACCESSORY
		item.rarity = entry[2]
		item.base_value = entry[3]
		item.description = entry[4]
		for m: Array in entry[5]:
			item.modifiers.append(StatModifier.create(StringName(m[0]), m[1], m[2]))
		match String(entry[6]):
			"life_steal":
				item.ability = LifeStealAbility.new()
			"dash_trail":
				item.ability = DashTrailAbility.new()
			"thorns":
				item.ability = ThornsAbility.new()
		var icon := AtlasTexture.new()
		icon.atlas = sheet
		icon.region = Rect2(icon_names.find(String(entry[0])) * 16, 0, 16, 16)
		item.icon = icon
		_save(item, ITEMS_DIR.path_join("%s.tres" % entry[0]))


func _write_loot_tables() -> Dictionary:
	var result: Dictionary = {}
	for table_id: String in loot_tables:
		var spec: Array = loot_tables[table_id]
		var table := LootTable.new()
		table.id = StringName(table_id)
		for e: Array in spec[0]:
			table.entries.append(LootEntry.create(StringName(e[0]), e[1], e[2], e[3]))
		table.nothing_weight = spec[1]
		for g: Array in spec[2]:
			table.guaranteed.append(LootEntry.create(StringName(g[0]), 1.0, g[1], g[2]))
		var path: String = LOOT_DIR.path_join("%s.tres" % table_id)
		_save(table, path)
		result[table_id] = load(path)
	return result


func _write_enemies(tables: Dictionary) -> void:
	var sheet: Texture2D = load(ENEMY_SHEET)
	for row: int in enemy_types.size():
		var spec: Dictionary = enemy_types[row]
		var texture := AtlasTexture.new()
		texture.atlas = sheet
		texture.region = Rect2(0, row * 16, 32, 16)
		for tier: int in range(1, 4):
			var i: int = tier - 1
			var enemy := EnemyData.new()
			enemy.id = StringName("%s_t%d" % [spec["id"], tier])
			enemy.display_name = "%s%s" % [TIER_NAMES[i], spec["name"]]
			enemy.behavior = spec["behavior"]
			enemy.tier = tier
			enemy.faction_id = &"wild"
			enemy.max_hp = spec["max_hp"][i]
			enemy.damage = spec["damage"][i]
			enemy.defense = spec["defense"][i]
			enemy.knockback = spec["knockback"]
			enemy.knockback_resistance = spec["knockback_resistance"]
			enemy.speed = spec["speed"]
			enemy.detection_range = spec["detection_range"]
			enemy.attack_range = spec["attack_range"]
			enemy.leash_range = spec.get("leash_range", 220.0)
			enemy.attack_cooldown = spec["attack_cooldown"]
			enemy.attack_windup = spec["attack_windup"]
			enemy.attack_radius = spec["attack_radius"]
			if spec.has("projectile_speed"):
				enemy.projectile_speed = spec["projectile_speed"][i]
				enemy.projectile_range = spec["projectile_range"]
			enemy.loot_table = tables[spec["id"]]
			enemy.loot_rolls = tier
			enemy.texture = texture
			enemy.hframes = 2
			enemy.tint = TIER_TINTS[i]
			enemy.sprite_scale = spec["sprite_scale"]
			enemy.body_radius = spec["body_radius"]
			_save(enemy, ENEMIES_DIR.path_join("%s.tres" % enemy.id))


func _save(resource: Resource, path: String) -> void:
	print("%s: %s" % [path, error_string(ResourceSaver.save(resource, path))])
