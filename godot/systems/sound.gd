extends RefCounted

const MIX_RATE := 22050
const VOICES := {
	"stone": [94.0, 0.082, 0.28, -0.25],
	"grass": [120.0, 0.095, 0.66, -0.46],
	"strike": [140.0, 0.11, 0.77, -0.58],
	"impact": [105.0, 0.10, 0.35, -0.48],
	"dodge": [220.0, 0.10, 0.85, 0.37],
	"bottle": [690.0, 0.16, 0.77, -0.42],
	"potion": [290.0, 0.24, 0.20, 0.21],
	"crossbow": [166.0, 0.13, 0.62, -0.51],
	"arrow": [330.0, 0.15, 0.46, -0.61],
	"spell": [392.0, 0.31, 0.04, 0.55],
	"loot": [523.25, 0.32, 0.02, 0.50],
	"transition": [196.0, 0.40, 0.12, 0.33],
}

static func build(name: String) -> AudioStreamWAV:
	var voice: Array = VOICES[name]
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	var count := int(MIX_RATE * float(voice[1]))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = name.hash()
	var phase := 0.0
	var noise := 0.0
	for i in range(count):
		var progress := float(i) / count
		var envelope := minf(45.0 * progress, 1.0) * pow(1.0 - progress, 2.0)
		var frequency: float = voice[0] * (1.0 + float(voice[3]) * progress)
		phase += TAU * frequency / MIX_RATE
		var tone := 0.60 * sin(phase) + 0.24 * sin(phase * 2.0) + 0.16 * sin(phase * 3.0)
		noise = 0.57 * noise + 0.43 * rng.randf_range(-1.0, 1.0)
		if name == "loot":
			tone = 0.65 * sin(phase) + 0.35 * sin(phase * (1.25 if progress < 0.46 else 1.5))
		var sample := lerpf(tone, noise, voice[2])
		bytes.encode_s16(i * 2, int(sample * envelope * (2600 if name in ["stone", "grass"] else 6200)))
	wav.data = bytes
	return wav


static func dungeon_music() -> AudioStreamWAV:
	var rate := 11025
	var measure := rate * 3
	var bass := [55.0, 65.406, 48.999, 55.0, 55.0, 43.654, 48.999, 55.0]
	var melody := [220.0, 261.626, 195.998, 164.814, 220.0, 174.614, 146.832, 164.814]
	var samples := PackedByteArray()
	var frames := measure * bass.size()
	samples.resize(frames * 2)
	for index in frames:
		var bar := index / measure
		var time := float(index % measure) / rate
		var pad := 0.8 * sin(TAU * bass[bar] * time) + 0.2 * sin(TAU * bass[bar] * 1.5 * time)
		var swell := pow(sin(PI * time / 3.0), 1.5)
		var bell_time := maxf(0.0, time - 0.55)
		var bell := (sin(TAU * melody[bar] * bell_time) + 0.24 * sin(TAU * melody[bar] * 2.01 * bell_time))
		var bell_envelope := minf(1.0, bell_time * 18.0) * exp(-bell_time * 1.8) * swell
		samples.encode_s16(index * 2, int(3800.0 * (0.52 * pad * swell + 0.48 * bell * bell_envelope)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = samples
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frames
	return stream
