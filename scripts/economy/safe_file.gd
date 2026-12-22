class_name SafeFile
extends RefCounted
## Saves a dictionary so that a crash or a flat battery half way through can't
## lose it (D-056). The new save is written next to the old one, read back, and
## only then swapped in; the save before it is kept as a backup.

const SECTION: String = "progress"
const KEY: String = "data"


static func save(path: String, data: Dictionary) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, KEY, data)
	var fresh: String = path + ".new"
	if cfg.save(fresh) != OK or read(fresh).is_empty():
		push_warning("Could not save %s; the last good save is kept" % path)
		return false
	if not read(path).is_empty():  # a damaged save must never replace the backup
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(fresh, path) == OK


## The newest readable save, {} if there is none.
static func load_newest(path: String) -> Dictionary:
	for from: String in [path, path + ".new", path + ".bak"]:
		var data: Dictionary = read(from)
		if not data.is_empty():
			return data
	return {}


## One file's data, {} if it is missing or damaged.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return {}
	var data: Variant = cfg.get_value(SECTION, KEY, {})
	return data if data is Dictionary else {}
