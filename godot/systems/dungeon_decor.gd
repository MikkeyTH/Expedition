extends RefCounted

const CARDINAL := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const DIAGONAL := [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
const MAX_PROPS := 40

static func plan(tiles: Dictionary, run_id: String, depth: int, entrance: Vector2i, stairs: Vector2i) -> Dictionary:
	var groups := {}
	var scores := {}
	var spacing := 3 if depth > 5 else 4
	var seed := (run_id + "/decor/" + str(depth)).hash()
	for cell: Vector2i in tiles:
		if cell.distance_squared_to(entrance) <= 2 or cell.distance_squared_to(stairs) <= 2:
			continue
		var open_sides := 0
		var open_corners := 0
		for side in CARDINAL:
			open_sides += int(tiles.has(cell + side))
		for corner in DIAGONAL:
			open_corners += int(tiles.has(cell + corner))
		if open_sides < 3 or open_sides + open_corners < 5 or (open_sides + open_corners == 8 and depth <= 5):
			continue
		var block := cell / spacing
		var score := int(open_sides == 3) * 100 + posmod(hash(Vector3i(cell.x, cell.y, seed)), 100)
		if score > scores.get(block, -1):
			groups[block] = cell
			scores[block] = score
	var blocks := groups.keys()
	blocks.sort()
	blocks.sort_custom(func(a, b): return scores[a] > scores[b])
	var result := {}
	for block in blocks:
		var cell: Vector2i = groups[block]
		if result.keys().any(func(other): return cell.distance_squared_to(other) < 9):
			continue
		result[cell] = posmod(hash(Vector3i(cell.x, cell.y, seed + 1)), 6 if depth > 5 else 2)
		if result.size() >= MAX_PROPS:
			break
	return result
