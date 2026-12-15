extends SceneTree
## Writes the phase 4 placeholder upgrade tracks (data/upgrades/*.tres): 5 tracks with 10 levels.
## Bootstrap only: after it runs, tune the .tres files in the editor. Re-running overwrites them.
##   godot --headless --path . --script res://tools/build_upgrade_content.gd

const UPGRADES_DIR := "res://data/upgrades"
const FLAT := StatModifier.Kind.FLAT
const PERCENT := StatModifier.Kind.PERCENT
const LEVELS: int = 10

## id, name, description, stat, kind, value per level, starting money, money growth per level,
## material for "materials" levels, its starting count, material for "both" levels, its starting count.
var tracks: Array = [
	["melee_damage", "Melee Training", "Hit harder with melee weapons, whatever you hold.",
		&"melee_damage", PERCENT, 0.10, 40, 1.45, "iron_ore", 5, "iron_ingot", 1],
	["ranged_damage", "Marksmanship", "Hit harder with ranged weapons, whatever you hold.",
		&"ranged_damage", PERCENT, 0.10, 40, 1.45, "wood", 10, "iron_ingot", 1],
	["armor", "Toughness", "Take less damage, on top of your armor.",
		&"defense", FLAT, 1.0, 50, 1.45, "stone", 10, "iron_ingot", 1],
	["max_hp", "Vitality", "More maximum health.",
		&"max_hp", FLAT, 10.0, 50, 1.45, "herb", 5, "health_potion", 1],
	["max_stamina", "Endurance", "More maximum stamina for sprinting.",
		&"max_stamina", FLAT, 10.0, 30, 1.45, "herb", 4, "wood", 10],
]

## What each level costs: money only, materials only, or both (locked decision "Upgrade costs").
## Index 0 is level 1.
var level_kinds: Array[String] = [
	"money", "materials", "money", "both", "money", "materials", "both", "money", "both", "both",
]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(UPGRADES_DIR))
	for i: int in tracks.size():
		var row: Array = tracks[i]
		var upgrade := UpgradeData.new()
		upgrade.id = StringName(row[0])
		upgrade.display_name = row[1]
		upgrade.description = row[2]
		upgrade.stat = row[3]
		upgrade.kind = row[4]
		upgrade.value_per_level = row[5]
		upgrade.max_level = LEVELS
		upgrade.sort_order = i
		var costs: Array[UpgradeCost] = []
		for level: int in LEVELS:
			costs.append(_cost(level, row))
		upgrade.costs = costs
		var path: String = UPGRADES_DIR.path_join("%s.tres" % row[0])
		var err: Error = ResourceSaver.save(upgrade, path)
		print("%s: %s" % [path, error_string(err)])
	quit()


func _cost(level: int, row: Array) -> UpgradeCost:
	var money: int = roundi(float(row[6]) * pow(float(row[7]), level) / 5.0) * 5
	@warning_ignore("integer_division")
	var scale: int = 1 + level / 3
	var materials: Array[Dictionary] = []
	match level_kinds[level]:
		"money":
			return UpgradeCost.create(money)
		"materials":
			materials.append(UpgradeCost.material(StringName(row[8]), int(row[9]) * scale))
			return UpgradeCost.create(0, materials)
		_:
			materials.append(UpgradeCost.material(StringName(row[10]), int(row[11]) * scale))
			return UpgradeCost.create(money, materials)
