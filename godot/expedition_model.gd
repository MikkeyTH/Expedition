extends RefCounted
const W = 25
const H = 19
const LEGACY_SAVE = "user://expedition.json"
var save_path := "user://expedition-v1.dat"
var last_save_error := OK
var rng = RandomNumberGenerator.new()
var tiles = {}
var seen = {}
var enemies = {}
var loot = {}
var hero = Vector2i(2,2)
var exit_pos = Vector2i(2,2)
var stairs = Vector2i(22,16)
var floor_no = 1
var hp = 30
var level = 1
var xp = 0
var gold = 0
var pending = 0
var weapon = 5
var scroll = 1
var potions := 2
var knives := 2
var ground := {}
var floors := {}
const PERK_NAMES := ["Удар", "Живучесть", "Защита", "Точность", "Лекарь", "Доспех", "Трофеи", "Закалка", "Дозор"]
const PERK_INFO := ["+1 урон", "+5 HP", "−1 входящий урон", "+1 дальний урон", "+6 от зелья", "−1 входящий урон", "+2 золота за победу", "+6 HP", "+1 дальность"]
const CHASE_DIRS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
var doors := {}
var equipment: Array = [false, false]
var worn: Array = [false, false]
var gear := [0, 0]
var banked_gear := [0, 0]
var perks := [0, 0, 0, 0, 0, 0, 0, 0, 0]
var plots := {}
var ore := 0
var production := {}
const BUILD_NAMES := ["Лесопилка", "Рудник", "Дом", "Кузница", "Мастерская"]
const BUILD_WOOD := [0, 3, 4, 6, 5]
const BUILD_STONE := [0, 0, 2, 4, 5]
const ITEM_NAMES := ["Лечебное зелье", "Метательный нож", "Клинок рубежа", "Кольчуга"]
const ITEM_DETAILS := ["Восстанавливает до 14 HP.", "При броске наносит 6 урона цели.", "Оружейная накладка · +2 урона.", "Броня · −1 входящего урона."]
var base = true
var wood := 0
var stone := 0
var pending_wood := 0
var pending_stone := 0
var workshop := false
var quarry_at := 0
var town_job := {}
var saved_dungeon := {}
const CLASSES := ["Страж", "Следопыт", "Маг", "Дуэлянт", "Алхимик", "Хранитель"]
const ATTACK_RANGE := [1, 5, 5, 1, 1, 1]
const CLASS_BONUSES := ["+6 к максимальному здоровью", "Лук: 5 клеток, +1 к урону стрелой", "Посох: дальность 5 клеток", "+2 урона в ближнем бою", "+2 зелья в новой вылазке", "−1 входящего урона"]
const OLD_PLOTS := [Vector2i(11, 6), Vector2i(3, 6), Vector2i(3, 11), Vector2i(11, 11), Vector2i(7, 11)]
var hero_class := -1
var timber_at := 0
var combat: Array[Dictionary] = []
var message = "Добро пожаловать"
func save_game() -> Error:
	var state := {
		"version": 1, "level": level, "xp": xp, "gold": gold, "weapon": weapon,
		"base": base, "floor_no": floor_no, "pending": pending, "scroll": scroll,
		"hp": hp, "hero": hero, "tiles": tiles, "seen": seen, "enemies": enemies,
		"loot": loot, "rng_state": rng.state,
		"wood": wood, "stone": stone, "pending_wood": pending_wood,
		"pending_stone": pending_stone, "workshop": workshop,
		"quarry_at": quarry_at, "town_job": town_job, "potions": potions,
		"saved_dungeon": saved_dungeon, "hero_class": hero_class, "timber_at": timber_at,
		"knives": knives, "ground": ground,
		"banked_gear": banked_gear, "doors": doors, "equipment": equipment, "worn": worn, "gear": gear,
		"perks": perks, "floors": floors, "plots": plots, "ore": ore, "production": production,
	}
	last_save_error = write_snapshot(save_path, state)
	if last_save_error == OK:
		write_snapshot(save_path + ".bak", state)
	return last_save_error

func write_snapshot(path: String, state: Dictionary) -> Error:
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_var(state)
	file.flush()
	var result := file.get_error()
	file.close()
	return DirAccess.rename_absolute(temporary, path) if result == OK else result

func load_game() -> void:
	var found := false
	for path in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		found = true
		var file := FileAccess.open(path, FileAccess.READ)
		var state = file.get_var() if file else null
		if state is Dictionary and state.get("version") == 1 and restore(state):
			if path != save_path:
				message = "Восстановлено из резервной копии"
			return
	if found:
		message = "Сохранение повреждено"
		return
	if save_path != "user://expedition-v1.dat" or not FileAccess.file_exists(LEGACY_SAVE):
		return
	var legacy = JSON.parse_string(FileAccess.get_file_as_string(LEGACY_SAVE))
	if legacy is Dictionary:
		level = maxi(1, int(legacy.get("level", 1)))
		xp = maxi(0, int(legacy.get("xp", 0)))
		gold = maxi(0, int(legacy.get("gold", 0)))
		weapon = maxi(1, int(legacy.get("weapon", 5)))
		hp = max_hp()
		save_game()

func restore(state: Dictionary) -> bool:
	for key in ["level", "xp", "gold", "weapon", "floor_no", "pending", "scroll", "hp", "rng_state"]:
		if typeof(state.get(key)) != TYPE_INT:
			return false
	for key in ["tiles", "seen", "enemies", "loot"]:
		if typeof(state.get(key)) != TYPE_DICTIONARY:
			return false
	if typeof(state.get("base")) != TYPE_BOOL or typeof(state.get("hero")) != TYPE_VECTOR2I:
		return false
	if state.level < 1 or state.gold < 0 or state.weapon < 1 or state.hp < 1:
		return false
	if not state.base and not state.tiles.has(state.hero):
		return false
	for pos in state.enemies:
		var enemy = state.enemies[pos]
		if not state.tiles.has(pos) or not enemy is Dictionary:
			return false
		for key in ["id", "hp", "kind", "damage"]:
			if typeof(enemy.get(key)) != TYPE_INT:
				return false
	doors = state.get("doors", {})
	equipment = state.get("equipment", [false, false])
	worn = state.get("worn", equipment.duplicate())
	gear = state.get("gear", [0, 0])
	banked_gear = state.get("banked_gear", [0, 0])
	var prior_perks = state.get("perks", [])
	if prior_perks is Array:
		for i in range(mini(prior_perks.size(), perks.size())):
			perks[i] = maxi(0, int(prior_perks[i]))
	floors = state.get("floors", {}) if state.get("floors") is Dictionary else {}
	plots = state.get("plots", {})
	ore = maxi(0, int(state.get("ore", 0)))
	production = state.get("production", {})
	hero_class = clampi(int(state.get("hero_class", -1)), -1, CLASSES.size() - 1)
	timber_at = maxi(0, int(state.get("timber_at", 0)))
	level = state.level
	xp = state.xp
	gold = state.gold
	weapon = state.weapon
	base = state.base
	floor_no = state.floor_no
	pending = state.pending
	scroll = state.scroll
	hp = state.hp
	hero = state.hero
	tiles = state.tiles
	seen = state.seen
	enemies = state.enemies
	loot = state.loot
	validate_doors()
	knives = maxi(0, int(state.get("knives", 2)))
	ground = state.get("ground", {}) if state.get("ground") is Dictionary else {}
	rng.state = state.rng_state
	potions = maxi(0, int(state.get("potions", 2)))
	wood = maxi(0, int(state.get("wood", 0)))
	stone = maxi(0, int(state.get("stone", 0)))
	pending_wood = maxi(0, int(state.get("pending_wood", 0)))
	pending_stone = maxi(0, int(state.get("pending_stone", 0)))
	workshop = state.get("workshop", false) == true
	quarry_at = maxi(0, int(state.get("quarry_at", 0)))
	var job = state.get("town_job", {})
	if job is Dictionary and job.get("kind") in ["workshop", "quarry", "sword"] and job.get("end") is int:
		town_job = job
	var dungeon = state.get("saved_dungeon", {})
	if dungeon is Dictionary and dungeon.get("floor_no") is int:
		if dungeon.get("tiles") is Dictionary and dungeon.get("seen") is Dictionary and dungeon.get("loot") is Dictionary and dungeon.get("enemies") is Dictionary:
			saved_dungeon = dungeon
			if not state.has("banked_gear"):
				banked_gear = dungeon.get("gear", [0, 0])
	message = "Поселение" if base else "Вылазка восстановлена"
	if not state.has("plots"):
		if quarry_at > 0:
			plots[OLD_PLOTS[4]] = 1
			production[1] = true
		if workshop:
			plots[OLD_PLOTS[3]] = 4
	for pos in plots.keys():
		if pos is int and pos >= 0 and pos < OLD_PLOTS.size():
			plots[OLD_PLOTS[pos]] = plots[pos]
			plots.erase(pos)
	return true

func choose_class(index: int) -> void:
	if base and index >= 0 and index < CLASSES.size():
		hero_class = index
		hp = max_hp()
		save_game()

func attack_power() -> int:
	return int(weapon) + int((level - 1) / 3) + int(perks[0]) + (2 if (equipment if base else worn)[0] else 0)

func max_hp():
	return 30 + (level-1)*5 + int(perks[1]) * 5 + (6 if hero_class == 0 else 0) + 6 * int(perks[7])
func carve(p:Vector2i):
	if p.x>0 and p.x<W-1 and p.y>0 and p.y<H-1: tiles[p]=true
func generate(seed_value = null):
	if seed_value != null:
		rng.seed = seed_value
	tiles = {}; seen = {}; enemies = {}; loot = {}; ground = {}; doors = {}
	var last = exit_pos
	for i in range(8):
		var c = Vector2i(rng.randi_range(3,W-4),rng.randi_range(3,H-4))
		if i==7: c=stairs
		for x in range(c.x-2,c.x+3):
			for y in range(c.y-2,c.y+3): carve(Vector2i(x,y))
		while last.x != c.x:
			last.x += signi(c.x-last.x); carve(last)
		while last.y != c.y:
			last.y += signi(c.y-last.y); carve(last)
	carve(exit_pos)
	hero=exit_pos
	var cells = tiles.keys()
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var cell = cells[i]
		cells[i] = cells[j]
		cells[j] = cell
	for p in cells:
		if p.distance_to(hero)<5 or p==stairs: continue
		if enemies.size() < 5 + floor_no * 2:
			var id := int(enemies.size())
			var kind := posmod(id, 3)
			var boss: bool = floor_no == 3 and id == 0
			enemies[p] = {
				"id": id, "kind": 3 if boss else kind,
				"hp": 25 + level * 2 if boss else 4 + kind + level + floor_no * 2,
				"damage": 5 + (level >> 2) if boss else 1 + floor_no + (level >> 2),
			}
		elif loot.size() < 9:
			loot[p] = {"kind": loot.size() % 3, "count": rng.randi_range(3, 9) * floor_no}
		elif ground.size() < 3:
			ground[p] = {[2, 3, 1][ground.size()]: 1}
	for pos in tiles:
		if pos.distance_to(exit_pos) < 4 or pos.distance_to(stairs) < 2 or enemies.has(pos) or loot.has(pos) or ground.has(pos):
			continue
		if door_axis(pos) == 0:
			continue
		if doors.keys().all(func(other): return Vector2i(other).distance_to(pos) >= 4):
			doors[pos] = false
	update_seen()
func door_axis(pos: Vector2i) -> int:
	if not tiles.has(pos):
		return 0
	var left: bool = tiles.has(pos + Vector2i.LEFT)
	var right: bool = tiles.has(pos + Vector2i.RIGHT)
	var up: bool = tiles.has(pos + Vector2i.UP)
	var down: bool = tiles.has(pos + Vector2i.DOWN)
	if left and right and not up and not down:
		return 1
	if up and down and not left and not right:
		return 2
	return 0

func validate_doors():
	for pos in doors.keys():
		if not pos is Vector2i or door_axis(pos) == 0:
			doors.erase(pos)

func visible(pos: Vector2i) -> bool:
	if hero.distance_to(pos) > 6:
		return false
	var count := maxi(absi(pos.x - hero.x), absi(pos.y - hero.y))
	var previous: Vector2i = hero
	for i in range(1, count + 1):
		var at := Vector2i(Vector2(hero).lerp(Vector2(pos), float(i) / count).round())
		if at.x != previous.x and at.y != previous.y and not tiles.has(Vector2i(at.x, previous.y)) and not tiles.has(Vector2i(previous.x, at.y)):
			return false
		if i < count and (not tiles.has(at) or (doors.has(at) and not doors[at])):
			return false
		previous = at
	return true

func update_seen():
	for y in range(maxi(0, hero.y - 6), mini(H, hero.y + 7)):
		for x in range(maxi(0, hero.x - 6), mini(W, hero.x + 7)):
			var pos := Vector2i(x, y)
			if visible(pos):
				seen[pos] = true
func start_run(resume := false):
	base = false
	floor_no = 1
	floors = {}
	pending = 0
	pending_wood = 0
	pending_stone = 0
	potions = 4 if hero_class == 4 else 2
	knives = 2
	gear = banked_gear.duplicate()
	worn = equipment.duplicate()
	scroll = 1
	hp = max_hp()
	if resume and not saved_dungeon.is_empty():
		floor_no = saved_dungeon.floor_no
		floors = saved_dungeon.get("floors", {})
		tiles = saved_dungeon.tiles
		seen = saved_dungeon.seen
		enemies = saved_dungeon.enemies
		loot = saved_dungeon.loot
		ground = saved_dungeon.get("ground", {})
		doors = saved_dungeon.get("doors", {})
		validate_doors()
		scroll = saved_dungeon.get("scroll", 1)
		potions = saved_dungeon.get("potions", 2)
		knives = saved_dungeon.get("knives", 2)
		hero = saved_dungeon.get("return_pos", exit_pos)
		update_seen()
	else:
		generate()
	saved_dungeon.clear()
	message = "Вылазка началась"
	save_game()
func use_return_scroll() -> bool:
	if base or scroll <= 0:
		return false
	scroll -= 1
	combat.clear()
	return_base(true)
	return true

func return_base(success: bool, completed := false):
	if success and not completed:
		saved_dungeon = {
			"floor_no": floor_no, "tiles": tiles, "seen": seen,
			"enemies": enemies, "loot": loot, "ground": ground, "potions": potions, "knives": knives, "doors": doors, "scroll": scroll, "return_pos": hero, "floors": floors,
		}
	if success:
		banked_gear = gear.duplicate()
		equipment = worn.duplicate()
		gold += pending
		wood += pending_wood
		stone += pending_stone
	pending_wood = 0
	pending_stone = 0
	message = "Добыча сохранена" if success else "Гибель: добыча потеряна"
	pending=0; base=true; hp=max_hp(); save_game()
func legal(from: Vector2i, to: Vector2i) -> bool:
	var delta := to - from
	if absi(delta.x) > 1 or absi(delta.y) > 1 or not tiles.has(to):
		return false
	if delta == Vector2i.ZERO:
		return false
	if delta.x == 0 or delta.y == 0:
		return true
	if doors.has(from) or doors.has(to):
		return false
	var horizontal := Vector2i(to.x, from.y)
	var vertical := Vector2i(from.x, to.y)
	return (tiles.has(horizontal) and doors.get(horizontal, true)) or (tiles.has(vertical) and doors.get(vertical, true))

func step(d:Vector2i):
	var p=hero+d
	if not legal(hero, p): return
	if doors.has(p) and not doors[p]:
		doors[p] = true
		message = "Дверь открыта"
		turn()
		return
	if enemies.has(p):
		attack(p)
		return
	else:
		hero = p
		var obtained: PackedStringArray = []
		if loot.has(p):
			var drop = loot[p]
			var kind: int = 0 if drop is int else drop.kind
			var count: int = drop if drop is int else drop.count
			match kind:
				0: pending += count
				1: pending_wood += count
				2: pending_stone += count
			obtained.append("%s ×%d" % [["Золото", "Дерево", "Камень"][kind], count])
			loot.erase(p)
		if ground.has(p):
			potions += ground[p].get(0, 0)
			knives += ground[p].get(1, 0)
			for i in range(2):
				gear[i] += ground[p].get(i + 2, 0)
			for i in range(ITEM_NAMES.size()):
				var quantity: int = ground[p].get(i, 0)
				if quantity > 0:
					obtained.append("%s ×%d" % [ITEM_NAMES[i], quantity])
			ground.erase(p)
		if not obtained.is_empty():
			message = "Подобрано: " + ", ".join(obtained)
	turn()
func can_shoot(target: Vector2i) -> bool:
	if base or hero_class not in [1, 2] or not enemies.has(target) or not visible(target):
		return false
	var delta: Vector2i = target - hero
	return maxi(absi(delta.x), absi(delta.y)) <= ATTACK_RANGE[hero_class] + int(perks[8])

func item_count(item: int) -> int:
	return potions if item == 0 else knives if item == 1 else int(gear[item - 2]) if item in [2, 3] else 0

func item_action(item: int, action: String, target: Vector2i) -> bool:
	if base or item_count(item) <= 0:
		return false
	if action == "use":
		if item in [2, 3]:
			if worn[item - 2]:
				return false
			worn[item - 2] = true
			gear[item - 2] -= 1
			message = "Снаряжение надето"
			turn()
			return true
		if item != 0 or hp >= max_hp():
			return false
		act(KEY_H)
		return true
	if action != "drop" and action != "throw":
		return false
	if action == "drop":
		target = hero
	else:
		var offset: Vector2i = (target - Vector2i(hero)).abs()
		if maxi(offset.x, offset.y) > 5 or not tiles.has(target) or not visible(target):
			message = "Выберите видимую клетку в пределах 5 шагов"
			return false
	if item == 0:
		potions -= 1
	elif item == 1:
		knives -= 1
	else:
		gear[item - 2] -= 1
	var stack: Dictionary = ground.get(target, {})
	stack[item] = stack.get(item, 0) + 1
	ground[target] = stack
	if action == "drop":
		combat.clear()
		message = "Предмет оставлен на полу"
		save_game()
	elif item == 1 and enemies.has(target):
		attack(target, false, 6)
	else:
		combat.clear()
		combat.append({"from": hero, "to": target, "damage": 0, "style": 1, "hero_hit": false})
		message = "Предмет брошен"
		turn(false)
	return true

func attack(target: Vector2i, ranged := false, thrown := 0) -> void:
	if not enemies.has(target) or (thrown == 0 and (not can_shoot(target) if ranged else not legal(hero, target))):
		return
	combat.clear()
	var damage: int = thrown if thrown else attack_power() - (1 if ranged else 0) + (1 if ranged and hero_class == 1 else 2 if not ranged and hero_class == 3 else 0) + (int(perks[3]) if ranged else 0)
	combat.append({"from": hero, "to": target, "damage": damage, "style": 1 if thrown else hero_class if ranged else 0, "hero_hit": false})
	enemies[target].hp -= damage
	if enemies[target].hp <= 0:
		var kind: int = enemies[target].kind
		enemies.erase(target)
		pending += (15 if kind == 3 else 3 * floor_no) + 2 * int(perks[6])
		xp += 8 if kind == 3 else 2
		while xp >= xp_goal():
			xp -= xp_goal()
			level += 1
			hp = mini(max_hp(), hp + 5)
		message = "Мини-босс побеждён" if kind == 3 else "Враг побеждён"
	turn(false)

func chase_step(start: Vector2i) -> Vector2i:
	var frontier: Array[Vector2i] = [start]
	var parent := {start: start}
	var index := 0
	var best := start
	while index < frontier.size():
		var at := frontier[index]
		index += 1
		if at.distance_squared_to(hero) < best.distance_squared_to(hero):
			best = at
		if at == hero:
			break
		for direction in CHASE_DIRS:
			var next: Vector2i = at + direction
			if parent.has(next) or not legal(at, next) or (next != hero and enemies.has(next)):
				continue
			parent[next] = at
			frontier.append(next)
	while parent[best] != start:
		best = parent[best]
	return best

func turn(reset_combat := true):
	if reset_combat:
		combat.clear()
	var order: Array = enemies.keys()
	order.sort_custom(func(a, b): return enemies[a].id < enemies[b].id)
	var ids := {}
	for pos in order:
		ids[pos] = enemies[pos].id
	for p in order:
		if not enemies.has(p) or enemies[p].id != ids[p]:
			continue
		var e=enemies[p]
		var dist=hero.distance_to(p)
		var detected := visible(p)
		if detected:
			e.alert = true
		var caster: bool = e.kind == 1
		var ranged: bool = caster and dist <= 5 and visible(p)
		var retreat: Vector2i = p + (p - Vector2i(hero)).sign()
		if ranged and dist <= 2 and legal(p, retreat) and not enemies.has(retreat) and doors.get(retreat, true):
			enemies.erase(p)
			enemies[retreat] = e
		elif ranged or (not caster and dist <= 1.5 and legal(p, hero)):
			var damage := maxi(1, e.damage - (1 if worn[1] else 0) - int(perks[2]) - (1 if hero_class == 5 else 0) - int(perks[5]))
			combat.append({"from": p, "to": hero, "damage": damage, "style": 2 if caster else 0, "hero_hit": true})
			hp -= damage
		elif e.get("alert", false):
			var q := chase_step(p)
			if q != p and q != hero:
				if doors.has(q) and not doors[q]:
					doors[q] = true
				else:
					enemies.erase(p)
					enemies[q] = e
		if hp<=0: return_base(false); return
	update_seen()
	save_game()
func act(k):
	combat.clear()
	if base:
		if k==KEY_ENTER: start_run()
		if k==KEY_M and not saved_dungeon.is_empty(): start_run(true)
		if k == KEY_U and plots.values().has(3):
			if gold < 10 or ore < 1:
				message = "Нужно 10 золота и 1 руда"
			else:
				gold -= 10
				ore -= 1
				weapon += 1
				message = "Оружие улучшено"
				save_game()
	else:
		var dirs={KEY_W:Vector2i(0,-1),KEY_S:Vector2i(0,1),KEY_A:Vector2i(-1,0),KEY_D:Vector2i(1,0),KEY_Q:Vector2i(-1,-1),KEY_E:Vector2i(1,-1),KEY_Z:Vector2i(-1,1),KEY_C:Vector2i(1,1),KEY_UP:Vector2i(0,-1),KEY_DOWN:Vector2i(0,1),KEY_LEFT:Vector2i(-1,0),KEY_RIGHT:Vector2i(1,0)}
		if dirs.has(k): step(dirs[k])
		elif k == KEY_R:
			use_return_scroll()
		elif k == KEY_SPACE:
			turn()
		elif k == KEY_H and potions > 0 and hp < max_hp():
			potions -= 1
			hp = mini(max_hp(), hp + 14 + 6 * int(perks[4]))
			message = "Зелье выпито"
			turn()
		elif k == KEY_ENTER:
			if hero == exit_pos:
				if floor_no == 1:
					return_base(true)
				else:
					enter_floor(floor_no - 1, true)
			elif hero == stairs:
				if floor_no < 3:
					enter_floor(floor_no + 1, false)
				else:
					message = "Это последний ярус. Обратно — по лестнице вверх."

func enter_floor(number: int, ascending: bool):
	floors[floor_no] = {"tiles": tiles, "seen": seen, "loot": loot, "ground": ground, "doors": doors, "enemies": enemies}
	floor_no = number
	if floors.has(number):
		var record: Dictionary = floors[number]
		tiles = record.tiles
		seen = record.seen
		loot = record.loot
		ground = record.ground
		doors = record.doors
		enemies = record.enemies
		floors.erase(number)
	else:
		generate()
	var landing: Vector2i = stairs if ascending else exit_pos
	hero = landing
	if enemies.has(landing):
		for direction in CHASE_DIRS:
			var nearby: Vector2i = landing + direction
			if legal(landing, nearby) and not enemies.has(nearby) and doors.get(nearby, true):
				hero = nearby
				break
	update_seen()
	message = "Подъём на ярус %d" % floor_no if ascending else "Спуск на ярус %d" % floor_no
	save_game()

func xp_goal() -> int:
	return 8 * level + 1


func order_town_job(kind: String, now := int(Time.get_unix_time_from_system())) -> void:
	if not base:
		return
	settle_town(now)
	if not town_job.is_empty():
		message = "Житель уже занят"
		return
	var cost: Vector3i
	var duration: int
	match kind:
		"workshop":
			if workshop: return
			cost = Vector3i(5, 5, 0)
			duration = 30
		"quarry":
			if quarry_at > 0: return
			cost = Vector3i(8, 0, 5)
			duration = 45
		"sword":
			if not workshop: return
			cost = Vector3i(2, 3, 5)
			duration = 25
		_: return
	if wood < cost.x or stone < cost.y or gold < cost.z:
		message = "Нужно: %d дерева, %d камня, %d золота" % [cost.x, cost.y, cost.z]
		return
	wood -= cost.x
	stone -= cost.y
	gold -= cost.z
	town_job = {"kind": kind, "end": now + duration}
	message = "Житель приступил к работе"
	save_game()

func settle_town(now := int(Time.get_unix_time_from_system())) -> bool:
	var changed := false
	if production.has(0) and timber_at > 0 and now >= timber_at + 55:
		var quantity := floori((now - timber_at) / 55.0)
		wood += quantity
		timber_at += quantity * 55
		changed = true
	if not town_job.is_empty() and now >= town_job.end:
		match town_job.kind:
			"workshop":
				workshop = true
				message = "Мастерская построена"
			"quarry":
				quarry_at = town_job.end
				production[1] = true
				message = "Каменоломня построена"
			"sword":
				weapon += 1
				message = "Кузнец изготовил меч"
		town_job.clear()
		changed = true
	if production.has(1) and quarry_at > 0 and now >= quarry_at + 60:
		var quantity := floori((now - quarry_at) / 60.0)
		stone += quantity
		ore += quantity
		quarry_at += quantity * 60
		changed = true
	if changed:
		save_game()
	return changed

func free_perks() -> int:
	var spent := 0
	for rank in perks:
		spent += int(rank)
	return maxi(0, int(level) - 1 - spent)

func can_spend_perk(index: int) -> bool:
	if index < 0 or index >= perks.size() or free_perks() <= 0:
		return false
	return index < 3 or (perks[index] == 0 and perks[index - 3] >= (2 if index < 6 else 1))

func spend_perk(index: int):
	if not can_spend_perk(index):
		return
	perks[index] += 1
	if index == 1 or index == 7:
		hp += 5 if index == 1 else 6
	save_game()


func can_build_at(plot: Vector2i) -> bool:
	if plot.x < 2 or plot.x > 12 or plot.y < 3 or plot.y > 11 or absi(plot.x - 7) <= 1:
		return false
	for at in plots:
		if absi(at.x - plot.x) < 3 and absi(at.y - plot.y) < 3:
			return false
	return true

func build_plot(plot: Vector2i, kind: int) -> bool:
	if not base or not can_build_at(plot) or kind < 0 or kind >= BUILD_NAMES.size() or plots.has(plot) or plots.values().has(kind):
		return false
	if wood < BUILD_WOOD[kind] or stone < BUILD_STONE[kind]:
		message = "Нужно %d дерева и %d камня" % [BUILD_WOOD[kind], BUILD_STONE[kind]]
		return false
	wood -= BUILD_WOOD[kind]
	stone -= BUILD_STONE[kind]
	plots[plot] = kind
	var now := int(Time.get_unix_time_from_system())
	if kind == 0:
		production[0] = true
		timber_at = now
	elif kind == 1:
		production[1] = true
		quarry_at = now
	elif kind == 4:
		workshop = true
	message = "Построено: " + BUILD_NAMES[kind]
	save_game()
	return true
