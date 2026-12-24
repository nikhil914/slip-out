extends Shell

var levels: SlipLevelSet = load("res://data/levels.tres")


func level_count() -> int:
	return levels.levels.size()


func is_hard(level: int) -> bool:
	return levels.levels[level].hard


func make_game(game_key: String, actions: Array[int]) -> Control:
	var view: SlipView = SlipView.new()
	view.setup(_level_for(game_key), levels.attempts_per_cell, _world_for(game_key), _index_for(game_key), actions)
	return view


func run_left(game_key: String, actions: Array[int]) -> int:
	var board: SlipBoard = SlipGenerator.generate(_level_for(game_key), levels.attempts_per_cell)
	return SlipRun.replay(board, actions).bars.size()


func world_colour(world: int) -> Color:
	return BoardPalette.felt(world).darkened(0.25) if not Tokens.dark else BoardPalette.felt(world).lightened(0.3)


func help_picture(i: int) -> Control:
	if i < 0 and Quality.current() != Quality.Level.SIMPLE:
		return Hero3D.make(Vector2(Tokens.dp(220), Tokens.dp(100)))
	return HelpPicture.make(i, Vector2(Tokens.dp(220), Tokens.dp(110 if i >= 0 else 150)))


func _level_for(game_key: String) -> SlipLevel:
	if _is_dated(game_key):
		return SlipDaily.level_for(game_key.substr(1))
	if game_key.begins_with("E"):
		return SlipEndless.level_for(game_key)
	var level: SlipLevel = levels.levels[clampi(int(game_key.substr(1)), 0, levels.levels.size() - 1)]
	if Engage.extra_heart(game_key):
		level = level.duplicate()
		level.hearts += 1
	return level


## Daily, catch-up and practice trays are built from their date.
func _is_dated(game_key: String) -> bool:
	return game_key.left(1) in ["D", "C", "P"]


func _index_for(game_key: String) -> int:
	return int(game_key.substr(1)) if game_key.begins_with("L") else -1


func _world_for(game_key: String) -> int:
	if game_key.begins_with("E"):
		return int(SlipEndless.parse(game_key).get("board", 0)) / SlipEndless.HEART_EVERY
	if _is_dated(game_key):
		return SlipDaily.day_number(game_key.substr(1)) % Strings.WORLDS.size()
	return SlipWorlds.of(_index_for(game_key))
