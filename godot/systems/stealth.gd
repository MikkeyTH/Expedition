extends RefCounted

const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const VIEW_RANGE := 7.0
const PURSUIT_RANGE := 9.0
const COVER_DISTANCE := 1.5
const MAX_UNSEEN_TURNS := 5
const MAX_SEARCH_TURNS := 3

static func remember(enemy: Dictionary, cell: Vector2i) -> void:
	enemy.alert = true
	enemy.last_seen = cell
	enemy.unseen_turns = 0
	enemy.erase("search_turn")
	enemy.erase("heard_noise")

static func abandon(enemy: Dictionary) -> void:
	for key in ["alert", "last_seen", "unseen_turns", "search_turn", "heard_noise", "shot_target", "windup"]:
		enemy.erase(key)

static func initial_facing(enemy_id: int, cell: Vector2i) -> Vector2i:
	return DIRECTIONS[posmod(enemy_id + cell.x * 3 + cell.y, DIRECTIONS.size())]

static func facing(enemy: Dictionary, cell: Vector2i, hero: Vector2i) -> Vector2i:
	# Legacy saves are initialized when their floor is loaded.
	return enemy.get("facing", (hero - cell).sign())

static func detects(game, cell: Vector2i, enemy: Dictionary) -> bool:
	var distance: float = cell.distance_to(game.hero)
	var alert: bool = enemy.get("alert", false) and not enemy.get("heard_noise", false) and not enemy.has("search_turn")
	if distance > (PURSUIT_RANGE if alert else VIEW_RANGE):
		return false
	if game.hero_status.get("invisible", 0) > 0 or ((game.tall_grass.has(game.hero) or game.concealed_step) and distance > COVER_DISTANCE):
		return false
	var forward := Vector2(facing(enemy, cell, game.hero)).dot(Vector2(game.hero - cell))
	if forward <= 0.0 and (not alert or distance > COVER_DISTANCE):
		return false
	return game.clear_sight(cell, game.hero)

static func surprise(game, target: Vector2i, enemy: Dictionary) -> bool:
	return not enemy.get("alert", false) and not detects(game, target, enemy)
