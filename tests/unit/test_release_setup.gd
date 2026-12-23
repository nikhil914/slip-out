extends GutTest
## Keeps the version, the export presets and the privacy link ready for a store upload.


func _presets() -> ConfigFile:
	var cfg: ConfigFile = ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK)
	return cfg


func test_version_code_follows_the_version_name() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version"))
	var p: PackedStringArray = version.split(".")
	var code: int = int(p[0]) * 10000 + int(p[1]) * 100 + int(p[2])
	var cfg: ConfigFile = _presets()
	for i: int in 2:
		var section: String = "preset.%d.options" % i
		assert_eq(int(cfg.get_value(section, "version/code")), code, section)
		var shown: String = str(cfg.get_value(section, "version/name"))
		assert_true(shown == "" or shown == version, section)


func test_presets_ask_only_for_vibration() -> void:
	var cfg: ConfigFile = _presets()
	for i: int in 2:
		var section: String = "preset.%d.options" % i
		for key: String in cfg.get_section_keys(section):
			if key.begins_with("permissions/") and key != "permissions/custom_permissions":
				assert_eq(bool(cfg.get_value(section, key)), key == "permissions/vibrate", key)
		assert_eq((cfg.get_value(section, "permissions/custom_permissions") as PackedStringArray).size(), 0)


func test_settings_links_to_the_privacy_policy() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	main.call("show_settings")
	var found: bool = false
	for b: Node in main.find_children("*", "Button", true, false):
		found = found or (b as Button).accessibility_name == Strings.PRIVACY
	assert_true(found)
	assert_true(Strings.PRIVACY_URL.begins_with("https://"))


func test_presets_have_every_icon_layer() -> void:
	var cfg: ConfigFile = _presets()
	for i: int in 2:
		var section: String = "preset.%d.options" % i
		for layer: String in ["main_192x192", "adaptive_foreground_432x432", "adaptive_background_432x432", "adaptive_monochrome_432x432"]:
			var path: String = str(cfg.get_value(section, "launcher_icons/" + layer))
			assert_true(ResourceLoader.exists(path), "%s %s" % [section, layer])
