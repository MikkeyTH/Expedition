extends Node2D

const Controls = preload("res://systems/controls.gd")
const Balance = preload("res://systems/balance.gd")
const Model = preload("res://expedition_model.gd")
const WORLD_ART = preload("res://art/shadows_world_48.png")
const DUSK_ART = preload("res://art/shadows_dusk.png")
const ART_TILE := 48
const GameSound = preload("res://systems/sound.gd")
const ATLAS = preload("res://art/expedition_atlas.png")
const TILE := 32
const MAP_ORIGIN := Vector2i(20, 48)
const MERCHANT_BOUNDS := Rect2(392, 315, 46, 46)
const TOWN_OFFSET := Vector2(84, 20)
const OLD_TOWN_ORIGIN := Vector2i(16, 64)
const HUD_ORIGIN := Vector2(680, 48)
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
var dungeon_scale := 1.5
var touches := {}
var pinch_span := 0.0
var pinch_scale := 1.5
var pinching := false
var route_paused := false
var destination := Vector2i(-1, -1)
var stats_open := false
var camera_cell := Vector2.ZERO
var camera_panned := false
var pointer_start := Vector2.ZERO
var camera_start := Vector2.ZERO
var dragging := false
var pointer_down := false
var inventory_open := false
var chosen_item := 0
var chosen_copy := 0
var throw_copy := 0
var upgrade_tab := false
const Traits = preload("res://systems/item_traits.gd")
var pack_filter := 0
var pack_sort := false
var storage_tab := false
var gear_tab := false
const Equipment = preload("res://systems/equipment.gd")
var throw_item := -1
var font = ThemeDB.fallback_font
var buttons := {}
const NO_PLOT := Vector2i(-1, -1)
var selected := NO_PLOT
var build_mode := false
var main_menu := true
var from_menu := false
var clock := 0.0
var impact_at := Vector2i.ZERO
var impact_time := -1.0
var impact_color := Color.WHITE
var enemy_motion := {}
var enemy_last := {}
var effects: Array[Dictionary] = []
var effects_until := 0.0
var class_preview := -1
var ability_open := false
var shop_page := 0
var shop_item := 0
var shop_socket := 0
var confirm_rebirth := false
var bestiary_open := false
var confirm_new_run := false
const Economy = preload("res://systems/economy.gd")
const World = preload("res://systems/world.gd")
const Forge = preload("res://systems/forge.gd")
var pending_ability := -1
var attribute_tab := false
var redraw_elapsed := 0.0
var audio_muted := false
var sfx: AudioStreamPlayer
var sounds := {}
var audio_level := 2
var previous_sound_notice := ""
const Progression = preload("res://systems/progression.gd")
var choosing := false
const MENU_PLAY := Rect2(96, 366, 320, 62)
const MENU_HERO := Rect2(96, 443, 320, 54)
const MENU_SAVE := Rect2(96, 510, 320, 54)
var save_notice := ""
var perk_focus := 0
const HUD_KEYS := [KEY_ENTER, KEY_M, KEY_H, KEY_SPACE, KEY_I, KEY_P, KEY_B, KEY_ESCAPE, KEY_F]
const HUD_NAMES := ["Новая вылазка", "Продолжить данж", "Выпить зелье", "Пропустить ход", "Рюкзак", "Продолжить маршрут", "Планировка", "Главное меню", "Способности"]

func _ready():
	var settings := ConfigFile.new()
	if settings.load("user://settings.cfg") == OK:
		audio_muted = bool(settings.get_value("audio", "muted", false))
		audio_level = clampi(int(settings.get_value("audio", "level", 2)), 1, 3)
	sfx = AudioStreamPlayer.new()
	sfx.max_polyphony = 3
	add_child(sfx)
	for voice in GameSound.VOICES:
		sounds[voice] = GameSound.build(voice)
	apply_sound_level()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.rng.randomize()
	game.load_game()
	game.settle_town()
	choosing = false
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
	get_viewport().size_changed.connect(place_hud)
	place_hud()
	refresh()

func refresh():
	enemy_last.clear()
	for pos in game.enemies:
		enemy_last[game.enemies[pos].get("uid", game.enemies[pos].id)] = pos
	buttons[KEY_B].visible = game.base
	buttons[KEY_ESCAPE].visible = true
	if not main_menu and game.base and game.hero_class < 0:
		choosing = true
	if not camera_panned:
		follow_camera()
	buttons[KEY_I].visible = not choosing
	buttons[KEY_M].visible = game.base and not choosing and not game.saved_dungeon.is_empty()
	buttons[KEY_ENTER].visible = game.base and not choosing
	buttons[KEY_P].visible = not game.base and route_paused
	buttons[KEY_F].visible = true
	for key in [KEY_H, KEY_SPACE]:
		buttons[key].visible = not game.base
	buttons[KEY_H].disabled = game.potions == 0 or game.hp == game.max_hp()
	for key in buttons:
		if main_menu or choosing or inventory_open or ability_open:
			buttons[key].visible = false
	queue_redraw()

func overlay_offset() -> Vector2:
	return Vector2((get_viewport_rect().size.x - 512.0) / 2.0, -72.0)

func place_hud():
	for i in range(HUD_KEYS.size()):
		buttons[HUD_KEYS[i]].position = HUD_ORIGIN + Vector2(18 + (i % 4) * 66, 304 + floori(i / 4.0) * 63)
		buttons[HUD_KEYS[i]].size = Vector2(54, 54)
	buttons[KEY_F].position = HUD_ORIGIN + Vector2(18, 424)
	buttons[KEY_F].size = Vector2(252, 48)

func world_rect() -> Rect2:
	return Rect2(Vector2(MAP_ORIGIN), Vector2(640, 484))

func view_cells() -> Vector2:
	return world_rect().size / (TILE * dungeon_scale)

func follow_camera():
	var center := camera_cell + view_cells() / 2.0
	var delta := hero_display - center
	camera_cell = clamp_camera(camera_cell + delta - delta.clamp(Vector2(-3, -3), Vector2(3, 3)))

func clamp_camera(value: Vector2) -> Vector2:
	return value.clamp(Vector2(-32768, -32768), Vector2(32768, 32768))

func command(key):
	if key != KEY_ENTER:
		confirm_new_run = false
	if key == KEY_ESCAPE and (ability_open or pending_ability >= 0):
		confirm_rebirth = false
		ability_open = false
		pending_ability = -1
		refresh()
		return
	if key == KEY_F:
		if not main_menu and not choosing and not inventory_open and (game.base or clock >= effects_until):
			route.clear()
			pending_ability = -1
			ability_open = not ability_open
			refresh()
		return
	if ability_open:
		return
	if key == KEY_ESCAPE:
		if choosing:
			choosing = false
			main_menu = from_menu or game.hero_class < 0
		else:
			main_menu = not main_menu
			inventory_open = false
		route.clear()
		refresh()
		return
	if main_menu:
		if key == KEY_ENTER:
			enter_menu_game(false)
		return
	if key == KEY_B and game.base and not choosing:
		build_mode = not build_mode
		selected = NO_PLOT
		route.clear()
		game.message = "Выберите свободную клетку для постройки" if build_mode else "Режим планировки выключен"
		return
	if key == KEY_P and route_paused and not game.base:
		route = find_path(destination)
		route_paused = route.is_empty()
		next_step = 0.0
		refresh()
		return
	if key == KEY_I:
		route.clear()
		inventory_open = not inventory_open
		throw_item = -1
		refresh()
		return
	if inventory_open:
		return
	if choosing or (not game.base and clock < effects_until and key != KEY_R):
		return
	if game.base and key == KEY_ENTER and not game.saved_dungeon.is_empty():
		if not confirm_new_run:
			confirm_new_run = true
			game.message = "Новая вылазка заменит сохранённую. Нажмите ещё раз или выберите продолжение."
			queue_redraw()
			return
	confirm_new_run = false
	route.clear()
	var before: Vector2i = game.hero
	var previous_floor: int = game.floor_no
	var was_base: bool = game.base
	var previous_hp: int = game.hp
	Controls.dispatch(game, key)
	play_combat()
	if not game.base and game.hp != previous_hp:
		show_impact(game.hero, Color("ed826f") if game.hp < previous_hp else Color("9fd7ab"))
	if game.base != was_base or previous_floor != game.floor_no:
		play_sound("transition")
		if key == KEY_R or previous_floor != game.floor_no:
			effects.clear()
			effects_until = clock
		enemy_motion.clear()
		camera_panned = false
		camera_cell = Vector2.ZERO
		route_paused = false
		throw_item = -1
		if movement:
			movement.kill()
		town_hero = TOWN_START
		selected = NO_PLOT
		hero_display = Vector2(town_hero if game.base else game.hero)
		if not game.base:
			camera_cell = clamp_camera(hero_display - view_cells() / 2.0)
	elif before != game.hero:
		slide()
	refresh()

func apply_sound_level() -> void:
	sfx.volume_db = [-20.0, -10.0, -4.0][audio_level - 1]
	if audio_muted:
		sfx.stop()

func play_sound(name: String) -> void:
	if not audio_muted and sounds.has(name):
		sfx.stream = sounds[name]
		sfx.play()

func slide():
	play_sound("grass" if game.base or (game.route_kind == World.Route.FRONTIER and game.floor_no == 1) else "stone")
	if movement:
		movement.kill()
	movement = create_tween()
	movement.tween_method(show_hero, hero_display, Vector2(town_hero if game.base else game.hero), 0.29)

func show_hero(pos: Vector2):
	hero_display = pos
	if not game.base and not camera_panned:
		follow_camera()
	queue_redraw()

func _unhandled_key_input(event):
	if event.pressed and not event.echo:
		command(event.keycode)

func _input(event):
	if event is InputEventScreenTouch and not event.pressed:
		touches.erase(event.index)
		return
	if game.base or inventory_open or ability_open or main_menu or choosing:
		return
	if event is InputEventScreenTouch:
		if event.pressed and world_rect().has_point(event.position):
			touches[event.index] = event.position
			if touches.size() == 2:
				var points := touches.values()
				pinch_span = maxf(1.0, points[0].distance_to(points[1]))
				pinch_scale = dungeon_scale
				pinching = true
	elif event is InputEventScreenDrag and touches.has(event.index):
		touches[event.index] = event.position
		if touches.size() == 2:
			var points := touches.values()
			zoom_at(pinch_scale * points[0].distance_to(points[1]) / pinch_span, (points[0] + points[1]) / 2.0)

func zoom_at(value: float, point: Vector2):
	var local := point - Vector2(MAP_ORIGIN)
	var at := camera_cell + local / (TILE * dungeon_scale)
	if not is_finite(value) or value <= 0:
		return
	dungeon_scale = clampf(value, 0.0001, 1000000.0)
	camera_cell = clamp_camera(at - local / (TILE * dungeon_scale))
	camera_panned = true

func _unhandled_input(event):
	if pinching:
		if touches.is_empty() and event is InputEventMouseButton and not event.pressed:
			pinching = false
		elif touches.is_empty() and event is InputEventMouseButton and event.pressed:
			pinching = false
		else:
			return
		if not event.pressed:
			return
	if not game.base and not main_menu and not choosing and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_at(dungeon_scale * (1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.89), event.position)
		return
	if event is InputEventMouseMotion and pointer_down and not game.base and not inventory_open:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			pointer_down = false
			return
		var movement_delta: Vector2 = event.position - pointer_start
		if movement_delta.length() > 8:
			dragging = true
			camera_panned = true
			camera_cell = clamp_camera(camera_start - movement_delta / (TILE * dungeon_scale))
			route.clear()
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		pointer_down = world_rect().has_point(event.position)
		pointer_start = event.position
		camera_start = camera_cell
		dragging = false
		return
	pointer_down = false
	if dragging:
		dragging = false
		return
	if inventory_open:
		inventory_tap(event.position - overlay_offset())
		refresh()
		return
	var overlay_point: Vector2 = event.position - overlay_offset()
	if ability_open:
		if game.base:
			shop_tap(overlay_point)
			return
		for i in range(5):
			if ability_bounds(i).has_point(overlay_point):
				ability_open = false
				if i == 3:
					game.cycle_ranged_style()
				elif i == 2 or (i == 4 and game.companion_mode() != 0):
					if game.ability(i, game.hero):
						play_combat()
					else:
						game.message = "Способность пока недоступна"
				else:
					pending_ability = i
					game.message = "Выберите противника"
				refresh()
				return
		ability_open = false
		refresh()
		return
	if main_menu and not choosing:
		if MENU_PLAY.has_point(overlay_point):
			enter_menu_game(false)
		elif game.base and MENU_HERO.has_point(overlay_point):
			enter_menu_game(true)
		elif game.hero_class >= 0 and MENU_SAVE.has_point(overlay_point):
			save_notice = "Игра сохранена" if game.save_game() == OK else "Не удалось сохранить"
		return
	if choosing:
		if Rect2(35, 112, 66, 38).has_point(overlay_point):
			choosing = false
			main_menu = from_menu or game.hero_class < 0
			refresh()
			return
		for i in range(Balance.CLASSES.size()):
			if class_bounds(i).has_point(overlay_point):
				class_preview = i
				return
		if class_preview >= 0 and Rect2(100, 542, 312, 54).has_point(overlay_point):
			if not game.choose_class(class_preview):
				return
			choosing = false
			main_menu = false
			refresh()
		return
	if not game.base and clock < effects_until:
		return
	if not world_rect().has_point(event.position):
		return
	var point: Vector2 = event.position - Vector2(MAP_ORIGIN)
	var target: Vector2i
	if game.base:
		var town_point: Vector2 = event.position - TOWN_OFFSET
		if not build_mode and MERCHANT_BOUNDS.has_point(town_point):
			command(KEY_F)
			return
		target = Vector2i(((town_point - Vector2(OLD_TOWN_ORIGIN)) / TILE).floor())
		if selected != NO_PLOT and not game.plots.has(selected) and Rect2(24, 68, 464, 278).has_point(town_point):
			var choice := floori((town_point.y - 109) / 39.0)
			if game.build_plot(selected, choice):
				selected = NO_PLOT
				build_mode = false
			return
		if selected != NO_PLOT and game.plots.has(selected) and Rect2(24, 68, 464, 70).has_point(town_point):
			if Rect2(419, 77, 58, 51).has_point(town_point):
				building_action()
			return
		for at in game.plots:
			if building_bounds(at).has_point(town_point):
				route.clear()
				selected = at
				return
		selected = NO_PLOT
		if build_mode:
			if target.distance_to(town_hero) >= 2 and game.can_build_at(target):
				selected = target
			else:
				game.message = "Эта клетка занята или слишком близко к дороге"
			return
		if Rect2(224, 155, 64, 85).has_point(town_point):
			target = GATE
		if not town_floor(target):
			return
	if not game.base:
		target = Vector2i((point / (TILE * dungeon_scale) + camera_cell).floor())
		if pending_ability >= 0:
			if game.ability(pending_ability, target):
				pending_ability = -1
				play_combat()
				refresh()
			else:
				game.message = "Способность недоступна для этой цели"
			return
		if throw_item >= 0:
			game.selected_copy = throw_copy
			if game.item_action(throw_item, "throw", target):
				throw_item = -1
				play_combat()
			game.selected_copy = -1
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
	destination = target
	route_paused = false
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

func attribute_bounds(index: int) -> Rect2:
	return Rect2(49, 227 + index * 34, 414, 32)

func extra_gear_bounds(slot: int) -> Rect2:
	return Rect2(48 + (slot % 2) * 213, 262 + floori(slot / 2.0) * 43, 203, 38)

func visible_pack_slots() -> Array[int]:
	var slots: Array[int] = game.pack_slots()
	if pack_filter != 0:
		slots = slots.filter(func(item): return (item < 2) == (pack_filter == 1))
	if pack_sort:
		slots.sort_custom(func(a, b):
			return a > b)
	return slots

func inventory_tap(at: Vector2):
	if Rect2(427, 150, 45, 42).has_point(at) or not Rect2(28, 139, 456, 375).has_point(at):
		inventory_open = false
		storage_tab = false
		gear_tab = false
		upgrade_tab = false
		return
	if upgrade_tab:
		if Rect2(47, 147, 183, 43).has_point(at):
			upgrade_tab = false
			return
		for action in range(Traits.ACTIONS.size()):
			if shop_row(action + 2).has_point(at):
				var plain: bool = game.pack_trait(chosen_item, chosen_copy).is_empty()
				if game.improve_pack_item(chosen_item, chosen_copy, action) and plain:
					chosen_copy = game.item_count(chosen_item) - 1
				return
		return
	if gear_tab:
		if Rect2(47, 147, 183, 43).has_point(at):
			gear_tab = false
			return
		for slot in range(Equipment.SLOTS.size()):
			if extra_gear_bounds(slot).has_point(at):
				if game.remove_accessory(slot):
					play_combat()
					inventory_open = false
				return
		return
	if storage_tab:
		if Rect2(47, 147, 183, 43).has_point(at):
			storage_tab = false
			return
		for item in range(Balance.ITEM_NAMES.size()):
			if pack_bounds(item).has_point(at):
				chosen_item = item
				chosen_copy = 0
				return
		if Rect2(45, 410, 132, 52).has_point(at):
			game.selected_copy = chosen_copy
			game.move_storage(chosen_item, false)
			game.selected_copy = -1
		elif Rect2(189, 410, 132, 52).has_point(at):
			game.move_storage(chosen_item, true)
		elif Rect2(333, 410, 132, 52).has_point(at):
			game.toggle_item_protection(chosen_item)
		return
	if not stats_open and not attribute_tab:
		if Rect2(47, 307, 125, 28).has_point(at):
			pack_filter = (pack_filter + 1) % 3
			return
		if Rect2(178, 307, 125, 28).has_point(at):
			pack_sort = not pack_sort
			return
		if game.base and game.plots.values().has(5) and Rect2(313, 307, 148, 28).has_point(at):
			storage_tab = true
			return
	if stats_open and not attribute_tab and Rect2(49, 472, 414, 37).has_point(at) and at.x < 150:
		gear_tab = true
		return
	if Rect2(47, 147, 183, 43).has_point(at):
		attribute_tab = not attribute_tab
		return
	if attribute_tab and Rect2(28, 139, 456, 375).has_point(at) and not Rect2(427, 150, 45, 42).has_point(at):
		for index in range(Progression.ATTRIBUTES.size()):
			if attribute_bounds(index).has_point(at):
				game.raise_attribute(index)
				return
		return
	if not stats_open and not game.base and game.scroll > 0 and Rect2(45, 466, 420, 38).has_point(at):
		inventory_open = false
		command(KEY_R)
		return
	if Rect2(237, 151, 178, 36).has_point(at):
		stats_open = not stats_open
		return
	if stats_open and Rect2(49, 289, 414, 126).has_point(at):
		var index := floori((at.y - 289) / 42.0) * 3 + floori((at.x - 49) / 138.0)
		if perk_focus == index:
			game.spend_perk(index)
		perk_focus = index
		return
	if not Rect2(28, 139, 456, 375).has_point(at) or Rect2(427, 150, 45, 42).has_point(at):
		inventory_open = false
		return
	if stats_open:
		if Rect2(49, 472, 414, 37).has_point(at):
			var slot: int = 2 if at.x >= 285 else game.active_hand
			if game.unequip(slot):
				inventory_open = false
				play_combat()
				refresh()
			return
		for hand in range(2):
			if hand_bounds(hand).has_point(at):
				game.select_hand(hand)
				return
		return
	var slots := visible_pack_slots()
	for i in range(mini(slots.size(), Balance.PACK_CAPACITY)):
		if pack_bounds(i).has_point(at):
			chosen_item = slots[i]
			chosen_copy = slots.slice(0, i).count(chosen_item) if chosen_item >= 2 else 0
			return
	for i in range(3):
		if not Rect2(45 + i * 144, 410, 132, 52).has_point(at):
			continue
		if game.base and i == 2 and chosen_item >= 2 and chosen_copy < game.item_count(chosen_item) and game.plots.values().has(3):
			upgrade_tab = true
			return
		game.selected_copy = chosen_copy
		if i == 2 and not game.base and game.item_count(chosen_item) > 0:
			throw_copy = chosen_copy
			throw_item = chosen_item
			inventory_open = false
			game.message = "Куда кинуть? Тап по видимой клетке"
		elif i < 2 and game.item_action(chosen_item, "use" if i == 0 else "drop", game.hero):
			inventory_open = false
			play_combat()
		game.selected_copy = -1
		refresh()
		return

func pack_bounds(index: int) -> Rect2:
	return Rect2(46 + (index % 8) * 52, 207 + floori(index / 8.0) * 48, 47, 44)

func hand_bounds(hand: int) -> Rect2:
	return Rect2(49 + hand * 208, 250, 200, 34)

func item_icon(item: int) -> int:
	return 7 + item - Equipment.FIRST_ITEM if item >= Equipment.FIRST_ITEM else 2 if item == Balance.Item.GREATSWORD else item

func draw_inventory():
	panel(Rect2(28, 139, 456, 375))
	if upgrade_tab:
		panel(Rect2(47, 147, 183, 43))
		label_at(Vector2(56, 176), "Назад", 19)
		tile(Vector2(433, 155), 8, 206)
		label_at(Vector2(49, 224), Balance.ITEM_NAMES[chosen_item], 20)
		label_at(Vector2(49, 247), describe_copy(chosen_item, chosen_copy), 16)
		var captions := ["Уровень · 4 зол. 2 руды", "Заточка · от 3 зол.", "Перековка · 5 зол.", "Зачаровать · свиток", "Вставить руну", "Вставить камень", "Извлечь · 4 зол."]
		for action in range(captions.size()):
			var bounds := shop_row(action + 2)
			panel(bounds)
			label_at(bounds.position + Vector2(6, 26), captions[action], 14)
		label_at(Vector2(49, 478), game.message, 15)
		return
	if storage_tab or gear_tab:
		panel(Rect2(47, 147, 183, 43))
		label_at(Vector2(56, 176), "Назад", 19)
		tile(Vector2(433, 155), 8, 206)
		if gear_tab:
			label_at(Vector2(49, 224), "Экипировка · тап для снятия", 19)
			var loadout: Dictionary = game.extra_loadout()
			for slot in range(Equipment.SLOTS.size()):
				var bounds := extra_gear_bounds(slot)
				panel(bounds)
				var item: int = loadout.get(slot, -1)
				var name: String = Balance.ITEM_NAMES[item] if item >= 0 else "пусто"
				if slot == 8 and not game.relic.is_empty() and game.relic.equipped:
					name = "Печать хранителя"
				label_at(bounds.position + Vector2(5, 14), Equipment.SLOTS[slot], 13)
				label_at(bounds.position + Vector2(5, 31), name, 14)
		else:
			for item in range(Balance.ITEM_NAMES.size()):
				var bounds := pack_bounds(item)
				panel(bounds)
				if chosen_item == item:
					draw_rect(bounds, Color("e9be84"), false, 2)
				world_sprite(bounds.position + Vector2(3, 3), item_icon(item), 7)
				label_at(bounds.position + Vector2(29, 41), str(game.storage.get(item, 0)), 12)
			label_at(Vector2(49, 347), Balance.ITEM_NAMES[chosen_item], 19)
			label_at(Vector2(49, 377), "Рюкзак %d · склад %d" % [game.item_count(chosen_item), game.storage.get(chosen_item, 0)], 17)
			for index in range(3):
				var bounds := Rect2(45 + index * 144, 410, 132, 52)
				panel(bounds)
				label_at(bounds.position + Vector2(7, 32), ["Положить", "Забрать", "Снять защиту" if game.protected_item(chosen_item) else "Защитить"][index], 15)
		return
	panel(Rect2(47, 147, 183, 43))
	label_at(Vector2(56, 176), "Назад" if attribute_tab else "Характеристики", 18)
	panel(Rect2(237, 151, 178, 36))
	label_at(Vector2(248, 177), "Рюкзак" if stats_open else "Персонаж", 19)
	panel(Rect2(427, 150, 45, 42))
	tile(Vector2(433, 155), 8, 206)
	if attribute_tab:
		label_at(Vector2(49, 216), "Свободные очки: %d" % game.attribute_points(), 19)
		for index in range(Progression.ATTRIBUTES.size()):
			var bounds := attribute_bounds(index)
			panel(bounds)
			label_at(bounds.position + Vector2(8, 22), "%s %d · %s" % [Progression.ATTRIBUTES[index], game.attributes[index], Progression.ATTRIBUTE_TIPS[index]], 16)
		label_at(Vector2(49, 489), "Мастерство: " + " / ".join(PackedStringArray(game.mastery.map(func(rank): return str(rank)))), 16)
		return
	if stats_open:
		pixel_sprite(Vector2(47, 217), 4)
		label_at(Vector2(93, 233), "Урон %d   HP %d/%d   Уровень %d" % [game.attack_power(), game.hp, game.max_hp(), game.level], 18)
		var loadout: Array = game.banked_hands if game.base else game.hands
		for hand in range(2):
			var bounds := hand_bounds(hand)
			panel(bounds)
			var item: int = loadout[hand]
			var name: String = "Обе руки" if hand == 1 and loadout[0] == Balance.Item.GREATSWORD else ("Пусто" if item < 0 else Balance.ITEM_NAMES[item])
			label_at(bounds.position + Vector2(5, 23), ("%d  " % (hand + 1)) + name, 15)
			if game.active_hand == hand:
				draw_rect(bounds, Color("d8b486"), false, 2)
		for i in range(game.perks.size()):
			var bounds := Rect2(49 + (i % 3) * 138, 289 + (i / 3) * 42, 131, 37)
			panel(bounds)
			if perk_focus == i:
				draw_rect(bounds, Color("d8b486"), false, 2)
			var mark := " +" if game.can_spend_perk(i) else ""
			label_at(bounds.position + Vector2(7, 25), "%s %d%s" % [Balance.PERK_NAMES[i], game.perks[i], mark], 16)
		label_at(Vector2(49, 440), Balance.PERK_INFO[perk_focus], 16)
		label_at(Vector2(49, 464), "Очки: %d · повторный тап улучшает" % game.free_perks(), 16)
		panel(Rect2(49, 472, 97, 37))
		panel(Rect2(150, 472, 129, 37))
		panel(Rect2(285, 472, 178, 37))
		label_at(Vector2(55, 497), "Слоты", 16)
		label_at(Vector2(155, 497), "Снять оружие", 15)
		label_at(Vector2(292, 497), "Снять кольчугу", 16)
		return
	var slots := visible_pack_slots()
	var drawn_counts := {}
	var copies := {}
	for i in range(Balance.PACK_CAPACITY):
		var bounds := pack_bounds(i)
		panel(bounds)
		if i >= slots.size():
			continue
		var item := slots[i]
		var copy: int = copies.get(item, 0)
		copies[item] = copy + 1
		if chosen_item == item and (item < 2 or chosen_copy == copy):
			draw_rect(bounds, Color("e9be84"), false, 2)
		if not game.pack_trait(item, copy).is_empty():
			draw_circle(bounds.position + Vector2(40, 7), 3, Color("e4bb77"))
		world_sprite(bounds.position + Vector2(3, 3), item_icon(item), 7, Vector2(35, 35))
		if item < 2:
			var total: int = game.item_count(item) - int(drawn_counts.get(item, 0))
			var quantity := mini(total, Balance.STACK_LIMIT)
			drawn_counts[item] = int(drawn_counts.get(item, 0)) + quantity
			label_at(bounds.position + Vector2(33, 37), str(quantity), 14)
	for x in [47, 178]:
		panel(Rect2(x, 307, 125, 28))
	label_at(Vector2(53, 327), ["Все", "Расходники", "Экипировка"][pack_filter], 15)
	label_at(Vector2(184, 327), "Тип: обратно" if pack_sort else "Тип: прямо", 15)
	if game.base and game.plots.values().has(5):
		panel(Rect2(313, 307, 148, 28))
		label_at(Vector2(320, 327), "Склад", 15)
	label_at(Vector2(47, 354), Balance.ITEM_NAMES[chosen_item] + " · " + Balance.ITEM_RARITY[chosen_item], 18)
	label_at(Vector2(47, 377), Balance.ITEM_DETAILS[chosen_item], 17)
	if not game.pack_trait(chosen_item, chosen_copy).is_empty():
		label_at(Vector2(47, 400), describe_copy(chosen_item, chosen_copy), 15)
	elif Balance.ITEM_POWER.has(chosen_item):
		var loadout: Array = game.banked_hands if game.base else game.hands
		var difference: int = Balance.ITEM_POWER[chosen_item] - Balance.ITEM_POWER.get(loadout[game.active_hand], 0)
		label_at(Vector2(47, 400), "Сравнение с активной рукой: %+d урона" % difference, 16)
	else:
		label_at(Vector2(47, 400), "Занято %d / %d" % [slots.size(), Balance.PACK_CAPACITY], 16)
	for i in range(3):
		var bounds := Rect2(45 + i * 144, 410, 132, 52)
		panel(bounds)
		label_at(bounds.position + Vector2(8, 32), ["Надеть" if chosen_item >= Balance.Item.BLADE else "Использовать", "Выбросить", "Улучшить" if game.base and chosen_item >= 2 else "Кинуть"][i], 17)

	if not game.base and game.scroll > 0:
		panel(Rect2(45, 466, 420, 38))
		label_at(Vector2(55, 492), "Свиток возвращения ×1 · Использовать", 17)

func describe_copy(item: int, copy: int) -> String:
	var instance: Dictionary = game.pack_trait(item, copy)
	if instance.is_empty():
		return "Без свойств"
	return "%s +%d · ур. %d · заточка +%d%s" % [Traits.AFFIXES[instance.affix], instance.rank, instance.level, instance.temper, " · зачаровано" if instance.enchanted else ""]

func town_floor(pos: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, MAP_SIZE).has_point(pos) and not game.plots.has(pos)

func building_bounds(at: Vector2i) -> Rect2:
	return Rect2(Vector2(OLD_TOWN_ORIGIN + at * TILE) - Vector2(27, 51), Vector2(86, 82))

func town_action(pos: Vector2i):
	if pos == GATE:
		command(KEY_ENTER if game.saved_dungeon.is_empty() else KEY_M)

func building_action():
	match game.plots.get(selected, -1):
		0, 1: game.assign_resident(game.plots[selected])
		2:
			choosing = true
			class_preview = game.hero_class
			from_menu = false
			refresh()
		3: command(KEY_U)
		4:
			if game.crafted_blades > 0:
				game.claim_recipe()
			else:
				game.queue_recipe()
	queue_redraw()

func show_impact(pos: Vector2i, color: Color):
	impact_at = pos
	impact_time = clock
	impact_color = color

func _process(delta):
	clock += delta
	redraw_elapsed += delta
	effects = effects.filter(func(event): return clock - event.start < event.flight + 0.46)
	if redraw_elapsed >= 1.0 / 30.0:
		redraw_elapsed = fmod(redraw_elapsed, 1.0 / 30.0)
		queue_redraw()
	town_seconds += delta
	if town_seconds >= 1.0:
		town_seconds -= 1.0
		if game.settle_town() or (game.base and not game.town_job.is_empty()):
			queue_redraw()
	if route.is_empty() or route_paused or inventory_open or main_menu or choosing or ability_open:
		return
	next_step -= delta
	if next_step > 0 or (not game.base and clock < effects_until):
		return
	if game.base:
		town_hero = route.pop_front()
		slide()
		if route.is_empty():
			town_action(town_hero)
		next_step = 0.29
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
	game.step(next - before)
	play_combat()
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
	if game.base:
		route.clear()
		route_paused = false
	elif game.hero != destination and (before == game.hero or not game.combat.is_empty() or (game.traps.get(route.front(), false) if not route.is_empty() else false)):
		route_paused = true
	else:
		for at in game.enemies:
			if (not threat or game.enemies[at].get("windup", false)) and game.visible(at) and game.hero != destination:
				route_paused = true
				break
	next_step = 0.29
	refresh()

func label_at(point: Vector2, value: String, size: int = 20):
	draw_string(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("f4e6c3"))

func tile_position(pos: Vector2i) -> Vector2:
	return Vector2(MAP_ORIGIN) + (Vector2(pos) - camera_cell) * TILE

func tile(point: Vector2, index: int, row := 0, size := Vector2(32, 32)):
	draw_texture_rect_region(ATLAS, Rect2(point.round(), size), Rect2(index * 32, row, 32, 32))

func world_sprite(point: Vector2, index: int, row: int, size := Vector2(32, 32), tint := Color.WHITE):
	draw_texture_rect_region(WORLD_ART, Rect2(point.round(), size), Rect2(index * ART_TILE, row * ART_TILE, ART_TILE, ART_TILE), tint)

func pixel_sprite(point: Vector2, kind: int, moving := false, pose := 0, tint := Color.WHITE):
	soft_mask(Rect2(point + Vector2(0, 22), Vector2(32, 12)))
	if pose == 0 and moving:
		pose = 1 + int(clock * 11) % 2
	var index: int = maxi(0, game.hero_class) if kind == 4 else kind + 6
	world_sprite(point, index, 1 + pose, Vector2(32, 32), tint)
	if kind == 4:
		var worn: Array = game.equipment if game.base and not death_replay() else game.worn
		if worn[1]:
			world_sprite(point + Vector2(6, 12), 3, 7, Vector2(20, 15), tint)
		if worn[0]:
			world_sprite(point + Vector2(15, 7), 2, 7, Vector2(20, 20), tint)

func soft_mask(bounds: Rect2, glow := false):
	draw_texture_rect_region(ATLAS, bounds, Rect2(960, 64 if glow else 0, 64, 64))

func panel(bounds: Rect2):
	draw_rect(Rect2(bounds.position + Vector2(0, 2), bounds.size), Color("080e18a0"))
	draw_rect(bounds, Color("202c3aef"))
	draw_rect(bounds.grow(-2), Color("354459"), false, 1)
	draw_rect(bounds, Color("687181"), false, 1)
	draw_line(bounds.position + Vector2(5, 1), bounds.position + Vector2(bounds.size.x - 5, 1), Color("bc9c72"))

func _draw():
	draw_rect(get_viewport_rect(), Color("12141d"))
	draw_rect(world_rect(), Color("171d22"))
	if game.base and not death_replay():
		draw_town()
	else:
		draw_dungeon()
		draw_combat()
	label_at(Vector2(20, 33), "УБЕЖИЩЕ" if game.base and not death_replay() else "%s · %02d" % [World.biome(game.route_kind, game.floor_no), game.floor_no], 19)
	draw_rect(world_rect(), Color("666260"), false, 2)
	draw_hud()
	if inventory_open or choosing or main_menu or ability_open:
		if main_menu and not choosing:
			draw_texture_rect(DUSK_ART, get_viewport_rect(), false)
			draw_rect(get_viewport_rect(), Color("10172438"))
		else:
			draw_rect(get_viewport_rect(), Color("101824df"))
		draw_set_transform(overlay_offset())
		if ability_open:
			if game.base:
				draw_shop()
			else:
				draw_abilities()
		elif inventory_open:
			draw_inventory()
		elif choosing:
			draw_classes()
		else:
			draw_main_menu()
		draw_set_transform(Vector2.ZERO)

func draw_hud():
	draw_set_transform(HUD_ORIGIN)
	panel(Rect2(0, 0, 308, 484))
	pixel_sprite(Vector2(16, 22), 4)
	label_at(Vector2(61, 34), "Ур. %d   Урон %d" % [game.level, game.attack_power()], 22)
	label_at(Vector2(61, 59), "Здоровье  %d / %d" % [game.hp, game.max_hp()], 18)
	draw_rect(Rect2(18, 73, 272, 8), Color("3d2636"))
	draw_rect(Rect2(18, 73, 272.0 * game.hp / game.max_hp(), 8), Color("c86d70"))
	var resources := "%d зол.  %d дер.  %d кам.  %d руды" % [game.gold, game.wood, game.stone, game.ore]
	if not game.base:
		resources = "%d зол.  %d дер.  %d кам." % [game.pending, game.pending_wood, game.pending_stone]
	label_at(Vector2(18, 105), "Мана  %d / %d" % [game.mana, game.max_mana()], 15)
	draw_rect(Rect2(131, 96, 159, 7), Color("253647"))
	draw_rect(Rect2(131, 96, 159.0 * game.mana / game.max_mana(), 7), Color("67afbc"))
	label_at(Vector2(18, 127), resources, 18)
	label_at(Vector2(18, 154), "Опыт  %d / %d" % [game.xp, game.xp_goal()], 17)
	draw_rect(Rect2(18, 167, 272, 5), Color("423947"))
	draw_rect(Rect2(18, 167, 272.0 * game.xp / game.xp_goal(), 5), Color("c99b63"))
	var notice: String = game.message
	if game.base and not game.town_job.is_empty():
		notice = "Работа · осталось %d сек." % maxi(0, game.town_job.end - int(Time.get_unix_time_from_system()))
	if game.save_write_locked:
		notice = "Запись отключена. Прежнее сохранение защищено."
	elif game.last_save_error != OK:
		notice = "Ошибка записи сохранения"
	elif game.base and notice == "Добро пожаловать":
		notice = "Коснитесь ворот, чтобы начать вылазку."
	elif not game.base and notice == "Вылазка началась":
		notice = "Коснитесь клетки, чтобы идти. Возврат — лестница или свиток."
	if not game.base and (game.ward_turns > 0 or game.weakened_turns > 0):
		label_at(Vector2(18, 258), "Оберег %d · ослабление %d" % [game.ward_turns, game.weakened_turns], 16)
	if game.base:
		label_at(Vector2(18, 258), "Стройки %d · заказы %d" % [game.construction_queue.size(), game.production_queue.size()], 17)
	draw_multiline_string(font, Vector2(18, 211), notice, HORIZONTAL_ALIGNMENT_LEFT, 270, 17, 3, Color("e8d4ad"))
	draw_set_transform(Vector2.ZERO)
	for key in HUD_KEYS:
		if not buttons[key].visible:
			continue
		var at: Vector2 = buttons[key].position
		panel(Rect2(at, buttons[key].size))
		if key == KEY_F:
			label_at(at + Vector2(12, 30), "Торговец и ремесло" if game.base else "Способности", 19)
			continue
		var icon: int = HUD_KEYS.find(key)
		world_sprite(at + Vector2(10, 9), 8 + icon, 6, Vector2(34, 34), Color("78848c") if buttons[key].disabled else Color.WHITE)
		if key == KEY_H:
			label_at(at + Vector2(39, 47), str(game.potions), 13)

func shop_row(index: int) -> Rect2:
	return Rect2(45 + (index % 2) * 213, 219 + floori(index / 2.0) * 44, 207, 40)

func shop_tap(at: Vector2) -> void:
	if bestiary_open:
		bestiary_open = false
		return
	if not Rect2(28, 146, 456, 409).has_point(at):
		confirm_rebirth = false
		ability_open = false
		refresh()
		return
	for page in range(5):
		if Rect2(45 + page * 85, 161, 82, 42).has_point(at):
			confirm_rebirth = false
			shop_page = page
			return
	for index in range(12):
		if not shop_row(index).has_point(at):
			continue
		var changed := false
		match shop_page:
			0:
				if index == 0:
					shop_item = (shop_item + 1) % Balance.ITEM_NAMES.size()
					return
				if index in [1, 2, 3]:
					changed = game.trade(shop_item, index - 1)
				if index == 4:
					game.cycle_auto_tidy()
					return
				if index == 5:
					game.toggle_item_protection(shop_item)
					return
			1:
				if index < 4:
					changed = game.queue_artisan(["research", "potion", "seal", "scroll"][index])
				elif index == 4:
					changed = game.claim_potion()
				elif index in [5, 6, 7, 8]:
					changed = game.craft_insert((index - 5) % 2, index >= 7)
			2:
				if index < Forge.ACTIONS.size():
					changed = Forge.apply(game, index, shop_socket)
				elif index == 10:
					shop_socket = 1 - shop_socket
					return
				elif index == 11:
					game.toggle_relic()
					return
			3:
				if index < 4:
					changed = game.select_route(index)
				elif index < 7:
					changed = game.recruit_companion(index - 3)
				elif index == 7:
					game.toggle_companion()
					return
				elif index == 8:
					if confirm_rebirth:
						changed = game.reincarnate()
						confirm_rebirth = false
					elif game.level >= World.REBIRTH_LEVEL:
						confirm_rebirth = true
						return
				elif index == 9:
					if audio_muted:
						audio_muted = false
						audio_level = 1
					elif audio_level < 3:
						audio_level += 1
					else:
						audio_muted = true
					apply_sound_level()
					play_sound("loot")
					var settings := ConfigFile.new()
					settings.set_value("audio", "muted", audio_muted)
					settings.set_value("audio", "level", audio_level)
					settings.save("user://settings.cfg")
					return
				elif index == 10:
					game.cycle_companion_mode()
					return
				elif index == 11:
					bestiary_open = true
					return
			4:
				if index < 3:
					changed = game.hire_worker(index)
				elif index < 7:
					changed = game.queue_artisan(["plank", "ingot", "cloak", "helmet"][index - 3])
				elif index == 7:
					changed = game.claim_craft()
				elif index < 11:
					changed = game.buy_material(index - 8)
		if not changed:
			game.message = "Действие недоступно · проверьте условия и ресурсы"
		return

func draw_shop() -> void:
	panel(Rect2(28, 146, 456, 409))
	if bestiary_open:
		label_at(Vector2(48, 192), "Бестиарий · тап для выхода", 21)
		var names := {"0": "Слизень", "1": "Заклинатель", "2": "Дозорный", "boss_0": "Хранитель", "boss_1": "Хранитель Северной тропы", "boss_2": "Грозовой хранитель", "boss_3": "Хранитель Разлома"}
		var row := 0
		for key in names:
			var total: int = game.bestiary.get(key, 0)
			label_at(Vector2(48, 237 + row * 38), "%s · %d" % [names[key] if total > 0 else "Неизвестный противник", total], 17)
			row += 1
		return
	var pages := ["Торговец", "Ремесло", "Печать", "Мир", "Посёлок"]
	for page in range(5):
		var bounds := Rect2(45 + page * 85, 161, 82, 42)
		panel(bounds)
		if shop_page == page:
			draw_rect(bounds, Color("dab287"), false, 2)
		label_at(bounds.position + Vector2(9, 28), pages[page], 14)
	var rows: Array = []
	var status := ""
	match shop_page:
		0:
			rows = [Balance.ITEM_NAMES[shop_item], "Купить · %d зол." % Economy.BUY[shop_item] if Economy.BUY.has(shop_item) else "Нет в продаже", "Под защитой" if game.protected_item(shop_item) else "Продать · %d зол." % game.sale_price(shop_item), "Разобрать на руду", "Лишние ножи: " + ["хранить", "продать", "разобрать"][game.auto_tidy], "Снять защиту" if game.protected_item(shop_item) else "Защитить тип"]
			status = "В рюкзаке: %d · золото: %d" % [game.item_count(shop_item), game.gold]
		1:
			rows = ["Исследовать · 4д 3к 8з", "2 зелья · 2д 2з", "Печать · 4д 6к 12з", "Свиток · 2д 2к 6з", "Забрать зелье ×%d" % game.finished_potions, "Создать руну", "Создать камень", "Объединить руны", "Объединить камни"]
			status = "Мастерская %s · чертёж %s · очередь %d" % ["есть" if game.workshop else "нужна", "есть" if game.relic_blueprint else "у хранителя", game.artisan_tasks.size()]
		2:
			rows = Forge.ACTIONS.duplicate()
			var socket_name := "пусто"
			if not game.relic.is_empty() and not game.relic.sockets[shop_socket].is_empty():
				var gem: Array = game.relic.sockets[shop_socket]
				socket_name = ("%s %s" % ["руна" if gem[0] == 0 else "камень", "II" if gem[1] else "I"])
			rows.append("Гнездо %d: %s →" % [shop_socket + 1, socket_name])
			rows.append("Снять / надеть печать")
			if game.relic.is_empty():
				status = "Создайте печать по чертежу хранителя"
			else:
				var item: Dictionary = game.relic
				status = "Ур. %d +%d · %s %d · перековки %d · %s" % [item.level, item.temper, Forge.PREFIXES[item.affix], item.roll, item.reforges, "надета" if item.equipped else "снята"]
		3:
			rows = World.ROUTES.duplicate()
			if not game.frontier_cleared:
				rows[2] = "Острова · победите дозорного"
			rows.append_array(["Яйцо: скальный птенец", "Приручить лиса · 3д 8з", "Призвать светляка · свиток", "Спутник: " + ("с героем" if game.companion_active and game.companion > 0 else "в убежище"), "Подтвердить сброс уровня" if confirm_rebirth else "Реинкарнация · ур. 100", "Звук: " + ("выкл." if audio_muted else ["тихо", "средне", "громко"][audio_level - 1]), ["Атака", "Оборона", "Поддержка"][game.companion_mode()] + " · ранг %d" % game.companion_rank(), "Бестиарий"])
			status = "Маршрут: %s · спутник: %s" % [World.ROUTES[game.next_route], ["—", "птенец", "лис", "светляк"][game.companion]]
		4:
			for role in range(3):
				rows.append(Economy.ROLES[role] + (" · нанят" if game.staff.has(role) else " · 2д 12з"))
			rows.append_array(["Доска · 3 дерева", "Слиток · дерево, руда, 1з", "Плащ · 2 доски, 4з", "Шлем · 2 слитка, камень, 5з", "Забрать изделие ×%d" % game.craft_outputs.size(), "Купить дерево ×3 · 4з", "Купить камень ×3 · 5з", "Купить руду ×2 · 7з"])
			status = "Доски %d · слитки %d · работники %d/2" % [game.planks, game.ingots, game.staff.size()]
	for index in range(rows.size()):
		var bounds := shop_row(index)
		panel(bounds)
		label_at(bounds.position + Vector2(6, 26), rows[index], 14)
	label_at(Vector2(45, 510), status, 15)
	draw_multiline_string(font, Vector2(45, 532), game.message, HORIZONTAL_ALIGNMENT_LEFT, 417, 14, 1, Color("e8d4ad"))

func ability_bounds(index: int) -> Rect2:
	return Rect2(48, 218 + index * 53, 416, 47)

func draw_abilities():
	panel(Rect2(28, 160, 456, 338))
	label_at(Vector2(48, 200), "Способности", 25)
	var captions := [
		"Сильный удар · отдых %d" % game.power_cooldown,
		"Искра · 3 маны" if game.spells.has("bolt") else "Искра · 3 действия магией",
		"Оберег · 2 маны" if game.spells.has("ward") else "Оберег · 3 действия обороны",
		"Стрельба · %s" % ["По классу", "Лук", "Посох"][game.ranged_style],
		"Спутник · отдых %d" % game.companion_timer if game.companion > 0 and game.companion_active else "Спутник недоступен",
	]
	for i in range(captions.size()):
		var bounds := ability_bounds(i)
		panel(bounds)
		label_at(bounds.position + Vector2(12, 32), captions[i], 18)

func enter_menu_game(pick: bool):
	if game.base and (pick or game.hero_class < 0):
		choosing = true
		from_menu = true
		class_preview = game.hero_class if game.hero_class >= 0 else 0
	else:
		main_menu = false
	refresh()

func draw_main_menu():
	panel(Rect2(64, 148, 384, 454))
	soft_mask(Rect2(60, 140, 390, 208), true)
	world_sprite(Vector2(213, 167), 1, 6, Vector2(86, 98))
	draw_string(font, Vector2(84, 305), "Shadows Hero", HORIZONTAL_ALIGNMENT_CENTER, 344, 46, Color("f4e5c2"))
	label_at(Vector2(116, 338), ProjectSettings.get_setting("application/config/version") + " · Предрелизная сборка", 17)
	panel(MENU_PLAY)
	label_at(Vector2(122, 405), "Начать" if game.hero_class < 0 else "Продолжить", 24)
	if game.base:
		panel(MENU_HERO)
		label_at(Vector2(122, 478), "Выбор героя", 22)

	if game.hero_class >= 0:
		panel(MENU_SAVE)
		label_at(Vector2(122, 544), "Сохранить игру", 22)
	if game.save_write_locked:
		draw_multiline_string(font, Vector2(96, 588), "Сохранение защищено. Запись отключена.", HORIZONTAL_ALIGNMENT_LEFT, 330, 16, 2, Color("edb990"))
	elif not save_notice.is_empty():
		label_at(Vector2(98, 600), save_notice, 18)

func class_bounds(index: int) -> Rect2:
	return Rect2(35 + (index % 3) * 150, 347 + (index / 3) * 84, 142, 76)

func draw_classes():
	draw_rect(get_viewport_rect(), Color("101820fa"))
	panel(Rect2(22, 99, 468, 511))
	panel(Rect2(35, 112, 66, 38))
	label_at(Vector2(43, 138), "Назад", 16)
	var i := maxi(0, class_preview)
	soft_mask(Rect2(75, 140, 355, 210), true)
	world_sprite(Vector2(201, 146), i, 1, Vector2(102, 102))
	var name: String = Balance.CLASSES[i]
	label_at(Vector2(256 - font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x / 2, 282), name, 28)
	var bonus: String = Balance.CLASS_BONUSES[i]
	label_at(Vector2(256 - font.get_string_size(bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2, 318), bonus, 18)
	for index in range(Balance.CLASSES.size()):
		var bounds := class_bounds(index)
		panel(bounds)
		if class_preview == index:
			draw_rect(bounds, Color("d4b784"), false, 2)
		world_sprite(bounds.position + Vector2(49, 5), index, 1, Vector2(42, 42))
		label_at(bounds.position + Vector2(11, 64), Balance.CLASSES[index], 17)
	panel(Rect2(100, 542, 312, 54))
	label_at(Vector2(120, 577), "Выбрать героя" if game.class_available(i) else "%s %d / %d" % [Progression.TRAINS[i], game.mastery[i], Progression.THRESHOLDS[i]], 22)

func play_combat():
	if not game.combat.is_empty():
		var style: int = game.combat[0].style
		play_sound("spell" if style == 2 else "arrow" if style == 1 else "strike")
	elif game.message != previous_sound_notice and game.message.begins_with("Подобрано"):
		play_sound("loot")
	previous_sound_notice = game.message
	enemy_motion.clear()
	for pos in game.enemies:
		var id = game.enemies[pos].get("uid", game.enemies[pos].id)
		if enemy_last.has(id) and enemy_last[id] != pos:
			enemy_motion[pos] = [enemy_last[id], clock]
	var delay := 0.0
	for event in game.combat:
		if not game.visible(event.from) and not event.hero_hit:
			continue
		var item: Dictionary = event.duplicate()
		item.start = clock + delay
		item.flight = 0.55 if event.style != 0 else 0.0
		effects.append(item)
		delay += 0.24 if item.flight > 0.0 else 0.1
	if delay > 0.0:
		effects_until = clock + delay + 0.40
		if death_replay():
			effects_until = maxf(effects_until, effects.back().start + effects.back().flight + 0.40)

func combat_pose(cell: Vector2i, is_hero: bool) -> int:
	for effect in effects:
		var elapsed: float = clock - effect.start
		if elapsed < 0:
			continue
		if effect.from == cell and effect.hero_hit != is_hero and elapsed < 0.16:
			return 3
		if effect.to == cell and effect.hero_hit == is_hero and elapsed >= effect.flight and elapsed < effect.flight + 0.16:
			return 4
	return 0

func death_replay() -> bool:
	return game.base and game.message.begins_with("Гибель") and clock < effects_until

func draw_combat():
	for event in effects:
		var elapsed: float = clock - event.start
		if elapsed < 0:
			continue
		var color := Color("f27b75") if event.hero_hit else Color("f5cf93")
		var target := Vector2(MAP_ORIGIN) + (tile_position(event.to) + Vector2(16, 15) - Vector2(MAP_ORIGIN)) * dungeon_scale
		if elapsed < event.flight and (not game.base or death_replay()):
			var origin := Vector2(MAP_ORIGIN) + (tile_position(event.from) + Vector2(16, 15) - Vector2(MAP_ORIGIN)) * dungeon_scale
			var point := origin.lerp(target, elapsed / float(event.flight))
			var trail := (target - origin).normalized() * 12
			if not world_rect().has_point(point) or not world_rect().has_point(point - trail):
				continue
			color = Color("f3ce87") if event.style == 1 else Color("cda1ff")
			draw_line(point - trail, point, color, 2 if event.style == 1 else 4)
			if event.style == 1:
				var side := trail.orthogonal().normalized() * 3
				var wing := point - trail.normalized() * 6
				draw_colored_polygon(PackedVector2Array([point, wing + side, wing - side]), Color("fff2d5"))
			else:
				draw_circle(point, 7, Color(color, 0.32))
				draw_circle(point, 3, Color("fff2d5"))
		if not world_rect().has_point(target):
			continue
		var hit: float = elapsed - event.flight
		if hit >= 0 and hit < 0.46:
			if event.hero_hit and hit < 0.15:
				draw_rect(world_rect(), Color(0.92, 0.14, 0.25, 0.23 * (1.0 - hit / 0.15)))
			if event.damage > 0 and (not game.base or death_replay()):
				draw_circle(target, 7 + hit * 20, Color(color, 0.27 * (1.0 - hit / 0.46)))
				draw_string(font, target + Vector2(-12, -14 - hit * 44), "−%d" % event.damage, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, color)

func draw_town():
	draw_set_transform(TOWN_OFFSET)
	for y in range(-1, MAP_SIZE.y + 1):
		for x in range(-2, MAP_SIZE.x + 2):
			var at := Vector2(OLD_TOWN_ORIGIN + Vector2i(x, y) * TILE)
			var inside := Rect2i(Vector2i.ZERO, MAP_SIZE).has_point(Vector2i(x, y))
			var road := inside and (x in [6, 7, 8] or y in [7, 12])
			world_sprite(at, (8 if road else 6) + posmod(x + y * 3, 2), 0)
			if not road and (y == 0 or x in [0, 14]) and (x + 2 * y) % 3 != 0:
				world_sprite(at, 6, 6)
			elif not road and (x * 3 + y * 5) % 8 == 1:
				tile(at, 1, 170)
	if build_mode:
		for y in range(3, 12):
			for x in range(2, 13):
				var cell := Vector2i(x, y)
				if game.can_build_at(cell) and cell.distance_to(town_hero) >= 2:
					draw_rect(Rect2(Vector2(OLD_TOWN_ORIGIN + cell * TILE) + Vector2(12, 12), Vector2(8, 8)), Color("a4c0a486"))
	for order in game.construction_queue:
		var bounds := building_bounds(order.cell)
		draw_rect(bounds, Color("bfa57480"), false, 2)
		label_at(bounds.position + Vector2(5, 46), "Стройка", 15)
	for pos in game.plots:
		var bounds := building_bounds(pos)
		var kind: int = game.plots[pos]
		soft_mask(Rect2(bounds.position + Vector2(0, 60), Vector2(90, 25)))
		draw_texture_rect_region(WORLD_ART, bounds, Rect2((kind if kind < 5 else 2) * 144, 384, 144, 144))
		if kind < 2:
			tile(bounds.position + Vector2(31, 47), 1 if kind == 0 else 9, 132, Vector2(24, 24))
		if pos == selected:
			draw_rect(bounds, Color("d4b784"), false, 2)
	world_sprite(Vector2(224, 155), 1, 6, Vector2(64, 76))
	torch(Vector2(204, 197), 0.0)
	torch(Vector2(280, 197), 2.0)
	tile(Vector2(321, 281), 11, 132)
	tile(Vector2(389, 275), 0, 170)
	world_sprite(Vector2(62, 400), 7, 6)
	tile(Vector2(117, 305), 3, 170)
	var workplace := Vector2(240, 320)
	var started := 0
	var cycle := 55.0
	if not game.construction_queue.is_empty():
		var order: Dictionary = game.construction_queue.front()
		workplace = building_bounds(order.cell).get_center()
		started = order.start
		cycle = float(order.end - order.start)
	else:
		var task: int = 4 if not game.production_queue.is_empty() else game.resident_assignment
		if task == -1:
			task = 1 if game.production.has(1) else 0
		for pos in game.plots:
			if game.plots[pos] == task:
				workplace = Vector2(OLD_TOWN_ORIGIN + Vector2i(pos) * TILE) + Vector2(0, 17)
				started = game.timber_at if task == 0 else game.quarry_at
				break
	for role in game.staff:
		for pos in game.plots:
			var destination_kind: int = 4 if role == 2 else role
			if game.plots[pos] != destination_kind:
				continue
			var post := Vector2(OLD_TOWN_ORIGIN + Vector2i(pos) * TILE)
			draw_worker(Vector2(192 + role * 14, 339), post + Vector2(2, 12), game.timber_at if role == 0 else game.quarry_at, 55.0, 1 + role)
	draw_worker(Vector2(224, 329), workplace, started, cycle, 0)
	pixel_sprite(Vector2(OLD_TOWN_ORIGIN) + hero_display * TILE, 4, movement != null and movement.is_running())
	pixel_sprite(MERCHANT_BOUNDS.position + Vector2(7, 5), 2)
	label_at(MERCHANT_BOUNDS.position + Vector2(-5, -4), "Мира", 15)
	if selected != NO_PLOT:
		draw_building_panel()
	draw_set_transform(Vector2.ZERO)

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
	if not game.plots.has(selected):
		panel(Rect2(24, 68, 464, 278))
		label_at(Vector2(38, 97), "Что построить?", 23)
		for i in range(Balance.BUILD_NAMES.size()):
			var bounds := Rect2(35, 109 + i * 39, 442, 36)
			panel(bounds)
			label_at(bounds.position + Vector2(10, 25), "%s · %d дер. / %d кам." % [Balance.BUILD_NAMES[i], Balance.BUILD_WOOD[i], Balance.BUILD_STONE[i]], 17)
		return
	var kind: int = game.plots[selected]
	panel(Rect2(24, 68, 464, 70))
	label_at(Vector2(38, 96), Balance.BUILD_NAMES[kind], 23)
	var info := ["Назначить Тарена · дерево", "Назначить Тарена · камень и руда", "Сменить класс", "Улучшить оружие · 10 зол. + 1 руда", "Клинок · 2 дер. / 3 кам. / 5 зол.", "Дерево %d · камень %d · золото %d" % [game.wood, game.stone, game.gold]]
	label_at(Vector2(38, 121), "Забрать готовый клинок ×%d" % game.crafted_blades if kind == 4 and game.crafted_blades > 0 else info[kind], 17)
	if kind != 5:
		panel(Rect2(419, 77, 58, 51))
		tile(Vector2(431, 86), 1 if kind == 2 else 5, 206)

func torch(at: Vector2, phase: float):
	var beat := sin(clock * 9.0 + phase)
	soft_mask(Rect2(at - Vector2(28, 32), Vector2(86, 86) + Vector2.ONE * beat * 3), true)
	tile(at + Vector2(0, roundf(beat)), 3, 132)
	draw_rect(Rect2(at + Vector2(16, 5 - fposmod(clock * 13.0 + phase, 8.0)), Vector2(2, 2)), Color("fed58a"))

func draw_dungeon():
	draw_set_transform(Vector2(MAP_ORIGIN) * (1.0 - dungeon_scale), 0, Vector2.ONE * dungeon_scale)
	draw_rect(Rect2(Vector2(MAP_ORIGIN), view_cells() * TILE), Color("11151d"))
	var first := Vector2i(camera_cell.floor()).max(Vector2i.ZERO)
	var last := Vector2i((camera_cell + view_cells()).ceil()).min(Vector2i(Model.W, Model.H))
	for y in range(first.y, last.y):
		for x in range(first.x, last.x):
			var pos := Vector2i(x, y)
			if not game.seen.has(pos):
				continue
			var at := tile_position(pos)
			var lit: bool = game.visible(pos)
			var variation := posmod(pos.x * 7 + pos.y * 13, 2)
			if not game.tiles.has(pos):
				draw_rect(Rect2(at, Vector2(32, 32)), Color("171923"))
				if game.tiles.has(pos + Vector2i.DOWN):
					world_sprite(at, 10, 0)
				if game.tiles.has(pos + Vector2i.RIGHT):
					draw_rect(Rect2(at + Vector2(25, 0), Vector2(7, 32)), Color("494651"))
				if posmod(pos.x * 7 + pos.y * 11, 9) == 1:
					world_sprite(at, 3, 6)
				if posmod(pos.x * 13 + pos.y * 9, 17) == 2:
					torch(at, pos.x + pos.y)
				if not lit:
					draw_rect(Rect2(at, Vector2(32, 32)), Color("110f1b9a"))
				continue
			var terrain: int = 2 * ((game.floor_no - 1) % 3)
			if game.route_kind == World.Route.FRONTIER and game.floor_no == 1:
				terrain = 6
			elif game.route_kind == World.Route.ISLANDS:
				terrain = 11
			elif game.route_kind == World.Route.ABYSS:
				terrain = 13
			world_sprite(at, terrain + variation, 0)
			if game.route_kind == World.Route.FRONTIER and game.floor_no == 1 and posmod(pos.x * 17 + pos.y * 11, 23) == 5:
				if not game.enemies.has(pos) and not game.loot.has(pos) and not game.features.has(pos) and not game.ground.has(pos) and not game.chests.has(pos) and not game.traps.has(pos) and not game.doors.has(pos) and pos not in [game.exit_pos, game.stairs]:
					world_sprite(at, 6, 6)
			if posmod(pos.x * 13 + pos.y * 17, 11) == 5:
				world_sprite(at, 5, 6)
			if posmod(pos.x * 11 + pos.y * 7, 19) == 3:
				world_sprite(at, 4, 6)
				draw_rect(Rect2(at + Vector2(13, 16 + roundf(sin(clock * 12))), Vector2(8, 4)), Color("efd39857"))
			if not lit:
				draw_rect(Rect2(at, Vector2(32, 32)), Color("110f1b9a"))
			if lit:
				for edge in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
					if not game.tiles.has(pos + edge):
						soft_mask(Rect2(at + Vector2(edge) * 14 - Vector2(9, 9), Vector2(50, 50)))
			if game.doors.has(pos):
				var across := game.door_axis(pos) == 1
				var left_post := Vector2(13, 0) if across else Vector2(0, 13)
				var right_post := Vector2(13, 28) if across else Vector2(28, 13)
				draw_rect(Rect2(at + left_post, Vector2(5, 4)), Color("a2a19e"))
				draw_rect(Rect2(at + right_post, Vector2(5, 4)), Color("a2a19e"))
				if not game.doors[pos]:
					draw_rect(Rect2(at + (Vector2(13, 3) if across else Vector2(3, 13)), Vector2(5, 26) if across else Vector2(26, 5)), Color("b1815c"))
					draw_rect(Rect2(at + Vector2(15, 15), Vector2(3, 3)), Color("f6ca83"))
			if pos == game.exit_pos or pos == game.stairs:
				world_sprite(at, 0 if pos == game.exit_pos else 1, 6)
			if game.special_room.has_point(pos):
				draw_rect(Rect2(at, Vector2(32, 32)), Color("386c7840") if game.floor_no == 2 else Color("c19c6026"))
			if game.traps.has(pos):
				var plate := Rect2(at + Vector2(8, 9), Vector2(16, 14))
				draw_rect(plate, Color("36353a"))
				draw_rect(plate, Color("ce926a") if game.traps[pos] else Color("696468"), false, 1)
				for point in [Vector2(11, 12), Vector2(20, 12), Vector2(11, 18), Vector2(20, 18)]:
					draw_rect(Rect2(at + point, Vector2(2, 2)), Color("938686"))
			if game.chests.has(pos):
				var opened: bool = game.chests[pos].opened
				world_sprite(at, 2, 6, Vector2(32, 32), Color("797772") if opened else Color.WHITE)
				if opened:
					draw_line(at + Vector2(6, 12), at + Vector2(25, 12), Color("161418"), 2.0)
			match game.features.get(pos, ""):
				"fork": world_sprite(at, 1, 6, Vector2(32, 32), Color("e7b478"))
				"altar":
					draw_rect(Rect2(at + Vector2(8, 13), Vector2(16, 12)), Color("826d91"))
					draw_line(at + Vector2(9, 13), at + Vector2(23, 13), Color("ebc7e8"), 2)
				"portal":
					draw_arc(at + Vector2(16, 15), 10, 0, TAU, 20, Color("75bfc4"), 3)
				"spent": draw_rect(Rect2(at + Vector2(12, 17), Vector2(8, 4)), Color("57505b"))
			if game.loot.has(pos):
				var drop = game.loot[pos]
				world_sprite(at + Vector2(5, 5), 4 + (0 if drop is int else drop.kind), 7, Vector2(23, 23))
			if game.ground.has(pos) and not game.ground[pos].is_empty():
				var item: int = game.ground[pos].keys()[0]
				world_sprite(at + Vector2(5, 5), item_icon(item), 7, Vector2(22, 22))
			if not lit:
				draw_rect(Rect2(at, Vector2(32, 32)), Color("10131b55"))
	for pos in game.enemies:
		var at := tile_position(pos)
		var sprite_at := at
		var lit: bool = game.visible(pos)
		if enemy_motion.has(pos):
			var trace: Array = enemy_motion[pos]
			var progress := clampf((clock - trace[1]) / 0.29, 0, 1)
			sprite_at = tile_position(trace[0]).lerp(at, progress)
			lit = lit or (progress < 1.0 and game.visible(trace[0]))
		if not lit:
			continue
		var kind: int = game.enemies[pos].kind
		pixel_sprite(sprite_at, kind, not sprite_at.is_equal_approx(at), combat_pose(pos, false))
		if game.enemies[pos].get("elite", false):
			draw_circle(sprite_at + Vector2(26, 6), 3, Color("efbb70"))
		if game.enemies[pos].get("windup", false):
			draw_rect(Rect2(at + Vector2(3, 3), Vector2(26, 26)), Color("df725b"), false, 2)
		if kind == 3:
			draw_rect(Rect2(sprite_at + Vector2(6, 3), Vector2(20, 3)), Color("e1a962"))
	var hero_render := Vector2(game.hero) if death_replay() else hero_display
	var hero_at := Vector2(MAP_ORIGIN) + (hero_render - Vector2(camera_cell)) * TILE
	if impact_color == Color("ffd69c") and clock - impact_time < 0.12:
		hero_at += Vector2(impact_at - game.hero).normalized() * (1.0 - (clock - impact_time) / 0.12) * 7.0
	var hit_flash := clock - impact_time < 0.15
	var hero_pose := combat_pose(game.hero, true)
	if hero_pose == 0 and hit_flash and impact_color == Color("ffd69c"):
		hero_pose = 3
	var tint := Color(1, 1, 1, clampf((effects_until - clock) / 0.36, 0, 1)) if death_replay() else Color.WHITE
	if game.companion_active and game.companion > 0:
		var buddy := (hero_at + Vector2(-4, 14 + sin(clock * 8.0) * 3)).round()
		world_sprite(buddy - Vector2(4, 5), 9 + game.companion, 3, Vector2(18, 18))
	pixel_sprite(hero_at, 4, movement != null and movement.is_running(), hero_pose, tint)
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
	var bounds := world_rect()
	var viewport := get_viewport_rect().size
	draw_rect(Rect2(0, 0, viewport.x, bounds.position.y), Color("12141d"))
	draw_rect(Rect2(0, bounds.position.y, bounds.position.x, bounds.size.y), Color("12141d"))
	draw_rect(Rect2(bounds.end.x, bounds.position.y, viewport.x - bounds.end.x, bounds.size.y), Color("12141d"))
	draw_rect(Rect2(0, bounds.end.y, viewport.x, viewport.y - bounds.end.y), Color("12141d"))
