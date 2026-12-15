extends Node
## Generates res://data/items/*.tres and res://data/recipes/*.tres from the CSVs in
## res://data_source/ (docs/BUILD_GUIDE.md phase 6, step 4). Add and change items and recipes in
## the CSVs, then run this. Runs as a scene (like the other content tools) because item abilities
## use the autoloads.
##   godot --headless --path . res://tools/import_items.tscn             write the .tres files
##   godot --headless --path . res://tools/import_items.tscn -- --check  exit 1 if they are out of date
##   godot --headless --path . res://tools/import_items.tscn -- --export rewrite the CSVs from the .tres files


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var problems: PackedStringArray = []
	if args.has("--export"):
		var texts: PackedStringArray = ContentImport.export_csv()
		DirAccess.make_dir_recursive_absolute(ContentImport.ITEMS_CSV.get_base_dir())
		_write(ContentImport.ITEMS_CSV, texts[0])
		_write(ContentImport.RECIPES_CSV, texts[1])
	elif args.has("--check"):
		problems = ContentImport.check()
		if problems.is_empty():
			print("Items and recipes match the CSVs.")
	else:
		problems = ContentImport.import_all()
		if problems.is_empty():
			print("Imported items and recipes from the CSVs.")
	for problem: String in problems:
		printerr(problem)
	get_tree().quit(0 if problems.is_empty() else 1)


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	print("%s written" % path)
