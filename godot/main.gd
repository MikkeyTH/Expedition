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
const DUNGEON_SIZE := Vector2i(20, 17)
const DUNGEON_SCALE := 0.75
var camera_cell := Vector2.ZERO
var camera_panned := false
var pointer_start := Vector2.ZERO
var camera_start := Vector2.ZERO
var dragging := false
var pointer_down := false
var inventory_open := false
var chosen_item := 0
var throw_item := -1
var font = ThemeDB.fallback_font
var buttons := {}
var selected := -1
var clock := 0.0
var impact_at := Vector2i.ZERO
var impact_time := -1.0
var impact_color := Color.WHITE
var enemy_motion := {}
var effects: Array[Dictionary] = []
var effects_until := 0.0
var class_preview := -1
var choosing := false
var outdoors := false
const CLASS_INFO := ["Клинок · удар по соседней клетке", "Лук · стрела до 5 клеток", "Посох · сгусток до 4 клеток"]
const SURFACE_EXIT := Vector2i(7, 11)
const SURFACE_NODES := {Vector2i(4, 4): "wood", Vector2i(11, 5): "stone"}
const BUILDINGS := [
	[Vector2i(10, 4), FORGE, "Кузница"],
	[Vector2i(2, 4), Vector2i(3, 7), "Дом"],
	[Vector2i(2, 9), Vector2i(3, 12), "Склад"],
	[Vector2i(10, 9), WORKSHOP, "Мастерская"],
]
const HUD_KEYS := [KEY_ENTER, KEY_M, KEY_H, KEY_R, KEY_SPACE, KEY_G, KEY_I]
const HUD_NAMES := ["Лестница или новая вылазка", "Продолжить данж", "Выпить зелье", "Эвакуация", "Пропустить ход", "Окрестности или возврат", "Рюкзак"]

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.rng.randomize()
	game.load_game()
	game.settle_town()
	choosing = game.base and game.hero_class < 0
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
	if game.base and game.hero_class < 0:
		choosing = true
	if not camera_panned:
		follow_camera()
	buttons[KEY_I].visible = not game.base and not choosing
	buttons[KEY_M].visible = game.base and not outdoors and not choosing and not game.saved_dungeon.is_empty()
	buttons[KEY_ENTER].visible = not choosing and not outdoors
	buttons[KEY_G].visible = game.base and not choosing
	for key in [KEY_H, KEY_R, KEY_SPACE]:
		buttons[key].visible = not game.base
	buttons[KEY_H].disabled = game.potions == 0 or game.hp == game.max_hp()
	buttons[KEY_R].disabled = game.scroll == 0
	queue_redraw()

func follow_camera():
	camera_cell = clamp_camera(hero_display - Vector2(DUNGEON_SIZE / 2))

func clamp_camera(value: Vector2) -> Vector2:
	return value.clamp(Vector2.ZERO, Vector2(Model.W - DUNGEON_SIZE.x, Model.H - DUNGEON_SIZE.y))

func command(key):
	if key == KEY_I and not game.base:
		route.clear()
		inventory_open = not inventory_open
		throw_item = -1
		queue_redraw()
		return
	if inventory_open:
		return
	if choosing or (not game.base and clock < effects_until and key != KEY_R):
		return
	route.clear()
	if game.base and key == KEY_G:
		switch_surface()
		return
	if outdoors:
		return
	var before: Vector2i = game.hero
	var previous_floor: int = game.floor_no
	var was_base: bool = game.base
	var previous_hp: int = game.hp
	game.act(key)
	play_combat()
	if not game.base and game.hp != previous_hp:
		show_impact(game.hero, Color("ed826f") if game.hp < previous_hp else Color("9fd7ab"))
	if game.base != was_base or previous_floor != game.floor_no:
		camera_panned = false
		throw_item = -1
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
	if not game.base and not camera_panned:
		follow_camera()
	queue_redraw()

func _unhandled_key_input(event):
	if event.pressed and not event.echo:
		command(event.keycode)

func _unhandled_input(event):
	if event is InputEventMouseMotion and pointer_down and not game.base and not inventory_open:
		var movement_delta: Vector2 = event.position - pointer_start
		if movement_delta.length() > 8:
			dragging = true
			camera_panned = true
			camera_cell = clamp_camera(camera_start - movement_delta / (TILE * DUNGEON_SCALE))
			route.clear()
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		pointer_down = Rect2(16, 64, 480, 416).has_point(event.position)
		pointer_start = event.position
		camera_start = camera_cell
		dragging = false
		return
	pointer_down = false
	if dragging:
		dragging = false
		return
	if inventory_open:
		inventory_tap(event.position)
		return
	if choosing:
		for i in range(3):
			if class_bounds(i).has_point(event.position):
				class_preview = i
				return
		if class_preview >= 0 and Rect2(135, 497, 242, 54).has_point(event.position):
			game.choose_class(class_preview)
			choosing = false
			refresh()
		return
	if not game.base and clock < effects_until:
		return
	if not game.base and Rect2(406, 4, Model.W * 3, Model.H * 3).has_point(event.position):
		camera_panned = true
		route.clear()
		camera_cell = clamp_camera((event.position - Vector2(406, 4)) / 3.0 - Vector2(DUNGEON_SIZE / 2))
		return
	var point: Vector2 = event.position - Vector2(MAP_ORIGIN)
	if not Rect2(Vector2.ZERO, Vector2(MAP_SIZE * TILE)).has_point(point):
		return
	var target := Vector2i((point / TILE).floor())
	if game.base and not outdoors:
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
		target = Vector2i((point / (TILE * DUNGEON_SCALE) + camera_cell).floor())
		if throw_item >= 0:
			if game.item_action(throw_item, "throw", target):
				throw_item = -1
				play_combat()
			refresh()
			return
		if game.can_shoot(target):
			route.clear()
			game.attack(target, true)
			play_combat()
			refresh()
			return
	route.clear()
	if target == (town_hero if game.base else game.hero):
		if game.base:
			town_action(target)
		else:
			command(KEY_ENTER)
		return
	route = find_path(target)
	if not route.is_empty():
		camera_panned = false
	next_step = 0

func find_path(target: Vector2i) -> Array[Vector2i]:
	var start: Vector2i = town_hero if game.base else game.hero
	var open: Array[Vector2i] = [start]
	var parent := {start: start}
	var costs := {start: 0}
	while not open.is_empty():
		var best := 0
		var estimate := 2147483647
		for i in range(open.size()):
			var delta := (target - open[i]).abs()
			var score: int = costs[open[i]] + 10 * maxi(delta.x, delta.y) + 4 * mini(delta.x, delta.y)
			if score < estimate:
				best = i
				estimate = score
		var at: Vector2i = open.pop_at(best)
		if at == target:
			var path: Array[Vector2i] = []
			while at != start:
				path.push_front(at)
				at = parent[at]
			return path
		for direction in DIRECTIONS:
			var next: Vector2i = at + direction
			if game.base:
				if not town_floor(next) or (direction.x != 0 and direction.y != 0 and not town_floor(Vector2i(next.x, at.y)) and not town_floor(Vector2i(at.x, next.y))):
					continue
			elif not game.legal(at, next) or (game.seen.has(target) and not game.seen.has(next)) or (game.enemies.has(next) and next != target):
				continue
			var cost: int = costs[at] + (14 if direction.x and direction.y else 10)
			if cost >= costs.get(next, 2147483647):
				continue
			costs[next] = cost
			parent[next] = at
			if not open.has(next):
				open.append(next)
	return []

func inventory_tap(at: Vector2):
	if not Rect2(28, 139, 456, 358).has_point(at) or Rect2(427, 150, 45, 42).has_point(at):
		inventory_open = false
		return
	for i in range(2):
		if Rect2(48 + i * 201, 212, 188, 62).has_point(at):
			chosen_item = i
			return
	for i in range(3):
		if not Rect2(45 + i * 144, 410, 132, 52).has_point(at):
			continue
		if i == 2 and game.item_count(chosen_item) > 0:
			throw_item = chosen_item
			inventory_open = false
			game.message = "Куда кинуть? Тап по видимой клетке"
		elif i < 2 and game.item_action(chosen_item, "use" if i == 0 else "drop", game.hero):
			inventory_open = false
			play_combat()
		refresh()
		return

func draw_inventory():
	draw_rect(Rect2(0, 0, 512, 720), Color("171423cf"))
	panel(Rect2(28, 139, 456, 358))
	label_at(Vector2(47, 179), "Рюкзак", 28)
	panel(Rect2(427, 150, 45, 42))
	tile(Vector2(433, 155), 8, 206)
	for i in range(2):
		var bounds := Rect2(48 + i * 201, 212, 188, 62)
		panel(bounds)
		if chosen_item == i:
			draw_rect(bounds, Color("e9be84"), false, 2)
		tile(bounds.position + Vector2(6, 14), 2 if i == 0 else 7, 206)
		label_at(bounds.position + Vector2(48, 40), str(game.item_count(i)), 24)
	label_at(Vector2(47, 313), Model.ITEM_NAMES[chosen_item], 24)
	label_at(Vector2(47, 350), Model.ITEM_DETAILS[chosen_item], 18)
	for i in range(3):
		var bounds := Rect2(45 + i * 144, 410, 132, 52)
		panel(bounds)
		label_at(bounds.position + Vector2(8, 32), ["Использовать", "Выбросить", "Кинуть"][i], 17)

func town_floor(pos: Vector2i) -> bool:
	if not Rect2i(Vector2i.ZERO, MAP_SIZE).has_point(pos):
		return false
	if outdoors:
		return not (pos.y in [6, 7] and pos.x in [0, 1, 2, 3, 4, 10, 11, 12, 13, 14])
	for corner in [Vector2i(2, 4), Vector2i(10, 4), Vector2i(2, 9), Vector2i(10, 9)]:
		if Rect2i(corner, Vector2i(3, 3)).has_point(pos):
			return false
	return true

func building_bounds(index: int) -> Rect2:
	var corner: Vector2i = BUILDINGS[index][0]
	return Rect2(Vector2(MAP_ORIGIN + corner * TILE) - Vector2(8, 33), Vector2(112, 96))

func switch_surface():
	outdoors = not outdoors
	selected = -1
	town_hero = Vector2i(7, 10) if outdoors else TOWN_START
	if movement:
		movement.kill()
	hero_display = Vector2(town_hero)
	game.message = "Тап по дереву или камню для добычи" if outdoors else "Вы вернулись в убежище"
	refresh()

func town_action(pos: Vector2i):
	if outdoors:
		if pos == SURFACE_EXIT:
			switch_surface()
		elif SURFACE_NODES.has(pos):
			game.gather(SURFACE_NODES[pos])
		return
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
		1:
			choosing = true
			class_preview = game.hero_class
			refresh()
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
	effects = effects.filter(func(event): return clock - event.start < event.flight + 0.46)
	queue_redraw()
	town_seconds += delta
	if town_seconds >= 1.0:
		town_seconds -= 1.0
		if game.settle_town() or (game.base and not game.town_job.is_empty()):
			queue_redraw()
	if route.is_empty():
		return
	next_step -= delta
	if next_step > 0 or (not game.base and clock < effects_until):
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
	play_combat()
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
	if game.base or before == game.hero or not game.combat.is_empty():
		route.clear()
	else:
		for at in game.enemies:
			if not threat and game.visible(at):
				route.clear()
				break
	next_step = 0.12
	refresh()

func label_at(point: Vector2, value: String, size: int = 20):
	draw_string(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("f4e6c3"))

func tile_position(pos: Vector2i) -> Vector2:
	return Vector2(MAP_ORIGIN) + (Vector2(pos) - camera_cell) * TILE

func tile(point: Vector2, index: int, row := 0, size := Vector2(32, 32)):
	draw_texture_rect_region(ATLAS, Rect2(point.round(), size), Rect2(index * 32, row, 32, 32))

func tile64(point: Vector2, index: int, row: int):
	draw_texture_rect_region(ATLAS, Rect2(point.round(), Vector2(32, 32)), Rect2(index * 64, row, 64, 64))

func pixel_sprite(point: Vector2, kind: int):
	var phase := sin(clock * (16.0 if movement and movement.is_running() and kind == 4 else 4.0) + kind)
	var bob := roundf(phase * (2.0 if kind == 4 else 1.0))
	draw_rect(Rect2(point + Vector2(6, 29), Vector2(22, 3)), Color("15162095"))
	if kind == 4 and game.hero_class > 0:
		tile(point + Vector2(0, bob), game.hero_class + 3, 170)
	else:
		tile(point + Vector2(0, bob), kind + 4, 132)

func panel(bounds: Rect2):
	draw_rect(bounds, Color("181924f5"))
	draw_rect(bounds, Color("655365"), false, 2)
	draw_line(bounds.position + Vector2(4, 3), bounds.position + Vector2(bounds.size.x - 4, 3), Color("b08470"))

func _draw():
	draw_rect(Rect2(0, 0, 512, 720), Color("12141d"))
	label_at(Vector2(23, 39), "ЭКСПЕДИЦИЯ", 23)
	draw_line(Vector2(190, 32), Vector2(235, 32), Color("735a63"), 2)
	label_at(Vector2(246, 39), ("ОКРЕСТНОСТИ" if outdoors else "УБЕЖИЩЕ") if game.base else "ЯРУС %02d" % game.floor_no, 18)
	if outdoors:
		draw_surface()
	elif game.base and not death_replay():
		draw_town()
	else:
		draw_dungeon()
	draw_rect(Rect2(16, 64, 480, 416), Color("8b6570"), false, 2)
	panel(Rect2(16, 491, 480, 208))
	pixel_sprite(Vector2(24, 503), 4)
	label_at(Vector2(66, 519), "Ур. %d   Урон %d" % [game.level, game.attack_power()], 19)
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
	var next_level := int(game.level * 6)
	draw_rect(Rect2(26, 614, 245, 5), Color("423947"))
	draw_rect(Rect2(26, 614, 245.0 * game.xp / next_level, 5), Color("c99b63"))
	label_at(Vector2(282, 622), "Опыт %d/%d" % [game.xp, next_level], 15)
	draw_line(Vector2(26, 629), Vector2(486, 629), Color("534553"))
	for i in range(HUD_KEYS.size()):
		var key: int = HUD_KEYS[i]
		if not buttons[key].visible:
			continue
		var at: Vector2 = buttons[key].position
		panel(Rect2(at, buttons[key].size))
		tile(at + Vector2(7, 6), 3 if key == KEY_G else 10 if key == KEY_I else i, 206)
		if key == KEY_H:
			label_at(at + Vector2(33, 42), str(game.potions), 12)
		if key == KEY_R:
			label_at(at + Vector2(33, 42), str(game.scroll), 12)

	draw_combat()
	if inventory_open:
		draw_inventory()
	if choosing:
		draw_classes()

func class_bounds(index: int) -> Rect2:
	return Rect2(37, 184 + index * 93, 438, 80)

func draw_classes():
	draw_rect(Rect2(0, 0, 512, 720), Color("171423f4"))
	panel(Rect2(22, 119, 468, 456))
	label_at(Vector2(42, 161), "Кем вы начнёте экспедицию?", 25)
	for i in range(3):
		var bounds := class_bounds(i)
		panel(bounds)
		if class_preview == i:
			draw_rect(bounds, Color("f0bd81"), false, 2)
		tile(bounds.position + Vector2(13, 13), 8 if i == 0 else i + 3, 132 if i == 0 else 170, Vector2(54, 54))
		label_at(bounds.position + Vector2(81, 33), Model.CLASSES[i], 22)
		label_at(bounds.position + Vector2(81, 60), CLASS_INFO[i], 18)
	if class_preview >= 0:
		panel(Rect2(135, 497, 242, 54))
		label_at(Vector2(162, 532), "Подтвердить класс", 20)

func draw_surface():
	for y in range(MAP_SIZE.y):
		for x in range(MAP_SIZE.x):
			var pos := Vector2i(x, y)
			var at := Vector2(MAP_ORIGIN + pos * TILE)
			tile64(at, (6 if x in [6, 7, 8] else 4) + (x + y) % 2, 256)
			if not town_floor(pos):
				tile(at, 3, 170)
			elif (x * 7 + y * 3) % 8 == 1 and x not in [6, 7, 8]:
				tile(at, 1, 132)
	for pos in SURFACE_NODES:
		var at := Vector2(MAP_ORIGIN + pos * TILE)
		tile(at, 1 if SURFACE_NODES[pos] == "wood" else 9, 132)
		tile(at + Vector2(9, -11), 6, 206, Vector2(16, 16))
	tile(Vector2(MAP_ORIGIN + SURFACE_EXIT * TILE), 0, 132)
	pixel_sprite(Vector2(MAP_ORIGIN) + hero_display * TILE, 4)

func play_combat():
	var delay := 0.0
	for event in game.combat:
		if not game.visible(event.from) and not event.hero_hit:
			continue
		var item: Dictionary = event.duplicate()
		item.start = clock + delay
		item.flight = 0.22 if event.style != 0 else 0.0
		effects.append(item)
		delay += 0.14 if item.flight > 0.0 else 0.075
	if delay > 0.0:
		effects_until = clock + delay + 0.19

func death_replay() -> bool:
	return game.base and game.message.begins_with("Гибель") and clock < effects_until

func draw_combat():
	for event in effects:
		var elapsed: float = clock - event.start
		if elapsed < 0:
			continue
		var color := Color("f27b75") if event.hero_hit else Color("f5cf93")
		var target := Vector2(MAP_ORIGIN) + (tile_position(event.to) + Vector2(16, 15) - Vector2(MAP_ORIGIN)) * DUNGEON_SCALE
		if elapsed < event.flight and (not game.base or death_replay()):
			var origin := Vector2(MAP_ORIGIN) + (tile_position(event.from) + Vector2(16, 15) - Vector2(MAP_ORIGIN)) * DUNGEON_SCALE
			var point := origin.lerp(target, elapsed / float(event.flight))
			var trail := (target - origin).normalized() * 12
			color = Color("f3ce87") if event.style == 1 else Color("cda1ff")
			draw_line(point - trail, point, color, 2 if event.style == 1 else 4)
			if event.style == 1:
				var side := trail.orthogonal().normalized() * 3
				var wing := point - trail.normalized() * 6
				draw_colored_polygon(PackedVector2Array([point, wing + side, wing - side]), Color("fff2d5"))
			else:
				draw_circle(point, 7, Color(color, 0.32))
				draw_circle(point, 3, Color("fff2d5"))
		var hit: float = elapsed - event.flight
		if hit >= 0 and hit < 0.46:
			if event.hero_hit and hit < 0.15:
				draw_rect(Rect2(16, 64, 480, 416), Color(0.92, 0.14, 0.25, 0.23 * (1.0 - hit / 0.15)))
			if event.damage > 0 and (not game.base or death_replay()):
				draw_circle(target, 7 + hit * 20, Color(color, 0.27 * (1.0 - hit / 0.46)))
				draw_string(font, target + Vector2(-12, -14 - hit * 44), "−%d" % event.damage, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, color)

func draw_town():
	for y in range(MAP_SIZE.y):
		for x in range(MAP_SIZE.x):
			var at := Vector2(MAP_ORIGIN + Vector2i(x, y) * TILE)
			var road := x in [6, 7, 8] or y in [7, 12]
			tile64(at, (6 if road else 4) + posmod(x + y * 3, 2), 256)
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
	draw_worker(Vector2(115, 446), Vector2(115, 289), game.timber_at, 55.0, 0)
	if game.quarry_at:
		draw_worker(Vector2(125, 446), Vector2(222, 395), game.quarry_at, 60.0, 2)
	pixel_sprite(Vector2(MAP_ORIGIN) + hero_display * TILE, 4)
	if selected >= 0:
		draw_building_panel()

func draw_worker(from: Vector2, to: Vector2, started: int, cycle: float, kind: int):
	var phase := fposmod(Time.get_unix_time_from_system() - started, cycle) / cycle
	var amount := phase / 0.3 if phase < 0.3 else 1.0 if phase < 0.65 else clampf(1.0 - (phase - 0.65) / 0.3, 0, 1)
	var at := from.lerp(to, amount)
	pixel_sprite(at, kind)
	if phase >= 0.65 and phase < 0.95:
		tile(at + Vector2(8, -6), 0, 170, Vector2(18, 18))
	if phase >= 0.3 and phase < 0.65:
		draw_rect(Rect2(at + Vector2(18, 8 + roundf(sin(clock * 14) * 4)), Vector2(3, 3)), Color("f2bb80"))

func draw_building_panel():
	panel(Rect2(24, 68, 464, 70))
	var title: String = BUILDINGS[selected][2] if selected < 4 else "Каменоломня"
	var detail := [
		"Улучшить оружие · 10 золота",
		"Сменить класс в убежище",
		"Сюда поступает добыча после возвращения",
		"Заказать меч · 2 дер., 3 кам., 5 зол." if game.workshop else "Построить · 5 дерева, 5 камня",
		"Добывает камень в минуту" if game.quarry_at else "Построить · 8 дерева, 5 золота",
	]
	label_at(Vector2(38, 96), title, 23)
	label_at(Vector2(38, 121), detail[selected], 17)
	if selected in [0, 1, 3, 4] and not (selected == 4 and game.quarry_at):
		panel(Rect2(419, 77, 58, 51))
		tile(Vector2(431, 86), 5 if selected == 0 else 1 if selected == 1 else 7 if selected == 3 and game.workshop else 6, 206)

func torch(at: Vector2, phase: float):
	var beat := sin(clock * 9.0 + phase)
	draw_circle(at + Vector2(16, 12), 19 + beat * 2, Color(0.98, 0.52, 0.24, 0.13))
	tile(at + Vector2(0, roundf(beat)), 3, 132)
	draw_rect(Rect2(at + Vector2(16, 5 - fposmod(clock * 13.0 + phase, 8.0)), Vector2(2, 2)), Color("fed58a"))

func draw_dungeon():
	draw_set_transform(Vector2(MAP_ORIGIN) * (1.0 - DUNGEON_SCALE), 0, Vector2.ONE * DUNGEON_SCALE)
	draw_rect(Rect2(MAP_ORIGIN, DUNGEON_SIZE * TILE), Color("11151d"))
	var first := Vector2i(camera_cell.floor())
	for y in range(DUNGEON_SIZE.y + 1):
		for x in range(DUNGEON_SIZE.x + 1):
			var pos := first + Vector2i(x, y)
			if not game.seen.has(pos):
				continue
			var at := tile_position(pos)
			var lit: bool = game.visible(pos)
			var variation := posmod(pos.x * 7 + pos.y * 13, 2)
			if not game.tiles.has(pos):
				tile64(at, 2 + variation + (8 if game.floor_no == 2 else 12 if game.floor_no == 3 else 0), 256)
				if lit and posmod(pos.x * 7 + pos.y * 11, 9) == 1:
					tile64(at, 0, 320)
				if lit and posmod(pos.x * 13 + pos.y * 9, 17) == 2:
					torch(at, pos.x + pos.y)
				if not lit:
					draw_rect(Rect2(at, Vector2(32, 32)), Color("110f1b9a"))
				continue
			tile64(at, variation + (8 if game.floor_no == 2 else 12 if game.floor_no == 3 else 0), 256)
			if posmod(pos.x * 13 + pos.y * 17, 11) == 5:
				tile64(at, 2 + variation, 320)
			if lit and posmod(pos.x * 11 + pos.y * 7, 19) == 3:
				tile64(at, 1, 320)
				draw_rect(Rect2(at + Vector2(13, 16 + roundf(sin(clock * 12))), Vector2(8, 4)), Color("efd39857"))
			if not lit:
				draw_rect(Rect2(at, Vector2(32, 32)), Color("110f1b9a"))
			if pos == game.exit_pos or pos == game.stairs:
				tile(at, 10, 132)
			if lit and (game.loot.has(pos) or game.ground.has(pos)):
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
	var hero_render := Vector2(game.hero) if death_replay() else hero_display
	var hero_at := Vector2(MAP_ORIGIN) + (hero_render - Vector2(camera_cell)) * TILE
	if impact_color == Color("ffd69c") and clock - impact_time < 0.12:
		hero_at += Vector2(impact_at - game.hero).normalized() * (1.0 - (clock - impact_time) / 0.12) * 7.0
	pixel_sprite(hero_at, 4)
	var elapsed := clock - impact_time
	if elapsed < 0.28 and game.visible(impact_at):
		var hit := tile_position(impact_at) + Vector2(16, 16)
		for i in range(7):
			var offset := Vector2.from_angle(i * TAU / 7) * (5 + elapsed * 65)
			draw_rect(Rect2((hit + offset).round(), Vector2(3, 3)), impact_color)
	for waypoint in route:
		if not game.seen.has(waypoint):
			break
		draw_rect(Rect2(tile_position(waypoint) + Vector2(14, 14), Vector2(4, 4)), Color("e9b880"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, 58, 512, 6), Color("12141d"))
	draw_rect(Rect2(0, 64, 16, 416), Color("12141d"))
	draw_rect(Rect2(496, 64, 16, 416), Color("12141d"))
	draw_rect(Rect2(0, 480, 512, 11), Color("12141d"))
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
