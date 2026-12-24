class_name Tokens
extends RefCounted
## Design tokens: units, spacing, type, motion and colour roles for light and dark.
## The shell sets the live mode, text scale and motion flag from the save.

## 1 dp in canvas px. The canvas is 1080 px wide and most phones are 360 dp wide.
const DP: float = 3.0
const TOUCH: float = 48.0
const SPACE: Array[float] = [4.0, 8.0, 12.0, 16.0, 24.0, 32.0]
const RADIUS_S: float = 8.0
const RADIUS_M: float = 16.0
const RADIUS_L: float = 24.0
const TEXT_SCALES: Array[float] = [1.0, 1.15, 1.3]

## Type scale in sp.
const TYPE: Dictionary = {
	"caption": 12.0,
	"body": 15.0,
	"label": 14.0,
	"title": 20.0,
	"headline": 26.0,
	"display": 40.0,
}

## Motion in seconds.
const FAST: float = 0.12
const BASE: float = 0.22
const SLOW: float = 0.4

const LIGHT: Dictionary = {
	"bg": Color("#f6f1e7"),
	"surface": Color("#ffffff"),
	"surface_alt": Color("#ece4d4"),
	"outline": Color("#d6cab6"),
	"primary": Color("#147a59"),
	"on_primary": Color("#ffffff"),
	"text": Color("#2a2622"),
	"text_muted": Color("#665d53"),
	"success": Color("#1a7440"),
	"danger": Color("#c0333b"),
	"warn": Color("#8a5600"),
	"gold": Color("#b07700"),
	"gold_ink": Color("#8a5d00"),
	"scrim": Color(0.1, 0.08, 0.05, 0.45),
}

const DARK: Dictionary = {
	"bg": Color("#161922"),
	"surface": Color("#222634"),
	"surface_alt": Color("#2d3243"),
	"outline": Color("#3d4458"),
	"primary": Color("#4fd1a5"),
	"on_primary": Color("#0e2a20"),
	"text": Color("#f2f2f5"),
	"text_muted": Color("#a9afc0"),
	"success": Color("#62d68e"),
	"danger": Color("#ff7070"),
	"warn": Color("#ffbd59"),
	"gold": Color("#ffcc4d"),
	"gold_ink": Color("#ffe08a"),
	"scrim": Color(0.0, 0.0, 0.0, 0.6),
}

static var dark: bool = true
static var text_scale: float = 1.0
static var reduce_motion: bool = false


static func dp(v: float) -> float:
	return v * DP


static func space(i: int) -> int:
	return int(SPACE[clampi(i, 0, SPACE.size() - 1)] * DP)


static func touch() -> int:
	return int(TOUCH * DP)


static func c(role: String) -> Color:
	var pal: Dictionary = DARK if dark else LIGHT
	return pal[role]


static func font(role: String) -> int:
	return int(round(float(TYPE[role]) * DP * text_scale))


## Duration of a transition. Reduce motion swaps movement for fades, and a fade needs time
## to read as calm, so short ones get longer there, never faster.
static func t(seconds: float) -> float:
	return maxf(seconds, BASE) if reduce_motion else seconds


static func luminance(col: Color) -> float:
	var ch: Array[float] = [col.r, col.g, col.b]
	var lin: Array[float] = []
	for v: float in ch:
		lin.append(v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]


static func contrast(a: Color, b: Color) -> float:
	var la: float = luminance(a)
	var lb: float = luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
