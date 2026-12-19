class_name Strings
extends RefCounted
## Every player-facing string in one place.

const APP: String = "Slip Out"
const TAGLINE: String = "Clear the tray, one piece at a time."
const PLAY: String = "Play"
const CONTINUE: String = "Continue"
const LEVELS: String = "Levels"
const SETTINGS: String = "Settings"
const BACK: String = "Back"
const HELP: String = "How to play"
const CREDITS: String = "Credits"
const NEXT: String = "Next level"
const RETRY: String = "Try again"
const REPLAY: String = "Replay"
const MAP: String = "Levels"
const QUIT_TITLE: String = "Leave Slip Out?"
const QUIT_STAY: String = "Keep playing"
const QUIT_GO: String = "Leave"
const LEVEL_TITLE: String = "%s · %d"
const LEVEL_NUMBER: String = "Level %d"
const CONTINUE_LEVEL: String = "Level %d · %s"
const CONTINUE_RUN: String = "Level %d · %d pieces left"
const CONTINUE_NEW: String = "Level %d · new"
const ALL_CLEAR: String = "All 30 cleared. Replay any level for 3 stars."
const STARS_TOTAL: String = "%d of %d stars"
const WORLD_STARS: String = "%d/%d"
const LOCKED: String = "Locked"
const LEFT: String = "%d left"
const HEARTS: String = "%d of 3 hearts"

const WORLDS: Array[String] = ["Meadow", "Harbour", "Workshop", "Dusk", "Night"]

const HINT: String = "Hint"
const HEAL: String = "Heal"
const HINT_NONE: String = "No hints left on this level."
const HEAL_NONE: String = "Heal works after a bump, once per level."
const HINT_LABEL: String = "Hint, %d left"
const HEAL_LABEL: String = "Heal, gives back one heart, %d left"

const WIN: String = "Clear!"
const WIN_PERFECT: String = "Perfect clear!"
const LOSS: String = "Out of hearts"
const LOSS_CAUSE: String = "The last piece was blocked by the one in its path. Hold a piece first to see its path."
const STAT_NO_BUMPS: String = "No bumps"
const STAT_BUMPS: String = "%d bumps"
const STAT_BUMP: String = "1 bump"
const STAT_NO_HINTS: String = "no hints"
const STAT_HINTS: String = "%d hints"
const STAT_HINT: String = "1 hint"
const WORLD_DONE: String = "%s complete!"
const STARS_RULE: String = "Stars = hearts left when the tray is clear."

const TIP_TAP: String = "Tap a piece to slide it out."
const TIP_BUMP: String = "Blocked! That cost a heart."
const TIP_HOLD: String = "Hold a piece to see its path."
const TIP_SPIN: String = "Round pieces turn when they're stuck."
const TIP_HEAL: String = "Heal gives one heart back."
const TIP_HINT: String = "The glowing piece can go."

const LIVE_SLID: String = "Slid out. %d left."
const LIVE_BUMP: String = "Blocked by the piece at row %d, column %d. %d hearts left."
const LIVE_SPIN: String = "Turned. Now points %s."
const LIVE_HINT: String = "Hint: %s"
const LIVE_HEAL: String = "Heart back. %d hearts."
const LIVE_WIN: String = "Tray clear. %d stars."
const LIVE_LOSS: String = "Out of hearts."
const LIVE_PREVIEW_CLEAR: String = "Path clear."
const LIVE_PREVIEW_BLOCKED: String = "Path blocked at row %d, column %d."

const DIR_NAMES: Array[String] = ["up", "right", "down", "left"]
const DIR_PIECES: Array[String] = ["Up-pointing", "Right-pointing", "Down-pointing", "Left-pointing"]
const PIECE: String = "%s piece, %d long, row %d, column %d, %s"
const SPIN_PIECE: String = "Round piece pointing %s, row %d, column %d, %s"
const PATH_CLEAR: String = "path clear"
const PATH_BLOCKED: String = "path blocked"

const HELP_CARDS: Array[Array] = [
	["Tap to slide", "A piece slides out the way it looks, if nothing is in its path."],
	["Blocked costs a heart", "Tap a blocked piece and it bumps. Three hearts per level. Hold a piece first to check its path for free."],
	["Round pieces turn", "Tap a stuck round piece and it turns a quarter. It slides once its path is clear."],
]
const HELP_CONTROLS: String = "Keyboard: arrows or Tab pick a piece, Enter slides it, P shows its path, H hint, E heal, Esc back."
const HELP_ACCESS: String = "Accessibility: screen reader names for every piece, keyboard play, colour-blind patterns, reduce motion, text size and left-handed buttons in Settings."

const DAILY: String = "Daily tray"
const DAILY_SUB: String = "New every day · streak %d"
const DAILY_DONE: String = "Done today · %d stars · streak %d"
const DAILY_TITLE: String = "Daily · %s"
const SHARE: String = "Copy result"
const SHARED: String = "Copied"
const SHARE_TEXT: String = "Slip Out daily %s: %d stars, streak %d"

const S_SOUND: String = "Sound"
const S_EFFECTS: String = "Effects volume"
const S_MUSIC: String = "Music volume"
const S_HAPTICS: String = "Vibration"
const S_THEME: String = "Theme"
const S_THEMES: Array[String] = ["System", "Light", "Dark"]
const S_TEXT: String = "Text size"
const S_TEXTS: Array[String] = ["Normal", "Large", "Larger"]
const S_MOTION: String = "Reduce motion"
const S_AID: String = "Colour-blind patterns"
const S_LEFT: String = "Left-handed buttons"
const S_TIPS: String = "Show tips again"
const S_TIPS_DONE: String = "Tips will show again"
const S_RESET: String = "Reset progress"
const S_RESET_SURE: String = "Tap again to erase all stars"
const S_RESET_DONE: String = "Progress erased"
const S_GRAPHICS: String = "Graphics"
const S_GRAPHICS_LEVELS: Array[String] = ["Auto", "High", "Balanced", "Saver", "Simple board"]
const S_SHAKE: String = "Screen shake"
const S_SHAKES: Array[String] = ["Off", "Low", "Full"]
const S_ON: String = "On"
const S_OFF: String = "Off"
const VERSION: String = "Slip Out %s"

const CREDIT_LINES: Array[String] = [
	"Slip Out by Nik.",
	"Made with Godot Engine (MIT licence). Copyright (c) 2014-present Godot Engine contributors, (c) 2007-2014 Juan Linietsky, Ariel Manzur.",
	"Fredoka font, SIL Open Font License 1.1. Copyright 2016 The Fredoka Project Authors.",
	"Pieces, icons, sounds and music made for this game in code.",
]
