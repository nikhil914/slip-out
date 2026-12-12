extends Shell

var levels: SlipLevelSet = load("res://data/levels.tres")


func app_title() -> String:
	return "Slip Out"


func tagline() -> String:
	return "Tap a bar to slide it off the board. Mind what is in the way."


func accent() -> Color:
	return Color("#4fd1a5")


func level_count() -> int:
	return levels.levels.size()


func make_game(level: int) -> Control:
	var lvl: SlipLevel = levels.levels[level]
	var view: SlipView = SlipView.new()
	view.setup(lvl, levels)
	return view
