extends RefCounted

# Wood, stone, gold, and the number of successful returns.
const UPGRADE_COSTS := [
	[12, 5, 15, 2], [10, 12, 20, 2], [15, 10, 18, 2],
	[14, 18, 30, 3], [18, 12, 26, 3], [10, 8, 16, 2],
]
const FIRST_BUILD_RETURNS := [0, 0, 0, 2, 1, 0]
const LEVEL_TWO_BONUSES := [
	"Лесопилка II: +50% дерева", "Рудник II: +50% камня и руды", "Дом II: третье рабочее место",
	"Кузница II: скидка 2 зол. на заточку", "Мастерская II: заказы на 25% быстрее",
	"Склад II: можно забрать целый запас выбранного типа",
]
