extends Node
## Versioned JSON save in user://save.json. Keys are free-form per game.

signal changed

const PATH: String = "user://save.json"
const VERSION: int = 1

var data: Dictionary = {}


func _ready() -> void:
	load_data()


func load_data() -> void:
	data = {"version": VERSION, "stars": {}, "sound": true, "haptics": true}
	# A leftover .tmp is a finished write that was not renamed yet; .bak is the save before it.
	for candidate: String in [PATH, PATH + ".tmp", PATH + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if parsed is Dictionary:
			var d: Dictionary = parsed
			data.merge(d, true)
			break
	data["version"] = VERSION


func flush() -> void:
	# Write a temp file and swap it in so a crash mid-write keeps the old save.
	var tmp_path: String = PATH + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_warning("Save: cannot write %s" % PATH)
		return
	f.store_string(JSON.stringify(data))
	var write_error: Error = f.get_error()
	f.close()
	if write_error != OK:
		DirAccess.remove_absolute(tmp_path)
		push_warning("Save: cannot write %s" % PATH)
		return
	var backup_path: String = PATH + ".bak"
	if FileAccess.file_exists(PATH):
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(backup_path)
		DirAccess.rename_absolute(PATH, backup_path)
	if DirAccess.rename_absolute(tmp_path, PATH) != OK:
		push_warning("Save: cannot replace %s" % PATH)
		return
	changed.emit()


func get_value(key: String, fallback: Variant = null) -> Variant:
	return data.get(key, fallback)


func set_value(key: String, value: Variant) -> void:
	data[key] = value
	flush()


func stars(level: int) -> int:
	var all: Dictionary = data.get("stars", {})
	return int(all.get(str(level), 0))


func set_stars(level: int, value: int) -> void:
	var all: Dictionary = data.get("stars", {})
	if value > stars(level):
		all[str(level)] = value
		data["stars"] = all
		flush()


func total_stars() -> int:
	var total: int = 0
	var all: Dictionary = data.get("stars", {})
	for v: Variant in all.values():
		total += int(v)
	return total


func is_unlocked(level: int) -> bool:
	return level == 0 or stars(level - 1) > 0


func sound_on() -> bool:
	return bool(data.get("sound", true))


func haptics_on() -> bool:
	return bool(data.get("haptics", true))
