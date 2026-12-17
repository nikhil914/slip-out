extends SceneTree
## Writes res://data/audio/music.res, a calm 12 second loop made from SfxSynth layers.
## Run: godot --headless --path apps/slip_out -s res://tools/make_music.gd

const RATE: int = 16000
const BEAT: float = 0.75
const LOOP: float = 12.0
## Root notes in Hz for the four bars, and the chord tones above each root in semitones.
const BARS: Array[float] = [130.81, 110.0, 87.31, 98.0]
const CHORDS: Array[Array] = [[0, 4, 7], [0, 3, 7], [0, 4, 7], [0, 4, 7]]
## Melody in semitones above C5, one per beat; -1 is a rest.
const TUNE: Array[int] = [0, 4, 7, -1, 9, 7, 4, -1, 5, 9, 12, -1, 7, 11, 14, -1]


func _init() -> void:
	var recipe: Array = []
	for bar: int in BARS.size():
		for semi: int in CHORDS[bar]:
			var hz: float = BARS[bar] * pow(2.0, semi / 12.0)
			recipe.append({"wave": "triangle", "from": hz, "to": hz, "start": bar * BEAT * 4.0, "length": BEAT * 4.6, "attack": 0.6, "gain": 0.16})
			recipe.append({"wave": "sine", "from": hz * 2.0, "to": hz * 2.0, "start": bar * BEAT * 4.0 + 0.1, "length": BEAT * 4.2, "attack": 0.8, "gain": 0.06})
	for i: int in TUNE.size():
		if TUNE[i] < 0:
			continue
		var f: float = 523.25 * pow(2.0, TUNE[i] / 12.0)
		recipe.append({"wave": "sine", "from": f, "to": f, "start": i * BEAT, "length": 0.9, "attack": 0.01, "gain": 0.1})
		recipe.append({"wave": "triangle", "from": f * 0.5, "to": f * 0.5, "start": i * BEAT, "length": 0.5, "attack": 0.01, "gain": 0.04})
	var raw: PackedFloat32Array = SfxSynth.render(recipe, 5, RATE)
	var n: int = int(LOOP * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	out.fill(0.0)
	for i: int in raw.size():
		out[i % n] += raw[i]
	var peak: float = SfxSynth.peak(out)
	for i: int in n:
		out[i] = out[i] / maxf(peak, 0.001) * 0.7
	var stream: AudioStreamWAV = SfxSynth.to_stream(out, RATE)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = n
	DirAccess.make_dir_recursive_absolute("res://data/audio")
	print("saved music, err %d" % ResourceSaver.save(stream, "res://data/audio/music.res"))
	quit()
