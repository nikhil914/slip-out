extends GutTest


func test_slide_ends_off_board_and_faded() -> void:
	for reduce: bool in [false, true]:
		var t: float = BarMotion.slide_time(reduce)
		assert_almost_eq(BarMotion.slide_offset(t, 5.0, reduce), 5.0, 0.001)
		assert_almost_eq(BarMotion.slide_alpha(t, reduce), 0.0, 0.001)
		assert_almost_eq(BarMotion.slide_alpha(0.0, reduce), 1.0, 0.001)


func test_slide_pulls_back_first_unless_reduced() -> void:
	assert_lt(BarMotion.slide_offset(BarMotion.ANTICIPATE, 5.0, false), 0.0)
	assert_gte(BarMotion.slide_offset(0.03, 5.0, true), 0.0)
	assert_eq(BarMotion.slide_stretch(0.1, true), 1.0)


func test_reduced_motion_is_shorter() -> void:
	assert_lt(BarMotion.slide_time(true), BarMotion.slide_time(false))


func test_bump_lunges_then_rests() -> void:
	assert_eq(BarMotion.bump_offset(0.0, 2, false), 0.0)
	assert_gt(BarMotion.bump_offset(BarMotion.BUMP * 0.3, 2, false), 0.0)
	assert_eq(BarMotion.bump_offset(BarMotion.BUMP, 2, false), 0.0)
	var peak: float = 0.0
	for k: int in 60:
		peak = maxf(peak, BarMotion.bump_offset(BarMotion.BUMP * k / 60.0, 9, false))
	assert_lte(peak, BarMotion.BUMP_MAX + 0.001)


func test_lunge_is_clamped() -> void:
	assert_eq(BarMotion.lunge(0), BarMotion.BUMP_MIN)
	assert_eq(BarMotion.lunge(5), BarMotion.BUMP_MAX)


func test_shake_and_spin_settle() -> void:
	assert_eq(BarMotion.shake(BarMotion.SHAKE, false), 0.0)
	assert_eq(BarMotion.shake(0.1, true), 0.0)
	assert_almost_eq(BarMotion.spin_angle(BarMotion.SPIN, false), 0.0, 0.001)
	assert_almost_eq(BarMotion.spin_angle(0.0, false), -PI * 0.5, 0.001)


func test_pop_in_finishes_for_every_cell() -> void:
	for x: int in 12:
		for y: int in 14:
			assert_almost_eq(BarMotion.pop_scale(BarMotion.pop_done_time(), BarMotion.pop_delay(Vector2i(x, y)), false), 1.0, 0.001)
	assert_eq(BarMotion.pop_scale(0.0, 0.0, true), 1.0)


func test_blink_is_brief() -> void:
	var closed: int = 0
	for k: int in 1000:
		if BarMotion.blink(k * 0.01, 3) > 0.0:
			closed += 1
	assert_gt(closed, 0)
	assert_lt(closed, 100)


func test_hearts_pulse_once_after_the_crack() -> void:
	assert_eq(BarMotion.row_pulse(0.0, false), 1.0)
	var mid: float = BarMotion.PULSE_DELAY + BarMotion.PULSE * 0.5
	assert_almost_eq(BarMotion.row_pulse(mid, false), 1.0 + BarMotion.PULSE_AMP, 0.001)
	assert_eq(BarMotion.row_pulse(BarMotion.PULSE_DELAY + BarMotion.PULSE, false), 1.0)
	assert_eq(BarMotion.row_pulse(mid, true), 1.0)


func test_heal_glow_stays_visible() -> void:
	for k: int in 100:
		var a: float = BarMotion.glow(k * 0.05, false)
		assert_gte(a, 0.55 - 0.001)
		assert_lte(a, 1.0 + 0.001)
	assert_eq(BarMotion.glow(0.3, true), 1.0)


func test_loss_dim_fades_in_and_holds() -> void:
	assert_eq(BarMotion.dim(-1.0, false), 0.0)
	assert_lt(BarMotion.dim(BarMotion.DIM * 0.5, false), BarMotion.DIM_MAX)
	assert_eq(BarMotion.dim(BarMotion.DIM * 4.0, false), BarMotion.DIM_MAX)
	assert_eq(BarMotion.dim(0.0, true), BarMotion.DIM_MAX)
