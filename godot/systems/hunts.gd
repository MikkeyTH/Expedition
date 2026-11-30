extends RefCounted

const ENCOUNTER := 4
const NPC_STATES := ["hunt_offer", "hunt_active", "hunt_done", "hunt_paid"]
# Giver, target, tactical clue, enemy role, behavior, NPC sprite, enemy species.
const ORDERS := [
	["Ловчая Тая", "Костяной трубач", "Трубач ведёт цель. Шаг ослабит удар, а стена или закрытая дверь сорвут выстрел.", 1, 1, 40, 5],
	["Кузнец Бран", "Панцирный громила", "Панцирь держит стрелы. Вблизи громила долго замахивается.", 0, 3, 31, 10],
	["Травница Ива", "Пожиратель искр", "С каждым попаданием он вытягивает ману. Держи дистанцию.", 2, 4, 32, 3],
	["Дозорный Гром", "Каменный крушитель", "Отойди, когда он замахнётся, и ударь после промаха.", 0, 2, 36, 9],
	["Мира Белая", "Осколочный стрелок", "Он отступает при сближении. Загоняй его к стене.", 1, 1, 41, 13],
	["Рудокоп Орн", "Сумеречный бегун", "Первый удар бегуна после перемещения сильнее. Встречай его из укрытия.", 2, 5, 30, 15],
]

static func on_floor(depth: int) -> bool:
	return depth >= 2 and depth % 2 == 0

static func order(depth: int) -> Array:
	return ORDERS[posmod(depth / 2 - 1, ORDERS.size())]

static func was_placed(features: Dictionary) -> bool:
	for state in NPC_STATES:
		if features.values().has(state):
			return true
	return false

static func npc_cell(features: Dictionary, state: String) -> Vector2i:
	for cell in features:
		if features[cell] == state:
			return cell
	return Vector2i(-1, -1)

static func place(depth: int, tiles: Dictionary, features: Dictionary, entry: Vector2i, stairs: Vector2i, reserved: Array) -> void:
	if not on_floor(depth) or was_placed(features):
		return
	var giver := Vector2i(-1, -1)
	var target := Vector2i(-1, -1)
	var near_score := INF
	var far_score := -1
	for cell: Vector2i in tiles:
		if cell in [entry, stairs] or features.has(cell) or reserved.any(func(table): return table.has(cell)):
			continue
		var distance := cell.distance_squared_to(entry)
		if distance >= 4:
			var score := absf(float(distance) - 25.0)
			if score < near_score:
				near_score = score
				giver = cell
		if distance > far_score:
			far_score = distance
			target = cell
	if giver.x >= 0 and target.x >= 0 and giver != target:
		features[giver] = "hunt_offer"
		features[target] = "hunt_site"
