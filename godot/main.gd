extends Node2D

const Model = preload("res://expedition_model.gd")
const Art = preload("res://pixel_art.gd")
const TILE := 32
const MAP_ORIGIN := Vector2i(16, 64)
const MAP_SIZE := Vector2i(15, 13)
const DIRECTIONS := [
	Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN,
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
]
const GATE := Vector2i(7, 5)
const FORGE := Vector2i(11, 7)
const WORKSHOP := Vector2i(11, 12)
const QUARRY := Vector2i(7, 11)
const TOWN_START := Vector2i(7, 7)
var game = Model.new()
var town_hero := TOWN_START
var town_seconds := 0.0
var route: Array[Vector2i] = []
var next_step := 0.0
var hero_display := Vector2.ZERO
var movement: Tween
var camera_cell := Vector2i.ZERO
var font = ThemeDB.fallback_font
var buttons := {}
var sprites: Array[ImageTexture] = []

func _ready():
	sprites = Art.build_sprites()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.rng.randomize()
	game.load_game()
	game.settle_town()
	hero_display = Vector2(town_hero if game.base else game.hero)
	for action in [["Вылазка", KEY_ENTER], ["Эвакуация", KEY_R], ["Ждать", KEY_SPACE], ["Кузница", KEY_U], ["Зелье", KEY_H], ["Продолжить данж", KEY_M]]:
		var button := Button.new()
		button.text = action[0]
		button.position = Vector2(16 + buttons.size() % 2 * 244, 605 + floori(buttons.size() / 2.0) * 54)
		if action[1] == KEY_M:
			button.position = Vector2(260, 605)
		if action[1] == KEY_H:
			button.position = Vector2(260, 659)
		button.size = Vector2(232, 48)
		button.add_theme_font_size_override("font_size", 24)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(command.bind(action[1]))
		buttons[action[1]] = button
		add_child(button)
	refresh()

func refresh():
	camera_cell = Vector2i(
		clampi(game.hero.x - MAP_SIZE.x / 2, 0, Model.W - MAP_SIZE.x),
		clampi(game.hero.y - MAP_SIZE.y / 2, 0, Model.H - MAP_SIZE.y)
	)
	buttons[KEY_ENTER].text = "Новая вылазка" if game.base else "Лестница / выход"
	buttons[KEY_R].visible = not game.base
	buttons[KEY_SPACE].visible = not game.base
	buttons[KEY_U].visible = game.base
	buttons[KEY_M].visible = game.base and not game.saved_dungeon.is_empty()
	buttons[KEY_H].visible = not game.base
	buttons[KEY_H].text = "Зелье · %d" % game.potions
	buttons[KEY_H].disabled = game.potions == 0 or game.hp == game.max_hp()
	queue_redraw()

func command(key):
	route.clear()
	var before: Vector2i = game.hero
	var previous_floor: int = game.floor_no
	var was_base: bool = game.base
	game.act(key)
	if game.base != was_base or previous_floor != game.floor_no:
		if movement:
			movement.kill()
		town_hero = TOWN_START
		hero_display = Vector2(town_hero if game.base else game.hero)
	elif before != game.hero:
		slide()
	refresh()

func slide():
	if movement:
		movement.kill()
	movement = create_tween()
	movement.tween_method(show_hero, hero_display, Vector2(town_hero if game.base else game.hero), 0.1)

func show_hero(pos: Vector2):
	hero_display = pos
	queue_redraw()

func _unhandled_key_input(event):
	if event.pressed and not event.echo:
		command(event.keycode)

func _unhandled_input(event):
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var point: Vector2 = event.position - Vector2(MAP_ORIGIN)
	if not Rect2(Vector2.ZERO, Vector2(MAP_SIZE * TILE)).has_point(point):
		return
	var target := Vector2i((point / TILE).floor())
	if not game.base:
		target += camera_cell
	route.clear()
	if target == (town_hero if game.base else game.hero):
		if game.base:
			town_action(target)
		else:
			command(KEY_ENTER)
		return
	route = find_path(target)
	next_step = 0

func find_path(target: Vector2i) -> Array[Vector2i]:
	var start: Vector2i = town_hero if game.base else game.hero
	var open: Array[Vector2i] = [start]
	var parent := {start: start}
	var index := 0
	while index < open.size():
		var at := open[index]
		index += 1
		if at == target:
			var path: Array[Vector2i] = []
			while at != start:
				path.push_front(at)
				at = parent[at]
			return path
		for direction in DIRECTIONS:
			var next: Vector2i = at + direction
			if parent.has(next):
				continue
			if game.base:
				if not town_floor(next) or (direction.x != 0 and direction.y != 0 and not town_floor(Vector2i(next.x, at.y)) and not town_floor(Vector2i(at.x, next.y))):
					continue
			elif not game.legal(at, next) or not game.seen.has(next) or (game.enemies.has(next) and next != target):
				continue
			parent[next] = at
			open.append(next)
	return []

func town_floor(pos: Vector2i) -> bool:
	if not Rect2i(Vector2i.ZERO, MAP_SIZE).has_point(pos):
		return false
	for corner in [Vector2i(2, 4), Vector2i(10, 4), Vector2i(2, 9), Vector2i(10, 9)]:
		if Rect2i(corner, Vector2i(3, 3)).has_point(pos):
			return false
	return true

func town_action(pos: Vector2i):
	match pos:
		GATE: command(KEY_ENTER if game.saved_dungeon.is_empty() else KEY_M)
		FORGE: command(KEY_U)
		WORKSHOP: game.order_town_job("sword" if game.workshop else "workshop")
		QUARRY: game.order_town_job("quarry")
	queue_redraw()

func _process(delta):
	town_seconds += delta
	if town_seconds >= 1.0:
		town_seconds -= 1.0
		if game.settle_town() or (game.base and not game.town_job.is_empty()):
			queue_redraw()
	if route.is_empty():
		return
	next_step -= delta
	if next_step > 0:
		return
	if game.base:
		town_hero = route.pop_front()
		slide()
		if route.is_empty():
			town_action(town_hero)
		next_step = 0.12
		return
	var threat := false
	for at in game.enemies:
		if game.visible(at):
			threat = true
			break
	var before: Vector2i = game.hero
	var next: Vector2i = route.pop_front()
	game.step(next - before)
	if before != game.hero and not game.base:
		slide()
	if game.base:
		if movement:
			movement.kill()
		town_hero = TOWN_START
		hero_display = Vector2(town_hero)
	if game.base or before == game.hero or threat:
		route.clear()
	else:
		for at in game.enemies:
			if game.visible(at):
				route.clear()
				break
	next_step = 0.12
	refresh()

func label_at(point: Vector2, value: String, size: int = 20):
	draw_string(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("f4e6c3"))

func tile_position(pos: Vector2i) -> Vector2:
	return Vector2(MAP_ORIGIN + (pos - camera_cell) * TILE)

func pixel_sprite(point: Vector2, kind: int):
	var at := point.round()
	draw_texture(sprites[kind], at)
	if kind == 4:
		var blade := Color("95d4c7") if game.weapon >= 8 else Color("e4e8dd")
		draw_rect(Rect2(at + Vector2(25, 8), Vector2(3, 16)), blade)
		draw_rect(Rect2(at + Vector2(28, 11), Vector2(2, 13)), blade.darkened(0.35))
		draw_rect(Rect2(at + Vector2(22, 23), Vector2(9, 2)), Color("e3ae61"))
		draw_rect(Rect2(at + Vector2(25, 25), Vector2(2, 4)), Color("69503b"))

func _draw():
	draw_rect(Rect2(0, 0, 512, 720), Color("191e28"))
	label_at(Vector2(16, 37), "EXPEDITION", 28)
	if game.base:
		draw_town()
	else:
		draw_dungeon()
	label_at(Vector2(16, 515), "Ур. %d  ·  HP %d/%d  ·  Урон %d" % [game.level, game.hp, game.max_hp(), game.weapon])
	var resources := "%d зол.  ·  %d дер.  ·  %d кам." % [game.gold, game.wood, game.stone]
	if not game.base:
		resources = "Этаж %d  ·  Добыча %d зол. / %d дер. / %d кам." % [game.floor_no, game.pending, game.pending_wood, game.pending_stone]
	label_at(Vector2(16, 543), resources)
	var notice: String = game.message
	if game.base and not game.town_job.is_empty():
		notice = "Житель занят · осталось %d сек." % maxi(0, game.town_job.end - int(Time.get_unix_time_from_system()))
	if game.last_save_error != OK:
		notice = "Ошибка записи сохранения"
	label_at(Vector2(16, 579), notice)

func draw_town():
	for y in range(MAP_SIZE.y):
		for x in range(MAP_SIZE.x):
			var at := Vector2(MAP_ORIGIN + Vector2i(x, y) * TILE)
			var road := x == 7 or y == 6
			draw_rect(Rect2(at, Vector2(32, 32)), Color("7c6c51") if road else Color("39513d"))
			for i in range(5):
				draw_rect(Rect2(at + Vector2((x * 11 + y * 7 + i * 13) % 29, (x * 5 + y * 17 + i * 7) % 29), Vector2(3, 2)), Color("908167") if road else Color("50654a"))
	for building in [[2, 4, "Дом", "74614c"], [10, 4, "Кузница", "915844"], [2, 9, "Склад", "676c52"], [10, 9, "Мастерская" if game.workshop else "Участок мастерской", "526c6b"]]:
		var at := Vector2(MAP_ORIGIN) + Vector2(building[0], building[1]) * TILE
		if building[0] == 10 and building[1] == 9 and not game.workshop:
			draw_rect(Rect2(at, Vector2(96, 68)), Color("827150"))
			for post in [Vector2(6, 4), Vector2(81, 4), Vector2(6, 57), Vector2(81, 57)]:
				draw_rect(Rect2(at + post, Vector2(8, 8)), Color("bb965b"))
			label_at(at + Vector2(0, 92), building[2], 17)
			continue
		draw_rect(Rect2(at, Vector2(96, 68)), Color("997450"))
		for row in range(5):
			draw_rect(Rect2(at + Vector2(0, 21 + row * 9), Vector2(96, 2)), Color("755842"))
		var roof := Color(building[3])
		draw_rect(Rect2(at - Vector2(4, 12), Vector2(104, 30)), roof)
		for row in range(4):
			draw_rect(Rect2(at + Vector2(-4, -10 + row * 7), Vector2(104, 2)), roof.darkened(0.25))
		draw_rect(Rect2(at + Vector2(37, 39), Vector2(23, 29)), Color("3b3330"))
		draw_rect(Rect2(at + Vector2(12, 32), Vector2(13, 14)), Color("f5d17b"))
		draw_rect(Rect2(at + Vector2(70, 32), Vector2(13, 14)), Color("f5d17b"))
		draw_rect(Rect2(at + Vector2(49, 51), Vector2(3, 3)), Color("f5d17b"))
		label_at(at + Vector2(0, 92), building[2], 17)
	draw_rect(Rect2(208, 155, 96, 81), Color("4f5967"))
	draw_rect(Rect2(231, 182, 50, 54), Color("222933"))
	label_at(Vector2(198, 260), "Подземелье", 18)
	var quarry_point := Vector2(MAP_ORIGIN + QUARRY * TILE)
	draw_rect(Rect2(quarry_point + Vector2(2, 4), Vector2(27, 22)), Color("6c8883") if game.quarry_at else Color("666768"))
	label_at(quarry_point + Vector2(-40, 55), "Каменоломня", 17)
	pixel_sprite(Vector2(MAP_ORIGIN) + hero_display * TILE, 4)
	pixel_sprite(Vector2(350, 275), 0)

func draw_dungeon():
	draw_rect(Rect2(MAP_ORIGIN, MAP_SIZE * TILE), Color("11151d"))
	for y in range(MAP_SIZE.y):
		for x in range(MAP_SIZE.x):
			var pos := camera_cell + Vector2i(x, y)
			if not game.seen.has(pos):
				continue
			var at := tile_position(pos)
			var lit: bool = game.visible(pos)
			if not game.tiles.has(pos):
				draw_rect(Rect2(at, Vector2(32, 32)), Color("353b48") if lit else Color("222632"))
				for row in range(2):
					draw_rect(Rect2(at + Vector2(2, 3 + row * 14), Vector2(28, 11)), Color("49505b") if lit else Color("2c323d"))
				continue
			draw_rect(Rect2(at, Vector2(32, 32)), Color("58584c") if lit else Color("2d3032"))
			draw_rect(Rect2(at + Vector2(2, 3), Vector2(27, 2)), Color("706e5d") if lit else Color("3b3d3d"))
			if pos == game.exit_pos or pos == game.stairs:
				for i in range(5):
					draw_rect(Rect2(at + Vector2(6, 5 + i * 5), Vector2(20, 3)), Color("76a194"))
			if lit and game.loot.has(pos):
				draw_rect(Rect2(at + Vector2(8, 12), Vector2(16, 13)), Color("a67539"))
				draw_rect(Rect2(at + Vector2(10, 15), Vector2(12, 3)), Color("ecc46b"))
			if lit and game.enemies.has(pos):
				var kind: int = game.enemies[pos].kind
				pixel_sprite(at, kind)
				if kind == 3:
					draw_rect(Rect2(at + Vector2(6, 3), Vector2(20, 3)), Color("e1a962"))
	pixel_sprite(Vector2(MAP_ORIGIN) + (hero_display - Vector2(camera_cell)) * TILE, 4)
	var mini := Vector2(404, 8)
	draw_rect(Rect2(mini, Vector2(Model.W * 3 + 4, Model.H * 3 + 4)), Color("11151d"))
	for pos in game.seen:
		if not game.tiles.has(pos):
			continue
		var color := Color("79816e") if game.visible(pos) else Color("454d44")
		if pos == game.exit_pos or pos == game.stairs:
			color = Color("79c9b6")
		draw_rect(Rect2(mini + Vector2(pos) * 3 + Vector2(2, 2), Vector2(3, 3)), color)
	draw_rect(Rect2(mini + Vector2(game.hero) * 3 + Vector2(2, 2), Vector2(3, 3)), Color("f5d17b"))
