class_name ItemData
extends Resource
## Definition of one item. Content lives in res://data/items/*.tres.
## Save files store `id`, never the resource path.

enum Category {
	MATERIAL,
	CONSUMABLE,
	AMMO,
	MELEE_WEAPON,
	RANGED_WEAPON,
	HELMET,
	CHEST,
	LEGS,
	BOOTS,
	ACCESSORY,
	QUEST,
	VALUABLE,
}

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

const STACK_NORMAL: int = 99
const STACK_AMMO: int = 5000
const STACK_SINGLE: int = 1

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var category: Category = Category.MATERIAL
@export var rarity: Rarity = Rarity.COMMON
@export var base_value: int = 0
@export var modifiers: Array[StatModifier] = []
## Attack data for MELEE_WEAPON and RANGED_WEAPON items.
@export var weapon: WeaponData
## Optional behavior while equipped (accessories): an AccessoryAbility.
## Typed as Resource so ItemData does not depend on Player (which AccessoryAbility uses); this keeps
## the command-line tools in tools/ compiling, since they run before the autoloads exist.
@export_custom(PROPERTY_HINT_RESOURCE_TYPE, "AccessoryAbility") var ability: Resource
## HP restored when a CONSUMABLE is used (attack with it held). 0 means it does nothing yet.
@export var heal_amount: int = 0
## Special loot that only quests give: no loot table, shop or activity may hand it out (content test).
@export var quest_only: bool = false

## Derived from the category (locked decision: 99, 5000 for ammo, 1 for weapons and gear).
var max_stack: int:
	get:
		return max_stack_for(category)


static func max_stack_for(p_category: Category) -> int:
	match p_category:
		Category.AMMO:
			return STACK_AMMO
		Category.MELEE_WEAPON, Category.RANGED_WEAPON, Category.HELMET, Category.CHEST, \
		Category.LEGS, Category.BOOTS, Category.ACCESSORY:
			return STACK_SINGLE
		_:
			return STACK_NORMAL


func is_weapon() -> bool:
	return category == Category.MELEE_WEAPON or category == Category.RANGED_WEAPON


## Modifiers that apply while the item is held: its own, plus a weapon's damage added
## to `melee_damage` or `ranged_damage`.
func held_modifiers() -> Array[StatModifier]:
	var result: Array[StatModifier] = modifiers.duplicate()
	if weapon != null and is_weapon():
		var stat: StringName = &"melee_damage" if category == Category.MELEE_WEAPON else &"ranged_damage"
		result.append(StatModifier.create(stat, StatModifier.Kind.FLAT, weapon.damage))
	return result


func is_equipment() -> bool:
	return category in [Category.HELMET, Category.CHEST, Category.LEGS, Category.BOOTS, Category.ACCESSORY]


static func category_name(p_category: Category) -> String:
	return String(Category.keys()[p_category]).capitalize()


static func rarity_name(p_rarity: Rarity) -> String:
	return String(Rarity.keys()[p_rarity]).capitalize()
