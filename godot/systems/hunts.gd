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

const Depths = preload("res://systems/depths.gd")
const EARLY_ORDERS := {
	2: ["Ловчая Тая", "Рыжий главарь", "Увидишь замах — отойди и ударь после промаха.", 2, 2, 40, Depths.BRIGAND],
	4: ["Кузнец Бран", "Лучник Рыжей шайки", "Укройся за стеной или закрытой дверью, когда лучник возьмёт цель.", 1, 1, 31, Depths.ARCHER],
}

const ARMOR_REWARDS := [[3, 17, 21, 23], [18, 22, 24, 25, 26]]
const WEAPON_REWARDS := [[2, 13, 14, 15, 34], [4, 16, 33, 34]]
const RANGED_REWARDS := [[52, 54], [53, 55]]
const STAFF_REWARDS := [56, 57]

static func reward_choices(depth: int, hero_class: int, run_id: String) -> Array[int]:
	var tier := int(depth >= 12)
	var roll := (run_id + "/hunt/" + str(depth)).hash()
	if depth <= 4:
		var starting_weapon := {1: 52, 2: 56}.get(hero_class, 2) as int
		return [[3, 5, 7, 8][posmod(roll, 4)], starting_weapon]
	var armor: Array = ARMOR_REWARDS[tier]
	var weapons: Array = WEAPON_REWARDS[tier]
	if hero_class == 1:
		weapons = RANGED_REWARDS[tier]
	var weapon: int = STAFF_REWARDS[tier] if hero_class == 2 else weapons[posmod(roll >> 7, weapons.size())]
	return [armor[posmod(roll, armor.size())], weapon]

static func on_floor(depth: int) -> bool:
	return depth >= 2 and depth % 2 == 0

static func order(depth: int, species := -1) -> Array:
	if EARLY_ORDERS.has(depth) and (species == -1 or EARLY_ORDERS[depth][6] == species):
		return EARLY_ORDERS[depth]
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
