extends SceneTree
## Writes res://data/levels.tres. Run: godot --headless --path apps/slip_out -s res://tools/make_levels.gd

const COUNT: int = 30


func _init() -> void:
	var set: SlipLevelSet = SlipLevelSet.new()
	for i: int in COUNT:
		var l: SlipLevel = SlipLevel.new()
		l.width = mini(5 + i / 5, 10)
		l.height = mini(l.width + 1 + i / 8, 12)
		l.fill = minf(0.62 + 0.01 * i, 0.9)
		if i < 4:
			l.length_weights = PackedFloat32Array([1.0, 0.0, 0.0])
		elif i < 10:
			l.length_weights = PackedFloat32Array([1.0, 1.0, 0.0])
		else:
			l.length_weights = PackedFloat32Array([1.0, 1.2, 0.6])
		l.spins = (1 + i / 10) if i >= 12 and i % 3 == 0 else 0
		l.hints = 1 + i / 10
		l.refunds = 1
		l.seed = 7001 + i * 131
		set.levels.append(l)
	print("saved %d levels, err %d" % [set.levels.size(), ResourceSaver.save(set, "res://data/levels.tres")])
	quit()
