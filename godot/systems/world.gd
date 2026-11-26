extends RefCounted

enum Route { CAVERNS, FRONTIER, ISLANDS, ABYSS }
const ROUTES := ["Старые пещеры", "Северная тропа", "Небесные острова", "Бездонный разлом"]
const DEPTHS := [3, 3, 3, 0]
const RETAINED_FLOORS := 8
const REBIRTH_LEVEL := 100

static func biome(route: int, depth: int) -> String:
	match route:
		Route.FRONTIER: return ["Сосновый перевал", "Затопленные руины", "Склеп дозорного"][depth - 1]
		Route.ISLANDS: return ["Остров ветров", "Небесный мост", "Цитадель грома"][depth - 1]
		Route.ABYSS: return "Разлом"
	return "Пещеры"

static func boss_at(route: int, depth: int) -> bool:
	return depth % 5 == 0 if route == Route.ABYSS else depth == DEPTHS[route]
