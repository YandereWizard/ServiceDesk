extends RefCounted
## Original softphone rings, synthesized here. No sampled recording.
## Godot 4 treats a WAV loop as empty when loop_end is 0, so every stream
## sets loop_end to the last frame before LOOP_FORWARD.


const RATE := 22050


static func ids() -> PackedStringArray:
	return PackedStringArray(["softphone", "desk", "classic"])


static func label_for(id: String) -> String:
	if id == "desk":
		return "Desk phone"
	if id == "classic":
		return "Classic"
	return "Modern softphone"


static func make(id: String) -> AudioStreamWAV:
	var which := id if ids().has(id) else "softphone"
	var seconds := 2.6
	if which == "desk":
		seconds = 3.0
	elif which == "classic":
		seconds = 2.4
	var frames := int(RATE * seconds)
	var samples := PackedFloat32Array()
	samples.resize(frames)
	if which == "desk":
		samples = _pair(samples, 0.08, 0.42, 440.0, 480.0, 0.22)
		samples = _pair(samples, 0.72, 0.42, 440.0, 480.0, 0.22)
	elif which == "classic":
		samples = _pair(samples, 0.02, 0.16, 480.0, 480.0, 0.28)
		samples = _pair(samples, 0.30, 0.16, 480.0, 480.0, 0.28)
		samples = _pair(samples, 0.58, 0.16, 480.0, 480.0, 0.24)
	else:
		samples = _pair(samples, 0.02, 0.18, 523.25, 659.25, 0.34)
		samples = _pair(samples, 0.30, 0.18, 587.33, 783.99, 0.32)
		samples = _pair(samples, 0.58, 0.14, 523.25, 659.25, 0.24)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for i in frames:
		var s := int(clampf(samples[i], -1.0, 1.0) * 32000.0)
		if s < 0:
			s += 65536
		bytes[i * 2] = s & 255
		bytes[i * 2 + 1] = (s >> 8) & 255
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	wav.loop_begin = 0
	wav.loop_end = frames
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return wav


static func _pair(samples: PackedFloat32Array, start: float, dur: float, f1: float, f2: float, amp: float) -> PackedFloat32Array:
	var from := int(start * RATE)
	var count := int(dur * RATE)
	for i in count:
		var at := from + i
		if at < 0 or at >= samples.size():
			continue
		var t := float(i) / float(RATE)
		var env := _env(t, dur)
		var tone := sin(TAU * f1 * t) * 0.72 + sin(TAU * f2 * t) * 0.28
		samples[at] = samples[at] + tone * env * amp
	return samples


static func _env(t: float, dur: float) -> float:
	var attack := 0.012
	var release := 0.045
	if t < attack:
		return t / attack
	if t > dur - release:
		return clampf((dur - t) / release, 0.0, 1.0)
	return 1.0
