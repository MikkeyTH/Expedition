extends RefCounted

enum Route { CAVERNS, FRONTIER, ISLANDS, ABYSS }
const ROUTES := ["Старые пещеры", "Северная тропа", "Небесные острова", "Бездонный разлом"]
const Depths = preload("res://systems/depths.gd")
const DEPTHS := [50, 3, 3, 0]
const RETAINED_FLOORS := 8
const REBIRTH_LEVEL := 100

static func biome(route: int, depth: int) -> String:
	match route:
		Route.FRONTIER: return ["Сосновый перевал", "Затопленные руины", "Склеп дозорного"][depth - 1]
		Route.ISLANDS: return ["Остров ветров", "Небесный мост", "Цитадель грома"][depth - 1]
		Route.ABYSS: return "Разлом"
	return Depths.ZONES[Depths.zone(depth)]

static func allows_depth(route: int, depth: int) -> bool:
	return depth >= 1 and (route == Route.ABYSS or depth <= DEPTHS[route])

static func cavern_checkpoint(route: int, depth: int) -> bool:
	return route == Route.CAVERNS and (depth % 3 == 0 or depth == DEPTHS[Route.CAVERNS])

static func boss_at(route: int, depth: int) -> bool:
	if route == Route.CAVERNS:
		return depth == 3 or depth % 5 == 0
	return depth % 5 == 0 if route == Route.ABYSS else depth == DEPTHS[route]
