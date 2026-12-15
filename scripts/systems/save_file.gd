class_name SaveFile
extends RefCounted
## Reads and writes save data as JSON. Writes are atomic: write `<name>.tmp`, then rename.
## Format versioning: every save has "version" at the top; migrate() upgrades old saves.

## Bump when the save format changes, and add a step to `migrations` for the old version.
const CURRENT_VERSION: int = 1

## version -> Callable(Dictionary) -> Dictionary that upgrades a save from that version to the next.
## Empty while there is only one format.
static var migrations: Dictionary[int, Callable] = {}


static func write_atomic(path: String, data: Dictionary) -> Error:
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		return dir_error
	var tmp_path: String = path.get_basename() + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return DirAccess.rename_absolute(tmp_path, path)


## Returns the parsed save, or an empty Dictionary if the file is missing or broken.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SaveFile: %s is not a valid save" % path)
		return {}
	return parsed


## Upgrades a save to CURRENT_VERSION. Returns an empty Dictionary if it cannot.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var version: int = int(result.get("version", 0))
	if version > CURRENT_VERSION:
		push_error("SaveFile: save version %d is newer than this game (%d)" % [version, CURRENT_VERSION])
		return {}
	while version < CURRENT_VERSION:
		if not migrations.has(version):
			push_error("SaveFile: no migration from save version %d" % version)
			return {}
		result = migrations[version].call(result)
		version += 1
		result["version"] = version
	return result
