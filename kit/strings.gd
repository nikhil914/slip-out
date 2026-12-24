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
const PRIVACY: String = "Privacy policy"
const PRIVACY_URL: String = "https://nikhil914.github.io/slip-out/privacy/"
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
const ALL_CLEAR: String = "All %d cleared. Replay any level for 3 stars."
const STARS_TOTAL: String = "%d of %d stars"
const WORLD_STARS: String = "%d/%d"
const LOCKED: String = "Locked"
const LEFT: String = "%d left"
const LEFT_WIDEST: String = "%s left"
const HEARTS: String = "%d of %d hearts"

const WORLDS: Array[String] = [
	"Meadow", "Harbour", "Workshop", "Dusk", "Night",
	"Orchard", "Lagoon", "Bakery", "Sunset", "Comet",
	"Garden", "Lighthouse", "Library", "Canyon", "Aurora",
	"Forest", "Island", "Market", "Lantern", "Summit",
	"Valley", "Reef", "Attic", "Ember", "Moonrise",
]
const HARD: String = "Hard"
const HARD_TITLE: String = "%s · Hard"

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
const TIP_TAP_TWICE: String = "Tap a piece to pick it. Tap it again to slide it out."
const TIP_HOLD: String = "Hold a piece to see its path."
const TIP_SPIN: String = "Round pieces turn when they're stuck."
const TIP_HEAL: String = "Heal gives one heart back."
const TIP_HINT: String = "The glowing piece can go."
const TIP_EXTRA_HEART: String = "One heart more on this try."
const HEAL_ENDLESS: String = "No heal in an endless run."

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
const SHARE_TEXT: String = "Slip Out daily %s\n%s · %s\nStreak %d"
const SHARE_STAR: String = "★"
const SHARE_EMPTY: String = "☆"
const DAILY_STREAK: String = "Streak %d · %d freezes"
const DAILY_DONE_STREAK: String = "Done today · %d stars · streak %d"
const WEEKEND: String = "Weekend tray"
const CALENDAR: String = "Calendar"
const CALENDAR_HELP: String = "Fill every day for the month's trophy. A missed day can be caught up until the month ends. It doesn't change your streak."
const CALENDAR_COUNT: String = "%d of %d days"
const CALENDAR_FULL: String = "%s complete!"
const CATCH_UP_TITLE: String = "Catch up · %s"
const MONTH_TITLE: String = "%s %d"
const MONTH_BACK: String = "Previous month"
const MONTH_NEXT: String = "Next month"
const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const WEEKDAYS: Array[String] = ["M", "T", "W", "T", "F", "S", "S"]
const DAY_CLEARED: String = "%s, %d of 3 stars"
const DAY_TODAY: String = "%s, today, not played"
const DAY_MISSED: String = "%s, not played"
const DAY_AHEAD: String = "%s, not open yet"
const PRACTICE_TITLE: String = "Practice · %s"
const ENDLESS: String = "Endless tray"
const ENDLESS_SUB: String = "One run, growing boards"
const ENDLESS_SUB_BEST: String = "Best run: %d boards"
const ENDLESS_SUB_RUN: String = "Board %d · %d hearts · best %d"
const ENDLESS_TITLE: String = "Endless · board %d"
const ENDLESS_OPEN: String = "Endless tray unlocked"
const ENDLESS_CLEAR: String = "Board %d clear!"
const ENDLESS_OVER: String = "Run over"
const ENDLESS_SCORE: String = "Boards cleared: %d"
const ENDLESS_BEST: String = "Best run: %d"
const ENDLESS_NEW_BEST: String = "New best run: %d"
const ENDLESS_HEART: String = "One heart back"
const ENDLESS_HEARTS: String = "Hearts left: %d"
const ENDLESS_RULE: String = "Hearts carry over. One comes back every 3 boards."
const ENDLESS_NEXT: String = "Next board"
const ENDLESS_AGAIN: String = "New run"
const ENDLESS_STOP: String = "Stop for now"

const WELCOME: String = "Welcome back! Today's tray is ready."
const FREEZE_KEPT: String = "Your streak was kept with a freeze."
const FREEZE_KEPT_N: String = "Your streak was kept with %d freezes."
const FREEZE_WILL: String = "Clear it and a freeze keeps your streak."

const GOALS_TITLE: String = "Today's goals"
const GOALS_SUB: String = "%d of 3 done"
const GOALS_DONE_SUB: String = "All done for today"
const GOALS_HELP: String = "New goals every day. Finish all three for a look point. Unfinished goals simply end at midnight."
const GOAL_ROW: String = "%s · %d/%d"
const SWAP: String = "Swap"
const SWAP_USED: String = "Today's swap is used."
const GOALS: Dictionary = {
	"levels3": "Clear 3 levels",
	"clean1": "Clear a board with no bumps",
	"slide40": "Slide out 40 pieces",
	"perfect2": "Get 3 stars on 2 boards",
	"daily1": "Clear today's daily tray",
	"nohint2": "Clear 2 boards without a hint",
	"combo8": "Slide 8 pieces in a row with no bump",
	"spin5": "Turn round pieces 5 times",
}

const LOOKS: String = "Looks"
const LOOKS_HELP: String = "Earned by playing. Piece colours stay the same in every look."
const LOOK_KINDS: Dictionary = {"wood": "Wood", "felt": "Felt", "frame": "Frame"}
const LOOK_NAMES: Dictionary = {
	"maple": "Maple",
	"walnut": "Walnut",
	"cherry": "Cherry",
	"painted": "Painted",
	"world": "World felt",
	"charcoal": "Charcoal felt",
	"plain": "Plain frame",
	"brass": "Brass corners",
}
const LOOK_FREE: String = "Starter look"
const LOOK_NEED_STARS: String = "Earn %d stars (%d/%d)"
const LOOK_NEED_WORLD: String = "Clear every level in %s"
const LOOK_NEED_GOALS: String = "Finish all daily goals on %d days (%d/%d)"
const LOOK_NEED_DAYS: String = "Clear %d daily trays (%d/%d)"
const LOOK_USE: String = "Use"
const LOOK_IN_USE: String = "In use"
const LOOK_LOCKED: String = "%s, locked, %s"

const TROPHIES_TITLE: String = "Trophies"
const STATS_TITLE: String = "Your play"
const TROPHY_ROW: String = "%d/%d"
const TROPHY_DONE: String = "Done"
const TROPHIES: Dictionary = {
	"slide100": ["First hundred", "Slide out 100 pieces"],
	"slide1000": ["Busy hands", "Slide out 1,000 pieces"],
	"slide5000": ["Tray master", "Slide out 5,000 pieces"],
	"levels10": ["Getting going", "Clear 10 levels"],
	"levels30": ["On a roll", "Clear 30 levels"],
	"perfect10": ["Careful", "Get 3 stars on 10 levels"],
	"perfect30": ["Flawless", "Get 3 stars on 30 levels"],
	"clean5": ["Clean sweep", "Clear 5 boards with no bumps"],
	"clean25": ["Steady eye", "Clear 25 boards with no bumps"],
	"spin50": ["Round and round", "Turn round pieces 50 times"],
	"daily7": ["Week of trays", "Clear 7 daily trays"],
	"daily30": ["Month of trays", "Clear 30 daily trays"],
	"streak7": ["Seven in a row", "Reach a 7-day streak"],
	"worlds": ["World tour", "Clear every level in 5 worlds"],
	"big_clean": ["Big and clean", "Clear a 10 by 12 board with no bumps"],
	"levels75": ["Halfway", "Clear 75 levels"],
	"levels150": ["Every level", "Clear all 150 levels"],
	"flow200": ["Smooth hands", "Slide 200 pieces in a row with no bump"],
	"endless10": ["Long haul", "Clear 10 boards in one endless run"],
	"endless25": ["No end in sight", "Clear 25 boards in one endless run"],
	"month1": ["Full month", "Fill every day of a month"],
	"month3": ["Full season", "Fill every day of 3 months"],
}
const STAT_ROWS: Array[String] = [
	"Days played",
	"Streak",
	"Best streak",
	"Levels cleared",
	"Stars",
	"3-star levels",
	"Pieces slid",
	"Clears with no bumps",
	"Round piece turns",
	"Longest run without a bump",
	"Best endless run",
	"Favourite direction",
]
const STAT_NONE: String = "none yet"

const FLOW: String = "No-bump run: %d pieces · best %d"
const FLOW_NEW: String = "New best no-bump run: %d pieces"
const GOAL_DONE: String = "Goal done: %s"
const GOALS_ALL: String = "All three goals done. One look point earned."
const NEW_LOOK: String = "New look: %s"
const NEW_TROPHY: String = "Trophy: %s"
const FIRST_WIN_NEXT: Array[String] = ["Daily tray unlocked", "Daily goals and board looks unlocked"]
const NEXT_LOOK: String = "Next look: %s"
const SIMPLE_OFFER: String = "Switch to Simple board?"
const SIMPLE_OFFER_SUB: String = "The 3D board is running slowly on this phone. Simple board is the flat board and plays the same. You can change it any time in Settings, Graphics."
const SIMPLE_YES: String = "Use Simple board"
const SIMPLE_NO: String = "Keep the 3D board"
const TIP_STUCK: String = "Want a hint? Tap Hint and the glowing piece can go."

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
const S_TWICE: String = "Tap twice to slide"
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
