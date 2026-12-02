extends RefCounted

const LIMIT := 27
const PROFILES := {
	"foot": [3, 0.23, 18.0, 20.0, false],
	"water": [6, 0.32, 34.0, 49.0, true],
	"door": [5, 0.30, 25.0, 30.0, false],
	"drink": [11, 0.59, 29.0, -32.0, false],
	"splash": [14, 0.39, 68.0, 96.0, true],
	"launch": [5, 0.25, 45.0, 12.0, true],
	"magic": [8, 0.41, 47.0, -15.0, true],
	"impact": [9, 0.34, 57.0, 36.0, true],
	"critical": [14, 0.43, 74.0, 42.0, true],
	"guard": [8, 0.32, 42.0, 33.0, true],
	"dodge": [6, 0.30, 27.0, -8.0, false],
	"loot": [7, 0.45, 28.0, -23.0, false],
	"level": [15, 0.70, 38.0, -29.0, true],
	"status": [4, 0.36, 20.0, -21.0, false],
}

var bursts: Array[Dictionary] = []

func emit(kind: String, cell: Vector2i, time: float, color: Color, direction := Vector2.ZERO, offset := Vector2(16, 16)) -> void:
	if not PROFILES.has(kind):
		return
	if bursts.size() >= LIMIT:
		bursts.pop_front()
	bursts.append({"kind": kind, "cell": cell, "time": time, "color": color, "direction": direction,
		"offset": offset, "seed": hash([cell, kind, int(time * 1000)])})

func expire(now: float) -> void:
	for index in range(bursts.size() - 1, -1, -1):
		var burst := bursts[index]
		if now - float(burst.time) >= float(PROFILES[burst.kind][1]):
			bursts.remove_at(index)

static func speck(seed: int, index: int, spread: Vector2) -> Vector2:
	var spin := posmod(seed, 1000) * TAU / 1000.0 + index * 2.399963
	var radial := Vector2.from_angle(spin) * (0.50 + posmod(seed + index * 43, 77) / 154.0)
	return radial if spread.is_zero_approx() else (radial * 0.55 + spread * 0.85)
