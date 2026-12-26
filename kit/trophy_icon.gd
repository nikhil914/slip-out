class_name TrophyIcon
extends TextureRect
## Picture of a trophy, one per kind of trophy. Faded until the trophy is earned.

const SIZE_DP: float = 40.0
const FADED: float = 0.35
## Trophy stat -> picture in art/.
const PICTURES: Dictionary = {
	"slid": "slide",
	"cleared": "levels",
	"perfect": "perfect",
	"clean": "perfect",
	"big_clean": "perfect",
	"best_flow": "perfect",
	"spins": "spin",
	"days": "daily",
	"best_streak": "daily",
	"worlds": "worlds",
	"endless": "endless",
	"months": "month",
}


static func path_for(stat: String) -> String:
	return "res://art/trophy-%s.png" % PICTURES[stat]


static func make(stat: String, done: bool) -> TrophyIcon:
	var t: TrophyIcon = TrophyIcon.new()
	t.texture = load(path_for(stat))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2.ONE * Tokens.dp(SIZE_DP)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate.a = 1.0 if done else FADED
	return t
