extends RefCounted

const FIRST_ITEM := 5
const NAMES := ["Шлем дозора", "Перчатки следопыта", "Поножи дозора", "Походные сапоги", "Плащ тени", "Лунное ожерелье", "Медное кольцо", "Камень эха"]
const DETAILS := ["Защита +1", "Урон +1", "Защита +1", "Здоровье +2", "Обзор +1", "Мана +2", "Урон +1", "Мана +1"]
const SLOTS := ["Голова", "Перчатки", "Поножи", "Обувь", "Плащ", "Ожерелье", "Кольцо I", "Кольцо II", "Артефакт I", "Артефакт II"]

static func slots_for(item: int) -> Array:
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
	var values: Array = STAT_BONUSES.get(item, [0,0,0,0,0]).duplicate()
	if not profile.is_empty():
		values[profile.affix] += profile.rank
		values[0 if hand else 1] += profile.level - 1 + profile.temper + int(profile.enchanted)
		if not profile.gem.is_empty():
			values[profile.gem[0]] += 1 + int(profile.gem[1])
	return values
