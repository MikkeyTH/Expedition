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
