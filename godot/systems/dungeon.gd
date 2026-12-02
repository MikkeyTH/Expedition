extends RefCounted

const LootQuality = preload("res://systems/loot_quality.gd")
const FirstDescent = preload("res://systems/first_descent.gd")
const Hunts = preload("res://systems/hunts.gd")
const Campaign = preload("res://systems/campaign.gd")
const Stealth = preload("res://systems/stealth.gd")
const Equipment = preload("res://systems/equipment.gd")
const Traits = preload("res://systems/item_traits.gd")
const Encounters = preload("res://systems/encounters.gd")
const Depths = preload("res://systems/depths.gd")
const World = preload("res://systems/world.gd")
const Balance = preload("res://systems/balance.gd")
const W := 37
const H := 28

const CAMPAIGN_LAYOUTS := [
	{"name": "Кольцевые галереи", "centers": [Vector2i(5, 5), Vector2i(17, 4), Vector2i(29, 5), Vector2i(30, 15), Vector2i(29, 23), Vector2i(17, 23), Vector2i(5, 22), Vector2i(5, 14)], "edges": [[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,7],[7,0]]},
	{"name": "Разветвлённые шахты", "centers": [Vector2i(5, 5), Vector2i(13, 11), Vector2i(8, 22), Vector2i(22, 10), Vector2i(27, 5), Vector2i(23, 21), Vector2i(32, 19)], "edges": [[0,1],[1,2],[1,3],[3,4],[3,5],[5,6]]},
	{"name": "Зал с боковыми криптами", "centers": [Vector2i(5, 6), Vector2i(17, 13), Vector2i(18, 4), Vector2i(6, 21), Vector2i(19, 23), Vector2i(29, 6), Vector2i(30, 21)], "edges": [[0,1],[1,2],[1,3],[1,4],[1,5],[1,6]]},
	{"name": "Ступенчатые гроты", "centers": [Vector2i(5, 5), Vector2i(8, 15), Vector2i(6, 23), Vector2i(17, 21), Vector2i(19, 13), Vector2i(20, 4), Vector2i(30, 7), Vector2i(31, 17), Vector2i(31, 23)], "edges": [[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,7],[7,8]]},
	{"name": "Двойные своды", "centers": [Vector2i(5, 5), Vector2i(15, 6), Vector2i(27, 5), Vector2i(31, 12), Vector2i(28, 22), Vector2i(17, 21), Vector2i(6, 22), Vector2i(6, 13), Vector2i(18, 13)], "edges": [[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,7],[7,0],[7,8],[8,3]]},
	{"name": "Тронный неф", "centers": [Vector2i(5, 5), Vector2i(17, 5), Vector2i(29, 5), Vector2i(17, 13), Vector2i(6, 21), Vector2i(17, 22), Vector2i(30, 22)], "edges": [[0,1],[1,2],[1,3],[3,4],[3,5],[3,6],[4,5],[5,6]]},
	{"name": "Змеиные расщелины", "centers": [Vector2i(4, 5), Vector2i(11, 5), Vector2i(12, 13), Vector2i(5, 21), Vector2i(17, 22), Vector2i(23, 14), Vector2i(24, 5), Vector2i(32, 10), Vector2i(31, 21)], "edges": [[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,7],[7,8]]},
	{"name": "Дворы с колоннами", "centers": [Vector2i(5, 6), Vector2i(11, 13), Vector2i(13, 22), Vector2i(25, 6), Vector2i(25, 15), Vector2i(31, 22)], "edges": [[0,1],[1,2],[1,4],[2,4],[3,4],[4,5]]},
	{"name": "Двойная спираль", "centers": [Vector2i(4, 5), Vector2i(13, 5), Vector2i(27, 5), Vector2i(31, 13), Vector2i(26, 23), Vector2i(13, 23), Vector2i(5, 19), Vector2i(13, 14), Vector2i(22, 13)], "edges": [[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,7],[7,8],[8,3]]},
	{"name": "Каменные острова", "centers": [Vector2i(5, 6), Vector2i(18, 6), Vector2i(30, 7), Vector2i(5, 19), Vector2i(17, 20), Vector2i(30, 21)], "edges": [[0,1],[0,3],[1,2],[2,5],[3,4],[4,5]]},
	{"name": "Параллельные штольни", "centers": [Vector2i(5, 6), Vector2i(14, 6), Vector2i(23, 6), Vector2i(32, 6), Vector2i(5, 21), Vector2i(14, 21), Vector2i(23, 21), Vector2i(32, 21)], "edges": [[0,1],[1,2],[2,3],[0,4],[1,5],[2,6],[3,7],[4,5],[5,6],[6,7]]},
	{"name": "Разлом с карманами", "centers": [Vector2i(5, 5), Vector2i(7, 17), Vector2i(15, 11), Vector2i(19, 22), Vector2i(22, 5), Vector2i(29, 13), Vector2i(32, 22)], "edges": [[0,2],[1,2],[2,3],[2,4],[4,5],[5,6]]},
	{"name": "Четыре святилища", "centers": [Vector2i(5, 5), Vector2i(19, 6), Vector2i(31, 5), Vector2i(7, 13), Vector2i(19, 15), Vector2i(31, 14), Vector2i(5, 22), Vector2i(19, 22), Vector2i(31, 22)], "edges": [[0,1],[1,2],[0,3],[2,5],[3,4],[4,5],[3,6],[5,8],[6,7],[7,8]]},
	{"name": "Серпантин дозора", "centers": [Vector2i(5, 5), Vector2i(15, 5), Vector2i(26, 5), Vector2i(32, 12), Vector2i(23, 13), Vector2i(12, 14), Vector2i(5, 21), Vector2i(16, 22), Vector2i(30, 22)], "edges": [[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,7],[7,8]]},
	{"name": "Галереи с обходом", "centers": [Vector2i(6, 6), Vector2i(17, 5), Vector2i(30, 6), Vector2i(15, 14), Vector2i(26, 14), Vector2i(5, 22), Vector2i(17, 23), Vector2i(30, 22)], "edges": [[0,1],[1,2],[0,3],[2,4],[3,4],[3,5],[4,7],[5,6],[6,7]]},
	{"name": "Веер гротов", "centers": [Vector2i(4, 13), Vector2i(11, 5), Vector2i(11, 22), Vector2i(20, 13), Vector2i(28, 5), Vector2i(31, 13), Vector2i(28, 22)], "edges": [[0,1],[0,2],[1,3],[2,3],[3,4],[3,5],[3,6],[4,5],[5,6]]},
]

const STREAM_SHAPE := [Vector2i(-3, -1), Vector2i(-2, -1), Vector2i(-1, -1), Vector2i(-1, 0),
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)]
const POOL_SHAPE := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-2, 0),
	Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
const MATERIAL_COUNT := 12
const WATER_KINDS := ["clean_water", "water_pool", "water_stream"]

# Independent decks keep adjacent floors distinct and are reproducible after a reload.
static func floor_variant(run_id: String, floor_no: int, count: int, salt: String) -> int:
	var step := floor_no - 1
	var bucket := step / count
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s/%s/%d" % [run_id, salt, bucket]).hash()
	var order := range(count)
	for i in range(count - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var value: int = order[i]
		order[i] = order[other]
		order[other] = value
	var parity := int(("%s/%s" % [run_id, salt]).hash() % 2)
	for endpoint in [0, count - 1]:
		var required := parity if endpoint == 0 else 1 - parity
		if order[endpoint] % 2 == required:
			continue
		for i in range(1, count - 1):
			if order[i] % 2 == required:
				var swapped: int = order[i]
				order[i] = order[endpoint]
				order[endpoint] = swapped
				break
	return order[step % count]


static func campaign_variant(run_id: String, depth: int, count: int, legacy_count: int, salt: String) -> int:
	if depth <= 5:
		return floor_variant(run_id, depth, legacy_count, salt)
	var block := (depth - 6) / 5
	var slot := (depth - 6) % 5
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s/%s/short/%d" % [run_id, salt, block]).hash()
	var candidates := range(count)
	var selected := []
	for index in 5:
		var eligible := candidates
		if index == 0:
			eligible = candidates.filter(func(value): return value % 2 == 0 and value != floor_variant(run_id, 5, legacy_count, salt))
		elif index == 4:
			eligible = candidates.filter(func(value): return value % 2 == 1)
		var choice: int = eligible[rng.randi_range(0, eligible.size() - 1)]
		selected.append(choice)
		candidates.erase(choice)
	return selected[slot]

static func campaign_layout(run_id: String, depth: int) -> int:
	return campaign_variant(run_id, depth, CAMPAIGN_LAYOUTS.size(), 10, "layout")

static func campaign_material(run_id: String, depth: int) -> int:
	return campaign_variant(run_id, depth, MATERIAL_COUNT, MATERIAL_COUNT, "materials")

static func add_water(tiles: Dictionary, features: Dictionary, anchors: Array, reserved: Array, depth: int, kinds := []) -> void:
	if kinds.is_empty():
		kinds = ["water_stream", "water_pool"] if depth % 2 == 1 else ["water_pool", "water_stream"]
	for kind in kinds:
		var placed := false
		var shape: Array = STREAM_SHAPE if kind == "water_stream" else POOL_SHAPE
		for anchor in anchors:
			for shift in [Vector2i.ZERO, Vector2i(0, 2), Vector2i(2, 0), Vector2i(-1, -2)]:
				for rotation in 2:
					var cells: Array[Vector2i] = []
					var swap_axes := (rotation + depth) % 2 == 0
					for offset in shape:
						var cell: Vector2i = anchor + shift + (Vector2i(offset.y, offset.x) if swap_axes else offset)
						if not tiles.has(cell) or (features.has(cell) and features[cell] != "clean_water") or reserved.any(func(table): return table.has(cell)):
							break
						cells.append(cell)
					if cells.size() == shape.size():
						for cell in cells:
							features[cell] = kind
						placed = true
						break
				if placed: break
			if placed: break

static func enemy_uid(run_id: String, floor_no: int, ordinal: int) -> String:
	return "%s/%d/%d" % [run_id, floor_no, ordinal]

static func carve(tiles: Dictionary, pos: Vector2i) -> void:
	if pos.x > 0 and pos.x < W - 1 and pos.y > 0 and pos.y < H - 1:
		tiles[pos] = true

static func generate(rng: RandomNumberGenerator, exit_pos: Vector2i, stairs: Vector2i, floor_no: int, level: int, run_id: String, route := 0, branch := false, campaign := false) -> Dictionary:
	var tiles := {}
	var neighbors := [[0, 1], [1, 2], [0, 3], [1, 4], [2, 5], [3, 4], [4, 5]]
	var centers := [Vector2i(4, 4), Vector2i(12, 4), Vector2i(20, 4), Vector2i(4, 13), Vector2i(12, 13), Vector2i(20, 14)]
	var layout_index := -1
	if campaign:
		layout_index = campaign_layout(run_id, floor_no)
		var layout: Dictionary = CAMPAIGN_LAYOUTS[layout_index]
		centers = layout.centers.duplicate()
		neighbors = layout.edges.duplicate()
	var tier := mini(3, floor_no)
	var deep := route == World.Route.CAVERNS and (floor_no > 3 or campaign)
	var zone := Depths.zone(Campaign.local_floor(floor_no) if campaign else floor_no)
	if campaign:
		zone = posmod(zone + Campaign.region(floor_no) * 7, Depths.ZONES.size())
	var reliquary := deep and floor_no % 3 == 1 and (not campaign or floor_no >= 4)
	var roster := Depths.campaign_roster(floor_no) if campaign else []
	var room_kind: String = ["Караульная", "Затопленная кладовая", "Зал хранителя"][tier - 1] if route == World.Route.CAVERNS else World.biome(route, floor_no)
	if deep:
		room_kind = "Запечатанная сокровищница" if reliquary else Depths.ZONES[zone]
	var terrain_rng := rng
	if route == World.Route.FRONTIER and floor_no == 1:
		terrain_rng = RandomNumberGenerator.new()
		terrain_rng.seed = 0x53484F52
	if not campaign and branch:
		neighbors = [[0, 3], [3, 4], [4, 1], [1, 2], [2, 5]]
	elif not campaign and (route != World.Route.CAVERNS or terrain_rng.randf() < 0.7):
		# Removing one edge from the two loops leaves all six rooms connected.
		neighbors.remove_at(terrain_rng.randi_range(0, neighbors.size() - 1))
	var mirror_y := campaign and terrain_rng.randi_range(0, 1) == 0
	var mirror_x := campaign and terrain_rng.randi_range(0, 1) == 0
	for index in range(centers.size()):
		if mirror_y:
			centers[index].y = H - 1 - centers[index].y
		if mirror_x:
			centers[index].x = W - 1 - centers[index].x
		var jitter := 3 if campaign else 1
		centers[index] += Vector2i(terrain_rng.randi_range(-jitter, jitter), terrain_rng.randi_range(-jitter, jitter))
		if campaign:
			centers[index] = centers[index].clamp(Vector2i(4, 4), Vector2i(W - 5, H - 5))
	var special_index: int = centers.size() - 2 if campaign and Campaign.is_boss(floor_no) else (1 + zone % 4 if deep else [2, 3, 4][tier - 1])
	if campaign:
		for attempt in centers.size():
			if centers[special_index].distance_squared_to(exit_pos) >= 36 and centers[special_index].distance_squared_to(stairs) >= 36:
				break
			special_index = (special_index + 1) % centers.size()
	var special := Rect2i()
	var courtyard_columns: Array[Vector2i] = []
	for index in range(centers.size()):
		var center: Vector2i = centers[index]
		var half := Vector2i(terrain_rng.randi_range(2, 3), terrain_rng.randi_range(2, 3))
		if campaign and ((layout_index in [2, 5] and index == (1 if layout_index == 2 else 3)) or (layout_index == 7 and index in [1, 4])) and index != special_index:
			half = Vector2i(6, 4)
		elif campaign and index == special_index and Campaign.is_boss(floor_no):
			half = Vector2i(5, 4)
		elif index == special_index:
			half = Vector2i(3, 2) if floor_no == 2 else Vector2i(3, 3)
		if campaign and layout_index == 6 and index != special_index:
			half = Vector2i(2, 3) if index % 2 == 0 else Vector2i(3, 2)
		if campaign and layout_index == 9 and index != special_index:
			half = Vector2i(2, 2)
		var shape := terrain_rng.randi_range(0, 4) if campaign else 0
		var room := Rect2i(center - half, half * 2 + Vector2i.ONE)
		for y in range(room.position.y, room.end.y):
			for x in range(room.position.x, room.end.x):
				var at := Vector2i(x, y)
				var offset := (at - center).abs()
				var cut_corner := index != special_index and (index + tier) % 3 == 0 and offset == half
				if campaign and index != special_index:
					match shape:
						0: cut_corner = offset.x + offset.y > maxi(half.x, half.y) + 1
						1: cut_corner = offset.x == half.x and offset.y == half.y
						2: cut_corner = offset.x == half.x and offset.y > 1
						3: cut_corner = offset.x > 1 and offset.y > 1
						4: cut_corner = false
				if not cut_corner:
					carve(tiles, at)
		if index == special_index:
			special = room
		elif layout_index == 7 and index in [1, 4]:
			for offset in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
				courtyard_columns.append(center + offset)
	if campaign and layout_index not in [3, 6, 9, 13]:
		# Short optional connections give repeat visits different loops and shortcuts.
		for from_index in centers.size():
			for to_index in range(from_index + 1, centers.size()):
				if centers[from_index].distance_squared_to(centers[to_index]) <= 144 and [from_index, to_index] not in neighbors and [to_index, from_index] not in neighbors and terrain_rng.randf() < 0.18:
					neighbors.append([from_index, to_index])
	for link in neighbors:
		var start: Vector2i = centers[link[0]]
		var end: Vector2i = centers[link[1]]
		var wide := campaign and layout_index in [5, 7, 10, 12, 14] and terrain_rng.randf() < 0.72
		connect_cells(tiles, start, end, terrain_rng.randi_range(0, 1) == 0, wide)
	if campaign and floor_no > 5 and not Campaign.is_boss(floor_no):
		var side := Vector2i.RIGHT if terrain_rng.randi_range(0, 1) == 0 else Vector2i.DOWN
		var anchor: Vector2i = centers[terrain_rng.randi_range(0, centers.size() - 1)]
		var pocket := anchor + side * (4 + terrain_rng.randi_range(0, 2))
		if Rect2i(3, 3, W - 6, H - 6).has_point(pocket) and not special.has_point(pocket):
			for y in range(-1, 2):
				for x in range(-1, 2):
					carve(tiles, pocket + Vector2i(x, y))
			connect_cells(tiles, anchor, pocket, true)
	if campaign:
		connect_cells(tiles, exit_pos, nearest_room(centers, exit_pos), true)
		connect_cells(tiles, stairs, nearest_room(centers, stairs), false)
		for column in courtyard_columns:
			if column.distance_squared_to(exit_pos) > 4 and column.distance_squared_to(stairs) > 4 and not special.has_point(column) and not centers.has(column) and has_column_clearance(tiles, column):
				tiles.erase(column)
		room_kind = CAMPAIGN_LAYOUTS[layout_index].name
	else:
		connect_cells(tiles, exit_pos, centers[0], true)
		connect_cells(tiles, stairs, centers[5], false)

	var fork: Vector2i = centers[5] + Vector2i(0, -1)
	var altar := special.get_center() + Vector2i(-1, -1)
	var portal := special.get_center() + Vector2i(1, 2) if route != World.Route.CAVERNS else Vector2i(-1, -1)
	var features := {altar: "altar"}
	if not campaign and floor_no == 1 and route != World.Route.ABYSS:
		features[fork] = "fork"
	if portal != Vector2i(-1, -1):
		features[portal] = "portal"
	if branch:
		room_kind = "Крипта · " + room_kind
	var enemies := {}
	var loot := {}
	var ground := {}
	var ground_traits := {}
	var doors := {}
	var chest_pos := special.get_center() + Vector2i(1, -1)
	var chests := {chest_pos: {"gold": Balance.CHEST_GOLD[tier - 1] + (8 if branch else 0), "item": roll_item(rng, chest_pool(tier, branch)), "opened": false}}
	var traps := {}
	if campaign:
		chests[chest_pos].item = LootQuality.roll_item(rng, floor_no, LootQuality.Source.CHEST)
	if campaign and branch and floor_no == 6:
		chests[chest_pos].item = 56
		chests[chest_pos].item_trait = Traits.create(rng)
		chests[chest_pos].item_trait.expedition = "shatter"
	if reliquary and not (campaign and (Campaign.is_boss(floor_no) or floor_no == FirstDescent.SALT_MINE_FLOOR or (branch and floor_no == 6))):
		chests[chest_pos].sealed = true
		chests[chest_pos].item = LootQuality.roll_item(rng, floor_no, LootQuality.Source.VAULT) if campaign else roll_item(rng, [4, 9, 11, 12])
		var sentry: Vector2i = special.get_center() + Vector2i(-1, 1)
		var guardian_species: int = (Depths.BRIGAND if floor_no == 4 else roster[1]) if campaign else zone * 2 + 1
		add_enemy(enemies, sentry, Depths.role(guardian_species), floor_no, level, run_id)
		enemies[sentry].species = guardian_species
		enemies[sentry].behavior = Depths.behavior(guardian_species)
		enemies[sentry].reliquary_guard = true
		enemies[sentry].elite = true
	if campaign and floor_no == FirstDescent.SALT_MINE_FLOOR:
		var sentry := special.get_center() + Vector2i(2, 1)
		var species: int = roster[1] if branch else 17
		add_enemy(enemies, sentry, Depths.role(species), floor_no, level, run_id)
		var guard: Dictionary = enemies[sentry]
		guard.species = species
		guard.behavior = Depths.behavior(species)
		guard.room_sentry = true
		guard.aimed_shot = guard.kind == 1
		if branch:
			chests[chest_pos].item = FirstDescent.SALT_REWARD
			chests[chest_pos].sealed = true
			chests[chest_pos].item_trait = LootQuality.roll_profile(rng, FirstDescent.SALT_REWARD, floor_no, LootQuality.Source.VAULT)
			guard.reliquary_guard = true
			guard.elite = true
		else:
			var lookout := special.get_center() + Vector2i(2, -1)
			add_enemy(enemies, lookout, 1, floor_no, level, run_id)
			enemies[lookout].species = species
			enemies[lookout].behavior = Depths.behavior(species)
			enemies[lookout].room_sentry = true
			enemies[lookout].aimed_shot = true
			guard.facing = Vector2i.LEFT
			enemies[lookout].facing = Vector2i.LEFT
	if not campaign:
		for offset in [Vector2i(-2, 1), Vector2i(2, 1)]:
			traps[special.get_center() + offset] = true
	if Campaign.is_boss(floor_no) if campaign else World.boss_at(route, floor_no):
		add_enemy(enemies, special.get_center(), 3, floor_no, level, run_id)
		enemies[special.get_center()]["storm"] = route == World.Route.ISLANDS
		enemies[special.get_center()]["boss_route"] = route
		if campaign:
			var boss: Dictionary = enemies[special.get_center()]
			var variant := (0 if floor_no == 10 else rng.randi_range(0, 2))
			var style := Campaign.boss_style(floor_no, variant)
			boss.boss_name = Campaign.BOSSES[Campaign.boss_index(floor_no)]
			boss.boss_art = Campaign.BOSS_ART[Campaign.boss_index(floor_no)]
			boss.boss_style = style
			boss.storm = style == 1
			boss.aimed_shot = style == 1
			boss.boss_profile = Campaign.BOSS_PATTERNS[Campaign.boss_index(floor_no)]
			var portal_cell: Vector2i = special.get_center() + Vector2i(1, 2)
			features[portal_cell] = "boss_portal"
	var arena := {}
	if campaign and Campaign.is_boss(floor_no):
		for cell in tiles:
			if special.has_point(cell):
				arena[cell] = true
	if campaign and floor_no <= 10:
		var chapter: int = (floor_no - 1) / 3
		room_kind = ["Стоянка шайки", "Заросшая кладовая", "Гнездо грибницы", "Логово Спорового патриарха"][chapter] + " · " + room_kind
		if floor_no <= 9:
			place_first_descent_room(enemies, special.get_center(), floor_no, level, run_id)
	var encounter_cell: Vector2i = centers[1 if floor_no % 2 == 1 else 3]
	if encounter_cell == special.get_center():
		encounter_cell = centers[0] + Vector2i(1, 0)
	if not arena.has(encounter_cell) and not features.has(encounter_cell) and not enemies.has(encounter_cell) and not chests.has(encounter_cell) and not traps.has(encounter_cell):
		features[encounter_cell] = Encounters.KEYS[(floor_no - 1 + route) % Encounters.KEYS.size()]
	if not campaign and World.cavern_checkpoint(route, floor_no):
		place_zone_portal(tiles, features, stairs, exit_pos, [enemies, chests, traps])
	var cells := tiles.keys()
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var cell = cells[i]
		cells[i] = cells[j]
		cells[j] = cell
	var enemy_limit := 5 + tier * 2 + (2 if branch else 0) + (4 if campaign else 0)
	if campaign and floor_no <= 6:
		enemy_limit = 5 + floor_no + int(branch) * 2
	for pos in cells:
		if pos.distance_to(exit_pos) < 5 or pos == stairs or enemies.has(pos) or chests.has(pos) or traps.has(pos) or features.has(pos):
			continue
		if enemies.size() < enemy_limit and not arena.has(pos):
			var species: int = roster[enemies.size() % roster.size()] if campaign else zone * 2 + enemies.size() % 2
			add_enemy(enemies, pos, Depths.role(species) if deep else enemies.size() % 3, floor_no, level, run_id)
			if deep:
				enemies[pos].species = species
				enemies[pos].behavior = Depths.behavior(species)
			if floor_no >= 2 and enemies[pos].kind == 1:
				enemies[pos].aimed_shot = true
			if enemies.size() == 3 and (branch or route > 0):
				enemies[pos]["elite"] = true
				enemies[pos].hp += 5
				enemies[pos].damage += 1
		elif loot.size() < 9:
			loot[pos] = {"kind": loot.size() % 3, "count": rng.randi_range(3, 9) * tier}
		elif ground.size() < 5 + int(branch):
			var pool := [0, 1, 2, 3, 5, 6, 7, 8] if ground.is_empty() else [0, 1, 4, 5, 6, 7, 8, 9, 10, 11, 12]
			var item := LootQuality.roll_item(rng, floor_no, LootQuality.Source.FLOOR) if campaign else roll_item(rng, pool)
			if campaign and ground.is_empty():
				item = Balance.Item.POTION
			elif campaign and ground.size() == 1 and floor_no % 2 == 0:
				item = 41
			ground[pos] = {item: rng.randi_range(1, 3) if item == Balance.Item.KNIFE else 1}
			if not Equipment.is_supply(item):
				var uid := "%s:%d:%d:%d" % [run_id, floor_no, pos.x, pos.y]
				var profile := LootQuality.roll_profile(rng, item, floor_no, LootQuality.Source.FLOOR, uid) if campaign else Traits.create(rng, uid)
				ground_traits[pos] = {item: [profile]}
	for pos in tiles:
		if pos.distance_to(exit_pos) < 4 or pos.distance_to(stairs) < 2 or enemies.has(pos) or loot.has(pos) or ground.has(pos) or chests.has(pos) or traps.has(pos) or features.has(pos):
			continue
		if door_axis(tiles, pos) != 0 and doors.keys().all(func(other): return Vector2i(other).distance_to(pos) >= 4):
			doors[pos] = false
	if campaign:
		var reserved := [enemies, loot, ground, traps, doors, chests, features]
		if floor_no % 3 != 0:
			var vault := find_vault(cells, tiles, reserved, exit_pos, stairs)
			if not vault.is_empty():
				var key := key_location(cells, reserved, exit_pos, stairs, vault.door)
				if key != exit_pos:
					for tile in vault.room:
						tiles[tile] = true
					doors[vault.door] = false
					tiles[vault.door] = true
					features[vault.door] = "vault_lock"
					features[key] = "vault_key"
					chests[vault.center] = {"gold": 8 + tier * 4, "item": LootQuality.roll_item(rng, floor_no, LootQuality.Source.VAULT), "opened": false, "vault_reward": true}
		if floor_no % 3 == 0 or floor_no % 5 == 2:
			var key := key_location(cells, reserved, exit_pos, stairs, chest_pos)
			if key != exit_pos:
				chests[chest_pos].keyed = true
				features[key] = "chest_key"
	var grass := {}
	if campaign and floor_no <= 3:
		for offset in [Vector2i(-2, 0), Vector2i(-2, 1), Vector2i(1, 0), Vector2i(2, 0)]:
			var cover: Vector2i = special.get_center() + offset
			if tiles.has(cover) and cover not in [exit_pos, stairs] and not enemies.has(cover) and not features.has(cover) and not doors.has(cover):
				grass[cover] = true
	var patches := [centers[0] + Vector2i(1, 1), centers[1], centers[3], centers[5] + Vector2i(-1, 1)]
	for center: Vector2i in patches:
		for offset in [Vector2i.ZERO, Vector2i.UP, Vector2i.LEFT, Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 1)]:
			var cell: Vector2i = center + offset
			if tiles.has(cell) and cell not in [exit_pos, stairs] and not chests.has(cell) and not traps.has(cell) and not features.has(cell) and not doors.has(cell):
				grass[cell] = true
	if campaign:
		FirstDescent.place(floor_no, tiles, features, exit_pos, stairs, [enemies, loot, ground, traps, doors, chests, grass])
		Hunts.place(floor_no, tiles, features, exit_pos, stairs, [enemies, loot, ground, traps, doors, chests, grass, arena])
		var wet_theme := campaign_material(run_id, floor_no)
		var water: Array
		match wet_theme:
			1: water = ["water_stream", "water_pool", "water_pool"]
			3, 7, 10: water = ["water_pool", "water_stream"]
			6, 8, 9: water = ["water_stream"]
			_: water = ["water_pool"]
		if floor_no in range(4, 7):
			water = ["water_stream", "water_pool"]
			centers = [special.get_center()] + centers
		add_water(tiles, features, centers, [doors, chests, traps, ground, loot, grass, {exit_pos: true, stairs: true}], floor_no, water)
		var chapter_data := Campaign.chapter(floor_no)
		if not chapter_data.is_empty():
			var chapter_room: String = chapter_data[0]
			if floor_no == FirstDescent.SALT_MINE_FLOOR and branch:
				chapter_room = "Заброшенная соляная штольня"
			room_kind = chapter_room + " · " + room_kind
			if not Campaign.is_boss(floor_no):
				place_chapter_hazards(floor_no, special, tiles, features, [enemies, loot, ground, traps, doors, chests, grass, {exit_pos: true, stairs: true}])
		# The shuffled cells were collected before optional locked vaults were carved.
		var stair_blockers := [doors, chests, loot, ground, features, grass, enemies]
		for cell: Vector2i in cells:
			if cell.distance_squared_to(exit_pos) < 100 or special.has_point(cell):
				continue
			if stair_blockers.any(func(layer): return layer.has(cell)):
				continue
			stairs = cell
			break
		place_campaign_traps(traps, cells, tiles, exit_pos, stairs, floor_no, [doors, chests, loot, ground, features, grass, enemies, arena])
	for enemy in enemies.values():
		enemy.max_hp = enemy.hp
	return {
		"tall_grass": grass, "stairs": stairs,
		"tiles": tiles, "enemies": enemies, "loot": loot, "ground": ground, "ground_traits": ground_traits, "doors": doors,
		"chests": chests, "traps": traps, "special_room": special, "room_kind": room_kind, "features": features, "branch": branch,
	}

static func place_chapter_hazards(depth: int, room: Rect2i, tiles: Dictionary, features: Dictionary, reserved: Array) -> void:
	var pattern: int = Campaign.chapter(depth)[3]
	var center := room.get_center()
	var progress := (depth - 1) % Campaign.BOSS_INTERVAL
	var limit := 2 + progress / 2
	var candidates: Array[Vector2i] = []
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var cell := Vector2i(x, y)
			if not tiles.has(cell) or features.has(cell) or reserved.any(func(layer): return layer.has(cell)):
				continue
			candidates.append(cell)
	candidates.sort_custom(func(a: Vector2i, b: Vector2i):
		var a_pattern := Campaign.hazard_cell(a - center, pattern)
		var b_pattern := Campaign.hazard_cell(b - center, pattern)
		if a_pattern != b_pattern:
			return a_pattern
		return a.distance_squared_to(center) < b.distance_squared_to(center))
	# Keep at least one route across the middle open on each axis.
	for cell in candidates:
		var offset := cell - center
		if offset == Vector2i.ZERO or offset.x == -1 or offset.y == 1:
			continue
		features[cell] = Campaign.HAZARD
		limit -= 1
		if limit == 0:
			break

static func place_first_descent_room(enemies: Dictionary, center: Vector2i, depth: int, level: int, run_id: String) -> void:
	var sentry := center + Vector2i(2, 1)
	var species := Depths.BANDIT if depth < 3 else Depths.ARCHER if depth == 3 else 2 if depth < 7 else 3
	var role := Depths.role(species)
	add_enemy(enemies, sentry, role, depth, level, run_id)
	var enemy: Dictionary = enemies[sentry]
	enemy.species = species
	enemy.behavior = Depths.behavior(species)
	enemy.facing = Vector2i.LEFT
	enemy.room_sentry = true
	if role == 1:
		enemy.aimed_shot = true
	if depth >= 7:
		enemy.fungal_support = true
		var guard := center + Vector2i(-2, 0)
		add_enemy(enemies, guard, Depths.role(2), depth, level, run_id)
		enemies[guard].species = 2
		enemies[guard].behavior = Depths.behavior(2)
		enemies[guard].facing = Vector2i.RIGHT
		enemies[guard].room_sentry = true

const CARDINAL := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

static func place_campaign_traps(traps: Dictionary, shuffled_cells: Array, tiles: Dictionary, entrance: Vector2i, stairs: Vector2i, depth: int, reserved: Array) -> void:
	var count := 4 + mini(8, (depth - 1) / 15)
	for cell: Vector2i in shuffled_cells:
		if cell.distance_squared_to(entrance) < 25 or cell.distance_squared_to(stairs) <= 4:
			continue
		if reserved.any(func(layer): return layer.has(cell)):
			continue
		var open_sides := 0
		for direction in CARDINAL:
			open_sides += int(tiles.has(cell + direction))
		if open_sides < 3 or traps.keys().any(func(other): return cell.distance_squared_to(other) < 9):
			continue
		traps[cell] = true
		if traps.size() == count:
			return

static func has_column_clearance(tiles: Dictionary, center: Vector2i) -> bool:
	for y in range(-1, 2):
		for x in range(-1, 2):
			if not tiles.has(center + Vector2i(x, y)):
				return false
	return true

static func find_vault(cells: Array, tiles: Dictionary, reserved: Array, entrance: Vector2i, stairs: Vector2i) -> Dictionary:
	for anchor: Vector2i in cells:
		if anchor.distance_to(entrance) < 6 or anchor.distance_to(stairs) < 4 or reserved.any(func(layer): return layer.has(anchor)):
			continue
		for direction: Vector2i in CARDINAL:
			var across := Vector2i(-direction.y, direction.x)
			var door := anchor + direction
			var room: Array[Vector2i] = []
			var blocked := tiles.has(door) or tiles.has(door + across) or tiles.has(door - across)
			for depth in range(2, 5):
				for width in range(-1, 2):
					var cell := anchor + direction * depth + across * width
					room.append(cell)
					if not Rect2i(1, 1, W - 2, H - 2).has_point(cell) or tiles.has(cell) or CARDINAL.any(func(side): return tiles.has(cell + side)):
						blocked = true
			if not blocked:
				return {"door": door, "center": anchor + direction * 3, "room": room}
	return {}

static func key_location(cells: Array, reserved: Array, entrance: Vector2i, stairs: Vector2i, lock: Vector2i) -> Vector2i:
	var best := entrance
	var distance := 5.5
	for cell: Vector2i in cells:
		if cell.distance_to(entrance) < 4 or cell == stairs or reserved.any(func(layer): return layer.has(cell)):
			continue
		var separation := cell.distance_to(lock)
		if separation > distance:
			distance = separation
			best = cell
	return best

static func nearest_room(centers: Array, tile: Vector2i) -> Vector2i:
	var closest: Vector2i = centers.front()
	for center: Vector2i in centers:
		if center.distance_squared_to(tile) < closest.distance_squared_to(tile):
			closest = center
	return closest

static func chest_pool(tier: int, branch: bool) -> Array:
	if branch:
		return [3, 4, 9, 10, 11, 12]
	return [[0, 2, 5, 6, 8], [3, 7, 8, 9, 11], [4, 9, 10, 11, 12]][tier - 1]

static func roll_item(rng: RandomNumberGenerator, pool: Array) -> int:
	return pool[rng.randi_range(0, pool.size() - 1)]

static func place_zone_portal(tiles: Dictionary, features: Dictionary, stairs: Vector2i, entrance: Vector2i, reserved: Array) -> void:
	if features.values().has("zone_portal"):
		return
	var nearest_distance := 2147483647
	var best := Vector2i(-1, -1)
	for cell: Vector2i in tiles:
		if cell == stairs or cell == entrance or features.has(cell):
			continue
		if reserved.any(func(table): return table.has(cell)):
			continue
		var distance := cell.distance_squared_to(stairs)
		if distance < nearest_distance:
			best = cell
			nearest_distance = distance
	if best != Vector2i(-1, -1):
		features[best] = "zone_portal"

static func connect_cells(tiles: Dictionary, start: Vector2i, end: Vector2i, horizontal_first: bool, wide := false) -> void:
	var at := start
	carve(tiles, at)
	for axis in ([0, 1] if horizontal_first else [1, 0]):
		while at[axis] != end[axis]:
			at[axis] += signi(end[axis] - at[axis])
			carve(tiles, at)
			if wide:
				carve(tiles, at + (Vector2i.DOWN if axis == 0 else Vector2i.RIGHT))

static func add_enemy(enemies: Dictionary, pos: Vector2i, kind: int, depth: int, level: int, run_id: String) -> void:
	var ordinal := enemies.size()
	var stats := Balance.enemy_stats(kind, mini(level, 8 + depth / 2) + maxi(0, (depth - 3) / 2), mini(3, depth))
	var pressure := maxi(0, depth - 5)
	stats += Vector2i(pressure * (3 if kind == 3 else 1), pressure / 2)
	if depth >= 6:
		stats += Vector2i(4, 2)
	enemies[pos] = {"id": ordinal, "uid": enemy_uid(run_id, depth, ordinal), "kind": kind, "hp": stats.x, "damage": stats.y, "facing": Stealth.initial_facing(ordinal, pos)}

static func door_axis(tiles: Dictionary, pos: Vector2i) -> int:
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
