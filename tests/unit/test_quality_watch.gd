extends GutTest
## Auto graphics: steps down on slow frames, never up, and offers Simple board once.


func _feed(w: QualityWatch, ms: float, seconds: float) -> Array[String]:
	var out: Array[String] = []
	var t: float = 0.0
	while t < seconds:
		var r: String = w.record(ms / 1000.0)
		if r != "":
			out.append(r)
		t += ms / 1000.0
	return out


func test_smooth_frames_keep_the_level() -> void:
	var w: QualityWatch = QualityWatch.new()
	assert_eq(_feed(w, 16.0, 20.0), [] as Array[String])
	assert_eq(w.level, Quality.Level.HIGH)


func test_warmup_frames_are_ignored() -> void:
	var w: QualityWatch = QualityWatch.new()
	_feed(w, 200.0, 1.8)
	assert_eq(w.level, Quality.Level.HIGH)


func test_slow_frames_step_down_one_level_at_a_time() -> void:
	var w: QualityWatch = QualityWatch.new()
	var r: Array[String] = _feed(w, 25.0, 7.0)
	assert_eq(r[0], "down")
	assert_eq(w.level, Quality.Level.BALANCED)
	_feed(w, 25.0, 7.0)
	assert_eq(w.level, Quality.Level.SAVER)


func test_never_steps_up_in_a_session() -> void:
	var w: QualityWatch = QualityWatch.new(Quality.Level.BALANCED)
	_feed(w, 8.0, 30.0)
	assert_eq(w.level, Quality.Level.BALANCED)


func test_saver_offers_simple_board_once() -> void:
	var w: QualityWatch = QualityWatch.new(Quality.Level.SAVER)
	assert_eq(_feed(w, 25.0, 12.0), [] as Array[String])
	var r: Array[String] = _feed(w, 40.0, 30.0)
	assert_eq(r, ["offer"] as Array[String])
	assert_true(w.offered)
	var again: QualityWatch = QualityWatch.new(Quality.Level.SAVER, true)
	assert_eq(_feed(again, 40.0, 30.0), [] as Array[String])


func test_percentile_reads_the_slow_tail() -> void:
	var w: QualityWatch = QualityWatch.new()
	_feed(w, 10.0, 2.0)
	for i: int in 90:
		w.record(0.010)
	for i: int in 10:
		w.record(0.050)
	assert_almost_eq(w.percentile(0.9), 10.0, 0.01)
	assert_almost_eq(w.percentile(0.99), 50.0, 0.01)
