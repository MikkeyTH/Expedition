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
const ITEM_NAMES := ["Лечебное зелье", "Метательный нож"]
const ITEM_DETAILS := ["Восстанавливает до 14 HP.", "При броске наносит 6 урона цели."]
var base = true
var wood := 0
var stone := 0
var pending_wood := 0
var pending_stone := 0
var workshop := false
var quarry_at := 0
var town_job := {}
var saved_dungeon := {}
const CLASSES := ["Страж", "Следопыт", "Маг"]
const ATTACK_RANGE := [1, 5, 4]
var hero_class := -1
var timber_at := 0
var surface_ready := {"wood": 0, "stone": 0}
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
		"surface_ready": surface_ready, "knives": knives, "ground": ground,
	}
	var temporary := save_path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if not file:
		last_save_error = FileAccess.get_open_error()
		return last_save_error
	file.store_var(state)
	file.flush()
	last_save_error = file.get_error()
	file.close()
	if last_save_error == OK:
		last_save_error = DirAccess.rename_absolute(temporary, save_path)
	return last_save_error

func load_game() -> void:
	if FileAccess.file_exists(save_path):
		var file := FileAccess.open(save_path, FileAccess.READ)
		var state = file.get_var() if file else null
		if state is Dictionary and state.get("version") == 1 and restore(state):
			return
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
	hero_class = clampi(int(state.get("hero_class", -1)), -1, 2)
	timber_at = maxi(0, int(state.get("timber_at", 0)))
	var saved_surface = state.get("surface_ready", {})
	if saved_surface is Dictionary:
		for resource in surface_ready:
			surface_ready[resource] = maxi(0, int(saved_surface.get(resource, 0)))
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
	message = "Поселение" if base else "Вылазка восстановлена"
	return true

func choose_class(index: int) -> void:
	if base and index >= 0 and index < CLASSES.size():
		hero_class = index
		if timber_at == 0:
			timber_at = int(Time.get_unix_time_from_system())
		save_game()

func gather(resource: String) -> void:
	var now := int(Time.get_unix_time_from_system())
	if not base or not surface_ready.has(resource):
		return
	if now < surface_ready[resource]:
		message = "Ресурс восстановится через %d сек." % (surface_ready[resource] - now)
		return
	surface_ready[resource] = now + 35
	if resource == "wood":
		wood += 2
		message = "Добыто дерево ×2"
	else:
		stone += 2
		message = "Добыт камень ×2"
	save_game()

func attack_power() -> int:
	return int(weapon) + int((level - 1) / 3)

func max_hp():
	return 30 + (level-1)*5
func carve(p:Vector2i):
	if p.x>0 and p.x<W-1 and p.y>0 and p.y<H-1: tiles[p]=true
func generate(seed_value = null):
	if seed_value != null:
		rng.seed = seed_value
	tiles = {}; seen = {}; enemies = {}; loot = {}; ground = {}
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
			ground[p] = {ground.size() % 2: 1}
	update_seen()
func visible(pos: Vector2i) -> bool:
	if hero.distance_to(pos) > 5:
		return false
	var count := maxi(absi(pos.x - hero.x), absi(pos.y - hero.y))
	var previous: Vector2i = hero
	for i in range(1, count + 1):
		var at := Vector2i(Vector2(hero).lerp(Vector2(pos), float(i) / count).round())
		if at.x != previous.x and at.y != previous.y and not tiles.has(Vector2i(at.x, previous.y)) and not tiles.has(Vector2i(previous.x, at.y)):
			return false
		if i < count and not tiles.has(at):
			return false
		previous = at
	return true

func update_seen():
	for y in range(maxi(0, hero.y - 5), mini(H, hero.y + 6)):
		for x in range(maxi(0, hero.x - 5), mini(W, hero.x + 6)):
			var pos := Vector2i(x, y)
			if visible(pos):
				seen[pos] = true
func start_run(resume := false):
	base = false
	floor_no = 1
	pending = 0
	pending_wood = 0
	pending_stone = 0
	potions = 2
	knives = 2
	scroll = 1
	hp = max_hp()
	if resume and not saved_dungeon.is_empty():
		floor_no = saved_dungeon.floor_no
		tiles = saved_dungeon.tiles
		seen = saved_dungeon.seen
		enemies = saved_dungeon.enemies
		loot = saved_dungeon.loot
		ground = saved_dungeon.get("ground", {})
		potions = saved_dungeon.get("potions", 2)
		knives = saved_dungeon.get("knives", 2)
		hero = exit_pos
		update_seen()
	else:
		generate()
	saved_dungeon.clear()
	message = "Вылазка началась"
	save_game()
func return_base(success: bool, completed := false):
	if success and not completed:
		saved_dungeon = {
			"floor_no": floor_no, "tiles": tiles, "seen": seen,
			"enemies": enemies, "loot": loot, "ground": ground, "potions": potions, "knives": knives,
		}
	if success:
		gold += pending
		wood += pending_wood
		stone += pending_stone
	pending_wood = 0
	pending_stone = 0
	message = "Добыча сохранена" if success else "Гибель: добыча потеряна"
	pending=0; base=true; hp=max_hp(); save_game()
func legal(from: Vector2i, to: Vector2i) -> bool:
	var delta := to - from
	return absi(delta.x) <= 1 and absi(delta.y) <= 1 and tiles.has(to) and (
		delta.x == 0 or delta.y == 0
		or tiles.has(Vector2i(to.x, from.y)) or tiles.has(Vector2i(from.x, to.y))
	)

func step(d:Vector2i):
	var p=hero+d
	if not legal(hero, p): return
	if enemies.has(p):
		attack(p)
		return
	else:
		hero=p
		if loot.has(p):
			var drop = loot[p]
			if drop is int:
				pending += drop
			else:
				match drop.kind:
					0: pending += drop.count
					1: pending_wood += drop.count
					2: pending_stone += drop.count
			loot.erase(p)
		if ground.has(p):
			potions += ground[p].get(0, 0)
			knives += ground[p].get(1, 0)
			ground.erase(p)
			message = "Предмет подобран"
	turn()
func can_shoot(target: Vector2i) -> bool:
	if base or hero_class < 1 or not enemies.has(target) or not visible(target):
		return false
	var delta: Vector2i = target - hero
	return maxi(absi(delta.x), absi(delta.y)) <= ATTACK_RANGE[hero_class]

func item_count(item: int) -> int:
	return potions if item == 0 else knives if item == 1 else 0

func item_action(item: int, action: String, target: Vector2i) -> bool:
	if base or item_count(item) <= 0:
		return false
	if action == "use":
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
	else:
		knives -= 1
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
	var damage: int = thrown if thrown else attack_power() - (1 if ranged else 0)
	combat.append({"from": hero, "to": target, "damage": damage, "style": 1 if thrown else hero_class if ranged else 0, "hero_hit": false})
	enemies[target].hp -= damage
	if enemies[target].hp <= 0:
		var kind: int = enemies[target].kind
		enemies.erase(target)
		pending += 15 if kind == 3 else 3 * floor_no
		xp += 8 if kind == 3 else 2
		while xp >= level * 6:
			xp -= level * 6
			level += 1
			hp = mini(max_hp(), hp + 5)
		message = "Мини-босс побеждён" if kind == 3 else "Враг побеждён"
	turn(false)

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
		if (dist<=1.5 and legal(p, hero)) or (e.kind==1 and dist<=4 and visible(p)):
			combat.append({"from": p, "to": hero, "damage": e.damage, "style": 2 if dist > 1.5 else 0, "hero_hit": true})
			hp -= e.damage
		elif dist <= (6 if e.kind == 2 else 7):
			var delta=hero-p
			var q=p+Vector2i(signi(delta.x),signi(delta.y))
			if legal(p, q) and not enemies.has(q) and q!=hero:
				enemies.erase(p); enemies[q]=e
		if hp<=0: return_base(false); return
	update_seen()
	save_game()
func act(k):
	combat.clear()
	if base:
		if k==KEY_ENTER: start_run()
		if k==KEY_M and not saved_dungeon.is_empty(): start_run(true)
		if k==KEY_U and gold>=10:
			gold-=10; weapon+=1; save_game(); message="Оружие улучшено"
	else:
		var dirs={KEY_W:Vector2i(0,-1),KEY_S:Vector2i(0,1),KEY_A:Vector2i(-1,0),KEY_D:Vector2i(1,0),KEY_Q:Vector2i(-1,-1),KEY_E:Vector2i(1,-1),KEY_Z:Vector2i(-1,1),KEY_C:Vector2i(1,1),KEY_UP:Vector2i(0,-1),KEY_DOWN:Vector2i(0,1),KEY_LEFT:Vector2i(-1,0),KEY_RIGHT:Vector2i(1,0)}
		if dirs.has(k): step(dirs[k])
		elif k==KEY_R and scroll>0: scroll-=1; return_base(true)
		elif k == KEY_SPACE:
			turn()
		elif k == KEY_H and potions > 0 and hp < max_hp():
			potions -= 1
			hp = mini(max_hp(), hp + 14)
			message = "Зелье выпито"
			turn()
		elif k==KEY_ENTER:
			if hero==exit_pos: return_base(true)
			elif hero==stairs:
				if floor_no == 3:
					if enemies.values().any(func(enemy): return enemy.kind == 3):
						message = "Сначала победите мини-босса"
					else:
						return_base(true, true)
				else:
					floor_no += 1
					generate()
					save_game()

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
	if timber_at > 0 and now >= timber_at + 55:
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
				message = "Каменоломня построена"
			"sword":
				weapon += 1
				message = "Кузнец изготовил меч"
		town_job.clear()
		changed = true
	if quarry_at > 0 and now >= quarry_at + 60:
		var quantity := floori((now - quarry_at) / 60.0)
		stone += quantity
		quarry_at += quantity * 60
		changed = true
	if changed:
		save_game()
	return changed
