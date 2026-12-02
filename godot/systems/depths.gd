extends RefCounted

const ZONES := [
	"Мшистые ворота", "Грибные галереи", "Корни подземья", "Затопленные арки", "Склеп цепей",
	"Глиняные шахты", "Пещеры соли", "Чёрные цистерны", "Костяные мосты", "Сумрачная кузня",
	"Багровые жилы", "Стеклянный склеп", "Пепельные гроты", "Бездонные колодцы", "Пустые алтари",
	"Зал затмения", "Сердце тьмы",
]
const SPECIES := [
	["Мшистый ползун", "Ржавый караульный"], ["Споровик", "Грибной чтец"], ["Корнеед", "Шипоспин"],
	["Топляк", "Слепой угорь"], ["Цепник", "Смотритель урн"], ["Глинолап", "Глиняный страж"],
	["Соляной жук", "Белый заклинатель"], ["Чернильник", "Хранитель ключей"],
	["Костегрыз", "Стрелок моста"], ["Углекус", "Кузнечный голем"], ["Жильник", "Багровый жрец"],
	["Осколочник", "Ловчий отражений"], ["Пепельный мотылёк", "Пепельный жнец"],
	["Колодезник", "Эхо бездны"], ["Пожиратель свечей", "Безликий служитель"],
	["Затмённый ловец", "Собиратель теней"], ["Сердцеед", "Последний дозорный"],
]
# The two roles in a zone determine combat behavior. Species identifiers are global.
const ROLES := [[0,2],[0,1],[0,2],[2,1],[2,1],[0,2],[0,1],[1,2],[0,1],[0,2],[2,1],[0,2],[1,2],[0,1],[0,2],[2,1],[0,2]]
const PALETTES := ["8f9d79","87996f","8a836a","7294a1","8e8299","ab866e","9ca8b0","5f7f8a","b1a085","a2756b","a86670","8b84aa","96929f","778293","8c8196","797898","955f8b"]

# Existing species IDs are part of saved floors and the bestiary.
const RAT := 34
const BANDIT := 35
const ARCHER := 36
const BRIGAND := 37
const EARLY_SPECIES := ["Пещерная мышь", "Бандит", "Лучник шайки", "Главарь шайки"]
const EARLY_ROLES := [0, 2, 1, 2]
const EARLY_BEHAVIORS := [0, 0, 1, 2]
const EARLY_ROSTERS := [[RAT, RAT, BANDIT], [RAT, BANDIT, RAT, BANDIT], [RAT, BANDIT, ARCHER, BANDIT],
	[BANDIT, ARCHER, 2, RAT], [2, BANDIT, 3, 2], [2, 3, 2, BANDIT]]
const EARLY_NOTES := [
	"Мыши держатся у старых припасов. Нападают вблизи.",
	"Разбойники стерегут подступы к пещерам. Бейте из засады или выманивайте по одному.",
	"Перед выстрелом лучник берёт цель. Укройтесь за стеной или закрытой дверью.",
	"Главарь долго замахивается. Отступите за угол и ударьте после промаха.",
]

static func species_count() -> int:
	return SPECIES.size() * 2 + EARLY_SPECIES.size()

static func campaign_roster(depth: int) -> Array:
	if depth <= EARLY_ROSTERS.size():
		return EARLY_ROSTERS[depth - 1]
	var region := (depth - 1) / 50
	var step := zone(posmod(depth - 1, 50) + 1)
	# Deeper regions cycle through their own end of the catalog.
	var first := [0, 7, 10][region] as int
	var width := ZONES.size() - first
	var variation := posmod(step, 2 * width - 2)
	var group := first + mini(variation, 2 * width - 2 - variation)
	return [group * 2, group * 2 + 1]

static func zone(depth: int) -> int:
	return clampi((depth - 1) / 3, 0, ZONES.size() - 1)

static func name_of(species: int) -> String:
	if species >= RAT:
		return EARLY_SPECIES[species - RAT]
	return SPECIES[species / 2][species % 2]

static func role(species: int) -> int:
	if species >= RAT:
		return EARLY_ROLES[species - RAT]
	return ROLES[species / 2][species % 2]

static func ambient(depth: int) -> float:
	return zone(depth) * 0.024

static func behavior(species: int) -> int:
	if species >= RAT:
		return EARLY_BEHAVIORS[species - RAT]
	return posmod(species / 2 + species % 2 * 3, 6)
