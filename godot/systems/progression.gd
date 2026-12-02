extends RefCounted

const ATTRIBUTES := ["Сила", "Ловкость", "Выносливость", "Интеллект", "Мудрость", "Восприятие", "Удача"]
# Ordinals are persisted in the character save.
enum Practice { BLADE, BOW, MAGIC, THROWING, ALCHEMY, GUARD }
const TRAINS := ["Ближний бой", "Лук", "Магия", "Метание", "Алхимия", "Под ударом"]
const TRAIN_TIPS := [
	"8 ударов: перезарядка мощного удара −1",
	"8 выстрелов: дальность лука +1",
	"3 действия: Искра · 8: стоимость −1 мана",
	"8 попаданий: урон ножа +1",
	"8 выпитых зелий: зелье даёт +1 ману",
	"3 полученных удара: открывает Оберег",
]
const SPELL_THRESHOLD := 3
const MASTERY_THRESHOLD := 8
const ATTRIBUTE_CAPS := {2: 2, 5: 4, 6: 6}
const ATTRIBUTE_TIPS := ["+1 урон в ближнем бою", "+1 урон луком", "Ослабление −1 ход · яд и огонь −1 урон", "+1 урон посохом и Искрой", "+2 к запасу маны", "+1 клетка обзора (до 4)", "Вещь из сундука: +5% к шансу усиления"]
const BOLT_COST := 3
const WARD_COST := 2
