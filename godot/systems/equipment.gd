extends RefCounted

const FIRST_ITEM := 5
const NAMES := ["Шлем дозора", "Перчатки следопыта", "Поножи дозора", "Походные сапоги", "Плащ тени", "Лунное ожерелье", "Медное кольцо", "Камень эха"]
const DETAILS := ["Защита +1", "Урон +1", "Защита +1", "Здоровье +2", "Обзор +1", "Мана +2", "Урон +1", "Мана +1"]
const SLOTS := ["Голова", "Перчатки", "Поножи", "Обувь", "Плащ", "Ожерелье", "Кольцо I", "Кольцо II", "Артефакт I", "Артефакт II"]

# Saved IDs append to the original catalog. Each row defines name, slots and base stats.
const NEW_ITEMS := {
	13: ["Рапира ветра", [], [2, 0, 0, 0, 1]],
	14: ["Базальтовый топор", [], [3, 1, 0, 0, 0]],
	15: ["Медный ритуальный нож", [], [1, 0, 2, 0, 0]],
	16: ["Клинок угольного сердца", [], [5, 0, 1, 0, 0]],
	17: ["Капюшон мшистого дозора", [0], [0, 0, 0, 0, 2]],
	18: ["Шлем бронзовых врат", [0], [0, 2, 0, 2, 0]],
	19: ["Перчатки дуэли", [1], [2, 0, 0, 0, 0]],
	20: ["Меховые рукавицы", [1], [0, 1, 0, 3, 0]],
	21: ["Нефритовые поножи", [2], [0, 1, 1, 0, 0]],
	22: ["Стальные поножи бастиона", [2], [0, 2, 0, 0, 0]],
	23: ["Сапоги тихого шага", [3], [0, 0, 0, 0, 2]],
	24: ["Сапоги горного дозора", [3], [0, 1, 0, 4, 0]],
	25: ["Багряный плащ", [4], [1, 0, 0, 4, 0]],
	26: ["Накидка тумана", [4], [0, 0, 3, 0, 1]],
	27: ["Клык в янтаре", [5], [2, 0, 0, 0, 0]],
	28: ["Сумеречные чётки", [5], [0, 1, 4, 0, 0]],
	29: ["Кольцо подземной змеи", [6, 7], [0, 0, 1, 0, 1]],
	30: ["Солнечная печатка", [6, 7], [1, 0, 1, 3, 0]],
	31: ["Песочные часы бездны", [9], [0, 2, 4, 0, 0]],
	32: ["Глаз древнего дракона", [9], [2, 0, 0, 4, 2]],
}
const EARLY_LOOT := [13, 15, 17, 19, 20, 21, 23, 27, 29]
const DEEP_LOOT := [14, 18, 22, 24, 25, 26, 28, 30]
const BOSS_LOOT := [16, 31, 32, 18, 30]
const STAT_LABELS := ["Урон", "Защита", "Мана", "Здоровье", "Обзор"]

static func names() -> Array:
	var result := NAMES.duplicate()
	for item in NEW_ITEMS:
		result.append(NEW_ITEMS[item][0])
	return result

static func base_stats(item: int) -> Array:
	return NEW_ITEMS[item][2] if NEW_ITEMS.has(item) else STAT_BONUSES.get(item, [0, 0, 0, 0, 0])

static func item_detail(item: int) -> String:
	var parts := PackedStringArray()
	var stats := base_stats(item)
	for i in stats.size():
		if stats[i] > 0:
			parts.append("%s +%d" % [STAT_LABELS[i], stats[i]])
	return " · ".join(parts)

static func slots_for(item: int) -> Array:
	if NEW_ITEMS.has(item):
		return NEW_ITEMS[item][1]
	match item:
		5, 6, 7, 8, 9, 10: return [item - FIRST_ITEM]
		11: return [6, 7]
		12: return [9]
	return []

const SPECIAL_EFFECTS := {
	9: "Плащ скрывает первый шаг из высокой травы.",
	11: "Внезапный удар восстанавливает 1 ману.",
	12: "Лечебное зелье защищает от атаки в этот ход.",
}
const STAT_BONUSES := {2: [2,0,0,0,0], 3: [0,1,0,0,0], 4: [4,0,0,0,0], 5: [0,1,0,0,0], 6: [1,0,0,0,0], 7: [0,1,0,0,0], 8: [0,0,0,2,0], 9: [0,0,0,0,1], 10: [0,0,2,0,0], 11: [1,0,0,0,0], 12: [0,0,1,0,0]}

static func bonuses(item: int, profile: Dictionary, hand: bool) -> Array:
	var values: Array = base_stats(item).duplicate()
	if not profile.is_empty():
		values[profile.affix] += profile.rank
		values[0 if hand else 1] += profile.level - 1 + profile.temper + int(profile.enchanted)
		if not profile.gem.is_empty():
			values[profile.gem[0]] += 1 + int(profile.gem[1])
	return values
