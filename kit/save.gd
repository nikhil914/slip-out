extends Node
## Versioned JSON save in user://save.json. Keys are free-form per game.
## New keys are filled from DEFAULTS on load, so older saves load unchanged.

signal changed

const PATH: String = "user://save.json"
const VERSION: int = 1
const SETTINGS: Dictionary = {
	"sound": true,
	"haptics": true,
	"sfx_volume": 0.8,
	"music_volume": 0.5,
	"theme": 0,
	"text_size": 0,
	"reduce_motion": -1,
	"aid": false,
	"left_handed": false,
	"tap_twice": false,
	"graphics": 0,
	"shake": 2,
	"graphics_auto": 0,
	"simple_offer": 0,
}

var data: Dictionary = {}


func _ready() -> void:
	load_data()


func defaults() -> Dictionary:
	var d: Dictionary = {"version": VERSION, "stars": {}, "tips": {}, "run": {}, "last_level": -1, "daily": {}}
	d.merge(SETTINGS.duplicate(true))
	return d


func load_data(path: String = PATH) -> void:
	data = defaults()
	# A leftover .tmp is a finished write that was not renamed yet; .bak is the save before it.
	for candidate: String in [path, path + ".tmp", path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if parsed is Dictionary:
			var d: Dictionary = parsed
			data.merge(d, true)
			break
	for key: String in ["stars", "tips", "run", "daily"]:
		if not data[key] is Dictionary:
			data[key] = {}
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


## Sets a value without writing, for sliders that save on release.
func put(key: String, value: Variant) -> void:
	data[key] = value


func stars(level: int) -> int:
	var all: Dictionary = data.get("stars", {})
	return int(all.get(str(level), 0))


func set_stars(level: int, value: int) -> void:
	var all: Dictionary = data.get("stars", {})
	if value > stars(level):
		all[str(level)] = value
		data["stars"] = all
		flush()


func star_list(count: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in count:
		out.append(stars(i))
	return out


func total_stars() -> int:
	var total: int = 0
	var all: Dictionary = data.get("stars", {})
	for v: Variant in all.values():
		total += int(v)
	return total


func sound_on() -> bool:
	return bool(data.get("sound", true))


func haptics_on() -> bool:
	return bool(data.get("haptics", true))


func tip_seen(id: String) -> bool:
	var tips: Dictionary = data["tips"]
	return bool(tips.get(id, false))


func mark_tip(id: String) -> void:
	var tips: Dictionary = data["tips"]
	if not tips.get(id, false):
		tips[id] = true
		flush()


func reset_tips() -> void:
	data["tips"] = {}
	flush()


## The saved level in progress: {"key": String, "actions": Array} or empty.
func run() -> Dictionary:
	return data["run"]


func set_run(value: Dictionary) -> void:
	data["run"] = value
	flush()


func reset_progress() -> void:
	var keep: Dictionary = {}
	for key: String in SETTINGS:
		keep[key] = data.get(key, SETTINGS[key])
	data = defaults()
	data.merge(keep, true)
	flush()
