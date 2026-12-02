extends RefCounted

const BRANCHES := ["Натиск", "Меткость", "Стойкость", "Исцеление", "Кровь", "Магия", "Проворство", "Искатель"]
const COLORS := ["e8916e", "eec77e", "9bc4de", "9ccc9e", "e490ab", "bbaaec", "85d3cb", "c6c482"]
const SHORT_NAMES := ["Натиск", "Прицел", "Броня", "Жизнь", "Кровь", "Магия", "Темп", "Поиск"]
const KEYS := ["force", "aim", "guard", "heal", "blood", "magic", "speed", "scout"]
const PATHS := [[], [0], [1], [0], [3], [1], [5], [3], [7], [2, 6, 8]]
const LEVELS := [2, 3, 5, 3, 5, 5, 8, 5, 8, 12]
const POSITIONS := [
	Vector2(170, 0), Vector2(220, -36), Vector2(270, -53), Vector2(220, 36), Vector2(274, 47),
	Vector2(287, -105), Vector2(346, -98), Vector2(289, 105), Vector2(348, 98), Vector2(414, 0),
]
# Each entry pairs a named talent with the exact effects used by combat and exploration.
const TALENTS := [
	[
		["Тяжёлая рука", {"melee": 2}], ["Острая кромка", {"crit": 8}], ["Без пощады", {"crit_power": 15}],
		["Плечом к плечу", {"guard": 1}], ["Срыв защиты", {"melee": 2}], ["Охота на великанов", {"boss": 2}],
		["Разящий удар", {"finish": 3}], ["Сильная стойка", {"brace": 1}], ["Крепкий хват", {"melee": 2, "stun": 3}],
		["Дробящий напор", {"melee": 3, "crit_power": 25}],
	],
	[
		["Ровное дыхание", {"ranged": 2}], ["Острый взгляд", {"crit": 7}], ["По тонкому месту", {"crit_power": 15}],
		["Дальняя рука", {"reach": 1}], ["Встречный выстрел", {"ranged": 2}], ["Удар из тени", {"surprise": 2}],
		["Последняя стрела", {"finish": 2, "crit": 3}], ["Стрела инея", {"freeze": 3}], ["Неслышный шаг", {"dodge": 3, "sight": 1}],
		["Мёртвая зона", {"ranged": 3, "crit": 5}],
	],
	[
		["Стальной ворот", {"hp": 4}], ["Подкладка", {"guard": 2}], ["Плечо щита", {"brace": 2}],
		["Повязка на рану", {"potion": 3}], ["Упрямство", {"low_guard": 1}], ["Твёрдая стойка", {"stun": 3}],
		["Сила стены", {"guard": 2}], ["Плотный оберег", {"ward": 1}], ["Порог боли", {"low_guard": 2}],
		["Несокрушимый", {"hp": 8, "guard": 2}],
	],
	[
		["Заживление", {"regen": 2}], ["Тёплая кровь", {"hp": 4}], ["Лекарское дело", {"potion": 4}],
		["Тихий привал", {"regen": 1}], ["Сбор кореньев", {"potion": 3, "hp": 2}], ["Второе дыхание", {"kill_heal": 1}],
		["Полевой лекарь", {"potion": 5}], ["Восстановление", {"regen": 1}], ["Ритм сердца", {"hp": 6}],
		["Новая сила", {"regen": 2, "kill_heal": 2}],
	],
	[
		["Жажда крови", {"leech": 10}], ["Кровопускание", {"crit": 6}], ["Алый ритуал", {"leech_power": 10}],
		["Плата за победу", {"kill_heal": 1}], ["Дрожь в ране", {"finish": 2}], ["Глоток жизни", {"leech": 6}],
		["Кровавая жатва", {"leech_power": 14}], ["Бездна в глазах", {"boss": 2}], ["Укус", {"leech": 4, "crit_power": 12}],
		["Красная луна", {"leech": 8, "kill_heal": 2}],
	],
	[
		["Резерв маны", {"mana": 3}], ["Искра в ладони", {"magic": 2}], ["Морозная печать", {"freeze": 5}],
		["Синяя кровь", {"kill_mana": 1}], ["Резонанс", {"magic": 2}], ["Длинный оберег", {"ward_time": 1}],
		["Узел эфира", {"mana": 5, "ward": 1}], ["Быстрый знак", {"cooldown": 1}], ["Всплеск", {"kill_mana": 2}],
		["Голос звёзд", {"magic": 3, "mana": 5}],
	],
	[
		["Лёгкий шаг", {"speed": 10}], ["Мягкие подошвы", {"dodge": 5}], ["Вёрткий силуэт", {"speed": 8}],
		["Рывок", {"speed": 6}], ["Мгновенный хват", {"cooldown": 1}], ["Поворот клинка", {"stun": 4}],
		["Пустая траектория", {"dodge": 5}], ["Бег по камню", {"speed": 8}], ["Мимо острия", {"dodge": 4, "guard": 1}],
		["Шаг ветра", {"speed": 12, "dodge": 4}],
	],
	[
		["Следы на камне", {"sight": 1}], ["Чутьё на трофеи", {"gold": 1}], ["Страницы опыта", {"xp": 8}],
		["Сквозь мрак", {"sight": 1}], ["Зоркий дозор", {"surprise": 2}], ["Кошель разведчика", {"gold": 2}],
		["Уроки глубин", {"xp": 10}], ["Охотничья тропа", {"trap_guard": 1}], ["Дальновидность", {"sight": 1, "xp": 5}],
		["Знаток лабиринта", {"gold": 3, "xp": 12}],
	],
]
const EFFECT_LABELS := {
	"melee": "+%d к удару вблизи", "ranged": "+%d к выстрелу", "magic": "+%d к магической атаке",
	"crit": "+%d%% к шансу крита", "crit_power": "+%d п. п. к множителю крита",
	"guard": "+%d к защите талантами", "low_guard": "+%d защиты ниже трети здоровья",
	"boss": "+%d урона боссам и элите", "finish": "+%d урона целям с четвертью здоровья",
	"brace": "+%d к блоку при защите", "stun": "+%d%% к шансу оглушения", "reach": "+%d кл. дальности выстрела",
	"surprise": "+%d к внезапному удару", "freeze": "+%d%% к шансу заморозки", "dodge": "+%d%% к шансу уклонения",
	"sight": "+%d к обзору", "hp": "+%d к максимуму здоровья", "potion": "+%d здоровья от лечебного зелья",
	"ward": "+%d к блоку Оберега", "regen": "До +%d здоровья каждые 5 тихих ходов",
	"kill_heal": "+%d здоровья за победу", "leech": "+%d%% к шансу вампиризма",
	"leech_power": "+%d п. п. к доле исцеления вампиризмом", "mana": "+%d к максимуму маны",
	"kill_mana": "+%d маны за победу", "ward_time": "+%d ход Оберега", "cooldown": "−%d ход перезарядки приёма",
	"speed": "+%d%% к темпу движения вне боя", "gold": "+%d золота за победу",
	"xp": "+%d%% опыта вылазки за серию действий", "trap_guard": "−%d урона от нажимных плит",
}
const CAPS := {"crit": 35, "crit_power": 80, "speed": 40, "regen": 6, "reach": 2, "cooldown": 2, "xp": 35, "kill_heal": 5, "kill_mana": 4}
static var _nodes := {}

static func nodes() -> Dictionary:
	if not _nodes.is_empty():
		return _nodes
	for branch in KEYS.size():
		var angle := -PI / 2.0 + branch * TAU / KEYS.size()
		for tier in TALENTS[branch].size():
			var entry: Array = TALENTS[branch][tier]
			var parents: Array[String] = []
			for parent in PATHS[tier]:
				parents.append("%s_%d" % [KEYS[branch], parent])
			var id := "%s_%d" % [KEYS[branch], tier]
			_nodes[id] = {"title": entry[0], "effects": entry[1], "point": POSITIONS[tier].rotated(angle),
				"branch": branch, "parents": parents, "level": LEVELS[tier], "major": tier == 9}
	return _nodes

static func bonuses(learned: Dictionary) -> Dictionary:
	var totals := {}
	for id in learned:
		for key in nodes()[id].effects:
			totals[key] = int(totals.get(key, 0)) + int(nodes()[id].effects[key])
	for key in CAPS:
		if totals.has(key):
			totals[key] = mini(totals[key], CAPS[key])
	return totals
