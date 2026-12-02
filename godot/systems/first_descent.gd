extends RefCounted

const ENCOUNTER := 5
const SALT_FORK := "salt_fork"
const SALT_FORK_FLOOR := 15
const SALT_MINE_FLOOR := SALT_FORK_FLOOR + 1
const SALT_REWARD := 55
const QUEEN_FLOOR := 20
const QUEEN_TROPHY := 57
const QUEEN_EFFECT := "royal_shatter"
const EVENTS := {
	2: "descent_cache",
	5: "descent_fork",
	8: "descent_spores",
	SALT_FORK_FLOOR: SALT_FORK,
}
const TITLES := {
	"descent_cache": "Последний груз",
	"descent_fork": "Старая развилка",
	"descent_spores": "Споровая камера",
	SALT_FORK: "Соляная развилка",
}
const DIALOGUE := {
	SALT_FORK: ["Прямая дорога ведёт к батарее лучников. В штольне больше врагов, а сундук с осадным арбалетом запечатан, пока жив страж.", ["Прямая дорога · батарея лучников", "Штольня · осадный арбалет", "Остаться на этом этаже"]],
	"descent_cache": ["В запертом ящике остался один комплект. Выберите оружие или припасы. Свойство останется у оружия после эвакуации.", ["Арбалет · пробивает вторую цель", "Клинок · оглушает из засады", "Перевязка и лечебное зелье"]],
	"descent_fork": ["Служебный спуск ведёт прямо к шестому этажу. Через боковую крипту дольше: там больше врагов, но в сундуке лежит посох, который раскалывает замёрзшие цели.", ["Быстрый спуск · обычный этаж", "Боковая крипта · посох раскола", "Остаться на этом этаже"]],
	"descent_spores": ["Здесь остались следы Спорового патриарха. Потревожьте грибницу и выйдите за подсветку за один ход. За уклонение получите опыт и зелье очищения.", ["Потревожить грибницу", "Оставить в покое"]],
}
const PERKS := {
	"pierce": "Пробивает вторую цель на линии",
	"ambush": "Внезапный удар оглушает",
	"shatter": "Раскалывает замёрзшую цель",
	QUEEN_EFFECT: "Раскол Королевы · ранит врага за целью",
}
const SPORE_MARK := "descent_spores_mark"
const SPORE_ACTIVE := "descent_spores_active"

static func place(depth: int, tiles: Dictionary, features: Dictionary, entrance: Vector2i, stairs: Vector2i, reserved: Array) -> void:
	if not EVENTS.has(depth):
		return
	var choice := entrance
	var score := INF
	for cell: Vector2i in tiles:
		if cell == entrance or cell == stairs or features.has(cell) or reserved.any(func(layer): return layer.has(cell)):
			continue
		var delta := cell - entrance
		var distance := delta.length_squared()
		if distance < 4 or distance > 64:
			continue
		if depth == 8 and not has_escape(tiles, cell):
			continue
		var candidate := absf(distance - 20.0)
		if candidate < score:
			choice = cell
			score = candidate
	if choice != entrance:
		features[choice] = EVENTS[depth]

static func has_escape(tiles: Dictionary, center: Vector2i) -> bool:
	return [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].any(func(side): return tiles.has(center + side))
