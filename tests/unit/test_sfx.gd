extends GutTest


func test_slide_notes_rise_then_wrap() -> void:
	assert_eq(Sfx.pitch_for(0), 1.0)
	for k: int in range(1, Sfx.PENTA.size()):
		assert_gt(Sfx.pitch_for(k), Sfx.pitch_for(k - 1))
	assert_eq(Sfx.pitch_for(Sfx.PENTA.size()), 1.0)


func test_every_sound_renders() -> void:
	for key: String in Sfx.RECIPES:
		var samples: PackedFloat32Array = SfxSynth.render(Sfx.RECIPES[key], key.hash())
		assert_gt(samples.size(), 100, key)
		var peak: float = 0.0
		for v: float in samples:
			peak = maxf(peak, absf(v))
		assert_between(peak, 0.01, 1.0, key)


func test_haptic_patterns_named_in_the_prompt_exist() -> void:
	for name: String in ["tick", "double", "thud", "success"]:
		assert_true(Sfx.HAPTICS.has(name), name)


func test_music_loop_is_present() -> void:
	var music: AudioStreamWAV = load(Sfx.MUSIC_PATH)
	assert_not_null(music)
	assert_eq(music.loop_mode, AudioStreamWAV.LOOP_FORWARD)
