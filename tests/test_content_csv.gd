extends GutTest
## The CSV item pipeline: parsing, round trips, the import into .tres files, and that the
## files in res://data/ are up to date with res://data_source/ (CI fails if someone edits one
## without the other).

const TMP_DIR: String = "user://test_content_csv"


func after_each() -> void:
	for sub: String in ["items", "recipes", ""]:
		var dir: String = TMP_DIR.path_join(sub)
		if DirAccess.dir_exists_absolute(dir):
			for file: String in DirAccess.get_files_at(dir):
				DirAccess.remove_absolute(dir.path_join(file))
			DirAccess.remove_absolute(dir)


func test_parse_csv_handles_quotes_commas_and_newlines() -> void:
	var rows: Array[PackedStringArray] = ContentCsv.parse_csv("a,b\n\"x, y\",\"say \"\"hi\"\"\"\n\"two\nlines\",z\n")
	assert_eq(rows.size(), 3)
	assert_eq(rows[1][0], "x, y")
	assert_eq(rows[1][1], "say \"hi\"")
	assert_eq(rows[2][0], "two\nlines")
	var header: PackedStringArray = ["a", "b"]
	var body: Array[PackedStringArray] = [rows[1], rows[2]]
	assert_eq(ContentCsv.parse_csv(ContentCsv.to_csv(header, body)), rows, "writing and reading gives the same rows")


func test_every_item_round_trips_through_a_csv_row() -> void:
	var csv := ContentCsv.new()
	for item_id: StringName in ItemDB.catalog.ids():
		var item: ItemData = ItemDB.get_item(item_id)
		var row: PackedStringArray = csv.item_to_row(item)
		var data: Dictionary = {}
		for i: int in ContentCsv.ITEM_COLUMNS.size():
			data[ContentCsv.ITEM_COLUMNS[i]] = row[i]
		var again: ItemData = csv.row_to_item(data)
		assert_eq(csv.item_to_row(again), row, "%s round trips" % item_id)
	assert_eq(csv.errors, PackedStringArray())


func test_weapon_and_ability_columns() -> void:
	var csv := ContentCsv.new()
	var item: ItemData = csv.parse_items(
		"id,display_name,category,rarity,base_value,icon,description,modifiers,heal_amount,quest_only,weapon,ability\n" +
		"x,X,accessory,rare,10,3,\"Hi, there\",defense:flat:2;crit_chance:percent:0.1,,true,damage=9;ammo_id=bolt,thorns;reflect_fraction=0.5\n")[0]
	assert_eq(csv.errors, PackedStringArray())
	assert_eq(item.category, ItemData.Category.ACCESSORY)
	assert_eq(item.description, "Hi, there")
	assert_eq(item.modifiers.size(), 2)
	assert_eq(item.modifiers[1].kind, StatModifier.Kind.PERCENT)
	assert_true(item.quest_only)
	assert_eq(item.weapon.damage, 9.0)
	assert_eq(item.weapon.ammo_id, &"bolt")
	assert_true(item.ability is ThornsAbility)
	assert_almost_eq((item.ability as ThornsAbility).reflect_fraction, 0.5, 0.001)
	assert_eq(ContentCsv.icon_index(item.icon), 3)


func test_bad_rows_are_reported() -> void:
	var csv := ContentCsv.new()
	csv.parse_items("id,display_name,category,rarity,base_value,icon,description,modifiers,heal_amount,quest_only,weapon,ability\n" +
		"x,X,nonsense,common,1,,,,,,,\ny,Y,material,common,1,,,speed,,,,\nz,Z\n")
	assert_eq(csv.errors.size(), 3)
	csv.errors.clear()
	csv.parse_recipes("id,output_id,output_count,station,pattern\nr,x,1,,\nr2,x,1,,a*zero\n")
	# The empty pattern, the bad count, and r2 then having no ingredients.
	assert_eq(csv.errors.size(), 3)


func test_shaped_and_shapeless_recipe_rows() -> void:
	var csv := ContentCsv.new()
	var recipes: Array[Recipe] = csv.parse_recipes("id,output_id,output_count,station,pattern\n" +
		"sword,iron_sword,1,,. iron_ingot . / . iron_ingot . / . wood .\nglass,glass,1,forge,sand*2 coal\n")
	assert_eq(csv.errors, PackedStringArray())
	assert_true(recipes[0].shaped)
	assert_eq(recipes[0].pattern[4], Recipe.cell(&"iron_ingot", 1))
	assert_false(recipes[1].shaped)
	assert_eq(recipes[1].required_station, &"forge")
	assert_eq(StationCrafting.ingredient_totals(recipes[1]), {&"sand": 2, &"coal": 1})
	assert_eq(csv.recipe_to_row(recipes[1])[4], "sand*2 coal")


func test_import_round_trip_writes_files_that_match_the_csvs() -> void:
	var items_dir: String = TMP_DIR.path_join("items")
	var recipes_dir: String = TMP_DIR.path_join("recipes")
	var problems: PackedStringArray = ContentImport.import_all(ContentImport.ITEMS_CSV, ContentImport.RECIPES_CSV, items_dir, recipes_dir)
	assert_eq(problems, PackedStringArray())
	assert_eq(ContentImport.check(ContentImport.ITEMS_CSV, ContentImport.RECIPES_CSV, items_dir, recipes_dir), PackedStringArray())
	assert_eq(DirAccess.get_files_at(items_dir).size(), ItemDB.catalog.ids().size())


func test_data_files_are_up_to_date_with_the_csvs() -> void:
	var problems: PackedStringArray = ContentImport.check()
	assert_eq(problems, PackedStringArray(), "run: godot --headless --path . res://tools/import_items.tscn\n" + "\n".join(problems))
