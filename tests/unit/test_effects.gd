extends GutTest
## Effects clock, shake limits, reduce motion and haptic lengths.


func test_hit_stop_pauses_effects_then_resumes() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.hit_stop(0.07)
	assert_true(c.is_stopped())
	assert_eq(c.advance(0.05), 0.0)
	assert_eq(c.advance(0.05), 0.0)
	assert_false(c.is_stopped())
	assert_eq(c.advance(0.016), 0.016)


func test_hit_stop_is_capped() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.hit_stop(2.0)
	var stopped: float = 0.0
	while c.is_stopped():
		c.advance(0.01)
		stopped += 0.01
	assert_lte(stopped, EffectsClock.MAX_STOP + 0.011)


func test_shake_stays_small_and_decays() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.add_trauma(1.0)
	c.add_trauma(1.0)
	assert_eq(c.trauma, 1.0)
	for i: int in 120:
		c.advance(0.016)
		var s: Vector3 = c.shake()
		assert_lte(Vector2(s.x, s.y).length(), EffectsClock.MAX_OFFSET * 1.5)
		assert_lte(absf(s.z), EffectsClock.MAX_ROLL)
	assert_eq(c.trauma, 0.0)
	assert_eq(c.shake(), Vector3.ZERO)


func test_reduce_motion_turns_off_hit_stop_and_shake() -> void:
	var c: EffectsClock = EffectsClock.new(true, 2)
	c.hit_stop(0.08)
	c.add_trauma(1.0)
	assert_false(c.is_stopped())
	assert_eq(c.advance(0.02), 0.02)
	assert_eq(c.shake(), Vector3.ZERO)


func test_kick_pushes_one_way_and_settles() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.kick(Vector2.RIGHT)
	for i: int in 20:
		c.advance(0.016)
		var s: Vector3 = c.shake()
		assert_between(s.x, 0.0, EffectsClock.KICK)
		assert_eq(s.y, 0.0)
	assert_almost_eq(c.shake().length(), 0.0, 0.0001)
	var still: EffectsClock = EffectsClock.new(true, 2)
	still.kick(Vector2.RIGHT)
	still.advance(0.05)
	assert_eq(still.shake(), Vector3.ZERO)
	var off: EffectsClock = EffectsClock.new(false, 0)
	off.kick(Vector2.RIGHT)
	off.advance(0.05)
	assert_eq(off.shake(), Vector3.ZERO)


func test_bump_effects_follow_the_quality_ladder() -> void:
	assert_true(Quality.bump_stop(Quality.Level.HIGH))
	assert_true(Quality.bump_stop(Quality.Level.BALANCED))
	assert_false(Quality.bump_stop(Quality.Level.SAVER))
	assert_false(Quality.bump_stop(Quality.Level.SIMPLE))
	assert_true(Quality.bump_dust(Quality.Level.HIGH))
	assert_false(Quality.bump_dust(Quality.Level.BALANCED))
	assert_almost_eq(Quality.particle_share(Quality.Level.BALANCED), 0.5, 0.001)


func test_shake_setting_off_and_low() -> void:
	var off: EffectsClock = EffectsClock.new(false, 0)
	off.add_trauma(1.0)
	off.advance(0.01)
	assert_eq(off.shake(), Vector3.ZERO)
	var low: EffectsClock = EffectsClock.new(false, 1)
	var full: EffectsClock = EffectsClock.new(false, 2)
	low.add_trauma(0.8)
	full.add_trauma(0.8)
	low.advance(0.013)
	full.advance(0.013)
	assert_almost_eq(low.shake().length() * 2.0, full.shake().length(), 0.0001)


func test_reduce_motion_turns_off_idle_life() -> void:
	var before: bool = Tokens.reduce_motion
	Tokens.reduce_motion = true
	assert_false(Quality.idle_motion(Quality.Level.HIGH))
	Tokens.reduce_motion = false
	assert_true(Quality.idle_motion(Quality.Level.HIGH))
	assert_false(Quality.idle_motion(Quality.Level.SAVER))
	Tokens.reduce_motion = before


func test_haptics_are_short_named_clicks() -> void:
	for name: String in ["tick", "select", "thud", "success", "error"]:
		assert_true(Sfx.HAPTICS.has(name), name)
	for name: String in Sfx.HAPTICS:
		for pulse: Array in Sfx.HAPTICS[name]:
			assert_lte(int(pulse[1]), Sfx.MAX_PULSE_MS, name)
			assert_between(float(pulse[2]), 0.1, 1.0, name)
