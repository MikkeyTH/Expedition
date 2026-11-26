extends RefCounted
const Balance = preload("res://systems/balance.gd")
const Dungeon = preload("res://systems/dungeon.gd")
const SaveStore = preload("res://systems/save_store.gd")
const Turns = preload("res://systems/turns.gd")
const W = Dungeon.W
const H = Dungeon.H
var run_id := ""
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
var hp = Balance.START_HP
var level = 1
var xp = 0
var gold = 0
var pending = 0
var weapon = Balance.START_WEAPON
var scroll = 1
var potions := 2
var knives := 2
var ground := {}
var floors := {}
var chests := {}
var traps := {}
var special_room := Rect2i()
var room_kind := ""
var doors := {}
var equipment: Array = [false, false]
var worn: Array = [false, false]
var gear := [0, 0]
var banked_gear := [0, 0]
var perks := [0, 0, 0, 0, 0, 0, 0, 0, 0]
var plots := {}
var ore := 0
var production := {}
var base = true
var wood := 0
var stone := 0
var pending_wood := 0
var pending_stone := 0
var workshop := false
var quarry_at := 0
var town_job := {}
var saved_dungeon := {}
const OLD_PLOTS := [Vector2i(11, 6), Vector2i(3, 6), Vector2i(3, 11), Vector2i(11, 11), Vector2i(7, 11)]
var hero_class := -1
var timber_at := 0
var combat: Array[Dictionary] = []
var message = "Добро пожаловать"
func save_game() -> Error:
	var state := {
		"version": SaveStore.VERSION, "run_id": run_id, "level": level, "xp": xp, "gold": gold, "weapon": weapon,
		"base": base, "floor_no": floor_no, "pending": pending, "scroll": scroll,
		"hp": hp, "hero": hero, "tiles": tiles, "seen": seen, "enemies": enemies,
		"loot": loot, "rng_state": rng.state,
		"wood": wood, "stone": stone, "pending_wood": pending_wood,
		"pending_stone": pending_stone, "workshop": workshop,
		"quarry_at": quarry_at, "town_job": town_job, "potions": potions,
		"saved_dungeon": saved_dungeon, "hero_class": hero_class, "timber_at": timber_at,
		"knives": knives, "ground": ground,
		"chests": chests, "traps": traps, "special_room": special_room, "room_kind": room_kind,
		"banked_gear": banked_gear, "doors": doors, "equipment": equipment, "worn": worn, "gear": gear,
		"perks": perks, "floors": floors, "plots": plots, "ore": ore, "production": production,
	}
	last_save_error = SaveStore.write_snapshot(save_path, state)
	if last_save_error == OK:
		SaveStore.write_snapshot(save_path + ".bak", state)
	return last_save_error

func load_game() -> void:
	var found := false
	for path in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		found = true
		var state := SaveStore.read_snapshot(path)
		if not state.is_empty() and restore(state):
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
	run_id = str(state.get("run_id", ""))
	read_floor_features(state)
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
	hero_class = clampi(int(state.get("hero_class", -1)), -1, Balance.CLASSES.size() - 1)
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
	if base and index >= 0 and index < Balance.CLASSES.size():
		hero_class = index
		hp = max_hp()
		save_game()

func attack_power() -> int:
	return Balance.attack_power(weapon, level, perks[0], (equipment if base else worn)[0])

func max_hp():
	return Balance.max_hp(level, perks[1], perks[7], hero_class)
func generate(seed_value = null):
	if seed_value != null:
		rng.seed = seed_value
	if run_id.is_empty():
		run_id = new_run_id()
	var floor_data := Dungeon.generate(rng, exit_pos, stairs, floor_no, level, run_id)
	tiles = floor_data.tiles
	enemies = floor_data.enemies
	loot = floor_data.loot
	ground = floor_data.ground
	doors = floor_data.doors
	read_floor_features(floor_data)
	hero = exit_pos
	seen = {}
	update_seen()

func read_floor_features(record: Dictionary) -> void:
	chests = record.get("chests", {}) if record.get("chests") is Dictionary else {}
	traps = record.get("traps", {}) if record.get("traps") is Dictionary else {}
	special_room = record.get("special_room", Rect2i()) if record.get("special_room") is Rect2i else Rect2i()
	room_kind = str(record.get("room_kind", ""))

func floor_snapshot() -> Dictionary:
	return {
		"tiles": tiles, "seen": seen, "loot": loot, "ground": ground, "doors": doors, "enemies": enemies,
		"chests": chests, "traps": traps, "special_room": special_room, "room_kind": room_kind,
	}

func new_run_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

func door_axis(pos: Vector2i) -> int:
	return Dungeon.door_axis(tiles, pos)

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
		if at.x != previous.x and at.y != previous.y and not sight_open(Vector2i(at.x, previous.y)) and not sight_open(Vector2i(previous.x, at.y)):
			return false
		if i < count and not sight_open(at):
			return false
		previous = at
	return true

func sight_open(pos: Vector2i) -> bool:
	return tiles.has(pos) and doors.get(pos, true)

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
		run_id = saved_dungeon.get("run_id", run_id)
		floor_no = saved_dungeon.floor_no
		floors = saved_dungeon.get("floors", {})
		tiles = saved_dungeon.tiles
		seen = saved_dungeon.seen
		enemies = saved_dungeon.enemies
		loot = saved_dungeon.loot
		ground = saved_dungeon.get("ground", {})
		doors = saved_dungeon.get("doors", {})
		read_floor_features(saved_dungeon)
		validate_doors()
		scroll = saved_dungeon.get("scroll", 1)
		potions = saved_dungeon.get("potions", 2)
		knives = saved_dungeon.get("knives", 2)
		hero = saved_dungeon.get("return_pos", exit_pos)
		update_seen()
	else:
		run_id = new_run_id()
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
		saved_dungeon = floor_snapshot()
		saved_dungeon.merge({
			"floor_no": floor_no, "run_id": run_id, "potions": potions, "knives": knives,
			"scroll": scroll, "return_pos": hero, "floors": floors,
		})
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
		var entering_room := not room_kind.is_empty() and not special_room.has_point(hero) and special_room.has_point(p)
		hero = p
		if entering_room:
			message = room_kind
		if traps.get(p, false):
			traps[p] = false
			var damage: int = Balance.TRAP_DAMAGE[floor_no - 1]
			hp -= damage
			combat.clear()
			combat.append({"from": p, "to": p, "damage": damage, "style": 0, "hero_hit": true})
			message = "Плита-ловушка · −%d HP" % damage
			if hp <= 0:
				return_base(false)
			else:
				turn(false)
			return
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
			for i in range(Balance.ITEM_NAMES.size()):
				var quantity: int = ground[p].get(i, 0)
				if quantity > 0:
					obtained.append("%s ×%d" % [Balance.ITEM_NAMES[i], quantity])
			ground.erase(p)
		if chests.has(p) and not chests[p].opened:
			var chest: Dictionary = chests[p]
			chest.opened = true
			pending += int(chest.gold)
			var item: int = chest.item
			if item == Balance.Item.POTION:
				potions += 1
			else:
				gear[item - Balance.Item.BLADE] += 1
			obtained.append("Золото ×%d" % chest.gold)
			obtained.append("%s ×1" % Balance.ITEM_NAMES[item])
		if not obtained.is_empty():
			message = "Подобрано: " + ", ".join(obtained)
	turn()
func can_shoot(target: Vector2i) -> bool:
	if base or hero_class not in [1, 2] or not enemies.has(target) or not visible(target):
		return false
	var delta: Vector2i = target - hero
	return maxi(absi(delta.x), absi(delta.y)) <= Balance.ATTACK_RANGE[hero_class] + int(perks[8])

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
		drink_potion()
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
		attack(target, false, Balance.KNIFE_DAMAGE)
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
	var damage: int = thrown if thrown else Balance.attack_damage(attack_power(), ranged, hero_class, perks[3])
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

func turn(reset_combat := true):
	if reset_combat:
		combat.clear()
	if not Turns.resolve(self):
		return_base(false)
		return
	update_seen()
	save_game()

func upgrade_weapon() -> void:
	if not base or not plots.values().has(3):
		return
	if gold < Balance.UPGRADE_COST.z or ore < Balance.UPGRADE_COST.y:
		message = "Нужно %d золота и %d руда" % [Balance.UPGRADE_COST.z, Balance.UPGRADE_COST.y]
		return
	gold -= Balance.UPGRADE_COST.z
	ore -= Balance.UPGRADE_COST.y
	weapon += 1
	message = "Оружие улучшено"
	save_game()

func drink_potion() -> void:
	if base or potions <= 0 or hp >= max_hp():
		return
	potions -= 1
	hp = mini(max_hp(), hp + Balance.POTION_HEAL + 6 * int(perks[4]))
	message = "Зелье выпито"
	turn()

func use_stairs() -> void:
	if base:
		return
	if hero == exit_pos:
		if floor_no == 1:
			return_base(true)
		else:
			enter_floor(floor_no - 1, true)
	elif hero == stairs:
		if floor_no < Balance.MAX_DEPTH:
			enter_floor(floor_no + 1, false)
		else:
			message = "Это последний ярус. Обратно — по лестнице вверх."

func enter_floor(number: int, ascending: bool):
	floors[floor_no] = floor_snapshot()
	floor_no = number
	if floors.has(number):
		var record: Dictionary = floors[number]
		tiles = record.tiles
		seen = record.seen
		loot = record.loot
		ground = record.ground
		doors = record.doors
		enemies = record.enemies
		read_floor_features(record)
		floors.erase(number)
	else:
		generate()
	var landing: Vector2i = stairs if ascending else exit_pos
	hero = landing
	if enemies.has(landing):
		for direction in Turns.CHASE_DIRS:
			var nearby: Vector2i = landing + direction
			if legal(landing, nearby) and not enemies.has(nearby) and doors.get(nearby, true):
				hero = nearby
				break
	update_seen()
	message = "Подъём на ярус %d" % floor_no if ascending else "Спуск на ярус %d" % floor_no
	save_game()

func xp_goal() -> int:
	return Balance.xp_goal(level)


func order_town_job(kind: String, now := int(Time.get_unix_time_from_system())) -> void:
	if not base:
		return
	settle_town(now)
	if not town_job.is_empty():
		message = "Житель уже занят"
		return
	if not Balance.JOBS.has(kind):
		return
	if (kind == "workshop" and workshop) or (kind == "quarry" and quarry_at > 0) or (kind == "sword" and not workshop):
		return
	var job: Dictionary = Balance.JOBS[kind]
	var cost: Vector3i = job.cost
	if wood < cost.x or stone < cost.y or gold < cost.z:
		message = "Нужно: %d дерева, %d камня, %d золота" % [cost.x, cost.y, cost.z]
		return
	wood -= cost.x
	stone -= cost.y
	gold -= cost.z
	town_job = {"kind": kind, "end": now + int(job.seconds)}
	message = "Житель приступил к работе"
	save_game()

func settle_town(now := int(Time.get_unix_time_from_system())) -> bool:
	var changed := false
	if production.has(0) and timber_at > 0 and now >= timber_at + Balance.TIMBER_INTERVAL:
		var quantity := floori((now - timber_at) / float(Balance.TIMBER_INTERVAL))
		wood += quantity
		timber_at += quantity * Balance.TIMBER_INTERVAL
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
	if production.has(1) and quarry_at > 0 and now >= quarry_at + Balance.QUARRY_INTERVAL:
		var quantity := floori((now - quarry_at) / float(Balance.QUARRY_INTERVAL))
		stone += quantity
		ore += quantity
		quarry_at += quantity * Balance.QUARRY_INTERVAL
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
	if not base or not can_build_at(plot) or kind < 0 or kind >= Balance.BUILD_NAMES.size() or plots.has(plot) or plots.values().has(kind):
		return false
	if wood < Balance.BUILD_WOOD[kind] or stone < Balance.BUILD_STONE[kind]:
		message = "Нужно %d дерева и %d камня" % [Balance.BUILD_WOOD[kind], Balance.BUILD_STONE[kind]]
		return false
	wood -= Balance.BUILD_WOOD[kind]
	stone -= Balance.BUILD_STONE[kind]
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
	message = "Построено: " + Balance.BUILD_NAMES[kind]
	save_game()
	return true
