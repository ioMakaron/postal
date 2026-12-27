extends RefCounted
## Short non-musical procedural textures generated once, never in the mix callback.
const RATE := 16000
static var _clips := {}

static func loop(kind: String) -> AudioStreamWAV:
	if _clips.has(kind):
		return _clips[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var count := RATE * (12 if kind == "birds" else 5)
	var raw := PackedByteArray()
	raw.resize(count * 2)
	var low := 0.0
	var mid := 0.0
	var drop := 0.0
	var angle := 0.0
	for i in count:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		low += 0.026 * (noise - low)
		mid += 0.28 * (noise - mid)
		var sample := 0.0
		match kind:
			"wind":
				sample = (low * 2.4 + mid * 0.24) * (0.68 + 0.23 * sin(3.3*t) + 0.09 * sin(7.0*t))
			"water":
				sample = (mid - low + 0.13 * noise) * (0.53 + 0.12*sin(t*11.3))
			"rain":
				if noise > 0.997:
					drop = 0.44
				drop *= 0.995
				sample = (noise + mid) * (0.13 + drop)
			"birds":
				# Two distant calls separated by a long quiet interval.
				var local := t - (7.75 if t > 6.0 else 0.85)
				if local >= 0.0 and local < 0.72:
					var u := fmod(local,0.24) / 0.24
					var hz := (2280.0 if t > 6.0 else 3100.0) + 500.0*sin(u*4.0) - 430.0*local
					angle += TAU * hz / RATE
					sample = sin(angle) * sin(u*PI) * sin(u*PI) * 0.22
		var envelope := minf(1.0, minf(i,count-i-1) / 330.0)
		raw.encode_s16(i*2, roundi(clampf(sample*envelope,-0.95,0.95)*32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	stream.data = raw
	_clips[kind] = stream
	return stream
