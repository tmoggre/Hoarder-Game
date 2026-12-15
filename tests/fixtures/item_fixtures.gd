class_name ItemFixtures
extends RefCounted
## Builds small item catalogs for tests, so tests do not depend on content in res://data/.


static func item(id: StringName, category: ItemData.Category, modifiers: Array[StatModifier] = []) -> ItemData:
	var data := ItemData.new()
	data.id = id
	data.display_name = String(id).capitalize()
	data.category = category
	data.modifiers = modifiers
	return data


## wood/stone/iron (MATERIAL, 99), arrow/bullet (AMMO, 5000), sword (MELEE_WEAPON, +8 melee_damage),
## helmet (HELMET, +3 defense), ring (ACCESSORY, +10% defense).
static func catalog() -> ItemCatalog:
	var result := ItemCatalog.new()
	result.register(item(&"wood", ItemData.Category.MATERIAL))
	result.register(item(&"stone", ItemData.Category.MATERIAL))
	result.register(item(&"iron", ItemData.Category.MATERIAL))
	result.register(item(&"arrow", ItemData.Category.AMMO))
	result.register(item(&"bullet", ItemData.Category.AMMO))
	result.register(item(&"sword", ItemData.Category.MELEE_WEAPON,
		[StatModifier.create(&"melee_damage", StatModifier.Kind.FLAT, 8.0)]))
	result.register(item(&"helmet", ItemData.Category.HELMET,
		[StatModifier.create(&"defense", StatModifier.Kind.FLAT, 3.0)]))
	result.register(item(&"ring", ItemData.Category.ACCESSORY,
		[StatModifier.create(&"defense", StatModifier.Kind.PERCENT, 0.1)]))
	return result
