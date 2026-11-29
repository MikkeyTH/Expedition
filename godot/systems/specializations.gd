extends RefCounted

const REQUIRED_LEVEL := 20
# Stable IDs are written to the save file.
const BY_CLASS := [
	[
		{"id": "bulwark", "name": "Бастион", "info": "+2 защиты", "guard": 2},
		{"id": "vanguard", "name": "Авангард", "info": "+10 здоровья, +1 ближнего урона", "hp": 10, "melee": 1},
	],
	[
		{"id": "marksman", "name": "Снайпер", "info": "+3 урона стрелой", "arrow": 3},
		{"id": "pathfinder", "name": "Разведчик", "info": "+2 обзора, +1 дальность стрелы", "sight": 2, "arrow_range": 1},
	],
	[
		{"id": "fire", "name": "Маг огня", "info": "+4 урона Искрой, +2 урона посохом", "bolt": 4, "staff": 2},
		{"id": "water", "name": "Маг воды", "info": "+4 маны, Искра даёт Оберег на ход", "mana": 4, "bolt_ward": 1},
		{"id": "necromancer", "name": "Некромант", "info": "+2 маны при добивании Искрой или посохом", "magic_kill_mana": 2},
		{"id": "healer", "name": "Целитель", "info": "+8 лечения зельем, +10 здоровья", "heal": 8, "hp": 10},
	],
	[
		{"id": "blade_master", "name": "Мастер клинка", "info": "+3 ближнего урона", "melee": 3},
		{"id": "fencer", "name": "Фехтовальщик", "info": "+1 защиты, +4 к сильному удару", "guard": 1, "power": 4},
	],
	[
		{"id": "apothecary", "name": "Аптекарь", "info": "+8 лечения зельем, +8 здоровья", "heal": 8, "hp": 8},
		{"id": "bombardier", "name": "Бомбардир", "info": "+4 урона метательным ножом", "knife": 4},
	],
	[
		{"id": "warden", "name": "Дозорный", "info": "+2 обзора, +1 защиты", "sight": 2, "guard": 1},
		{"id": "oathkeeper", "name": "Клятвенный страж", "info": "+12 здоровья, +4 маны", "hp": 12, "mana": 4},
	],
]

static func find(hero_class: int, id: String) -> Dictionary:
	if hero_class < 0 or hero_class >= BY_CLASS.size():
		return {}
	for option in BY_CLASS[hero_class]:
		if option.id == id:
			return option
	return {}
