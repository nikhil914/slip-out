class_name ResultPicture
extends TextureRect
## Picture at the top of an end-of-board sheet: perfect, clear, daily or loss.


static func kind_for(won: bool, stars: int, daily: bool) -> String:
	if not won:
		return "loss"
	if daily:
		return "daily"
	return "perfect" if stars >= 3 else "clear"


static func make(kind: String) -> ResultPicture:
	var p: ResultPicture = ResultPicture.new()
	p.texture = load("res://art/result-%s.png" % kind)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.custom_minimum_size.y = Tokens.dp(92)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p
