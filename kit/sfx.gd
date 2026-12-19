extends Node
## Synthesised sound effects, the music loop and haptic patterns. All follow the saved settings.

const PLAYERS: int = 8
const MIN_GAP_MS: int = 50
const MUSIC_PATH: String = "res://data/audio/music.res"
## Major pentatonic steps in semitones, two octaves.
const PENTA: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21]
const RECIPES: Dictionary = {
	"tap": [{"wave": "sine", "from": 900.0, "to": 760.0, "length": 0.05, "gain": 0.35}],
	"slide": [
		{"wave": "triangle", "from": 523.0, "to": 523.0, "length": 0.22, "gain": 0.5, "attack": 0.003},
		{"wave": "sine", "from": 1046.0, "to": 1046.0, "length": 0.12, "gain": 0.15},
		{"wave": "noise", "to": 2400.0, "length": 0.12, "gain": 0.12, "start": 0.02},
	],
	"bump": [
		{"wave": "sine", "from": 190.0, "to": 120.0, "length": 0.2, "gain": 0.7, "attack": 0.002},
		{"wave": "noise", "to": 500.0, "length": 0.09, "gain": 0.35},
	],
	"spin": [
		{"wave": "triangle", "from": 600.0, "to": 900.0, "length": 0.12, "gain": 0.35},
		{"wave": "noise", "to": 3000.0, "length": 0.08, "gain": 0.1},
	],
	"hint": [
		{"wave": "sine", "from": 880.0, "to": 880.0, "length": 0.2, "gain": 0.3},
		{"wave": "sine", "from": 1320.0, "to": 1320.0, "length": 0.25, "gain": 0.25, "start": 0.08},
	],
	"heal": [
		{"wave": "triangle", "from": 440.0, "to": 660.0, "length": 0.18, "gain": 0.4},
		{"wave": "sine", "from": 660.0, "to": 880.0, "length": 0.2, "gain": 0.3, "start": 0.1},
	],
	"star": [
		{"wave": "triangle", "from": 784.0, "to": 784.0, "length": 0.25, "gain": 0.45},
		{"wave": "sine", "from": 1568.0, "to": 1568.0, "length": 0.18, "gain": 0.18},
	],
	"win": [
		{"wave": "triangle", "from": 523.0, "to": 523.0, "length": 0.3, "gain": 0.35},
		{"wave": "triangle", "from": 659.0, "to": 659.0, "length": 0.3, "gain": 0.35, "start": 0.1},
		{"wave": "triangle", "from": 784.0, "to": 784.0, "length": 0.5, "gain": 0.35, "start": 0.2},
		{"wave": "sine", "from": 1046.0, "to": 1046.0, "length": 0.6, "gain": 0.25, "start": 0.3},
	],
	"lose": [
		{"wave": "triangle", "from": 392.0, "to": 370.0, "length": 0.3, "gain": 0.4},
		{"wave": "triangle", "from": 330.0, "to": 300.0, "length": 0.5, "gain": 0.4, "start": 0.22},
	],
	"unlock": [
		{"wave": "sine", "from": 660.0, "to": 990.0, "length": 0.14, "gain": 0.35},
		{"wave": "noise", "to": 4000.0, "length": 0.06, "gain": 0.08},
	],
	"sheet": [{"wave": "noise", "to": 900.0, "length": 0.14, "gain": 0.18, "attack": 0.04}],
	"soft": [{"wave": "sine", "from": 330.0, "to": 300.0, "length": 0.08, "gain": 0.3}],
	"knock": [
		{"wave": "sine", "from": 240.0, "to": 150.0, "length": 0.09, "gain": 0.45, "attack": 0.001},
		{"wave": "noise", "to": 1400.0, "length": 0.04, "gain": 0.2},
	],
}
## Haptic patterns: list of [delay seconds, milliseconds, amplitude 0..1]. Crisp clicks,
## strength by importance, never longer than MAX_PULSE_MS per pulse.
const HAPTICS: Dictionary = {
	"tick": [[0.0, 12, 0.35]],
	"select": [[0.0, 15, 0.5]],
	"thud": [[0.0, 25, 0.8]],
	"success": [[0.0, 12, 0.5], [0.07, 12, 0.5], [0.14, 12, 0.5]],
	"error": [[0.0, 20, 0.7], [0.09, 20, 0.7]],
	"double": [[0.0, 20, 0.7], [0.09, 20, 0.7]],
}
const MAX_PULSE_MS: int = 30
const PITCH_JITTER: float = 0.03
const DUCK: float = 0.7

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _next: int = 0
var _last_ms: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	for key: String in RECIPES:
		_streams[key] = SfxSynth.to_stream(SfxSynth.render(RECIPES[key], key.hash()))
	for i: int in PLAYERS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	if ResourceLoader.exists(MUSIC_PATH):
		_music.stream = load(MUSIC_PATH)
	apply_settings()


func _exit_tree() -> void:
	_music.stop()
	_music.stream = null


func apply_settings() -> void:
	var sfx_db: float = linear_to_db(maxf(float(Save.get_value("sfx_volume", 0.8)), 0.001)) - 4.0
	for p: AudioStreamPlayer in _players:
		p.volume_db = sfx_db
	var vol: float = float(Save.get_value("music_volume", 0.5))
	_music.volume_db = linear_to_db(maxf(vol, 0.001)) - 10.0
	var want: bool = Save.sound_on() and vol > 0.01 and _music.stream != null and DisplayServer.get_name() != "headless"
	if want and not _music.playing:
		_music.play()
	elif not want and _music.playing:
		_music.stop()


func play(name: String, pitch: float = 1.0) -> void:
	if not Save.sound_on() or not _streams.has(name):
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last_ms.get(name, -1000)) < MIN_GAP_MS:
		return
	_last_ms[name] = now
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = pitch * _rng.randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER)
	p.play()


## Slide note: steps up the pentatonic scale, wrapping after two octaves.
func note(step: int) -> void:
	play("slide", pitch_for(step))


static func pitch_for(step: int) -> float:
	return pow(2.0, PENTA[posmod(step, PENTA.size())] / 12.0)


func haptic(pattern: String) -> void:
	if not Save.haptics_on() or not HAPTICS.has(pattern):
		return
	for pulse: Array in HAPTICS[pattern]:
		var delay: float = float(pulse[0])
		var ms: int = mini(int(pulse[1]), MAX_PULSE_MS)
		var amp: float = float(pulse[2])
		if delay <= 0.0:
			Input.vibrate_handheld(ms, amp)
		else:
			get_tree().create_timer(delay).timeout.connect(func() -> void: Input.vibrate_handheld(ms, amp))


## Lowers the music by 30% for a moment, for celebrations.
func duck(seconds: float) -> void:
	if not _music.playing:
		return
	var base: float = _music.volume_db
	var tw: Tween = create_tween()
	tw.tween_property(_music, "volume_db", base + linear_to_db(DUCK), 0.12)
	tw.tween_interval(seconds)
	tw.tween_property(_music, "volume_db", base, 0.4)


## Kept for older callers: one short pulse.
func buzz(ms: int = 25) -> void:
	if Save.haptics_on():
		Input.vibrate_handheld(mini(ms, MAX_PULSE_MS))
