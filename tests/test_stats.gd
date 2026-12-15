extends GutTest

const FLAT := StatModifier.Kind.FLAT
const PERCENT := StatModifier.Kind.PERCENT

var block: StatBlock


func before_each() -> void:
	var base: Dictionary[StringName, float] = {&"defense": 10.0, &"move_speed": 80.0}
	block = StatBlock.new(base)


func test_base_value() -> void:
	assert_eq(block.get_stat(&"defense"), 10.0)


func test_formula_flat_then_percent() -> void:
	block.add_modifier(StatModifier.create(&"defense", FLAT, 5.0, &"a"))
	block.add_modifier(StatModifier.create(&"defense", FLAT, 5.0, &"b"))
	block.add_modifier(StatModifier.create(&"defense", PERCENT, 0.5, &"a"))
	block.add_modifier(StatModifier.create(&"defense", PERCENT, 0.25, &"c"))
	# (10 + 5 + 5) * (1 + 0.5 + 0.25) = 35
	assert_almost_eq(block.get_stat(&"defense"), 35.0, 0.0001)


func test_remove_modifiers_from_source() -> void:
	block.add_modifier(StatModifier.create(&"defense", FLAT, 5.0, &"held"))
	block.add_modifier(StatModifier.create(&"move_speed", PERCENT, 0.1, &"held"))
	block.add_modifier(StatModifier.create(&"defense", FLAT, 2.0, &"equip_helmet"))
	assert_eq(block.remove_modifiers_from(&"held"), 2)
	assert_eq(block.get_stat(&"defense"), 12.0)
	assert_eq(block.get_stat(&"move_speed"), 80.0)


func test_stat_without_base_starts_at_zero() -> void:
	assert_false(block.has_stat(&"crit_chance"))
	block.add_modifier(StatModifier.create(&"crit_chance", FLAT, 0.05, &"x"))
	assert_true(block.has_stat(&"crit_chance"))
	assert_almost_eq(block.get_stat(&"crit_chance"), 0.05, 0.0001)


func test_stat_changed_signal() -> void:
	watch_signals(block)
	block.add_modifier(StatModifier.create(&"defense", FLAT, 5.0, &"x"))
	assert_signal_emitted_with_parameters(block, "stat_changed", [&"defense", 15.0])
	block.remove_modifiers_from(&"x")
	assert_signal_emitted_with_parameters(block, "stat_changed", [&"defense", 10.0])


func test_replace_source_copies_and_tags() -> void:
	var item_mods: Array[StatModifier] = [StatModifier.create(&"defense", FLAT, 3.0)]
	block.replace_source(&"equip_helmet", item_mods)
	block.replace_source(&"equip_helmet", item_mods)
	assert_eq(block.get_stat(&"defense"), 13.0, "replacing does not stack")
	assert_eq(block.modifiers_from(&"equip_helmet")[0].source, &"equip_helmet")
	assert_eq(item_mods[0].source, &"", "the item's own modifier is not changed")


func test_stats_component_uses_formula() -> void:
	var stats := Stats.new()
	stats.base_values = {&"defense": 4.0}
	stats.add_modifier(StatModifier.create(&"defense", FLAT, 6.0, &"a"))
	stats.add_modifier(StatModifier.create(&"defense", PERCENT, 1.0, &"a"))
	assert_eq(stats.get_stat(&"defense"), 20.0)
	stats.remove_modifiers_from(&"a")
	assert_eq(stats.get_stat(&"defense"), 4.0)
	stats.free()


func test_equipment_slots_filter_by_category() -> void:
	var equipment := Equipment.new(ItemFixtures.catalog())
	assert_eq(equipment.size(), 8)
	var helmet: int = equipment.slot_index(&"helmet")
	assert_true(equipment.can_accept(helmet, &"helmet"))
	assert_false(equipment.can_accept(helmet, &"ring"))
	assert_false(equipment.can_accept(helmet, &"sword"), "weapons are never equipped")
	assert_eq(equipment.slot_for(&"ring"), equipment.slot_index(&"accessory_1"))
	equipment.set_stack(equipment.slot_index(&"accessory_1"), ItemStack.new(&"ring", 1))
	assert_eq(equipment.slot_for(&"ring"), equipment.slot_index(&"accessory_2"))
	assert_eq(equipment.slot_for(&"wood"), -1)
	assert_eq(Equipment.source_for(helmet), &"equip_helmet")


func test_modifier_description() -> void:
	assert_eq(StatModifier.create(&"melee_damage", FLAT, 8.0).describe(), "+8 melee damage")
	assert_eq(StatModifier.create(&"move_speed", PERCENT, 0.05).describe(), "+5% move speed")
	assert_eq(StatModifier.create(&"defense", FLAT, -1.5).describe(), "-1.5 defense")


func test_format_number() -> void:
	assert_eq(StatModifier.format_number(0.0), "0")
	assert_eq(StatModifier.format_number(10.0), "10")
	assert_eq(StatModifier.format_number(1.5), "1.5")
	assert_eq(StatModifier.format_number(0.05), "0.05")
