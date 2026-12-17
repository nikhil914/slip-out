class_name SfxSynth
extends RefCounted
## Renders short sound effects from layered recipes, so every sound in the
## game is original and reproducible.
##
## A recipe is an Array of layers. Each layer is a Dictionary:
##   wave: "sine", "triangle", "square" or "noise"
##   from, to: start and end frequency in Hz (noise uses "to" as a low-pass cutoff)
##   start: delay in seconds, length: seconds
##   attack: seconds, gain: 0..1

const RATE: int = 22050


static func render(recipe: Array, seed_value: int = 1, rate: int = RATE) -> PackedFloat32Array:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var total: float = 0.0
	for layer: Dictionary in recipe:
		total = maxf(total, float(layer.get("start", 0.0)) + float(layer["length"]))
	var out: PackedFloat32Array = []
	out.resize(int(total * rate) + 1)
	out.fill(0.0)
	for layer: Dictionary in recipe:
		var start: int = int(float(layer.get("start", 0.0)) * rate)
		var count: int = int(float(layer["length"]) * rate)
		var attack: float = maxf(float(layer.get("attack", 0.004)), 1.0 / rate)
		var gain: float = float(layer.get("gain", 0.5))
		var f0: float = float(layer.get("from", 440.0))
		var f1: float = float(layer.get("to", f0))
		var wave: String = layer.get("wave", "sine")
		var phase: float = 0.0
		var low: float = 0.0
		var cutoff: float = clampf(TAU * f1 / rate, 0.0, 1.0)
		for i: int in count:
			var t: float = float(i) / rate
			var k: float = float(i) / maxf(count - 1, 1)
			var env: float = minf(t / attack, 1.0) * pow(1.0 - k, 2.0)
			var v: float = 0.0
			if wave == "noise":
				low += cutoff * (rng.randf_range(-1.0, 1.0) - low)
				v = low * 2.0
			else:
				phase += TAU * lerpf(f0, f1, k) / rate
				match wave:
					"square":
						v = 1.0 if sin(phase) >= 0.0 else -1.0
						v *= 0.5
					"triangle":
						v = asin(sin(phase)) * 2.0 / PI
					_:
						v = sin(phase)
			out[start + i] += v * env * gain
	for i: int in out.size():
		out[i] = clampf(out[i], -1.0, 1.0)
	return out


static func to_stream(samples: PackedFloat32Array, rate: int = RATE) -> AudioStreamWAV:
	var data: PackedByteArray = []
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		data.encode_s16(i * 2, int(round(samples[i] * 32767.0)))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream


static func peak(samples: PackedFloat32Array) -> float:
	var p: float = 0.0
	for v: float in samples:
		p = maxf(p, absf(v))
	return p
