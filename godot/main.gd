extends Node2D

const Model = preload("res://expedition_model.gd")
const ATLAS = preload("res://art/expedition_atlas.png")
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
var selected := -1
var clock := 0.0
var impact_at := Vector2i.ZERO
var impact_time := -1.0
var impact_color := Color.WHITE
var enemy_motion := {}
const BUILDINGS := [
	[Vector2i(10, 4), FORGE, "Кузница"],
	[Vector2i(2, 4), Vector2i(3, 7), "Дом"],
	[Vector2i(2, 9), Vector2i(3, 12), "Склад"],
	[Vector2i(10, 9), WORKSHOP, "Мастерская"],
]
const HUD_KEYS := [KEY_ENTER, KEY_M, KEY_H, KEY_R, KEY_SPACE]
const HUD_NAMES := ["Лестница или новая вылазка", "Продолжить данж", "Выпить зелье", "Эвакуация", "Пропустить ход"]

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.rng.randomize()
	game.load_game()
	game.settle_town()
	hero_display = Vector2(town_hero if game.base else game.hero)
	for i in range(HUD_KEYS.size()):
		var key: int = HUD_KEYS[i]
		var button := Button.new()
		button.position = Vector2(24 + i * 51, 646)
		button.size = Vector2(46, 46)
		button.flat = true
		button.tooltip_text = HUD_NAMES[i]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(command.bind(key))
		buttons[key] = button
		add_child(button)
	refresh()

func refresh():
	camera_cell = Vector2i(
		clampi(game.hero.x - MAP_SIZE.x / 2, 0, Model.W - MAP_SIZE.x),
		clampi(game.hero.y - MAP_SIZE.y / 2, 0, Model.H - MAP_SIZE.y)
	)
	buttons[KEY_M].visible = game.base and not game.saved_dungeon.is_empty()
	for key in [KEY_H, KEY_R, KEY_SPACE]:
		buttons[key].visible = not game.base
	buttons[KEY_H].disabled = game.potions == 0 or game.hp == game.max_hp()
	buttons[KEY_R].disabled = game.scroll == 0
	queue_redraw()

func command(key):
	route.clear()
	var before: Vector2i = game.hero
	var previous_floor: int = game.floor_no
	var was_base: bool = game.base
	var previous_hp: int = game.hp
	game.act(key)
	if not game.base and game.hp != previous_hp:
		show_impact(game.hero, Color("ed826f") if game.hp < previous_hp else Color("9fd7ab"))
	if game.base != was_base or previous_floor != game.floor_no:
		if movement:
			movement.kill()
		town_hero = TOWN_START
		selected = -1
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
	if game.base:
		if selected >= 0 and Rect2(24, 68, 464, 70).has_point(event.position):
			if Rect2(419, 77, 58, 51).has_point(event.position):
				building_action()
			return
		for i in range(BUILDINGS.size()):
			if building_bounds(i).has_point(event.position):
				route.clear()
				selected = i
				queue_redraw()
				return
		if Rect2(230, 397, 56, 46).has_point(event.position):
			route.clear()
			selected = 4
			queue_redraw()
			return
		selected = -1
		if Rect2(224, 155, 64, 85).has_point(event.position):
			target = GATE
		queue_redraw()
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

func building_bounds(index: int) -> Rect2:
	var corner: Vector2i = BUILDINGS[index][0]
	return Rect2(Vector2(MAP_ORIGIN + corner * TILE) - Vector2(8, 33), Vector2(112, 96))

func town_action(pos: Vector2i):
	if pos == GATE:
		command(KEY_ENTER if game.saved_dungeon.is_empty() else KEY_M)
		return
	for i in range(BUILDINGS.size()):
		if pos == BUILDINGS[i][1]:
			selected = i
	if pos == QUARRY:
		selected = 4
	queue_redraw()

func building_action():
	match selected:
		0:
			if game.gold < 10:
				game.message = "Не хватает золота"
			else:
				command(KEY_U)
		3: game.order_town_job("sword" if game.workshop else "workshop")
		4: game.order_town_job("quarry")
	queue_redraw()

func show_impact(pos: Vector2i, color: Color):
	impact_at = pos
	impact_time = clock
	impact_color = color

func _process(delta):
	clock += delta
	queue_redraw()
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
	var target_enemy: bool = game.enemies.has(next)
	var previous_hp: int = game.hp
	var previous_positions := {}
	for pos in game.enemies:
		previous_positions[game.enemies[pos].id] = pos
	game.step(next - before)
	enemy_motion.clear()
	for pos in game.enemies:
		var id: int = game.enemies[pos].id
		if previous_positions.has(id) and previous_positions[id] != pos:
			enemy_motion[pos] = [previous_positions[id], clock]
	if target_enemy:
		show_impact(next, Color("ffd69c"))
	elif previous_hp > game.hp:
		show_impact(game.hero, Color("ed826f"))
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

func tile(point: Vector2, index: int, row := 0, size := Vector2(32, 32)):
	draw_texture_rect_region(ATLAS, Rect2(point.round(), size), Rect2(index * 32, row, 32, 32))

func pixel_sprite(point: Vector2, kind: int):
	var phase := sin(clock * (16.0 if movement and movement.is_running() and kind == 4 else 4.0) + kind)
	var bob := roundf(phase * (2.0 if kind == 4 else 1.0))
	draw_rect(Rect2(point + Vector2(6, 29), Vector2(22, 3)), Color("15162095"))
	tile(point + Vector2(0, bob), kind + 4, 132)

func panel(bounds: Rect2):
	draw_rect(bounds, Color("181924f5"))
	draw_rect(bounds, Color("655365"), false, 2)
	draw_line(bounds.position + Vector2(4, 3), bounds.position + Vector2(bounds.size.x - 4, 3), Color("b08470"))

func _draw():
	draw_rect(Rect2(0, 0, 512, 720), Color("12141d"))
	label_at(Vector2(23, 39), "ЭКСПЕДИЦИЯ", 23)
	draw_line(Vector2(190, 32), Vector2(235, 32), Color("735a63"), 2)
	label_at(Vector2(246, 39), "УБЕЖИЩЕ" if game.base else "ЯРУС %02d" % game.floor_no, 18)
	if game.base:
		draw_town()
	else:
		draw_dungeon()
	draw_rect(Rect2(16, 64, 480, 416), Color("8b6570"), false, 2)
	panel(Rect2(16, 491, 480, 208))
	pixel_sprite(Vector2(24, 503), 4)
	label_at(Vector2(66, 519), "Ур. %d   Урон %d" % [game.level, game.weapon], 19)
	draw_rect(Rect2(66, 530, 179, 8), Color("3d2636"))
	draw_rect(Rect2(66, 530, 179.0 * game.hp / game.max_hp(), 8), Color("c86d70"))
	label_at(Vector2(254, 539), "%d/%d" % [game.hp, game.max_hp()], 17)
	var resources := "%d зол.   %d дер.   %d кам." % [game.gold, game.wood, game.stone]
	if not game.base:
		resources = "Добыча   %d зол.   %d дер.   %d кам." % [game.pending, game.pending_wood, game.pending_stone]
	label_at(Vector2(26, 571), resources, 20)
	var notice: String = game.message
	if game.base and not game.town_job.is_empty():
		notice = "Житель занят · осталось %d сек." % maxi(0, game.town_job.end - int(Time.get_unix_time_from_system()))
	if game.last_save_error != OK:
		notice = "Ошибка записи сохранения"
	label_at(Vector2(26, 600), notice, 18)
	draw_line(Vector2(26, 629), Vector2(486, 629), Color("534553"))
	for i in range(HUD_KEYS.size()):
		var key: int = HUD_KEYS[i]
		if not buttons[key].visible:
			continue
		var at: Vector2 = buttons[key].position
		panel(Rect2(at, buttons[key].size))
		tile(at + Vector2(7, 6), i, 206)
		if key == KEY_H:
			label_at(at + Vector2(33, 42), str(game.potions), 12)
		if key == KEY_R:
			label_at(at + Vector2(33, 42), str(game.scroll), 12)

func draw_town():
	for y in range(MAP_SIZE.y):
		for x in range(MAP_SIZE.x):
			var at := Vector2(MAP_ORIGIN + Vector2i(x, y) * TILE)
			var road := x in [6, 7, 8] or y in [7, 12]
			tile(at, (6 if road else 4) + posmod(x + y * 3, 2))
			if not road and (y == 0 or x in [0, 14]) and (x + 2 * y) % 3 != 0:
				tile(at, 1, 132)
			elif not road and (x * 3 + y * 5) % 8 == 1:
				tile(at, 1, 170)
	for i in range(BUILDINGS.size()):
		var bounds := building_bounds(i)
		if i == 3 and not game.workshop:
			draw_rect(Rect2(bounds.position + Vector2(9, 41), Vector2(94, 43)), Color("55474a"))
			for post in [Vector2(7, 41), Vector2(80, 41), Vector2(7, 64), Vector2(80, 64)]:
				tile(bounds.position + post, 11, 132)
		else:
			draw_texture_rect_region(ATLAS, bounds, Rect2(i * 112, 40, 112, 92))
		if i == selected:
			draw_rect(bounds, Color("e8b982"), false, 2)
	tile(Vector2(224, 155), 0, 132, Vector2(64, 76))
	torch(Vector2(204, 197), 0.0)
	torch(Vector2(280, 197), 2.0)
	tile(Vector2(230, 397), 9, 132, Vector2(56, 46))
	tile(Vector2(321, 281), 11, 132)
	tile(Vector2(389, 275), 0, 170)
	tile(Vector2(62, 400), 2, 170)
	tile(Vector2(117, 305), 3, 170)
	pixel_sprite(Vector2(351, 275), 0)
	pixel_sprite(Vector2(MAP_ORIGIN) + hero_display * TILE, 4)
	if selected >= 0:
		draw_building_panel()

func draw_building_panel():
	panel(Rect2(24, 68, 464, 70))
	var title: String = BUILDINGS[selected][2] if selected < 4 else "Каменоломня"
	var detail := [
		"Улучшить оружие · 10 золота",
		"Здесь герой отдыхает между вылазками",
		"Сюда поступает добыча после возвращения",
		"Заказать меч · 2 дер., 3 кам., 5 зол." if game.workshop else "Построить · 5 дерева, 5 камня",
		"Добывает камень в минуту" if game.quarry_at else "Построить · 8 дерева, 5 золота",
	]
	label_at(Vector2(38, 96), title, 23)
	label_at(Vector2(38, 121), detail[selected], 17)
	if selected in [0, 3, 4] and not (selected == 4 and game.quarry_at):
		panel(Rect2(419, 77, 58, 51))
		tile(Vector2(431, 86), 5 if selected == 0 else 7 if selected == 3 and game.workshop else 6, 206)

func torch(at: Vector2, phase: float):
	var beat := sin(clock * 9.0 + phase)
	draw_circle(at + Vector2(16, 12), 19 + beat * 2, Color(0.98, 0.52, 0.24, 0.13))
	tile(at + Vector2(0, roundf(beat)), 3, 132)
	draw_rect(Rect2(at + Vector2(16, 5 - fposmod(clock * 13.0 + phase, 8.0)), Vector2(2, 2)), Color("fed58a"))

func draw_dungeon():
	draw_rect(Rect2(MAP_ORIGIN, MAP_SIZE * TILE), Color("11151d"))
	for y in range(MAP_SIZE.y):
		for x in range(MAP_SIZE.x):
			var pos := camera_cell + Vector2i(x, y)
			if not game.seen.has(pos):
				continue
			var at := tile_position(pos)
			var lit: bool = game.visible(pos)
			var variation := posmod(pos.x * 7 + pos.y * 13, 2)
			if not game.tiles.has(pos):
				tile(at, 2 + variation + (8 if game.floor_no == 2 else 12 if game.floor_no == 3 else 0))
				if lit and posmod(pos.x * 13 + pos.y * 9, 17) == 2:
					torch(at, pos.x + pos.y)
				if not lit:
					draw_rect(Rect2(at, Vector2(32, 32)), Color("110f1b9a"))
				continue
			tile(at, variation + (8 if game.floor_no == 2 else 12 if game.floor_no == 3 else 0))
			if not lit:
				draw_rect(Rect2(at, Vector2(32, 32)), Color("110f1b9a"))
			if pos == game.exit_pos or pos == game.stairs:
				tile(at, 10, 132)
			if lit and game.loot.has(pos):
				tile(at + Vector2(0, roundf(sin(clock * 4 + pos.x))), 2, 132)
			if lit and game.enemies.has(pos):
				var kind: int = game.enemies[pos].kind
				var sprite_at := at
				if enemy_motion.has(pos):
					var trace: Array = enemy_motion[pos]
					sprite_at = tile_position(trace[0]).lerp(at, clampf((clock - trace[1]) / 0.10, 0, 1))
				pixel_sprite(sprite_at, kind)
				if kind == 3:
					draw_rect(Rect2(at + Vector2(6, 3), Vector2(20, 3)), Color("e1a962"))
	var hero_at := Vector2(MAP_ORIGIN) + (hero_display - Vector2(camera_cell)) * TILE
	if impact_color == Color("ffd69c") and clock - impact_time < 0.12:
		hero_at += Vector2(impact_at - game.hero).normalized() * (1.0 - (clock - impact_time) / 0.12) * 7.0
	pixel_sprite(hero_at, 4)
	var elapsed := clock - impact_time
	if elapsed < 0.28 and game.visible(impact_at):
		var hit := tile_position(impact_at) + Vector2(16, 16)
		for i in range(7):
			var offset := Vector2.from_angle(i * TAU / 7) * (5 + elapsed * 65)
			draw_rect(Rect2((hit + offset).round(), Vector2(3, 3)), impact_color)
	var mini := Vector2(404, 2)
	draw_rect(Rect2(mini, Vector2(Model.W * 3 + 4, Model.H * 3 + 4)), Color("11151d"))
	for pos in game.seen:
		if not game.tiles.has(pos):
			continue
		var color := Color("79816e") if game.visible(pos) else Color("454d44")
		if pos == game.exit_pos or pos == game.stairs:
			color = Color("79c9b6")
		draw_rect(Rect2(mini + Vector2(pos) * 3 + Vector2(2, 2), Vector2(3, 3)), color)
	draw_rect(Rect2(mini + Vector2(game.hero) * 3 + Vector2(2, 2), Vector2(3, 3)), Color("f5d17b"))
