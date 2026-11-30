extends RefCounted

const FLOORS := 150
const REGION_SIZE := 50
const BOSS_INTERVAL := 10
const REGIONS := ["Старые пещеры", "Затонувшие глубины", "Цитадель затмения"]
const BOSSES := [
	"Споровый патриарх", "Соляная королева", "Мастер чёрной кузни", "Пепельный жнец", "Сердце пещер",
	"Повелитель прилива", "Медный ключник", "Хранитель затонувших врат", "Князь цистерн", "Левиафан бездны",
	"Глашатай затмения", "Стеклянная узница", "Маршал костей", "Владыка теней", "Последний дозорный",
]
const BOSS_ART := [3, 12, 19, 25, 32, 7, 15, 13, 26, 16, 24, 22, 17, 31, 33]

const BOSS_ATTACKS := ["Грибной выброс", "Соляные копья", "Кузнечный размах", "Пепельное кольцо", "Разлом"]
const BOSS_COLORS := ["bcda75", "8ee7ee", "f5a868", "db8df3", "e56269"]
const BOSS_PATTERNS := [0, 1, 2, 3, 4, 1, 2, 4, 0, 3, 4, 0, 2, 3, 1]

static func boss_attack_cells(game, origin: Vector2i, aim: Vector2i, pattern: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var center := aim if pattern == 0 else origin
	var direction := (aim - origin).sign()
	for y in range(-7, 8):
		for x in range(-7, 8):
			var offset := Vector2i(x, y)
			var distance := offset.length_squared()
			var cell := center + offset
			var marked := false
			match pattern:
				0: marked = distance <= 2
				1: marked = distance <= 49 and (x == 0 or y == 0 or abs(x) == abs(y))
				2: marked = distance <= 16 and Vector2(offset).normalized().dot(Vector2(direction).normalized()) >= 0.5
				3: marked = distance > 4 and distance <= 25
				4: marked = distance <= 49 and offset.x * direction.y == offset.y * direction.x and Vector2(offset).dot(Vector2(direction)) > 0
			if marked and cell != origin and game.tiles.has(cell) and game.clear_sight(origin, cell):
				cells.append(cell)
	if pattern == 4 and not cells.has(aim) and game.tiles.has(aim) and game.clear_sight(origin, aim):
		cells.append(aim)
	return cells

static func region(depth: int) -> int:
	return clampi((depth - 1) / REGION_SIZE, 0, REGIONS.size() - 1)

static func region_start(depth: int) -> int:
	return 1 + region(depth) * REGION_SIZE

static func local_floor(depth: int) -> int:
	return posmod(depth - 1, REGION_SIZE) + 1

static func is_boss(depth: int) -> bool:
	return depth > 0 and depth <= FLOORS and depth % BOSS_INTERVAL == 0

static func boss_index(depth: int) -> int:
	return depth / BOSS_INTERVAL - 1

static func boss_style(depth: int, variant: int) -> int:
	return (boss_index(depth) + variant) % 3

static func progress_text(depth: int) -> String:
	return "%s · %d/50" % [REGIONS[region(depth)], local_floor(depth)]
