extends RefCounted

const MOVE_KEYS := {
	KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT,
	KEY_Q: Vector2i(-1, -1), KEY_E: Vector2i(1, -1),
	KEY_Z: Vector2i(-1, 1), KEY_C: Vector2i(1, 1),
	KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT,
}

static func dispatch(game, key: int) -> void:
	game.combat.clear()
	if game.base:
		match key:
			KEY_ENTER: game.start_run()
			KEY_M:
				if not game.saved_dungeon.is_empty():
					game.start_run(true)
			KEY_U: game.upgrade_weapon()
		return
	if MOVE_KEYS.has(key):
		game.step(MOVE_KEYS[key])
		return
	match key:
		KEY_R: game.use_return_scroll()
		KEY_SPACE: game.brace()
		KEY_H: game.drink_potion()
		KEY_ENTER: game.use_stairs()
