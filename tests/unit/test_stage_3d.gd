extends GutTest
## The 3D board: meshes, mapping between screen and cells, occlusion and budgets.

var levels: SlipLevelSet = load("res://data/levels.tres")
var _saved: Dictionary


func before_each() -> void:
	_saved = Save.data.duplicate(true)
	Save.data = Save.defaults()


func after_each() -> void:
	Save.data = _saved


func _view(level: int, stage_3d: bool = true) -> SlipView:
	Save.data["graphics"] = 1 if stage_3d else Quality.SETTING_SIMPLE
	var v: SlipView = SlipView.new()
	v.setup(levels.levels[level], levels.attempts_per_cell, SlipWorlds.of(level), level, [])
	v.size = Vector2(1000, 1500)
	add_child_autofree(v)
	await wait_process_frames(3)
	return v


func test_meshes_have_normals_and_stay_small() -> void:
	for detail: int in 3:
		for m: Mesh in [MeshKit.bar(Vector3(0.86, 0.3, 0.86), detail), MeshKit.puck(0.38, 0.24, detail)]:
			var arr: Array = m.surface_get_arrays(0)
			assert_not_null(arr[Mesh.ARRAY_NORMAL])
			assert_eq((arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).size(), (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			assert_lt(MeshKit.triangles(m), 400)
	assert_lt(MeshKit.triangles(MeshKit.dome(0)), 90)
	assert_lt(MeshKit.triangles(MeshKit.chevron()), 60)
	assert_lt(MeshKit.triangles(MeshKit.turn_arrow()), 200)


func test_lower_detail_means_fewer_triangles() -> void:
	var before: int = 100000
	for detail: int in 3:
		var n: int = MeshKit.triangles(MeshKit.bar(Vector3(0.86, 0.3, 0.86), detail))
		assert_lt(n, before)
		before = n


func test_toy_shading_is_dark_at_the_foot_and_bright_on_the_edge() -> void:
	for detail: int in 3:
		var arr: Array = MeshKit.bar(Vector3(0.86, 0.3, 0.86), detail).surface_get_arrays(0)
		var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		for i: int in pts.size():
			if pts[i].y > 0.149:
				assert_gt(cols[i].r, 0.9)
			elif pts[i].y < -0.149:
				assert_lt(cols[i].r, 0.6)


func test_bars_fit_their_size() -> void:
	for detail: int in 3:
		var box: AABB = MeshKit.bar(Vector3(1.86, 0.3, 0.86), detail).get_aabb()
		assert_almost_eq(box.size.x, 1.86, 0.01)
		assert_almost_eq(box.size.y, 0.3, 0.01)
		assert_almost_eq(box.size.z, 0.86, 0.01)


func test_rounded_box_fits_its_size() -> void:
	var m: Mesh = MeshKit.rounded_box(Vector3(2.0, 0.3, 0.8), 0.1, 2)
	var aabb: AABB = m.get_aabb()
	assert_almost_eq(aabb.size.x, 2.0, 0.01)
	assert_almost_eq(aabb.size.y, 0.3, 0.01)
	assert_almost_eq(aabb.size.z, 0.8, 0.01)


func test_view_uses_3d_unless_simple_board() -> void:
	var v: SlipView = await _view(0)
	assert_true(v.stage.is_3d())
	var v2: SlipView = await _view(0, false)
	assert_false(v2.stage.is_3d())


func test_cells_round_trip_and_stay_inside_the_board() -> void:
	for level: int in [0, 12, 29]:
		var v: SlipView = await _view(level)
		var st: SlipStage = v.stage
		var area: Rect2 = st.board_rect().grow(1.0)
		for y: int in v.board.h:
			for x: int in v.board.w:
				var r: Rect2 = st.cell_rect(Vector2i(x, y))
				assert_true(area.encloses(r), "cell %d,%d inside" % [x, y])
				var back: Vector2 = st.to_cell(r.get_center())
				assert_eq(Vector2i(back.floor()), Vector2i(x, y), "round trip %d,%d" % [x, y])
				if x + 1 < v.board.w:
					assert_false(r.grow(-0.5).intersects(st.cell_rect(Vector2i(x + 1, y)).grow(-0.5)))
				if y + 1 < v.board.h:
					assert_false(r.grow(-0.5).intersects(st.cell_rect(Vector2i(x, y + 1)).grow(-0.5)))


func test_pieces_keep_the_same_order_as_the_flat_board() -> void:
	var flat: SlipView = await _view(12, false)
	var deep: SlipView = await _view(12)
	for i: int in flat.board.bars.size():
		for j: int in flat.board.bars.size():
			var a2: Vector2 = flat.stage.piece_rect(flat.board.bars[i]).get_center()
			var b2: Vector2 = flat.stage.piece_rect(flat.board.bars[j]).get_center()
			var a3: Vector2 = deep.stage.piece_rect(deep.board.bars[i]).get_center()
			var b3: Vector2 = deep.stage.piece_rect(deep.board.bars[j]).get_center()
			if absf(a2.x - b2.x) > 1.0:
				assert_eq(a2.x < b2.x, a3.x < b3.x)
			if absf(a2.y - b2.y) > 1.0:
				assert_eq(a2.y < b2.y, a3.y < b3.y)


func test_a_piece_never_hides_the_cell_behind_it() -> void:
	var v: SlipView = await _view(29)
	var st: SlipStage3D = v.stage
	for y: int in v.board.h - 1:
		for x: int in v.board.w:
			var top: Vector2 = st.project(Vector3(x + 0.5 - v.board.w * 0.5, SlipStage3D.PIECE_H, y + 0.5 - v.board.h * 0.5))
			var front: SlipBar = SlipBar.new(Vector2i(x, y + 1), 1, 1)
			assert_false(st.piece_rect(front).has_point(top), "cell %d,%d" % [x, y])


func test_busiest_board_stays_in_budget() -> void:
	var v: SlipView = await _view(29)
	var st: SlipStage3D = v.stage
	assert_eq(v.board.w * v.board.h, 120)
	assert_lte(st.node_count(), 70)
	assert_lte(st.material_count(), 8)


func test_switching_to_simple_board_keeps_the_game() -> void:
	var v: SlipView = await _view(12)
	v.call("_tap", v.board.free_bar())
	var bars: int = v.board.bars.size()
	var acts: Array[int] = v.actions.duplicate()
	v.set_stage(SlipStage2D.new(v))
	await wait_process_frames(2)
	assert_false(v.stage.is_3d())
	v.set_stage(SlipStage3D.new(v, Quality.Level.BALANCED))
	await wait_process_frames(2)
	assert_true(v.stage.is_3d())
	assert_eq(v.board.bars.size(), bars)
	assert_eq(v.actions, acts)
	var access: Control = v.get("_access")
	assert_eq(access.get_child_count(), bars)


func test_taps_on_3d_pieces_hit_the_right_piece() -> void:
	var v: SlipView = await _view(12)
	for i: int in v.board.bars.size():
		var bar: SlipBar = v.board.bars[i]
		var r: Rect2 = v.stage.cell_rect(bar.head)
		assert_eq(v.call("_piece_at", r.get_center()), i)


func test_quality_levels_map_from_the_setting() -> void:
	assert_eq(Quality.level_for(0, 1), Quality.Level.BALANCED)
	assert_eq(Quality.level_for(1, 2), Quality.Level.HIGH)
	assert_eq(Quality.level_for(4, 0), Quality.Level.SIMPLE)
	assert_false(Quality.msaa(Quality.Level.SAVER))
	assert_lt(Quality.render_scale(Quality.Level.SAVER), Quality.render_scale(Quality.Level.HIGH))


func test_lights_keep_tops_close_to_their_palette_colour() -> void:
	var before: bool = Tokens.dark
	for dark: bool in [false, true]:
		Tokens.dark = dark
		for with_fill: bool in [false, true]:
			var sum: float = BoardPalette.ambient_energy(with_fill)
			sum += BoardPalette.sun_energy() * sin(deg_to_rad(-BoardPalette.SUN_TURN.x))
			if with_fill:
				sum += BoardPalette.fill_energy() * sin(deg_to_rad(-BoardPalette.FILL_TURN.x))
			assert_between(sum * MeshKit.SHADE_TOP, 0.92, 1.1, "dark %s, fill %s" % [dark, with_fill])
	Tokens.dark = before


func test_saver_drops_the_second_light() -> void:
	assert_true(Quality.fill_light(Quality.Level.HIGH))
	assert_true(Quality.fill_light(Quality.Level.BALANCED))
	assert_false(Quality.fill_light(Quality.Level.SAVER))


func _bump(v: SlipView) -> SlipBar:
	for i: int in v.board.bars.size():
		var at: int = SlipDescribe.blocker(v.board, i)
		if at >= 0 and not v.board.bars[i].spin:
			var blocker: SlipBar = v.board.bars[at]
			v.call("_tap", i)
			return blocker
	return null


func test_bump_lands_after_the_lunge_and_marks_the_blocker() -> void:
	Tokens.reduce_motion = false
	var v: SlipView = await _view(12)
	var blocker: SlipBar = _bump(v)
	assert_not_null(blocker)
	assert_true((v.get("_shaken") as Dictionary).has(blocker))
	assert_gt(float(v.get("_contact_t")), 0.0)
	assert_eq((v.stage as SlipStage3D).live_particles(), 0)
	v.call("_process", BarMotion.CONTACT + 0.001)
	assert_lt(float(v.get("_contact_t")), 0.0)
	assert_gt((v.stage as SlipStage3D).live_particles(), 0)
	assert_true((v.get("_clock") as EffectsClock).is_stopped())


func test_reduce_motion_bump_is_still() -> void:
	Save.data["reduce_motion"] = 1
	Tokens.reduce_motion = true
	var v: SlipView = await _view(12)
	assert_not_null(_bump(v))
	assert_lt(float(v.get("_contact_t")), 0.0)
	assert_eq((v.stage as SlipStage3D).live_particles(), 0)
	assert_false((v.get("_clock") as EffectsClock).is_stopped())
	Tokens.reduce_motion = false


func test_particles_never_outgrow_the_pool() -> void:
	Tokens.reduce_motion = false
	var v: SlipView = await _view(12)
	var st: SlipStage3D = v.stage
	for k: int in 12:
		st.call("_celebrate")
	assert_lte(st.live_particles(), SlipStage3D.MAX_PARTICLES)
	var before: int = st.node_count()
	st.tick(0.016)
	assert_eq(st.node_count(), before)


func test_tray_fills_the_width_and_stays_on_the_screen() -> void:
	for level: int in [0, 12, 29]:
		for simple: bool in [false, true]:
			var v: SlipView = await _view(level, not simple)
			v.size = Vector2(984, 2200)
			await wait_process_frames(3)
			var area: Vector2 = v.stage.size
			var r: Rect2 = v.stage.frame_rect()
			assert_gt(r.size.x / area.x, 0.93)
			assert_true(Rect2(Vector2.ZERO, area).encloses(r))
