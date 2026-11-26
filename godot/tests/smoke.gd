extends SceneTree

const Controls = preload("res://systems/controls.gd")
const SaveStore = preload("res://systems/save_store.gd")
const Balance = preload("res://systems/balance.gd")
const Model = preload("res://expedition_model.gd")
var failures := 0

func verify(condition: bool, description: String):
	if not condition:
		failures += 1
		push_error(description)

func _initialize():
	check_save_upgrade()
	check_dungeon_features()
	check_inventory_and_town()
	check_progression()
	check_economy_and_forge()
	check_world_expansion()
	check_branches_combat_and_companion()
	check_pre_release_save()
	check_equipment_storage()
	check_item_instances_and_staff()
	var model := Model.new()
	model.save_path = "user://smoke.dat"
	DirAccess.remove_absolute(model.save_path)
	DirAccess.remove_absolute(model.save_path + ".bak")
	for depth in range(1, 4):
		model.floor_no = depth
		for seed_value in range(100):
			model.generate(seed_value)
			var reachable := {model.exit_pos: true}
			var queue: Array[Vector2i] = [model.exit_pos]
			var index := 0
			while index < queue.size():
				var at := queue[index]
				index += 1
				for delta in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var next: Vector2i = at + delta
					if model.tiles.has(next) and not reachable.has(next):
						reachable[next] = true
						queue.append(next)
			verify(reachable.has(model.stairs) and reachable.size() == model.tiles.size(), "Unreachable tiles: %d" % seed_value)
			verify(model.chests.size() == 1 and model.traps.size() == 2 and not model.room_kind.is_empty(), "Missing special room features")
			verify(model.chests.keys().all(func(pos): return reachable.has(pos) and model.special_room.has_point(pos)), "Special chest is unreachable")
			var types := {}
			for enemy in model.enemies.values():
				types[enemy.kind] = true
			verify(types.has(0) and types.has(1) and types.has(2) and types.has(3) == (model.floor_no == 3), "Unexpected enemy roster")
			var snapshot := model.floor_snapshot().duplicate(true)
			model.generate(seed_value)
			verify(snapshot == model.floor_snapshot(), "Seed changed floor contents")
			verify(reachable.size() == model.tiles.size() and model.tiles.keys().all(func(pos): return reachable.has(pos)), "Seed changed the layout")
	model.floor_no = 1
	model.hero = Vector2i(1, 1)
	model.tiles = {model.hero: true, Vector2i(2, 2): true}
	verify(not model.legal(model.hero, Vector2i(2, 2)), "Blocked diagonal opened")
	verify(not model.visible(Vector2i(2, 2)), "Sight passed a blocked diagonal")
	var movement_model := Model.new()
	movement_model.save_path = "user://movement-smoke.dat"
	var center := Vector2i(5, 5)
	movement_model.base = false
	for y in range(4, 7):
		for x in range(4, 7):
			movement_model.tiles[Vector2i(x, y)] = true
	var directions := {KEY_W: Vector2i.UP, KEY_A: Vector2i.LEFT, KEY_S: Vector2i.DOWN, KEY_D: Vector2i.RIGHT, KEY_Q: Vector2i(-1, -1), KEY_E: Vector2i(1, -1), KEY_Z: Vector2i(-1, 1), KEY_C: Vector2i(1, 1)}
	for keycode in directions:
		movement_model.hero = center
		var expected: Vector2i = center + directions[keycode]
		Controls.dispatch(movement_model, keycode)
		verify(movement_model.hero == expected, "Directional keyboard action failed")
	DirAccess.remove_absolute(movement_model.save_path)
	DirAccess.remove_absolute(movement_model.save_path + ".bak")
	for i in range(3):
		Controls.dispatch(model, KEY_ENTER)
		verify(not model.base, "Expedition did not open")
		var drop_pos: Vector2i = model.hero + Vector2i.RIGHT
		model.tiles[drop_pos] = true
		model.doors.erase(drop_pos)
		model.loot[drop_pos] = {"kind": 0, "count": 6}
		Controls.dispatch(model, KEY_D)
		verify(model.hero == drop_pos and model.pending == 6 and not model.loot.has(drop_pos), "Loot was not collected by stepping onto it")
		model.hp = 17
		verify(model.save_game() == OK, "Expedition save failed")
		var restored := Model.new()
		restored.save_path = model.save_path
		restored.load_game()
		verify(not restored.base and restored.pending == 6 and restored.hp == 17 and restored.tiles == model.tiles, "Expedition lost on reload")
		Controls.dispatch(restored, KEY_A)
		verify(restored.hero == restored.exit_pos, "Could not walk back to exit")
		Controls.dispatch(restored, KEY_ENTER)
		verify(restored.base and restored.gold == (i + 1) * 6, "Evacuation lost or duplicated gold")
		Controls.dispatch(restored, KEY_R)
		verify(restored.gold == (i + 1) * 6, "Repeated evacuation duplicated gold")
		var reloaded := Model.new()
		reloaded.save_path = model.save_path
		reloaded.load_game()
		Controls.dispatch(reloaded, KEY_M)
		verify(not reloaded.base and reloaded.pending == 0 and reloaded.loot == restored.loot, "Returning to dungeon regenerated loot")
		model = restored
	Controls.dispatch(model, KEY_ENTER)
	model.hp = 1
	model.pending = 10
	model.hero = Vector2i(2, 2)
	var enemy_pos := Vector2i(3, 2)
	model.tiles[enemy_pos] = true
	model.enemies = {enemy_pos: {"id": 1, "hp": 3, "damage": 2, "kind": 0}}
	model.turn()
	verify(model.base and model.gold == 18 and model.pending == 0, "Death lost banked gold or retained pending loot")
	Controls.dispatch(model, KEY_ENTER)
	model.pending = 4
	model.gear = [1, 0]
	model.enemies[enemy_pos] = {"id": 1, "hp": 3, "damage": 99, "kind": 0}
	model.tiles[enemy_pos] = true
	model.hp = 1
	verify(model.use_return_scroll() and model.base and model.gold == 22 and model.combat.is_empty(), "Scroll triggered an enemy turn or lost loot")
	Controls.dispatch(model, KEY_M)
	verify(model.scroll == 0 and model.gear[0] == 1 and not model.use_return_scroll(), "Resume duplicated the scroll or lost gear")
	model.return_base(true)
	Controls.dispatch(model, KEY_ENTER)
	verify(model.gear[0] == 1, "New expedition lost banked unequipped gear")
	var early := Vector2i(4, 2)
	var late := Vector2i(3, 2)
	model.base = false
	model.hp = model.max_hp()
	model.tiles = {}
	model.doors = {}
	for x in range(2, 9):
		model.tiles[Vector2i(x, 2)] = true
	model.enemies = {
		early: {"id": 0, "hp": 8, "damage": 2, "kind": 0},
		late: {"id": 1, "hp": 8, "damage": 3, "kind": 0}
	}
	model.hero = Vector2i(8, 2)
	model.turn()
	verify(model.enemies.has(Vector2i(5, 2)) and model.enemies.has(early) and not model.enemies.has(late), "Enemy order changed or an enemy moved twice")
	model.tiles = {}
	for x in range(2, 14):
		model.tiles[Vector2i(x, 2)] = true
	model.enemies = {Vector2i(3, 2): {"id": 1, "hp": 8, "damage": 2, "kind": 0}}
	model.hero = Vector2i(7, 2)
	model.turn()
	verify(model.enemies.has(Vector2i(4, 2)), "Visible enemy did not start pursuing")
	model.hero = Vector2i(13, 2)
	model.turn()
	verify(model.enemies.has(Vector2i(5, 2)), "Alert enemy stopped outside sight")

	model.base = true
	model.gold = 20
	model.wood = 20
	model.stone = 10
	model.order_town_job("workshop", 100)
	verify(model.wood == 15 and model.stone == 5 and not model.workshop, "Workshop charged incorrectly")
	var town := Model.new()
	town.save_path = model.save_path
	town.load_game()
	verify(not town.settle_town(120), "Workshop advanced too soon")
	verify(town.settle_town(130) and town.workshop and not town.settle_town(130), "Workshop duplicated or lost")
	town.order_town_job("quarry", 130)
	verify(town.settle_town(295) and town.stone == 7 and not town.settle_town(295), "Offline quarry payout changed or duplicated")
	town.order_town_job("sword", 295)
	var damage: int = town.weapon
	verify(town.settle_town(320) and town.weapon == damage + 1 and not town.settle_town(320), "Sword order did not apply exactly once")
	var blocked := FileAccess.open(model.save_path + ".tmp", FileAccess.WRITE)
	blocked.close()
	DirAccess.remove_absolute(model.save_path + ".tmp")
	DirAccess.make_dir_absolute(model.save_path + ".tmp")
	town.gold = 0
	verify(town.save_game() != OK, "Failed write reported success")
	DirAccess.remove_absolute(model.save_path + ".tmp")
	var restored_town := Model.new()
	restored_town.save_path = model.save_path
	restored_town.load_game()
	verify(restored_town.gold == 10 and restored_town.weapon == damage + 1, "Failed write damaged committed state")

	var corrupt := FileAccess.open(model.save_path, FileAccess.WRITE)
	corrupt.store_var({"version": 1, "invalid": true})
	corrupt.close()
	var fresh := Model.new()
	fresh.save_path = model.save_path
	fresh.load_game()
	verify(fresh.base and fresh.gold == 10 and fresh.message == "Восстановлено из резервной копии", "Corrupt primary did not recover")
	DirAccess.remove_absolute(model.save_path + ".bak")
	var no_backup := Model.new()
	no_backup.save_path = model.save_path
	no_backup.load_game()
	verify(no_backup.base and no_backup.gold == 0 and no_backup.message == "Сохранение повреждено", "Corrupt save was not rejected")
	DirAccess.remove_absolute(model.save_path)
	if failures == 0:
		print("PASS Godot model: 100 seeds × 3 floors, loot, traps, fog memory, diagonals, three cycles, resume, death, stable enemy turns, offline town, failed write, corrupt save")
	call_deferred("check_scene")

func check_item_instances_and_staff() -> void:
	var game := Model.new()
	game.save_path = "user://instance-workshop-smoke.dat"
	game.plots = {Vector2i(3, 4): 3, Vector2i(10, 4): 5, Vector2i(3, 8): 2}
	game.workshop = true
	game.studied = true
	game.gold = 80
	game.wood = 30
	game.stone = 10
	game.ore = 15
	verify(game.hire_worker(2, 100) and not game.hire_worker(2, 100), "Hiring was not guarded")
	verify(game.queue_artisan("plank", 100) and game.artisan_tasks[0].end == 115 and game.queue_artisan("plank", 100), "Staff did not speed up crafting")
	verify(not game.queue_artisan("cloak", 100), "Recipe consumed missing materials")
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.settle_town(130) and loaded.planks == 2 and loaded.queue_artisan("cloak", 130), "Refined materials or offline queue failed")
	verify(loaded.settle_town(157) and loaded.claim_craft() and not loaded.claim_craft(), "Craft output was lost or duplicated")
	loaded.change_item_count(9, 1)
	var uid: String = loaded.pack_trait(9, 1).uid
	verify(loaded.improve_pack_item(9, 1, 0) and loaded.pack_trait(9, 1).level == 2, "Instance upgrade did not target selected copy")
	loaded.selected_copy = 1
	verify(loaded.move_storage(9, false) and loaded.pack_trait(9, 0).is_empty(), "Storage mixed ordinary and improved copies")
	verify(loaded.move_storage(9, true) and loaded.pack_trait(9, 1).uid == uid, "Storage lost instance identity")
	loaded.start_run()
	loaded.enemies.clear()
	loaded.selected_copy = 1
	verify(loaded.equip_accessory(9) and loaded.worn_traits()[7].uid == uid, "Equipping lost the selected instance")
	verify(loaded.remove_accessory(4), "Could not remove a modified item")
	loaded.selected_copy = 1
	var cell: Vector2i = loaded.hero
	verify(loaded.item_action(9, "drop", cell), "Could not drop a modified item")
	game.load_game()
	verify(game.ground_traits[cell][9][0].uid == uid, "Reload lost the dropped instance")
	var adjacent: Vector2i = cell + Vector2i.RIGHT
	game.tiles[adjacent] = true
	game.doors.erase(adjacent)
	game.step(Vector2i.RIGHT)
	game.step(Vector2i.LEFT)
	verify(game.pack_trait(9, 1).uid == uid and game.use_return_scroll(), "Pickup did not recover the same instance")
	game.load_game()
	verify(game.pack_trait(9, 1).level == 2 and game.staff.has(2), "Final save lost crafting progress")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_equipment_storage() -> void:
	var game := Model.new()
	game.save_path = "user://expanded-equipment-smoke.dat"
	game.plots[Vector2i(3, 4)] = 5
	game.change_item_count(11, 2)
	game.change_item_count(12, 1)
	verify(game.protected_item(12) and not game.trade(12, 1) and not game.trade(12, 2), "Rare item protection failed")
	game.toggle_item_protection(12)
	verify(not game.protected_item(12), "Default protection could not be disabled")
	verify(game.move_storage(12, false) and game.item_count(12) == 0 and game.storage[12] == 1, "Warehouse deposit failed")
	verify(game.equip_accessory(11) and game.equip_accessory(11) and game.extra_loadout() == {6: 11, 7: 11}, "Both ring slots were not used")
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.move_storage(12, true) and loaded.storage[12] == 0 and loaded.item_count(12) == 1, "Warehouse withdrawal after reload failed")
	loaded.start_run()
	loaded.enemies.clear()
	verify(loaded.equip_accessory(12) and loaded.extra_loadout()[9] == 12, "Second artifact slot failed")
	loaded.return_base(false)
	verify(not loaded.extra_loadout().has(9) and loaded.item_count(12) == 1, "Death changed the banked accessory loadout")
	loaded.start_run()
	loaded.enemies.clear()
	verify(loaded.equip_accessory(12) and loaded.use_return_scroll(), "Could not equip and evacuate")
	verify(loaded.extra_loadout()[9] == 12 and loaded.item_count(12) == 0, "Evacuation did not bank the new loadout")
	verify(loaded.remove_accessory(9) and loaded.item_count(12) == 1, "Accessory could not be removed")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_pre_release_save() -> void:
	var game := Model.new()
	game.save_path = "user://rc-save-smoke.dat"
	game.gold = 18
	game.start_run()
	game.enter_floor(2, false)
	var original := SaveStore.read_raw(game.save_path)
	var damaged := original.duplicate(true)
	damaged.floors[1].chests = {Vector2i(2, 2): {"opened": false, "gold": 8, "item": 99}}
	verify(SaveStore.write_snapshot(game.save_path, damaged) == OK, "Failed to create damaged fixture")
	game.load_game()
	verify(game.floor_no == 2 and game.gold == 18 and not game.save_write_locked, "Invalid nested floor was not recovered from backup")
	var newer := original.duplicate(true)
	newer.version += 1
	verify(SaveStore.write_snapshot(game.save_path, newer) == OK, "Failed to create forward save fixture")
	game.load_game()
	verify(game.save_write_locked and game.save_game() == ERR_INVALID_DATA and SaveStore.read_raw(game.save_path) == newer, "Downgrade overwrote a future save")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_branches_combat_and_companion() -> void:
	var game := Model.new()
	game.save_path = "user://branch-companion-smoke.dat"
	game.select_route(1)
	game.start_run()
	var fork := Vector2i(21, 12)
	verify(game.tiles.has(fork) and game.features[fork] == "fork", "Branch entrance is missing")
	game.hero = fork
	game.use_stairs()
	verify(game.floor_no == 2 and game.branch and game.room_kind.begins_with("Крипта"), "Fork did not select a distinct branch")
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.branch and loaded.floor_no == 2, "Branch did not survive a reload")
	loaded.enemies.clear()
	for pos in loaded.features:
		if loaded.features[pos] == "altar":
			loaded.hero = pos
			loaded.hp -= 12
			loaded.use_stairs()
			verify(loaded.features[pos] == "spent" and loaded.hp == loaded.max_hp() - 3, "Altar did not heal exactly once")
			loaded.use_stairs()
			verify(loaded.hp == loaded.max_hp() - 3, "Altar was reusable")
	loaded.return_base(true)
	loaded.companion = 2
	loaded.companion_xp[2] = 3
	loaded.start_run(true)
	loaded.enemies.clear()
	var target: Vector2i = loaded.hero + Vector2i.RIGHT
	loaded.tiles[target] = true
	loaded.doors.erase(target)
	loaded.enemies[target] = {"id": 1, "hp": 1, "kind": 0, "damage": 1}
	verify(loaded.companion_skill(target) and loaded.companion_rank() == 2 and loaded.bestiary.get("0", 0) == 1, "Companion kill did not advance its rank and bestiary")
	verify(loaded.companion_timer == 4 and not loaded.companion_skill(target), "Companion cooldown failed")
	loaded.enemies[target] = {"id": 2, "hp": 30, "kind": 3, "damage": 1}
	var before: int = loaded.hp
	loaded.turn()
	verify(loaded.enemies[target].windup and loaded.hp == before, "Boss windup caused immediate damage")
	loaded.turn()
	verify(not loaded.enemies[target].windup and loaded.hp < before, "Boss did not resolve its telegraphed attack")
	loaded.enemies.clear()
	for pos in loaded.features:
		if loaded.features[pos] == "portal":
			loaded.hero = pos
			loaded.use_stairs()
			verify(loaded.base and loaded.saved_dungeon.features[pos] == "spent", "Portal did not evacuate or persist")
			break
	game.load_game()
	verify(game.companion_rank() == 2 and game.bestiary.get("0", 0) == 1, "Companion development and bestiary were lost")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_world_expansion() -> void:
	var generator = preload("res://systems/dungeon.gd")
	var rng := RandomNumberGenerator.new()
	for route in range(1, 4):
		for seed_value in range(100):
			rng.seed = seed_value
			var entry := Vector2i(2, 2)
			var exit := Vector2i(22, 16)
			var map: Dictionary = generator.generate(rng, entry, exit, 10 if route == 3 else 3, 1, "test", route)
			var queue: Array[Vector2i] = [entry]
			var visited := {entry: true}
			var cursor := 0
			while cursor < queue.size():
				var cell := queue[cursor]
				cursor += 1
				for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
					var neighbor: Vector2i = cell + direction
					if map.tiles.has(neighbor) and not visited.has(neighbor):
						visited[neighbor] = true
						queue.append(neighbor)
			verify(visited.has(exit) and visited.size() == map.tiles.size(), "New route generated a disconnected path")

	var game := Model.new()
	game.save_path = "user://world-smoke.dat"
	verify(not game.select_route(2) and game.select_route(1), "Islands gate failed")
	game.start_run()
	game.enter_floor(3, false)
	var boss: Vector2i = game.special_room.get_center()
	verify(game.enemies[boss].boss_route == 1, "Frontier boss missing")
	game.enemies[boss].hp = 1
	game.resolve_attack(boss, 1, 0)
	verify(game.pending_egg and game.egg == 0, "Egg was banked before evacuation")
	game.use_return_scroll()
	verify(game.egg == 1 and game.recruit_companion(1) and game.select_route(2), "Frontier rewards or egg recruitment failed")
	game.start_run()
	game.enter_floor(3, false)
	boss = game.special_room.get_center()
	verify(game.enemies[boss].storm, "Island storm boss missing")
	game.use_return_scroll()
	verify(game.select_route(3), "Abyss route selection failed")
	game.start_run()
	for depth in range(2, 13):
		game.enter_floor(depth, false)
	verify(game.floor_no == 12 and game.floors.size() == 7 and game.earliest_floor() == 5, "Abyss retention bound failed")
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.floor_no == 12 and loaded.route_kind == 3 and loaded.companion == 1, "Deep run was not restored")
	loaded.use_return_scroll()
	loaded.start_run(true)
	verify(loaded.floor_no == 12 and loaded.route_kind == 3 and loaded.scroll == 0, "Parked Abyss reset route or scroll")
	loaded.return_base(true)
	loaded.level = 99
	verify(not loaded.reincarnate(), "Rebirth unlocked too early")
	loaded.level = 100
	loaded.spells = ["bolt"]
	loaded.mastery[2] = 9
	loaded.attributes[0] = 4
	loaded.gold = 27
	verify(loaded.reincarnate() and loaded.level == 1 and loaded.rebirths == 1, "Rebirth did not reset level")
	verify(loaded.mastery[2] == 0 and loaded.attributes[0] == 0 and loaded.gold == 27 and loaded.spells.has("bolt") and loaded.companion == 1, "Rebirth lost permanent progress")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_economy_and_forge() -> void:
	var game := Model.new()
	game.save_path = "user://forge-smoke.dat"
	game.workshop = true
	game.plots[Vector2i(3, 4)] = 3
	game.gold = 150
	game.wood = 40
	game.stone = 50
	game.ore = 40
	verify(game.trade(0, 0) and game.gold == 146 and game.item_count(0) == 1, "Merchant did not charge fixed price")
	verify(game.trade(0, 1) and game.gold == 148 and game.item_count(0) == 0, "Merchant sale failed")
	verify(game.trade(2, 0) and game.trade(2, 2) and game.ore == 42, "Dismantling failed")
	verify(game.queue_artisan("research", 100) and not game.queue_artisan("research", 100), "Research was duplicated")
	var reloaded := Model.new()
	reloaded.save_path = game.save_path
	reloaded.load_game()
	verify(reloaded.settle_town(145) and reloaded.studied, "Research did not finish offline")
	verify(reloaded.queue_artisan("potion", 145) and reloaded.queue_artisan("scroll", 145), "Production chain could not be scheduled")
	verify(reloaded.settle_town(185) and reloaded.finished_potions == 2 and reloaded.enchant_scrolls == 1, "Offline recipe outcomes wrong")
	verify(not reloaded.settle_town(185) and reloaded.claim_potion(), "Recipe payout duplicated or could not be claimed")
	verify(not reloaded.queue_artisan("seal", 185), "Seal crafted without blueprint")
	reloaded.start_run()
	reloaded.enemies.clear()
	var target: Vector2i = reloaded.hero + Vector2i.RIGHT
	reloaded.tiles[target] = true
	reloaded.enemies[target] = {"id": 1, "kind": 3, "hp": 1, "damage": 1}
	reloaded.attack(target)
	verify(reloaded.pending_blueprint and not reloaded.relic_blueprint, "Guardian blueprint was prematurely banked")
	reloaded.use_return_scroll()
	verify(reloaded.relic_blueprint and reloaded.queue_artisan("seal", 185), "Blueprint did not unlock seal crafting")
	reloaded.settle_town(220)
	var forge = preload("res://systems/forge.gd")
	verify(not reloaded.relic.is_empty() and forge.apply(reloaded, 1, 0), "Initial temper failed")
	verify(not forge.apply(reloaded, 1, 0) and forge.apply(reloaded, 0, 0), "Temper limit or item level failed")
	verify(forge.apply(reloaded, 5, 0) and forge.apply(reloaded, 9, 0), "Enchantment or set upgrade failed")
	var affix_roll: int = reloaded.relic.roll
	var replacement: int = 2 + (reloaded.relic.affix + 1) % 3
	verify(forge.apply(reloaded, replacement, 0) and reloaded.relic.roll >= affix_roll, "Reforge degraded affix")
	verify(reloaded.craft_insert(0) and reloaded.craft_insert(0) and reloaded.craft_insert(0, true), "Insert crafting and fusion failed")
	verify(forge.apply(reloaded, 6, 0) and reloaded.relic.sockets[0] == [0, 1], "Socket did not accept upgraded rune")
	verify(forge.apply(reloaded, 8, 0) and reloaded.relic.sockets[0].is_empty(), "Extraction did not clear the socket")
	game.load_game()
	verify(game.relic.level == 2 and game.relic.temper == 1 and game.relic.enchant and game.relic.tier == 2, "Forge progression did not survive reload")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_progression() -> void:
	var game := Model.new()
	game.save_path = "user://progression-smoke.dat"
	verify(game.choose_class(0) and not game.choose_class(2), "Class lock or starter choice failed")
	game.level = 3
	verify(game.raise_attribute(0) and game.raise_attribute(4) and not game.raise_attribute(1), "Attribute point allocation failed")
	game.start_run()
	game.tiles = {}
	game.doors = {}
	game.chests = {}
	game.traps = {}
	game.enemies = {}
	for x in range(2, 11):
		game.tiles[Vector2i(x, 2)] = true
	var melee := Vector2i(3, 2)
	game.enemies[melee] = {"id": 1, "kind": 0, "hp": 100, "damage": 1}
	verify(game.ability(0, melee) and game.power_cooldown == 3, "Strong strike cooldown failed")
	verify(not game.ability(0, melee) and game.power_cooldown == 3, "Invalid action spent a turn")
	game.enemies.clear()
	for index in range(3):
		game.turn()
	verify(game.power_cooldown == 0, "Cooldown did not expire")
	var target := Vector2i(5, 2)
	game.ranged_style = 2
	for index in range(5):
		game.enemies = {target: {"id": 2, "kind": 0, "hp": 1, "damage": 1}}
		game.attack(target, true)
	verify(game.mastery[2] == 5 and game.spells.has("bolt") and game.class_available(2), "Staff actions did not unlock mastery and spell")
	game.enemies = {target: {"id": 3, "kind": 0, "hp": 20, "damage": 1}}
	var mana: int = game.mana
	verify(game.ability(1, target) and game.mana == mana - 3, "Spell mana cost failed")
	var restored := Model.new()
	restored.save_path = game.save_path
	restored.load_game()
	verify(not restored.base and restored.mana == game.mana and restored.mastery == game.mastery and restored.attributes == game.attributes, "Progression state did not persist during a run")
	for index in range(3):
		restored.train(5)
	verify(restored.ability(2, restored.hero) and restored.ward_turns == 2, "Ward did not activate")
	verify(restored.ability(2, restored.hero) and restored.ward_turns == 2, "Ward refresh stacked or failed")
	restored.return_base(false)
	verify(restored.choose_class(2) and restored.spells.has("ward") and restored.mastery[2] >= 5, "Death or class swap lost permanent progress")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_inventory_and_town() -> void:
	var game := Model.new()
	game.save_path = "user://inventory-town-smoke.dat"
	game.wood = 30
	game.stone = 20
	game.gold = 30
	verify(game.build_plot(Vector2i(3, 4), 0, 100), "Could not enqueue sawmill")
	verify(game.build_plot(Vector2i(11, 4), 4, 100), "Could not enqueue workshop")
	verify(game.plots.is_empty() and game.construction_queue[1].start == 112, "Construction did not serialize")
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.construction_queue.size() == 2, "Construction queue not persisted")
	verify(loaded.settle_town(155) and loaded.workshop, "Offline workshop was not completed")
	verify(loaded.queue_recipe(155) and loaded.queue_recipe(155), "Production queue rejected a funded order")
	game.load_game()
	verify(game.production_queue.size() == 2 and game.production_queue[1].end == 205, "Production queue did not persist")
	verify(not game.settle_town(120) and game.crafted_blades == 0, "Clock rollback completed production")
	verify(game.settle_town(205) and game.crafted_blades == 2, "Offline queued craft did not complete")
	verify(not game.settle_town(205) and game.crafted_blades == 2, "Offline craft duplicated")
	verify(game.claim_recipe() and game.banked_gear[0] == 1, "Crafted item could not be collected")
	game.banked_gear = [14, 0]
	game.banked_supplies = [2, 2]
	verify(game.pack_slots().size() == 16 and not game.can_take_item(2) and game.can_take_item(0), "Pack capacity or stack rules failed")
	verify(game.equip_item(2, 0) and game.equip_item(2, 1), "Could not equip both hands")
	game.banked_greatswords = 1
	verify(game.equip_item(4, 1) and game.banked_hands == [4, -1] and game.banked_gear[0] == 14, "Two-handed weapon did not replace both hands")
	game.start_run()
	game.enemies.clear()
	var before: int = game.potions
	game.change_item_count(0, 1)
	game.return_base(false)
	verify(game.banked_hands == [4, -1] and game.banked_supplies[0] == before, "Death changed permanent inventory or kept new loot")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_dungeon_features() -> void:
	var game := Model.new()
	game.save_path = "user://dungeon-features-smoke.dat"
	game.rng.seed = 582
	game.start_run()
	game.enemies.clear()
	var chest: Vector2i = game.chests.keys()[0]
	var trap: Vector2i = game.traps.keys()[0]
	game.hero = trap + Vector2i.UP
	var before: int = game.hp
	game.step(Vector2i.DOWN)
	verify(not game.traps[trap] and game.hp == before - Balance.TRAP_DAMAGE[0], "Trap did not fire once")
	game.step(Vector2i.UP)
	game.step(Vector2i.DOWN)
	verify(game.hp == before - Balance.TRAP_DAMAGE[0], "Spent plate fired again")
	game.hero = chest + Vector2i.LEFT
	game.step(Vector2i.RIGHT)
	var reward: int = game.pending
	verify(game.chests[chest].opened and reward == Balance.CHEST_GOLD[0], "Chest reward missing")
	game.enter_floor(2, false)
	game.enemies.clear()
	game.enter_floor(3, false)
	verify(game.enemies.values().any(func(enemy): return enemy.kind == 3), "Third floor lost its guardian")
	game.enter_floor(2, true)
	game.enter_floor(1, true)
	var reloaded := Model.new()
	reloaded.save_path = game.save_path
	reloaded.load_game()
	verify(reloaded.chests[chest].opened and not reloaded.traps[trap] and reloaded.pending == reward, "Floor state was lost after travel and reload")
	reloaded.enemies.clear()
	reloaded.hero = chest + Vector2i.LEFT
	reloaded.step(Vector2i.RIGHT)
	verify(reloaded.pending == reward, "Chest duplicated its reward")
	verify(reloaded.use_return_scroll() and reloaded.gold == reward, "Evacuation failed to bank chest reward")
	reloaded.start_run(true)
	verify(reloaded.chests[chest].opened and not reloaded.traps[trap], "Evacuation reset dungeon features")
	reloaded.tiles = {}
	reloaded.hero = Vector2i(4, 4)
	for x in range(4, 13):
		reloaded.tiles[Vector2i(x, 4)] = true
	reloaded.seen.clear()
	reloaded.doors = {Vector2i(5, 4): false}
	var beyond := Vector2i(6, 4)
	reloaded.update_seen()
	verify(not reloaded.visible(beyond) and not reloaded.seen.has(beyond), "Closed door leaked visibility")
	reloaded.doors[Vector2i(5, 4)] = true
	reloaded.update_seen()
	reloaded.hero = Vector2i(13, 4)
	verify(reloaded.seen.has(beyond) and not reloaded.visible(beyond), "Explored cell lost fog memory")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_save_upgrade() -> void:
	var game := Model.new()
	game.save_path = "user://migration-smoke.dat"
	game.rng.seed = 73021
	game.start_run()
	var first_ids := enemy_ids(game.enemies)
	verify(first_ids.size() == game.enemies.size() and not first_ids.has(""), "Generated enemy IDs are missing or duplicated")
	game.enter_floor(2, false)
	var second_ids := enemy_ids(game.enemies)
	verify(second_ids.size() == game.enemies.size() and not second_ids.any(func(uid): return first_ids.has(uid)), "Enemy IDs collide across floors")
	var snapshot := SaveStore.read_snapshot(game.save_path)
	snapshot.version = 1
	snapshot.erase("run_id")
	for group in [snapshot.enemies, snapshot.floors[1].enemies]:
		for enemy in group.values():
			enemy.erase("uid")
	verify(SaveStore.write_snapshot(game.save_path, snapshot) == OK, "Could not simulate historical save")
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(not loaded.base and loaded.floor_no == 2 and loaded.floors.has(1), "Historical expedition was lost")
	var migrated_ids := enemy_ids(loaded.enemies)
	verify(migrated_ids.size() == second_ids.size() and not migrated_ids.has(""), "Migration did not backfill enemy IDs")
	verify(not enemy_ids(loaded.floors[1].enemies).has(""), "Migration omitted a stored floor")
	loaded.save_game()
	var reloaded := Model.new()
	reloaded.save_path = game.save_path
	reloaded.load_game()
	verify(enemy_ids(reloaded.enemies) == migrated_ids, "Reload changed enemy IDs")
	verify(SaveStore.read_snapshot(game.save_path).version == SaveStore.VERSION, "Current format was not written")
	reloaded.use_return_scroll()
	reloaded.start_run(true)
	verify(enemy_ids(reloaded.enemies) == migrated_ids, "Resuming a dungeon changed enemy IDs")
	reloaded.return_base(true)
	reloaded.start_run()
	verify(not enemy_ids(reloaded.enemies).any(func(uid): return migrated_ids.has(uid)), "Enemy IDs collide across runs")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func enemy_ids(enemies: Dictionary) -> Array:
	var ids: Array = []
	for enemy in enemies.values():
		var uid: String = enemy.get("uid", "")
		if not ids.has(uid):
			ids.append(uid)
	ids.sort()
	return ids

func check_scene():
	var scene = load("res://main.tscn").instantiate()
	scene.game.save_path = "user://scene-smoke.dat"
	DirAccess.remove_absolute(scene.game.save_path)
	DirAccess.remove_absolute(scene.game.save_path + ".bak")
	root.add_child(scene)
	scene.audio_muted = true
	verify(scene.ART_TILE == 48 and scene.WORLD_ART.get_size() == Vector2(768, 576), "Native art atlas dimensions changed")
	verify(scene.sounds.size() == 7 and scene.sounds["spell"].data != scene.sounds["strike"].data, "Distinct sound effects were not loaded")
	scene.audio_level = 1
	scene.apply_sound_level()
	verify(scene.sfx.volume_db == -20.0 and not scene.sfx.playing, "Mute or volume state failed")
	verify(scene.main_menu and not scene.choosing, "Main menu did not open")
	scene.command(KEY_ENTER)
	verify(scene.choosing and Balance.CLASSES.size() == 6, "Six-class preview did not open")
	var tap := InputEventMouseButton.new()
	tap.pressed = false
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.position = scene.overlay_offset() + Vector2(230, 370)
	scene._unhandled_input(tap)
	tap.position = scene.overlay_offset() + Vector2(200, 560)
	scene._unhandled_input(tap)
	verify(scene.game.hero_class == 1 and not scene.choosing, "Ranger choice did not save")
	verify(scene.game.plots.is_empty() and scene.game.timber_at == 0, "Town does not start empty")
	scene.command(KEY_B)
	tap.position = scene.TOWN_OFFSET + Vector2(160, 195)
	scene._unhandled_input(tap)
	verify(scene.selected == Vector2i(4, 4), "Free plot did not open construction menu")
	tap.position = scene.TOWN_OFFSET + Vector2(445, 125)
	scene._unhandled_input(tap)
	verify(scene.game.construction_queue.size() == 1, "Sawmill was not queued")
	scene.game.settle_town(scene.game.construction_queue[0].end)
	verify(scene.game.plots.get(Vector2i(4, 4)) == 0, "Sawmill was not built on selected plot")
	var timber_time: int = scene.game.timber_at
	verify(scene.game.settle_town(timber_time + 55) and scene.game.wood == 1, "Sawmill did not produce wood")
	verify(not scene.game.settle_town(timber_time + 55), "Sawmill payout duplicated")
	tap.position = scene.TOWN_OFFSET + scene.MERCHANT_BOUNDS.get_center()
	scene._unhandled_input(tap)
	verify(scene.ability_open, "Town merchant tap did not open the shop")
	scene.game.gold = 4
	tap.position = scene.overlay_offset() + scene.shop_row(1).get_center()
	scene._unhandled_input(tap)
	verify(scene.game.gold == 0 and scene.game.item_count(0) == 1, "Buy button did not complete a sale")
	tap.position = scene.overlay_offset() + scene.shop_row(2).get_center()
	scene._unhandled_input(tap)
	verify(scene.game.gold == 2 and scene.game.item_count(0) == 0, "Sell button did not complete a sale")
	scene.command(KEY_ESCAPE)
	tap.position = scene.TOWN_OFFSET + Vector2(256, 175)
	scene._unhandled_input(tap)
	for i in range(8):
		scene._process(0.15)
	verify(not scene.game.base and scene.game.hero == scene.game.exit_pos, "Town gate tap did not start a run")
	scene.game.enemies.clear()
	scene.game.tiles = {}
	scene.game.seen = {}
	scene.game.doors = {Vector2i(3, 2): false}
	for x in range(2, 6):
		var pos := Vector2i(x, 2)
		scene.game.tiles[pos] = true
		scene.game.seen[pos] = true
	tap.position = Vector2(scene.MAP_ORIGIN) + (Vector2(5.5, 2.5) - scene.camera_cell) * scene.TILE * scene.dungeon_scale
	scene._unhandled_input(tap)
	for i in range(8):
		scene._process(0.15)
	verify(scene.route_paused and scene.game.doors[Vector2i(3, 2)], "Door did not pause route")
	scene.command(KEY_P)
	for i in range(8):
		scene._process(0.15)
	verify(scene.game.hero == Vector2i(5, 2), "Map tap did not follow the multi-tile route")
	verify(scene.find_path(Vector2i(2, 2)).all(func(at): return at.y == 2), "Clear corridor route zigzags")
	scene.command(KEY_I)
	verify(scene.inventory_open, "Backpack did not open")
	tap.position = scene.overlay_offset() + Vector2(220, 435)
	scene._unhandled_input(tap)
	verify(scene.game.potions == 1 and scene.game.ground[Vector2i(5, 2)][0] == 1, "Dropping did not place a potion at the hero")
	scene.command(KEY_I)
	tap.position = scene.overlay_offset() + Vector2(112, 226)
	scene._unhandled_input(tap)
	tap.position = scene.overlay_offset() + Vector2(400, 435)
	scene._unhandled_input(tap)
	tap.position = Vector2(scene.MAP_ORIGIN) + (Vector2(3.5, 2.5) - scene.camera_cell) * scene.TILE * scene.dungeon_scale
	scene._unhandled_input(tap)
	verify(scene.game.knives == 1 and scene.game.ground[Vector2i(3, 2)][1] == 1, "Throwing did not place a knife on the selected tile")
	var zoom_before: float = scene.dungeon_scale
	var finger := InputEventScreenTouch.new()
	finger.index = 0
	finger.pressed = true
	finger.position = Vector2(100, 200)
	scene._input(finger)
	finger.index = 1
	finger.position = Vector2(200, 200)
	scene._input(finger)
	var swipe := InputEventScreenDrag.new()
	swipe.index = 1
	swipe.position = Vector2(260, 200)
	scene._input(swipe)
	verify(scene.dungeon_scale > zoom_before, "Two-finger pinch did not increase zoom")
	scene.zoom_at(3.0, Vector2(150, 170))
	verify(scene.dungeon_scale == 3.0, "Zoom remained clamped to old gameplay limit")
	scene.zoom_at(0.2, Vector2(150, 170))
	verify(scene.dungeon_scale == 0.2, "Zoom-out remained clamped to old gameplay limit")
	verify(scene.clamp_camera(Vector2(-23, -17)) == Vector2(-23, -17), "Camera cannot pan left and up")
	scene.game.gear = [1, 1]
	scene.game.enemies.clear()
	verify(scene.game.item_action(3, "use", scene.game.hero) and scene.game.worn[1], "Armor did not equip")
	scene.game.level = 2
	scene.game.spend_perk(1)
	verify(scene.game.free_perks() == 0 and scene.game.perks[1] == 1, "Perk allocation failed")
	scene.game.hero = Vector2i(2, 2)
	scene.game.enemies = {Vector2i(5, 2): {"id": 4, "kind": 1, "damage": 2, "hp": 20}}
	scene.game.attack(Vector2i(5, 2), true)
	verify(scene.game.combat.size() == 2 and scene.game.combat[0].style == 1 and scene.game.combat[1].hero_hit, "Ranged attack and enemy projectile were not recorded separately")
	scene.game.combat.clear()
	scene.effects_until = 0
	scene.game.hero = scene.game.stairs
	scene.command(KEY_ENTER)
	verify(scene.game.floor_no == 2, "Downstairs did not enter floor 2")
	var saved_again := Model.new()
	saved_again.save_path = scene.game.save_path
	saved_again.load_game()
	verify(saved_again.floor_no == 2 and saved_again.floors.has(1), "Upper floor was not written to disk")
	scene.command(KEY_ENTER)
	verify(scene.game.floor_no == 1 and scene.game.hero == scene.game.stairs, "Upstairs did not return to previous exit")
	scene.game.hero = scene.game.exit_pos
	scene.command(KEY_ENTER)
	verify(scene.game.base and scene.hero_display == Vector2(scene.TOWN_START), "Evacuation did not restore the town hero")
	var saved_id: String = scene.game.saved_dungeon.run_id
	scene.command(KEY_ENTER)
	verify(scene.game.base and scene.confirm_new_run and scene.game.saved_dungeon.run_id == saved_id, "New run unexpectedly replaced the parked expedition")
	scene.command(KEY_M)
	verify(not scene.game.base and scene.game.run_id == saved_id and not scene.confirm_new_run, "Continue did not restore the parked expedition")
	DirAccess.remove_absolute(scene.game.save_path)
	DirAccess.remove_absolute(scene.game.save_path + ".bak")
	scene.free()
	if failures == 0:
		print("PASS Godot scene: simulated town gate tap, multi-tile movement, evacuation")
	quit(int(failures > 0))
