extends SceneTree

const Controls = preload("res://systems/controls.gd")
const SaveStore = preload("res://systems/save_store.gd")
const Balance = preload("res://systems/balance.gd")
const Specializations = preload("res://systems/specializations.gd")
const Model = preload("res://expedition_model.gd")
var failures := 0

func verify(condition: bool, description: String):
	if not condition:
		failures += 1
		push_error(description)

func check_dungeon_decor() -> void:
	var decor := preload("res://systems/dungeon_decor.gd")
	var dungeon = Model.Dungeon
	var floor_art := preload("res://art/dungeon_biomes_48.png").get_image()
	for biome in dungeon.MATERIAL_COUNT:
		var darkest := 1.0
		var brightest := 0.0
		for y in range(biome * 96, biome * 96 + 48):
			for x in range(floor_art.get_width()):
				var luminance := floor_art.get_pixel(x, y).get_luminance()
				darkest = minf(darkest, luminance)
				brightest = maxf(brightest, luminance)
		verify(brightest - darkest <= 0.055, "Dungeon floor palette regained high contrast")
	for depth in [1, 3, 6, 9, 12]:
		var rng := RandomNumberGenerator.new()
		rng.seed = depth
		var entry := Vector2i(2, 2)
		var stairs := Vector2i(34, 24)
		var floor_data: Dictionary = dungeon.generate(rng, entry, stairs, depth, 1, "decor-smoke", 0, false, true)
		var tiles: Dictionary = floor_data.tiles
		var decor_cells := decor.plan(tiles, "decor-smoke", depth, entry, stairs)
		verify(decor_cells == decor.plan(tiles, "decor-smoke", depth, entry, stairs), "Decor moved without a floor change")
		verify(decor_cells.size() >= 8 and decor_cells.size() <= decor.MAX_PROPS, "Decor count is out of bounds")
		for cell: Vector2i in decor_cells:
			verify(tiles.has(cell) and cell.distance_squared_to(entry) > 2 and cell.distance_squared_to(stairs) > 2, "Decor obscured a stair")
			for other in decor_cells:
				verify(other == cell or cell.distance_squared_to(other) >= 9, "Props crowded the same space")

func check_dungeon_lighting() -> void:
	var model := Model.new()
	model.hero = Vector2i(4, 4)
	model.tall_grass.clear()
	model.tiles = {model.hero: true, Vector2i(5, 4): true}
	model.seen = model.tiles.duplicate()
	var lighting := preload("res://systems/dungeon_lighting.gd").new()
	lighting.update(model)
	var pixels: Image = lighting.texture.get_image()
	var lit_center := pixels.get_pixel(117, 99).a
	var seam := pixels.get_pixel(126, 99).a
	var darkness := pixels.get_pixel(135, 99).a
	verify(lit_center < seam and seam < darkness, "Dungeon shadow edge is not feathered")
	verify(not model.seen.has(Vector2i(6, 4)), "Lighting altered explored terrain")
	var mobile_lighting := preload("res://systems/dungeon_lighting.gd").new()
	mobile_lighting.mobile_mode = true
	mobile_lighting.update(model)
	var mobile_texture: ImageTexture = mobile_lighting.texture
	var mobile_pixels := mobile_texture.get_image()
	verify(mobile_pixels.get_size() == Vector2i(312, 240), "Mobile lighting allocated the full-resolution canvas")
	verify(mobile_pixels.get_pixel(52, 44).a < mobile_pixels.get_pixel(60, 44).a, "Mobile fog lost the soft edge")
	for step in 80:
		model.hero.x = 4 + step % 2
		mobile_lighting.update(model)
	verify(mobile_lighting.texture == mobile_texture, "Mobile lighting replaced its GPU texture while moving")

func check_cloud_combat_and_doors() -> void:
	var game := Model.new()
	var center := Vector2i(10, 10)
	var covered := []
	for y in range(-2, 3):
		for x in range(-2, 3):
			game.tiles[center + Vector2i(x, y)] = true
	for cell in game.tiles:
		if game.cloud_reaches(center, cell):
			covered.append(cell)
	verify(covered.size() == 9 and center + Vector2i(1, 1) in covered and center + Vector2i(2, 0) not in covered, "Cloud footprint is not an exact three-by-three square")
	game.tiles.clear()
	game.save_path = "user://cloud-combat-doors.dat"
	game.base = false
	game.hero = Vector2i(1, 4)
	for x in range(1, 9):
		game.tiles[Vector2i(x, 4)] = true
	var portal := Vector2i(4, 4)
	var target := Vector2i(5, 4)
	game.doors[portal] = true
	game.enemies[target] = {"id": 8, "kind": 0, "hp": 5, "damage": 2, "facing": Vector2i.RIGHT}
	game.potion_clouds[portal] = {"item": 51, "turns": 8}
	verify(game.cloud_reaches(portal, target), "Open doorway blocked the cloud")
	game.doors[portal] = false
	verify(not game.cloud_reaches(portal, target), "Closed doorway leaked a cloud")
	game.doors[portal] = true
	game.turn()
	verify(not game.enemies.has(target) and game.doors[portal], "A lethal cloud hit closed the door before the victim died")
	verify(game.combat.any(func(event): return event.get("defeated", false) and event.get("hazard", false) and event.damage == 8), "Cloud kill lacked actual damage and cause")
	game.potion_clouds.clear()
	game.turn()
	verify(not game.doors[portal], "Door did not close on the next safe turn")
	game.give_pack_item(43, {})
	var aim := Vector2i(2, 4)
	verify(game.use_alchemical_potion(43, true, aim), "Could not cast a frost cloud")
	verify(game.potion_clouds.get(aim, {}).get("turns", 0) == 9, "Frost cloud did not retain nine turns after the throw")
	verify(game.hero_status.get("frost", 0) == 2, "Standing in the frost cloud did not slow the thrower")
	var restored := Model.new()
	restored.save_path = game.save_path
	restored.load_game()
	verify(restored.potion_clouds.get(aim, {}).get("turns", 0) == 9, "Cloud duration did not survive reload")
	restored.features[restored.hero] = "water_pool"
	verify(restored.apply_clouds_at(restored.hero).is_empty() and not restored.hero_status.has("frost"), "Water failed to protect against cloud effects")
	restored.features.erase(restored.hero)
	restored.doors[portal] = true
	restored.hp = 1
	restored.turn()
	verify(restored.base and restored.doors[portal], "Door closed during hero death")

func check_poison_cloud() -> void:
	var game := Model.new()
	game.save_path = "user://poison-cloud-smoke.dat"
	game.base = false
	game.hero = Vector2i(3, 5)
	var aim := Vector2i(6, 5)
	for y in range(3, 8):
		for x in range(2, 10):
			game.tiles[Vector2i(x, y)] = true
	game.give_pack_item(47, {})
	verify(game.item_action(47, "throw", aim), "Could not throw poison at an empty tile")
	verify(game.item_count(47) == 0 and game.potion_clouds.get(aim, {}).get("turns", 0) == 7, "Poison throw did not consume the potion and leave a seven-turn cloud")
	var edge := aim + Vector2i(1, 1)
	var outside := aim + Vector2i(2, 0)
	game.enemies[edge] = {"species": 2}
	game.enemies[outside] = {}
	game.apply_clouds_at(edge)
	game.apply_clouds_at(outside)
	verify(game.enemies[edge].get("poison", 0) == 3 and not game.enemies[outside].has("poison"), "Poison cloud did not cover its diagonal or hit outside its footprint")
	verify(game.status_damage(game.enemies[edge]) > 0, "Cloud poison did not deal damage over time")
	game.features[edge] = "water_pool"
	game.apply_clouds_at(edge)
	verify(not game.enemies[edge].has("poison"), "Water did not clear poison cloud status")
	game.enemies.clear()
	game.give_pack_item(47, {})
	verify(game.item_action(47, "use", game.hero), "Could not drink poison")
	verify(game.hero_status.get("poison", 0) == 2 and not game.potion_clouds.has(game.hero), "Drinking poison should affect the hero without making a cloud")
	for step in 6:
		game.turn()
	verify(not game.potion_clouds.has(aim), "Poison cloud did not expire after seven additional turns")

func check_patrol_and_doors() -> void:
	var game := Model.new()
	game.save_path = "user://doors-patrol-smoke.dat"
	game.base = false
	game.hero = Vector2i(0, 0)
	game.tiles = {game.hero: true}
	for x in range(10, 21):
		game.tiles[Vector2i(x, 0)] = true
	var origin := Vector2i(12, 0)
	var door := Vector2i(13, 0)
	var boss := Vector2i(20, 0)
	game.doors = {door: false}
	game.enemies = {
		origin: {"id": 1, "kind": 0, "hp": 10, "max_hp": 10, "damage": 2, "facing": Vector2i.RIGHT},
		boss: {"id": 3, "kind": 3, "hp": 30, "max_hp": 30, "damage": 5, "facing": Vector2i.LEFT},
	}
	game.turn()
	verify(game.doors[door] and game.enemies.has(origin), "Patrol did not open the door")
	game.turn()
	verify(game.doors[door] and game.enemies.has(door), "Door closed on the patrol")
	for turn in 4:
		game.turn()
	verify(not game.doors[door] and game.enemies.has(boss), "Door stayed open or idle boss moved")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_contracts() -> void:
	var game := Model.new()
	game.save_path = "user://contracts-smoke.dat"
	game.next_contract = game.Contracts.Kind.SCOUT
	game.start_run()
	var initial_stone := game.stone
	game.enter_floor(2, false)
	game.return_base(true)
	game = Model.new()
	game.save_path = "user://contracts-smoke.dat"
	game.load_game()
	game.start_run(true)
	verify(game.contract_progress == 2 and game.run_contract == game.Contracts.Kind.SCOUT, "Parked contract lost its progress")
	game.enter_floor(3, false)
	game = Model.new()
	game.save_path = "user://contracts-smoke.dat"
	game.load_game()
	verify(game.contract_progress == 3, "Active contract progress did not survive reload")
	game.return_base(true)
	verify(game.stone == initial_stone + 6, "Completed contract did not pay on return")
	game.start_run(true)
	game.return_base(true)
	verify(game.stone == initial_stone + 6, "Contract paid twice after resume")
	game.next_contract = game.Contracts.Kind.HUNT
	game.start_run()
	var initial_gold: int = game.gold
	for id in 3:
		var target: Vector2i = game.hero + Vector2i.RIGHT
		game.tiles = {game.hero: true, target: true}
		game.enemies = {target: {"id": id, "kind": 0, "hp": 1, "damage": 1}}
		game.resolve_attack(target, 20, 0)
	verify(game.contract_progress == 3, "Combat did not count toward the hunt")
	game.return_base(false)
	verify(game.gold == initial_gold and game.run_contract == -1, "Death paid or retained a completed contract")
	game.next_contract = game.Contracts.Kind.SUPPLIES
	game.start_run()
	var initial_wood: int = game.wood
	var start: Vector2i = game.hero
	var chest_cell := start + Vector2i.RIGHT
	game.tiles = {start: true, chest_cell: true}
	game.enemies.clear()
	game.doors.clear()
	game.chests = {chest_cell: {"item": Balance.Item.POTION, "gold": 1, "opened": false}}
	game.step(Vector2i.RIGHT)
	game.step(Vector2i.LEFT)
	game.step(Vector2i.RIGHT)
	verify(game.contract_progress == 1, "Opening one chest twice counted toward the supply contract")
	var second_chest := chest_cell + Vector2i.RIGHT
	game.tiles[second_chest] = true
	game.chests[second_chest] = {"item": Balance.Item.POTION, "gold": 1, "opened": false}
	game.step(Vector2i.RIGHT)
	game.return_base(true)
	verify(game.wood == initial_wood + 6, "Supply contract did not pay on return")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_defeat_event() -> void:
	var game := Model.new()
	game.save_path = "user://defeat-animation-smoke.dat"
	game.base = false
	game.hero = Vector2i(4, 4)
	var target := Vector2i(5, 4)
	game.tall_grass.clear()
	game.tiles = {game.hero: true, target: true}
	game.enemies[target] = {"id": 44, "uid": "ghost-target", "kind": 0, "species": 2, "hp": 1, "damage": 1}
	game.resolve_attack(target, 3, 0)
	verify(not game.enemies.has(target) and game.combat.size() == 1 and game.combat[0].defeated and game.combat[0].target_id == "ghost-target" and game.combat[0].target_kind == 0 and game.combat[0].target_species == 2, "Fatal hit lost its visual snapshot")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_legacy_weapon_slot() -> void:
	var game := Model.new()
	game.save_path = "user://legacy-weapons-smoke.dat"
	game.banked_gear = [14, 0]
	game.banked_supplies = [2, 2]
	game.save_game()
	var legacy: Dictionary = SaveStore.read_snapshot(game.save_path)
	var first: Dictionary = game.Traits.create(game.rng)
	var second: Dictionary = game.Traits.create(game.rng)
	first.temper = 1
	second.temper = 2
	legacy["banked_hands"] = [2, 2]
	legacy["active_hand"] = 1
	legacy["banked_equipped_traits"] = {0: first, 1: second}
	SaveStore.write_snapshot(game.save_path, legacy)
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.banked_hands == [2, -1] and loaded.banked_gear[0] == 15 and loaded.pack_slots().size() == 17, "Overflow from the second weapon was lost")
	verify(loaded.worn_traits().get(0, {}).get("temper") == 2 and loaded.pack_trait(2, 14).get("temper") == 1, "Migration lost equipped or packed modifiers")
	loaded.save_game()
	loaded.load_game()
	verify(loaded.banked_gear[0] == 15, "Migration duplicated the old weapon")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_expedition_recovery() -> void:
	var game := Model.new()
	game.save_path = "user://expedition-recovery-smoke.dat"
	game.choose_class(0)
	game.gold = 11
	game.start_run()
	var destination: Vector2i = game.hero + Vector2i.RIGHT
	game.tiles[destination] = true
	game.enemies.clear()
	game.doors.erase(destination)
	game.traps.erase(destination)
	game.ground[destination] = {Balance.Item.GREATSWORD: 1}
	game.loot[destination] = 7
	game.step(Vector2i.RIGHT)
	verify(game.ground.has(destination) and game.item_count(Balance.Item.GREATSWORD) == 0, "Walking automatically collected a floor item")
	verify(game.pick_ground_item() and game.equip_item(Balance.Item.GREATSWORD), "Cannot pick up or equip greatsword")
	var invalid := SaveStore.read_snapshot(game.save_path)
	invalid["craft_outputs"] = "invalid"
	verify(SaveStore.write_snapshot(game.save_path, invalid) == OK, "Cannot stage malformed save")
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.message == "Восстановлено из резервной копии", "Malformed typed field did not trigger recovery")
	verify(not loaded.base and loaded.hero == destination and loaded.pending == 7 and loaded.hands[0] == Balance.Item.GREATSWORD, "Recovery lost position, pending loot or worn weapon")
	verify(not loaded.ground.has(destination) and not loaded.loot.has(destination), "Recovered expedition duplicated collected drops")
	DirAccess.make_dir_absolute(game.save_path + ".bak.tmp")
	verify(loaded.use_return_scroll() and loaded.last_save_error == OK and loaded.last_backup_error != OK, "Backup failure obscured the committed evacuation")
	DirAccess.remove_absolute(game.save_path + ".bak.tmp")
	var returned := Model.new()
	returned.save_path = game.save_path
	returned.load_game()
	verify(returned.base and returned.gold == 18 and returned.banked_hands[0] == Balance.Item.GREATSWORD and not returned.use_return_scroll(), "Committed evacuation was lost or duplicated on restart")
	returned.start_run(true)
	returned.load_game()
	verify(returned.saved_dungeon.is_empty(), "Reload retained a stale parked expedition")
	returned.pending = 9
	returned.hands[0] = Balance.Item.BLADE
	returned.return_base(false)
	returned.load_game()
	verify(returned.base and returned.gold == 18 and returned.pending == 0 and returned.banked_hands[0] == Balance.Item.GREATSWORD, "Death did not preserve only banked loot across a reload")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_distinct_progression() -> void:
	var game := Model.new()
	game.save_path = "user://distinct-progression-smoke.dat"
	game.hero_class = 0
	game.level = 20
	var initial_hp: int = game.max_hp()
	verify(game.raise_attribute(2) and game.raise_attribute(2) and not game.raise_attribute(2), "Endurance cap was ignored")
	verify(game.max_hp() == initial_hp, "Endurance duplicated Vitality")
	game.perks[1] = 1
	verify(game.max_hp() == initial_hp + 5, "Vitality does not raise maximum health")
	game.ranged_style = 1
	var initial_bow_range := game.ranged_range()
	game.perks[8] = 1
	verify(game.spark_range() == 5 and game.ranged_range() == initial_bow_range, "Spark talent duplicated bow range")
	game.mastery[1] = 8
	game.mastery[2] = 8
	verify(game.ranged_range() == initial_bow_range + 1 and game.spark_cost() == 2, "Bow and magic mastery bonuses failed")
	game.perks[5] = 1
	verify(game.ward_duration() == 5, "Ward talent did not extend the spell")
	game.base = false
	game.hero = Vector2i(5, 5)
	var enemy_pos := Vector2i(6, 5)
	game.tall_grass.clear()
	game.tiles = {game.hero: true, enemy_pos: true}
	game.enemies = {enemy_pos: {"id": 1, "kind": 0, "hp": 100, "damage": 8}}
	game.perks[0] = 3
	game.perks[2] = 2
	game.resolve_attack(enemy_pos, 4, 0)
	verify(game.combat[0].damage == 4 and game.combat[1].damage == 6, "Hunter and Defense affected the wrong attacks")
	game.enemies[enemy_pos].elite = true
	game.resolve_attack(enemy_pos, 4, 0)
	verify(game.combat[0].damage == 7 and game.combat[1].damage == 6, "Elite damage and defense should be independent of ward duration")
	game.enemies.clear()
	game.mana = 4
	game.hp = 15
	game.potions = 2
	game.mastery[4] = 8
	game.perks[4] = 1
	var expected_healing := game.potion_healing()
	game.drink_potion()
	verify(game.hp == 15 + expected_healing and game.mana == 5, "Healer and Alchemy did not produce separate effects")
	game.attributes[2] = 8
	game.save_game()
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.attributes[2] == 2 and loaded.attribute_points() == 17 and loaded.perks[5] == 1, "Old attribute ranks were not capped and refunded")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_stealth_combat() -> void:
	var game := Model.new()
	game.save_path = "user://stealth-smoke.dat"
	game.base = false
	game.hero = Vector2i(5, 4)
	var guard := Vector2i(6, 4)
	for x in range(3, 11):
		game.tiles[Vector2i(x, 4)] = true
	game.enemies = {guard: {"id": 9, "kind": 2, "hp": 30, "max_hp": 30, "damage": 2, "facing": Vector2i.RIGHT}}
	var health: int = game.hp
	game.turn()
	verify(game.hp == health and not game.enemies[guard].get("alert", false), "A guard noticed a hero on its rear flank")
	game.resolve_attack(guard, 6, 0)
	verify(game.combat.size() == 1 and game.combat[0].surprise and game.combat[0].damage == 9, "Surprise did not add damage or consumed the wrong response")
	verify(game.enemies[guard].alert and game.enemies[guard].facing == Vector2i.LEFT, "Guard did not turn after being surprised")
	game.resolve_attack(guard, 6, 0)
	verify(game.combat.size() == 2 and not game.combat[0].surprise and game.hp < health, "An alert enemy allowed a repeat surprise")
	game.enemies = {guard: {"id": 9, "kind": 2, "hp": 30, "max_hp": 30, "damage": 2, "facing": Vector2i.RIGHT}}
	game.hero = Vector2i(9, 4)
	game.tall_grass = {game.hero: true}
	game.turn()
	verify(game.enemies.has(guard) and not game.enemies[guard].get("alert", false), "A guard saw distant hero in tall grass")
	game.step(Vector2i.LEFT)
	var pursuit := Vector2i(7, 4)
	verify(game.enemies.has(pursuit) and game.enemies[pursuit].get("last_seen") == Vector2i(8, 4), "Leaving cover in front of guard did not start pursuit")
	game.step(Vector2i.RIGHT)
	var searched := Vector2i(8, 4)
	verify(game.enemies.has(searched) and game.enemies[searched].get("last_seen") == searched, "Guard tracked hidden hero instead of searching last seen cell")
	var restored := Model.new()
	restored.save_path = game.save_path
	restored.load_game()
	verify(restored.tall_grass == game.tall_grass and restored.enemies == game.enemies, "Cover, facing or pursuit was lost after restart")
	var before: int = restored.hp
	restored.turn()
	verify(restored.hp < before, "An enemy at arm's length did not reveal cover")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_pursuit_memory() -> void:
	var game := Model.new()
	game.save_path = "user://pursuit-memory.dat"
	game.base = false
	for x in range(2, 20):
		game.tiles[Vector2i(x, 4)] = true
	game.tiles[Vector2i(12, 5)] = true
	var origin := Vector2i(4, 4)
	var enemy := {"id": 51, "kind": 0, "hp": 30, "damage": 2, "facing": Vector2i.RIGHT}
	game.enemies = {origin: enemy}
	game.hero = Vector2i(7, 4)
	game.turn()
	verify(enemy.get("last_seen") == game.hero, "Guard did not track a visible runner")
	var last_seen: Vector2i = game.hero
	game.hero = Vector2i(12, 5)
	game.tall_grass[game.hero] = true
	for step in 6:
		game.turn()
		if enemy.has("last_seen"):
			verify(enemy.last_seen == last_seen, "Search updated the hidden hero position")
	verify(not enemy.get("alert", false) and not enemy.has("last_seen"), "Guard pursued forever after losing sight in grass")
	var guard_position: Vector2i = game.enemies.keys()[0]
	enemy.facing = Vector2i.RIGHT
	game.hero = guard_position + Vector2i(3, 0)
	game.turn()
	verify(enemy.get("last_seen") == game.hero, "Guard did not reacquire an exposed runner")
	game.hero = Vector2i(19, 4)
	game.tiles.erase(Vector2i(14, 4))
	for step in 6:
		game.turn()
	verify(not enemy.get("alert", false), "Guard did not disengage when the runner broke line of sight")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_chest_swap_and_fatal_report() -> void:
	var game := Model.new()
	game.campaign_mode = true
	game.save_path = "user://chest-swap.dat"
	game.choose_class(0)
	game.start_run()
	game.enemies.clear()
	game.give_pack_item(13, game.Traits.create(game.rng))
	for item in range(17, 30):
		game.give_pack_item(item, game.Traits.create(game.rng))
	var cell: Vector2i = game.hero
	var reward := game.Traits.create(game.rng)
	var offered: Dictionary = game.pack_trait(13, 0)
	game.chests[cell] = {"item": 55, "item_trait": reward, "opened": false, "gold": 3}
	verify(not game.can_take_item(55, reward), "Test pack was not full")
	verify(not game.swap_chest_item(cell, 0, 0), "Swapping a potion from a stack freed a slot")
	verify(game.swap_chest_item(cell, 13, 0) and game.item_count(55) == 1 and game.item_count(13) == 0, "Chest could not swap a selected item")
	verify(game.pack_trait(55, 0).uid == reward.uid and game.chests[cell].item == 13 and game.chests[cell].item_trait.uid == offered.uid, "Chest swap lost item identity")
	verify(game.open_floor_chest(cell, false, true).size() == 1 and game.open_floor_chest(cell, false, true).is_empty(), "Swap enabled a duplicate gold claim")
	game.save_game()
	var restored := Model.new()
	restored.campaign_mode = true
	restored.save_path = game.save_path
	restored.load_game()
	verify(restored.chests[cell].item_trait.uid == offered.uid and restored.item_count(55) == 1, "Chest swap failed to survive reload")
	restored.hp = 1
	restored.hero_status.poison = 2
	restored.turn()
	var hits: Array = restored.run_report.get("last_hits", [])
	verify(restored.base and not hits.is_empty() and hits[0].fatal and hits[0].proc == "Яд", "Death report missed its fatal damage source")

func check_portal_shipping() -> void:
	var game := Model.new()
	game.campaign_mode = true
	game.save_path = "user://portal-shipping.dat"
	game.choose_class(0)
	var original := game.Traits.create(game.rng)
	game.give_pack_item(13, original)
	game.start_run()
	game.floor_no = 10
	game.highest_floor = 10
	game.enemies = {}
	game.features[game.hero] = "boss_portal"
	game.run_experience = 23
	game.pending = 7
	var reward := game.Traits.create(game.rng)
	reward.temper = 2
	game.give_pack_item(13, reward)
	game.give_pack_item(5, game.Traits.create(game.rng))
	var choices := game.portal_stacks()
	verify(choices.size() == 2 and choices.back() == [13, [1]], "Portal included inherited gear or starter supplies")
	verify(not game.ship_portal_stacks([1, 1]) and game.item_count(13) == 2, "Duplicate selections removed items")
	game.save_write_locked = true
	verify(not game.ship_portal_stacks([1]) and game.item_count(13) == 2 and not game.storage.has(13) and game.portal_stack_space() == 3, "Failed portal save mutated the pack or the warehouse")
	game.save_write_locked = false
	verify(game.ship_portal_stacks([1]) and game.item_count(13) == 1 and game.storage[13] == 1 and game.stored_trait(13, 0).uid == reward.uid, "Portal shipment did not preserve the exact gear instance")
	var restored := Model.new()
	restored.campaign_mode = true
	restored.save_path = game.save_path
	restored.load_game()
	verify(restored.portal_stack_space() == 2 and restored.storage[13] == 1, "Portal shipment did not survive reload")
	restored.return_base(false)
	verify(restored.run_report.get("depth") == 10 and restored.run_report.xp == 23 and restored.run_report.gold == 7 and restored.run_report.items.get(5) == 1, "Defeat report was inaccurate")
	verify(restored.storage[13] == 1 and restored.item_count(13) == 1 and restored.item_count(5) == 0 and restored.run_report.sent_items[13] == 1 and 0 in restored.new_storage_copies.get(13, []), "Death did not preserve shipments or removed prior property")
	var impact := Balance.campaign_impact(10, 2, 4, 1, 1)
	verify(impact.damage + impact.armor_blocked + impact.guard_blocked == impact.force, "Combat journal reduction did not reconcile with received damage")

func check_home_economy() -> void:
	var game := Model.new()
	game.campaign_mode = true
	game.base = true
	game.save_path = "user://merchant-batch.dat"
	var initial := game.shop_stock()
	game.campaign_entry = 31
	verify(initial.size() > 4 and game.shop_stock().size() > initial.size() and 57 in game.shop_stock(), "Merchant stock did not expand with boss progress")
	game.banked_supplies = [16, 5]
	var entries := game.pack_entries()
	verify(entries.size() == 3 and entries[0] == [0, 0, 15] and entries[1] == [0, 15, 1], "Pack did not split stacks at fifteen")
	var total := 15 * game.sale_price(0) + 5 * game.sale_price(1)
	var before: int = game.gold
	verify(game.sell_stacks([entries[0], entries[2]]) and game.item_count(0) == 1 and game.item_count(1) == 0 and game.gold == before + total, "Batch sale sold the wrong copies")
	game.give_pack_item(12, game.Traits.create(game.rng))
	verify(not game.sell_stacks(game.pack_entries()) and game.item_count(0) == 1 and game.item_count(12) == 1, "Failed sale changed the pack")
	game.campaign_entry = 11
	game.plots = {Vector2i.ZERO: 3}
	game.gold = 100
	game.ore = 100
	var blade := game.Traits.create(game.rng)
	blade.level = 3
	verify(not game.Traits.apply(game, blade, 0, 2) and blade.level == 3, "Early campaign bypassed its forge limit")
	game.campaign_entry = 21
	var cost := game.upgrade_level_cost(3)
	verify(game.Traits.apply(game, blade, 0, 2) and blade.level == 4 and game.gold == 100 - cost.x and game.ore == 100 - cost.y, "Forge displayed or charged the wrong progression cost")

func check_settlement_redesign() -> void:
	var game := Model.new()
	game.save_path = "user://settlement-redesign-smoke.dat"
	game.plots = {Vector2i(3, 4): 5}
	game.wood = 100
	game.stone = 100
	game.gold = 100
	verify(not game.build_plot(Vector2i(11, 4), 3, 100) and game.message.contains("вылазок"), "Forge ignored the expedition milestone")
	game.successful_returns = 2
	verify(game.upgrade_building(5) and game.building_level(5) == 2 and not game.upgrade_building(5), "Warehouse upgrade did not spend once")
	game.banked_supplies = [1, 0]
	game.storage[0] = 15
	game.banked_gear = [15, 0]
	verify(game.storage_transfer_limit(0, true) == 14 and game.move_storage(0, true, 15), "Bulk transfer ignored stack space in a full pack")
	verify(game.item_count(0) == 15 and game.storage[0] == 1 and not game.move_storage(0, true), "Bulk transfer overfilled the pack")
	game.banked_gear = [0, 0]
	game.give_pack_item(12, game.Traits.create(game.rng))
	verify(not game.trade(12, 1) and game.message.contains("защищён"), "Merchant did not explain protected item")
	game.toggle_item_protection(12)
	var expected: int = game.gold + game.sale_price(12)
	verify(game.trade(12, 1) and game.gold == expected and game.item_count(12) == 0, "Merchant did not sell an unprotected affixed item")
	verify(not game.queue_artisan("seal") and game.message.contains("мастерскую"), "Crafting failed without an actionable explanation")
	game.workshop = true
	game.studied = true
	verify(not game.queue_artisan("seal") and game.message.contains("чертёж"), "Seal recipe did not explain missing blueprint")
	var reloaded := Model.new()
	reloaded.save_path = game.save_path
	reloaded.load_game()
	verify(reloaded.building_level(5) == 2 and reloaded.successful_returns == 2 and reloaded.storage[0] == 1, "Settlement upgrade and stack did not persist")
	for class_index in range(6):
		game.hero_class = class_index
		game.base = false
		game.hero = Vector2i(4, 4)
		var target := Vector2i(5, 4)
		game.tiles = {game.hero: true, target: true}
		game.enemies = {target: {"id": 1, "kind": 2, "hp": 40, "damage": 3, "facing": Vector2i.LEFT}}
		game.power_cooldown = 0
		game.hp = 15
		game.mana = 6
		game.ward_turns = 0
		game.perks[3] = 1
		game.perks[8] = 1
		game.tall_grass = {game.hero: true} if class_index == 1 else {}
		verify(game.ability(0, target), "Class signature ability could not be used")
		match class_index:
			0: verify(game.ward_turns == 3 and not game.ability_block(1).is_empty(), "Shield strike did not defend or exposed caster ability")
			1: verify(game.combat[0].style == 1 and game.combat[0].damage >= game.attack_power() + 5, "Ranger lost its cover bonus")
			2: verify(game.combat.size() == 1 and game.mana == 5, "Rune did not interrupt or spend the upgraded mana cost")
			3: verify(game.combat.size() == 1 and game.power_cooldown == 2, "Duelist upgrade did not interrupt and shorten recovery")
			4: verify(game.hp > 15 and game.mana == mini(9, game.max_mana()), "Tonic did not restore both resources")
			5: verify(game.ward_turns == 4 and game.hp > 15, "Vow did not grant upgraded healing and ward")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_opening_balance() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 419
	var quality := Model.LootQuality
	for depth in range(1, 5):
		for source in [quality.Source.FLOOR, quality.Source.CHEST, quality.Source.VAULT, quality.Source.ELITE]:
			for sample in 60:
				var item: int = quality.roll_item(rng, depth, source)
				verify(item in quality.EARLY_GEAR or item in quality.EARLY_SUPPLIES, "Advanced gear appeared on a starting floor")
				var profile: Dictionary = quality.roll_profile(rng, item, depth, source, str(sample))
				verify(profile.is_empty() or profile.rank == 1, "Early gear rolled a strong affix")
	for hero_class in 6:
		var game := Model.new()
		game.campaign_mode = true
		game.save_path = "user://opening-%d.dat" % hero_class
		game.choose_class(hero_class)
		game.start_run()
		var style := hero_class if hero_class in [1, 2] else 0
		var damage := game.normal_attack_damage(game.attack_power(), style)
		for depth in [1, 2]:
			var health := Balance.campaign_enemy_stats(0, depth, false, false, game.Depths.RAT).x
			var hits := ceili(float(health) / damage)
			verify(hits in [3, 4], "Wrong starting hits to kill for class %d on floor %d: %d" % [hero_class, depth, hits])

func check_campaign_loot_quality() -> void:
	var quality := Model.LootQuality
	for source in [quality.Source.FLOOR, quality.Source.CHEST, quality.Source.VAULT, quality.Source.ELITE]:
		var previous_rare := -1
		var previous_rank := -1
		var previous_level := 0
		for depth in [1, 50, 150]:
			var rng := RandomNumberGenerator.new()
			rng.seed = 1136
			var rare := 0
			var rank := 0
			var item_level := 0
			for sample in range(500):
				var item: int = quality.roll_item(rng, depth, source)
				rare += int(not Model.Equipment.is_supply(item) and Balance.rarity(item) == "Редкое")
				var profile: Dictionary = quality.roll_profile(rng, 2, depth, source, str(sample))
				rank += int(profile.rank)
				item_level = profile.level
			verify(rare > previous_rare and rank > previous_rank and item_level > previous_level, "Loot progression regressed at depth %d for source %d" % [depth, source])
			previous_rare = rare
			previous_rank = rank
			previous_level = item_level
	var game := Model.new()
	game.campaign_mode = true
	game.save_path = "user://loot-quality.dat"
	game.base = false
	game.floor_no = 100
	game.chests[game.hero] = {"opened": false, "item": 2, "gold": 0, "vault_reward": true}
	verify(game.open_floor_chest(game.hero).size() > 0 and game.pack_trait(2, 0).get("level", 0) == 7, "Deep vault did not grant a pre-improved weapon")
	var boss := Vector2i(3, 2)
	game.enemies[boss] = {"kind": 3, "hp": 1, "id": 10}
	game.defeat_enemy(boss)
	var reward: int = game.ground[boss].keys()[0]
	verify(Balance.rarity(reward) == "Редкое" and game.ground_traits[boss][reward][0].level == 7, "Boss did not drop rare gear improved for the floor depth")

func check_deep_loot() -> void:
	var game := Model.new()
	game.save_path = "user://deep-loot-smoke.dat"
	game.base = false
	game.floor_no = 4
	game.generate(72)
	var chest: Vector2i = game.chests.keys()[0]
	game.hero = chest + Vector2i.UP
	var origin: Vector2i = game.hero
	var guard: Vector2i = Vector2i.ZERO
	for pos in game.enemies:
		if game.enemies[pos].get("reliquary_guard", false):
			guard = pos
			break
	verify(guard != Vector2i.ZERO and game.chests[chest].sealed, "Deep reliquary has no guard")
	game.enemies = {guard: game.enemies[guard]}
	game.enemies[guard].facing = Vector2i.DOWN
	game.step(Vector2i.DOWN)
	verify(not game.chests[chest].opened, "The sealed chest opened before the guard was defeated")
	var guard_species: int = game.enemies[guard].species
	game.resolve_attack(guard, 999, 2)
	game.hero = origin
	game.step(Vector2i.DOWN)
	verify(game.chests[chest].opened and game.bestiary.get("species_%d" % guard_species, 0) == 1, "Defeat did not unlock loot and bestiary")
	game.accessory_slots[9] = 12
	game.hp = 10
	game.potions = 1
	game.drink_potion()
	verify(game.ward_turns == 1 and game.hp > 10, "Echo stone did not trigger on potion")
	game.base = true
	game.plots = {Vector2i(3, 4): 3}
	game.successful_returns = 5
	game.wood = 999
	game.stone = 999
	game.gold = 999
	verify(game.upgrade_building(3, 1) and game.forge_temper_cost(0, 3) == 1 and game.forge_temper_cost(0, 2) == 3, "Armorer specialization applied the wrong discount")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_fifty_floors() -> void:
	var game := Model.new()
	game.save_path = "user://fifty-floors-smoke.dat"
	game.run_id = "depth-test"
	var all_species := {}
	for depth in range(1, 51):
		game.floor_no = depth
		for seed_value in range(10):
			game.generate(seed_value)
			var reachable := {game.exit_pos: true}
			var queue: Array[Vector2i] = [game.exit_pos]
			var index := 0
			while index < queue.size():
				var at := queue[index]
				index += 1
				for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next: Vector2i = at + direction
					if game.tiles.has(next) and not reachable.has(next):
						reachable[next] = true
						queue.append(next)
			verify(reachable.has(game.stairs) and reachable.size() == game.tiles.size(), "Unreachable floor at %d, seed %d" % [depth, seed_value])
			var checkpoint = game.features.find_key("zone_portal")
			if depth % 3 == 0 or depth == 50:
				verify(checkpoint is Vector2i and reachable.has(checkpoint) and checkpoint != game.stairs and not game.doors.has(checkpoint) and not game.enemies.has(checkpoint) and not game.loot.has(checkpoint), "Missing or blocked checkpoint portal")
			else:
				verify(checkpoint == null, "Portal spawned outside the end of a zone")
			var roster := {}
			for enemy in game.enemies.values():
				if enemy.has("species"):
					roster[enemy.species] = true
					all_species[enemy.species] = true
			if depth > 3:
				var zone := (depth - 1) / 3
				verify(roster.has(zone * 2) and roster.has(zone * 2 + 1) and roster.size() == 2, "A deep floor spawned another zone's roster")
	verify(all_species.size() == 32, "Expected 32 deep enemy species")
	game.start_run()
	for depth in range(1, 50):
		game.hero = game.stairs
		game.use_stairs()
		verify(game.floor_no == depth + 1, "Cavern descent ended before floor 50")
	game.hero = game.stairs
	game.use_stairs()
	verify(game.floor_no == 50 and game.floors.size() == 49 and game.enemies.values().any(func(enemy): return enemy.kind == 3), "Final floor or archived floors were missing")
	var restored := Model.new()
	restored.save_path = game.save_path
	restored.load_game()
	verify(restored.floor_no == 50 and restored.floors.size() == 49, "Floor 50 did not survive reload")
	restored.hero = restored.exit_pos
	restored.use_stairs()
	verify(restored.floor_no == 49 and restored.floors.has(50), "Deep ascent lost the visited floor")
	restored.enter_floor(42, true)
	var old_checkpoint: Vector2i = restored.features.find_key("zone_portal")
	restored.features.erase(old_checkpoint)
	restored.pending = 12
	restored.save_game()
	restored.load_game()
	var portal = restored.features.find_key("zone_portal")
	verify(portal is Vector2i and restored.tiles.has(portal), "Legacy floor 42 did not gain a portal")
	restored.hero = portal
	var before_gold: int = restored.gold
	var before_scroll: int = restored.scroll
	restored.use_stairs()
	verify(restored.base and restored.gold == before_gold + 12 and restored.combat.is_empty(), "Zone portal did not evacuate immediately or bank the loot")
	restored.load_game()
	restored.start_run(true)
	verify(restored.floor_no == 42 and restored.hero == portal and restored.features.get(portal) == "zone_portal" and restored.scroll == before_scroll, "Portal resume lost progress or spent a scroll")
	restored.use_stairs()
	verify(restored.base and restored.gold == before_gold + 12, "Reusing portal duplicated secured loot")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")
	if failures == 0:
		print("PASS Deep route: 500 floor seeds, 32 species, descent to 50, save, reload and ascent")

func check_living_dungeon() -> void:
	var game := Model.new()
	game.save_path = "user://living-dungeon-smoke.dat"
	game.base = false
	game.hero = Vector2i(5, 5)
	var caster := Vector2i(8, 5)
	for x in range(4, 10):
		for y in range(4, 8):
			game.tiles[Vector2i(x, y)] = true
	game.enemies = {caster: {"id": 1, "kind": 1, "hp": 40, "damage": 10, "facing": Vector2i.LEFT, "aimed_shot": true}}
	var hp: int = game.hp
	game.turn()
	verify(game.enemies[caster].get("shot_target") == game.hero and game.hp == hp, "Caster did not telegraph the tracking shot")
	game.step(Vector2i.DOWN)
	verify(hp - game.hp == 7 and not game.enemies[caster].has("shot_target") and game.combat[0].to == game.hero, "Shooter failed to track a moving hero in the open")
	hp = game.hp
	game.step(Vector2i.UP)
	game.step(Vector2i.DOWN)
	verify(hp - game.hp == 7, "Continuous movement prevented another aimed shot")
	hp = game.hp
	game.turn()
	var cover := Vector2i(7, 6)
	game.doors[cover] = false
	game.tiles.erase(Vector2i(7, 5))
	game.step(Vector2i(0, 1))
	verify(game.hp == hp and game.combat.is_empty() and not game.enemies[caster].has("shot_target"), "Shooter tracked the hero through a blocked line")
	game.doors.clear()
	game.tiles[Vector2i(7, 5)] = true
	game.turn()
	game.brace()
	verify(hp - game.hp == 7 and not game.bracing, "Brace did not reduce a shot for exactly one turn")
	game.enemies.clear()
	game.features[game.hero] = "cartographer"
	verify(game.resolve_encounter(0, 0) and game.seen.keys().size() >= game.tiles.size(), "Cartographer did not reveal the map")
	verify(not game.resolve_encounter(0, 1), "Cartographer paid twice")
	game.features[game.hero] = "frightened_courier"
	verify(game.resolve_encounter(1, 2) and game.courier_following, "Courier did not follow")
	var restored := Model.new()
	restored.save_path = game.save_path
	restored.load_game()
	verify(restored.courier_following, "Escort did not persist")
	restored.return_base(true)
	verify(restored.courier_home and not restored.courier_following and restored.buy_price(1) == 2, "Courier did not arrive or grant the discount")
	var lure := Vector2i(8, 5)
	game.hero = Vector2i(4, 5)
	game.enemies = {Vector2i(6, 5): {"id": 3, "kind": 0, "hp": 20, "damage": 3, "facing": Vector2i.RIGHT}}
	game.lure_enemies(lure, 5.0)
	game.turn()
	verify(game.enemies.has(Vector2i(7, 5)) and game.enemies[Vector2i(7, 5)].last_seen == lure, "Noise did not pull a guard away from the hero")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_resonance_bell() -> void:
	var game := Model.new()
	game.save_path = "user://bell-test.dat"
	game.base = false
	game.hero = Vector2i(3, 3)
	game.features[game.hero] = "resonance_bell"
	for x in range(3, 31):
		game.tiles[Vector2i(x, 3)] = true
	for y in range(3, 8):
		game.tiles[Vector2i(30, y)] = true
	var guard := Vector2i(30, 7)
	var door := Vector2i(30, 6)
	game.doors[door] = false
	game.enemies[guard] = {"id": 1, "kind": 0, "hp": 40, "damage": 2, "facing": Vector2i.DOWN}
	verify(not game.clear_sight(guard, game.hero), "Bell scenario did not use a bend and a closed door")
	verify(game.resolve_encounter(3, 1) and game.features[game.hero] == "resonance_bell", "Leaving the bell spent it")
	verify(game.resolve_encounter(3, 0) and game.features[game.hero] == "bell_rung" and game.doors[door], "Ringing failed to lure the guard to the door")
	verify(game.message.contains("1") and game.enemies[guard].bell_target == game.hero and game.enemies[guard].bell_turns > 30, "Distant guard did not hear the bell or could not reach it in time")
	game.turn()
	verify(game.enemies.has(door), "Guard did not investigate through the door")
	verify(not game.resolve_encounter(3, 0), "Bell could be rung twice")

func check_bell_does_not_unlock_vaults() -> void:
	var game := Model.new()
	game.save_path = "user://bell-vault.dat"
	game.base = false
	game.hero = Vector2i(3, 3)
	var door := Vector2i(4, 3)
	var guard := Vector2i(5, 3)
	game.tiles = {game.hero: true, door: true, guard: true}
	game.features = {game.hero: "resonance_bell", door: "vault_lock"}
	game.doors = {door: false}
	game.enemies[guard] = {"id": 1, "kind": 0, "hp": 20, "damage": 2}
	game.resolve_encounter(3, 0)
	verify(game.enemies[guard].bell_target == game.hero and not game.doors[door] and game.locked_door(door), "Locked vault prevented hearing or was opened by the bell")

func check_hud_safe_area() -> void:
	var hud = preload("res://main.gd")
	verify(hud.hud_safe_insets(Rect2i(0, 80, 1080, 2200), Rect2i(0, 0, 1080, 2340), Vector2(560, 1213.33)) == Vector4(0, 42, 0, 32), "Portrait cutout did not scale to logical HUD coordinates")
	verify(hud.hud_safe_insets(Rect2i(84, 0, 2196, 1080), Rect2i(0, 0, 2340, 1080), Vector2(1213.33, 560)) == Vector4(44, 0, 32, 0), "Landscape cutout did not protect both sides")
	verify(hud.hud_safe_insets(Rect2i(0, 80, 1080, 2200), Rect2i(0, 80, 1080, 2200), Vector2(560, 1140)) == Vector4.ZERO, "Window already inset by the system was inset twice")

func reachable_tiles(tiles: Dictionary, start: Vector2i) -> Dictionary:
	var reached := {start: true}
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var here: Vector2i = frontier.pop_back()
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var neighbor: Vector2i = here + direction
			if tiles.has(neighbor) and not reached.has(neighbor):
				reached[neighbor] = true
				frontier.append(neighbor)
	return reached

func check_floor_locks() -> void:
	var game := Model.new()
	game.campaign_mode = true
	game.save_path = "user://floor-locks-smoke.dat"
	game.start_run()
	game.enemies.clear()
	game.hero = Vector2i(3, 3)
	var door := Vector2i(4, 3)
	var key := Vector2i(3, 4)
	var chest := Vector2i(5, 3)
	game.tiles = {game.hero: true, door: true, key: true, chest: true}
	game.doors = {door: false}
	game.features = {door: "vault_lock", key: "vault_key"}
	game.tall_grass.clear()
	game.ground_traits.clear()
	game.traps.clear()
	game.ground.clear()
	game.loot.clear()
	game.chests = {chest: {"item": 0, "gold": 5, "opened": false, "keyed": true}}
	verify(not game.enemy_can_step(game.hero, door), "Enemy can bypass a locked vault door")
	game.step(Vector2i.RIGHT)
	verify(not game.doors[door], "Locked vault opened without a key")
	game.step(Vector2i.DOWN)
	verify(game.has_floor_key("vault"), "Vault key was not collected")
	var loaded := Model.new()
	loaded.campaign_mode = true
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.has_floor_key("vault"), "Vault key did not survive reload")
	loaded.step(Vector2i.UP)
	loaded.step(Vector2i.RIGHT)
	verify(loaded.doors[door] and not loaded.locked_door(door) and not loaded.has_floor_key("vault"), "Vault did not unlock and consume key")
	loaded.hero = chest
	loaded.use_stairs()
	verify(not loaded.chests[chest].opened, "Chest opened without its own key")
	loaded.features[key] = "chest_key_taken"
	loaded.use_stairs()
	verify(loaded.chests[chest].opened and not loaded.has_floor_key("chest") and loaded.pending == 5, "Keyed chest did not consume its key and award loot")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_selective_chest_and_artifacts() -> void:
	var game := Model.new()
	game.save_path = "user://selective-chest.dat"
	game.campaign_mode = true
	game.start_run()
	game.enemies.clear()
	var cell: Vector2i = game.hero
	game.chests[cell] = {"item": 44, "gold": 7, "opened": false, "keyed": true}
	game.features[cell + Vector2i.RIGHT] = "chest_key_taken"
	var gold_before: int = game.pending
	var item_before := game.item_count(44)
	var xp_before := game.run_experience
	verify(game.open_floor_chest(cell, false, true).size() == 1, "Gold could not be collected separately")
	verify(not game.has_floor_key("chest") and not game.chests[cell].opened, "Partly collected chest lost its unlocked state")
	game.save_game()
	var restored := Model.new()
	restored.campaign_mode = true
	restored.save_path = game.save_path
	restored.load_game()
	verify(restored.open_floor_chest(cell, false, true).is_empty(), "Chest gold duplicated after reload")
	verify(restored.open_floor_chest(cell, true, false).size() == 1 and restored.chests[cell].opened, "Chest item could not be collected separately after reload")
	verify(restored.pending == gold_before + 7 and restored.item_count(44) == item_before + 1 and restored.run_experience == xp_before + 3, "Selective chest incorrectly transferred its rewards")
	restored.return_base(false)
	restored.give_pack_item(12, {})
	restored.give_pack_item(12, {})
	verify(restored.equip_accessory(12) and restored.equip_accessory(12), "Identical artifacts could not both be equipped")
	verify(restored.extra_loadout().get(8) == 12 and restored.extra_loadout().get(9) == 12, "One artifact slot remained unusable")
	verify(restored.remove_accessory(8) and restored.extra_loadout().get(9) == 12, "Removing Artifact I affected Artifact II")
	var effects := {}
	for potion in game.Equipment.POTIONS.values():
		effects[potion[1]] = true
	verify(effects.size() == game.Equipment.POTIONS.size(), "Potion effects repeat")

func check_new_items() -> void:
	var game := Model.new()
	game.save_path = "user://new-equipment-smoke.dat"
	game.campaign_mode = true
	game.prepare_campaign_home()
	var ready_power := game.attack_power()
	var ready_mana := game.max_mana()
	game.give_pack_item(15, {})
	verify(game.item_action(15, "use", game.hero) and game.attack_power() == ready_power + 1 and game.max_mana() == ready_mana + 2, "New hand weapon did not apply bonuses")
	game.give_pack_item(28, {})
	verify(game.item_action(28, "use", game.hero) and game.max_mana() == ready_mana + 6, "New necklace did not apply bonus")
	game.give_pack_item(32, game.Traits.create(game.rng, "dragon-eye-smoke"))
	verify(game.move_storage(32, false, 1, 0), "New artifact could not be moved to storage")
	game.save_game()
	var reloaded := Model.new()
	reloaded.campaign_mode = true
	reloaded.save_path = game.save_path
	reloaded.load_game()
	verify(reloaded.banked_hands[0] == 15 and reloaded.banked_accessory_slots.get(5) == 28 and reloaded.stored_trait(32, 0).get("uid") == "dragon-eye-smoke", "New gear failed to reload")
	reloaded.start_run()
	reloaded.floor_no = 10
	reloaded.generate(7)
	for pos in reloaded.enemies.keys():
		if reloaded.enemies[pos].kind == 3:
			reloaded.resolve_attack(pos, 999, 0)
			var drops: Dictionary = reloaded.ground.get(pos, {})
			verify(drops.keys().any(func(item): return item in reloaded.Equipment.BOSS_LOOT), "Campaign boss did not drop a new trophy")
			break
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_campaign() -> void:
	var unarmored := Balance.campaign_incoming_damage(2, 1, 0, 0)
	var mail := Balance.campaign_incoming_damage(2, 1, 1, 0)
	verify(unarmored == 4 and mail == 3, "Early armor did not reduce damage correctly")
	verify(Balance.campaign_incoming_damage(2, 1, 99, 0) == 2, "Stacked armor trivialized early enemies")
	verify(Balance.campaign_incoming_damage(8, 8, 99, 0) == 5 and Balance.campaign_incoming_damage(8, 8, 99, 3) == 2, "Heavy hits or timed blocks lost their effect")

	var game := Model.new()
	game.campaign_mode = true
	game.save_path = "user://campaign-smoke.dat"
	game.prepare_campaign_home()
	verify(game.workshop and game.plots.values().has(5), "Campaign home services unavailable")
	game.start_run()
	verify(game.floor_no == 1 and game.tiles.has(game.stairs) and game.scroll == 0, "First campaign floor was not initialized")
	game.pending = 13
	game.record_experience(24)
	game.use_stairs()
	verify(not game.base and not game.use_return_scroll() and game.run_experience == 24, "A pre-boss return was possible")
	game.return_base(false)
	verify(game.base and game.level > 1 and game.gold == 0 and game.campaign_entry == 1, "Death lost earned experience or banked loot")
	verify(game.raise_attribute(0), "Unable to train at home")
	game.start_run()
	verify(game.attributes[0] == 1 and game.run_experience == 0, "New run lost trained stats or duplicated experience")
	var found_bosses := {}
	var layouts := {}
	var previous_layout := ""
	var vault_floors := 0
	var keyed_chest_floors := 0
	for floor_number in range(1, 151):
		game.floor_no = floor_number
		game.generate(floor_number)
		var layout: String = game.room_kind.get_slice(" · ", game.room_kind.get_slice_count(" · ") - 1)
		verify(layout != previous_layout, "Adjacent floors used the same layout")
		previous_layout = layout
		layouts[layout] = true
		var reached := reachable_tiles(game.tiles, game.exit_pos)
		var unlocked_tiles: Dictionary = game.tiles.duplicate()
		for pos in game.features:
			if game.features[pos] == "vault_lock":
				unlocked_tiles.erase(pos)
		var unlocked := reachable_tiles(unlocked_tiles, game.exit_pos)
		if game.features.values().has("vault_lock"):
			vault_floors += 1
			verify(reached.size() - unlocked.size() == 10, "Vault has a second entrance")
		if game.features.values().has("chest_key"):
			keyed_chest_floors += 1
			verify(game.chests.values().any(func(chest): return chest.get("keyed", false)), "Chest key has no matching chest")
		verify(unlocked.has(game.stairs), "Vault lock blocked the main route")
		for pos in game.features:
			if game.features[pos] in ["vault_key", "chest_key", "boss_portal"]:
				verify(unlocked.has(pos), "Mandatory route or key was behind a locked vault")
		verify(reached.size() == game.tiles.size() and reached.has(game.stairs), "Campaign floor contains disconnected terrain")
		for pos in game.features:
			if game.features[pos] == "boss_portal":
				verify(reached.has(pos), "Boss portal is unreachable")
		var bosses := game.enemies.values().filter(func(enemy): return enemy.kind == 3)
		verify(game.tiles.has(game.exit_pos) and game.tiles.has(game.stairs), "Campaign floor missing a stair")
		verify(bosses.size() == int(floor_number % 10 == 0), "Incorrect campaign boss cadence")
		if not bosses.is_empty():
			found_bosses[bosses[0].boss_name] = true
			verify(game.features.values().count("boss_portal") == 1, "Boss floor missing its portal")
			verify(bosses[0].max_hp >= 95 and bosses[0].has("boss_profile"), "Boss lacks the revised combat profile")
			for cell in game.enemies:
				verify(game.special_room.has_point(cell) == (game.enemies[cell].kind == 3), "Non-boss appeared in the boss arena")
	verify(found_bosses.size() == 15, "Campaign bosses reused names")
	verify(layouts.size() == Model.Dungeon.CAMPAIGN_LAYOUTS.size(), "Campaign did not exercise every layout")
	verify(vault_floors > 75 and keyed_chest_floors > 40, "Locks were absent from most scheduled floors")
	for floor_number in [10, 50, 100, 150]:
		game.floor_no = floor_number
		game.highest_floor = floor_number
		game.generate()
		game.hero = game.features.find_key("boss_portal")
		game.use_stairs()
		verify(not game.base, "Boss portal opened prematurely")
		for pos in game.enemies.keys():
			if game.enemies[pos].kind == 3:
				game.enemies.erase(pos)
		game.pending = 5
		var before: int = game.gold
		game.use_stairs()
		verify(game.base and game.gold == before + 5 and game.campaign_entry == mini(floor_number + 1, 141), "Extraction did not bank and advance")
		game.start_run()
	game.floor_no = 149
	game.highest_floor = 149
	game.generate()
	game.record_experience(17)
	game.save_game()
	var restored := Model.new()
	restored.campaign_mode = true
	restored.save_path = game.save_path
	restored.load_game()
	verify(not restored.base and restored.floor_no == 149 and restored.run_experience == 17 and restored.attributes[0] == 1, "Active deep campaign failed to reload")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_first_descent() -> void:
	var game := Model.new()
	game.save_path = "user://first-descent.dat"
	game.campaign_mode = true
	game.start_run()
	for depth in [2, 5, 8, 15]:
		game.floor_no = depth
		for sample in range(18):
			game.generate(sample)
			var tile: Variant = game.features.find_key(game.FirstDescent.EVENTS[depth])
			var reached := reachable_tiles(game.tiles, game.exit_pos)
			verify(tile is Vector2i and reached.has(tile), "First-descent encounter is absent or unreachable")
	game.floor_no = 2
	game.generate(17)
	game.hero = game.features.find_key("descent_cache")
	game.enemies.clear()
	var count := game.item_count(54)
	verify(game.resolve_encounter(game.FirstDescent.ENCOUNTER, 0), "Could not take the piercing crossbow")
	verify(game.item_count(54) == count + 1 and game.pack_trait(54, count).get("expedition") == "pierce", "Crossbow lost its unique effect")
	verify(not game.resolve_encounter(game.FirstDescent.ENCOUNTER, 0), "Cache reward was repeatable")
	game.floor_no = 5
	game.generate(17)
	game.hero = game.features.find_key("descent_fork")
	verify(game.resolve_encounter(game.FirstDescent.ENCOUNTER, 1) and game.floor_no == 6 and game.branch, "Crypt choice did not generate an alternate floor")
	verify(game.chests.values().any(func(chest): return chest.get("item_trait", {}).get("expedition") == "shatter"), "Crypt lacked the special staff")
	game.floor_no = 8
	game.generate(17)
	game.hero = game.features.find_key("descent_spores")
	game.enemies.clear()
	var before := game.run_experience
	verify(game.resolve_encounter(game.FirstDescent.ENCOUNTER, 0), "Could not arm the spore chamber")
	var loaded := Model.new()
	loaded.campaign_mode = true
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.features.get(loaded.hero) == game.FirstDescent.SPORE_ACTIVE, "Spore telegraph did not survive reload")
	for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		if loaded.legal(loaded.hero, loaded.hero + direction):
			loaded.step(direction)
			break
	verify(loaded.run_experience == before + 8 and not loaded.features.values().has(game.FirstDescent.SPORE_ACTIVE), "Dodging the spore trial did not award experience")
	loaded.turn()
	verify(loaded.run_experience == before + 8, "Spore reward was repeatable")
	var trap := Vector2i(1, 1)
	loaded.enemies[trap] = {"kind": 0, "id": 100, "hp": 100}
	loaded.traps[trap] = true
	loaded.trigger_enemy_plate(trap)
	verify(not loaded.traps[trap] and loaded.enemies[trap].hp < 100, "Plates did not damage enemy occupants")

func check_weapon_preview() -> void:
	var game := Model.new()
	game.save_path = "user://weapon-preview.dat"
	game.campaign_mode = true
	game.choose_class(1)
	game.level = 8
	game.attributes[1] = 2
	game.attributes[3] = 4
	game.give_pack_item(55, {})
	verify(game.equip_item(55), "Could not equip comparison weapon")
	var trait_data := game.Traits.create(game.rng)
	trait_data.affix = 0
	trait_data.rank = 2
	trait_data.temper = 1
	game.give_pack_item(57, trait_data)
	var weapon := game.weapon_preview(57, trait_data)
	verify(weapon.range == 6 and weapon.power == 8, "Preview did not include range and instance bonuses")
	verify(game.banked_hands[0] == 55, "Preview mutated the equipped weapon")
	verify(game.equip_item(57), "Could not equip selected weapon")
	verify(weapon.melee == game.normal_attack_damage(game.attack_power(), 0) and weapon.ranged == game.normal_attack_damage(game.attack_power(), 2), "Preview diverged from equipped attack damage")

func check_salt_fork() -> void:
	var game := Model.new()
	game.campaign_mode = true
	game.save_path = "user://salt-fork.dat"
	game.start_run()
	game.floor_no = 15
	game.generate(44)
	game.hero = game.features.find_key(game.FirstDescent.SALT_FORK)
	verify(game.resolve_first_descent(2) and game.floor_no == 15, "Leaving the salt fork changed floors")
	verify(game.resolve_first_descent(1) and game.floor_no == 16 and game.branch, "Salt fork did not lead to the mine")
	var chest: Vector2i = game.special_room.get_center() + Vector2i(1, -1)
	verify(game.chests[chest].item == 55 and game.chests[chest].sealed, "Mine did not contain its advertised reward")
	verify(game.open_floor_chest(chest).is_empty(), "Mine chest opened before defeating the sentry")
	var guard: Vector2i = game.enemies.keys().filter(func(cell): return game.enemies[cell].get("reliquary_guard", false))[0]
	game.defeat_enemy(guard)
	verify(not game.open_floor_chest(chest).is_empty() and game.chests[chest].opened, "Mine reward could not be collected")
	verify(game.save_game() == OK, "Could not save chosen branch")
	var restored := Model.new()
	restored.campaign_mode = true
	restored.save_path = game.save_path
	restored.load_game()
	verify(restored.branch and restored.open_floor_chest(chest).is_empty(), "Mine reward reset after reload")
	restored.enter_floor(20, false)
	var queen: Vector2i = restored.special_room.get_center()
	restored.defeat_enemy(queen)
	verify(restored.ground[queen].get(57) == 1 and restored.ground_traits[queen][57][0].expedition == game.FirstDescent.QUEEN_EFFECT, "Queen trophy did not drop")
	restored.hero = queen
	verify(restored.pick_ground_item(), "Could not pick up Queen trophy")
	restored.load_game()
	verify(restored.pack_trait(57, 0).get("expedition") == game.FirstDescent.QUEEN_EFFECT, "Queen trophy property lost on reload")

func check_descent_weapon_effects() -> void:
	var game := Model.new()
	game.save_path = "user://descent-weapons.dat"
	game.campaign_mode = true
	game.start_run()
	game.hero = Vector2i(2, 2)
	var primary := Vector2i(3, 2)
	var secondary := Vector2i(4, 2)
	game.tiles = {game.hero: true, primary: true, secondary: true}
	game.traps.clear()
	game.features.clear()
	game.doors.clear()
	game.enemies = {
		primary: {"kind": 0, "id": 1, "hp": 100, "damage": 1, "facing": Vector2i.RIGHT},
		secondary: {"kind": 0, "id": 2, "hp": 100, "damage": 1, "facing": Vector2i.RIGHT},
	}
	game.hands[0] = 54
	var pierce := game.Traits.create(game.rng)
	pierce.expedition = "pierce"
	game.set_worn_trait(0, pierce)
	game.resolve_attack(primary, 10, 1, false, false, 54)
	verify(game.combat.any(func(hit): return hit.get("proc") == "Пробитие" and hit.to == secondary and hit.damage == 5), "Crossbow did not pierce the second target")
	game.hands[0] = 56
	var shatter := game.Traits.create(game.rng)
	shatter.expedition = "shatter"
	game.set_worn_trait(0, shatter)
	game.enemies[primary].frozen_turns = 1
	game.resolve_attack(primary, 10, 2, false, false, 56)
	verify(game.combat[0].get("proc") == "Раскол" and game.combat[0].damage >= 15, "Staff did not shatter the frozen target")
	game.hands[0] = 57
	var royal := game.Traits.create(game.rng)
	royal.expedition = game.FirstDescent.QUEEN_EFFECT
	game.set_worn_trait(0, royal)
	game.enemies[primary].frost = 3
	game.resolve_attack(primary, 10, 2, false, false, 57)
	verify(game.combat.any(func(hit): return hit.get("proc") == "Осколки Королевы" and hit.to == secondary), "Queen trophy did not strike behind frozen target")
	game.enemies[primary].erase("frost")
	game.enemies[primary].erase("frozen_turns")
	game.resolve_attack(primary, 10, 2, false, false, 57)
	verify(not game.combat.any(func(hit): return hit.get("proc") == "Осколки Королевы"), "Queen trophy activated against an unfrozen target")
	game.hands[0] = Balance.Item.BLADE
	var ambush := game.Traits.create(game.rng)
	ambush.expedition = "ambush"
	game.set_worn_trait(0, ambush)
	game.enemies[primary].alert = false
	game.enemies[primary].facing = Vector2i.RIGHT
	game.resolve_attack(primary, 5, 0)
	verify(game.combat[0].get("proc") == "Оглушение из засады", "Ambush blade did not stun")

func check_first_descent_rooms() -> void:
	var game := Model.new()
	game.campaign_mode = true
	game.base = false
	game.save_path = "user://descent-rooms.dat"
	for depth in range(1, 11):
		game.floor_no = depth
		for seed_value in range(12):
			game.run_id = "rooms-%d" % seed_value
			game.generate(seed_value)
			var sentries := game.enemies.keys().filter(func(cell): return game.enemies[cell].get("room_sentry", false))
			verify(sentries.size() == (0 if depth == 10 else 1 if depth <= 6 else 2), "Wrong first-descent room population")
			var reached := reachable_tiles(game.tiles, game.exit_pos)
			for cell in sentries:
				verify(game.special_room.has_point(cell) and reached.has(cell), "Room sentry is outside the room or unreachable")
			if depth in range(4, 7):
				verify(game.features.values().has("water_stream") or game.features.values().has("water_pool"), "Spore room floor has no cleansing water")
	game.floor_no = 8
	game.generate(20)
	var support: Vector2i = game.enemies.keys().filter(func(cell): return game.enemies[cell].get("fungal_support", false))[0]
	var guard: Vector2i = game.enemies.keys().filter(func(cell): return game.enemies[cell].get("room_sentry", false) and cell != support)[0]
	verify(game.Turns.fungal_support_bonus(game, guard, game.enemies[guard]) == 2, "Fungal reader failed to empower its guard")
	game.defeat_enemy(support)
	verify(game.Turns.fungal_support_bonus(game, guard, game.enemies[guard]) == 0, "Fungal blessing survived the reader")
	game.defeat_enemy(guard)
	verify(game.potion_clouds.has(guard), "Spore enemy did not leave a cloud")
	game.hero = guard
	game.apply_clouds_at(guard)
	verify(game.hero_status.get("poison", 0) > 0, "Standing in spores did not poison the hero")
	game.features[guard] = "water_stream"
	game.apply_clouds_at(guard)
	verify(not game.hero_status.has("poison"), "Water did not cleanse spore poison")
	verify(game.save_game() == OK, "Could not save an active spore cloud")
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.potion_clouds.get(guard, {}).get("spores", false), "Spore cloud disappeared after loading")

func check_deep_chapters() -> void:
	var game := Model.new()
	var campaign = preload("res://systems/campaign.gd")
	game.campaign_mode = true
	game.base = false
	game.save_path = "user://chapters.dat"
	for depth in range(11, 151):
		game.floor_no = depth
		var chapter: Array = campaign.chapter(depth)
		for sample in 3:
			game.run_id = "chapter-%d" % sample
			game.generate(depth * 17 + sample)
			verify(game.room_kind.begins_with(chapter[0]), "Wrong chapter room name")
			var hazards := game.features.keys().filter(func(cell): return game.features[cell] == campaign.HAZARD)
			if not campaign.is_boss(depth):
				verify(hazards.size() >= 2, "Chapter room lacks its warning tiles on floor %d" % depth)
			var reachable := reachable_tiles(game.tiles, game.exit_pos)
			for cell in hazards:
				verify(game.special_room.has_point(cell) and reachable.has(cell) and not game.traps.has(cell) and not game.chests.has(cell) and not game.doors.has(cell), "Chapter terrain conflicts with another object")
		if not campaign.is_boss(depth):
			continue
		var origin := Vector2i(12, 12)
		game.tiles.clear()
		for y in range(5, 20):
			for x in range(5, 20):
				game.tiles[Vector2i(x, y)] = true
		game.doors.clear()
		game.hero = origin + Vector2i(0, 3)
		game.hp = 150
		game.mana = 30
		game.hero_status.clear()
		var boss := {"boss_profile": campaign.BOSS_PATTERNS[campaign.boss_index(depth)], "hp": 45, "max_hp": 100, "damage": 8}
		verify(game.Turns.resolve_boss_attack(game, origin, boss, true, 0), "Chapter boss did not warn")
		verify(game.hero in boss.get("boss_warning", []), "Chapter boss warning missed the target")
		game.Turns.resolve_boss_attack(game, origin, boss, true, 0)
		verify(game.message == chapter[1] and game.hp < 150, "Boss failed to apply the chapter hazard on floor %d" % depth)

func check_boss_telegraphs() -> void:
	var game := Model.new()
	game.campaign_mode = true
	game.base = false
	game.floor_no = 10
	game.special_room = Rect2i(3, 3, 11, 11)
	for y in range(2, 15):
		for x in range(2, 15):
			game.tiles[Vector2i(x, y)] = true
	var origin := Vector2i(8, 8)
	var boss := {"kind": 3, "hp": 95, "max_hp": 95, "damage": 7, "id": 1}
	game.enemies = {origin: boss}
	game.hero = Vector2i(8, 11)
	verify(not game.enemy_arena_allows(Vector2i(2, 8), boss), "Boss can leave its arena")
	verify(not game.enemy_arena_allows(Vector2i(3, 8), {"kind": 0}), "Ordinary enemies can enter boss arenas")
	var footprints := {}
	for profile in range(5):
		boss.boss_profile = profile
		boss.erase("boss_recovery")
		verify(game.Turns.resolve_boss_attack(game, origin, boss, true, 0), "Boss did not telegraph a special attack")
		verify(game.hero in boss.get("boss_warning", []), "Boss failed to mark the targeted cell")
		footprints[hash(boss.get("boss_warning", []))] = true
		var safe := Vector2i(2, 2)
		game.hero = safe
		game.hp = 30
		game.Turns.resolve_boss_attack(game, origin, boss, true, 0)
		verify(game.hp == 30 and not boss.has("boss_warning"), "Dodge failed after leaving the telegraphed area")
		game.hero = Vector2i(8, 11)
	verify(footprints.size() == 5, "Boss attacks used duplicate patterns")
	boss.boss_profile = 0
	boss.hp = 30
	boss.erase("boss_recovery")
	game.Turns.resolve_boss_attack(game, origin, boss, true, 0)
	game.Turns.resolve_boss_attack(game, origin, boss, true, 0)
	verify(game.hp < 30 and boss.boss_recovery == 1, "Standing in the enraged boss attack did not cause damage")
	verify(game.potion_clouds.has(game.hero), "Patriarch did not leave spores at the marked spot")

func check_campaign_trap_placement() -> void:
	var game := Model.new()
	game.save_path = "user://trap-perk.dat"
	game.level = 2
	verify(game.can_spend_perk(Balance.CLEAR_VISION_PERK), "Clear sight was unavailable with the first perk point")
	game.spend_perk(Balance.CLEAR_VISION_PERK)
	verify(game.perks[Balance.CLEAR_VISION_PERK] == 1 and not game.can_spend_perk(Balance.CLEAR_VISION_PERK), "Clear sight was not learned exactly once")
	game.campaign_mode = true
	game.start_run()
	game.run_id = "trap-placement-fixture"
	for depth in [1, 31, 150]:
		game.floor_no = depth
		var footprints := {}
		for seed_value in range(12):
			game.generate(seed_value)
			var target_count := 4 + mini(8, (depth - 1) / 15)
			verify(game.traps.size() >= maxi(4, target_count - 2) and game.traps.size() <= target_count, "Missing randomly placed traps")
			var cells: Array = game.traps.keys()
			cells.sort()
			footprints[cells.hash()] = true
			for tile: Vector2i in cells:
				verify(game.tiles.has(tile) and tile.distance_squared_to(game.exit_pos) >= 25 and tile.distance_squared_to(game.stairs) > 4, "Trap overlaps a stair")
				verify(not game.features.has(tile) and not game.chests.has(tile) and not game.doors.has(tile) and (not game.Campaign.is_boss(depth) or not game.special_room.has_point(tile)), "Trap overlaps a feature or boss arena")
		verify(footprints.size() == 12, "Trap placement did not vary with the seed")

func check_campaign_floor_variety() -> void:
	var dungeon = Model.Dungeon
	var entrance := Vector2i(2, 2)
	var legacy_stairs := Vector2i(34, 24)
	for run_id in ["variety-alpha", "variety-beta", "variety-gamma"]:
		var previous_theme := -1
		var themes := {}
		var footprints := {}
		var stair_quadrants := {}
		var stair_cells := {}
		for floor_number in range(1, 151):
			var theme: int = dungeon.campaign_material(run_id, floor_number)
			verify(theme != previous_theme, "Adjacent floors reused a visual set")
			previous_theme = theme
			themes[theme] = true
			var rng := RandomNumberGenerator.new()
			rng.seed = ("%s/%s" % [run_id, floor_number]).hash()
			var floor_data: Dictionary = dungeon.generate(rng, entrance, legacy_stairs, floor_number, 1, run_id, 0, false, true)
			var tiles: Dictionary = floor_data.tiles
			var stairs: Vector2i = floor_data.stairs
			stair_cells[stairs] = true
			stair_quadrants[Vector2i(int(stairs.x >= Model.W / 2), int(stairs.y >= Model.H / 2))] = true
			for layer in [floor_data.doors, floor_data.chests, floor_data.enemies, floor_data.features, floor_data.traps]:
				verify(not layer.has(stairs), "Stairs overlap an encounter or obstacle")
			var coordinates := tiles.keys()
			coordinates.sort()
			footprints[coordinates.hash()] = true
			var reached := reachable_tiles(tiles, entrance)
			verify(reached.size() == tiles.size() and reached.has(stairs), "Randomized floor has disconnected terrain")
			var unlocked_tiles := tiles.duplicate()
			for cell in floor_data.features:
				if floor_data.features[cell] == "vault_lock":
					unlocked_tiles.erase(cell)
			var unlocked := reachable_tiles(unlocked_tiles, entrance)
			verify(unlocked.has(stairs), "Randomized vault blocked the stairs")
			for cell in floor_data.features:
				if floor_data.features[cell] in ["vault_key", "chest_key", "boss_portal"]:
					verify(unlocked.has(cell), "Randomized vault blocked a mandatory feature")
		verify(stair_cells.size() > 40 and stair_quadrants.size() == 4, "Downstairs are clustered into one part of the map")
		verify(themes.size() == 12 and footprints.size() == 150, "Randomized floor series lacked texture or geometry variety")

func check_stair_persistence_and_thrown_traps() -> void:
	var game := Model.new()
	game.campaign_mode = true
	game.save_path = "user://variable-stairs-smoke.dat"
	game.start_run()
	var first_stairs := game.stairs
	game.enter_floor(2, false)
	var second_stairs := game.stairs
	var restored := Model.new()
	restored.campaign_mode = true
	restored.save_path = game.save_path
	restored.load_game()
	verify(restored.stairs == second_stairs and restored.floor_no == 2, "Current staircase moved on reload")
	restored.enter_floor(1, true)
	verify(restored.stairs == first_stairs and restored.hero == first_stairs, "Ascent missed the saved staircase")

	var trial := Model.new()
	trial.save_path = "user://thrown-traps-smoke.dat"
	trial.base = false
	trial.hero = Vector2i(2, 2)
	var cell := Vector2i(3, 2)
	trial.tiles = {trial.hero: true, cell: true}
	trial.traps = {trial.hero: true, cell: true}
	trial.update_seen()
	trial.give_pack_item(41, {})
	verify(trial.item_action(41, "drop", trial.hero) and trial.traps[trial.hero], "Dropping an item activated the trap")
	trial.give_pack_item(47, {})
	verify(trial.item_action(47, "throw", cell) and not trial.traps[cell], "Thrown potion did not activate an empty trap")
	verify(trial.combat.any(func(event): return event.get("plate", false) and event.to == cell), "Trap activation lacked an impact event")
	verify(trial.trap_visible(cell) and not trial.trap_visible(trial.hero), "Spent trap was not distinguishable from a hidden armed trap")
	trial.traps[cell] = true
	trial.enemies[cell] = {"id": 8, "kind": 0, "hp": 100, "damage": 2, "facing": Vector2i.LEFT}
	trial.give_pack_item(1, {})
	verify(trial.item_action(1, "throw", cell) and not trial.traps[cell], "Knife hitting an enemy did not activate its trap")
	verify(trial.combat.any(func(event): return event.get("plate", false) and event.damage > 0), "Trap did not damage the enemy on the plate")

func check_frost_combat_actions() -> void:
	var game := Model.new()
	game.save_path = "user://frost-combat-test.dat"
	game.base = false
	game.hero_class = 2
	game.hero = Vector2i(2, 2)
	var target := Vector2i(3, 2)
	game.tiles = {game.hero: true, target: true}
	game.enemies[target] = {"id": 1, "kind": 3, "hp": 100, "max_hp": 100, "damage": 1, "facing": Vector2i.RIGHT}
	game.update_seen()
	game.mana = game.max_mana()
	game.hero_status.frost = 4
	game.chill_skip = true
	var mana_before: int = game.mana
	verify(game.ability(0, target), "Chilled ability did not consume the skipped turn")
	verify(game.enemies[target].hp == 100 and game.mana == mana_before and game.power_cooldown == 0, "Chilled ability dealt damage or spent its resources")
	verify(game.ability(0, target), "Ability could not fire on the next eligible turn")
	verify(game.enemies[target].hp < 100 and game.mana < mana_before, "Allowed ability did not deal damage and consume mana")
	game.give_pack_item(Balance.Item.KNIFE, {})
	var knives_before: int = game.item_count(Balance.Item.KNIFE)
	verify(game.item_action(Balance.Item.KNIFE, "throw", target), "Chilled knife did not consume the skipped turn")
	verify(game.item_count(Balance.Item.KNIFE) == knives_before and not game.ground.has(target), "Skipped throw consumed the knife")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_android_native_stack() -> void:
	var parser = preload("res://systems/android_native_stack.gd")
	var tombstone := "301782013f0816123b08161209556e72656c61746564222c0889cf959a12220c72656e6465725f6672616d65320e2f6465762f756e757365642e736f42066162633132338201510817124d0817120c52656e646572546872656164223b0889cf959a12220c72656e6465725f6672616d65321d2f646174612f6170702f6c6962676f646f745f616e64726f69642e736f4206616263313233".hex_decode()
	var stack: Array[String] = parser.frames(tombstone)
	verify(stack.size() == 2 and stack[0] == "Поток: RenderThread" and "pc 123456789 libgodot_android.so" in stack[1], "Android tombstone did not select the crashed thread or lost its relative PC")
	verify(parser.frames(tombstone.slice(0, tombstone.size() - 1)).is_empty(), "Incomplete tombstone should not produce a frame")

func check_audio_streams() -> void:
	var sound = preload("res://systems/sound.gd")
	for voice in sound.VOICES.values():
		verify(voice is AudioStreamOggVorbis and voice.get_length() > 0.0, "A sound effect still uses the crashing decoder or is empty")
	var music: AudioStreamOggVorbis = sound.dungeon_music()
	verify(music.loop and music.get_length() > 95.9, "Dungeon music did not retain its loop")
	var playback := music.instantiate_playback()
	playback.start(music.get_length() - 0.05)
	var samples := playback.mix_audio(1.0, 8192)
	verify(samples.size() == 8192 and playback.get_loop_count() > 0, "Dungeon music did not play across the loop boundary")
	playback.stop()

func check_optional_hunts() -> void:
	var depths = preload("res://systems/depths.gd")
	var Hunts = preload("res://systems/hunts.gd")
	var rng := RandomNumberGenerator.new()
	var dungeon = preload("res://systems/dungeon.gd")
	for depth in range(1, 151):
		rng.seed = depth * 13
		var floor: Dictionary = dungeon.generate(rng, Vector2i(2, 3), Vector2i(34, 24), depth, 2, "hunt-test", 0, false, true)
		var species_found := {}
		for enemy: Dictionary in floor.enemies.values():
			if enemy.kind == 3 or enemy.get("reliquary_guard", false):
				continue
			species_found[enemy.species] = true
			verify(enemy.get("aimed_shot", false) == (enemy.kind == 1), "Incorrect ranged warning on campaign floor %d" % depth)
		for species in depths.campaign_roster(depth):
			verify(species_found.has(species), "Campaign floor %d did not spawn its complete roster" % depth)
		if depth <= 2:
			verify(species_found.size() == 2 and species_found.has(depths.RAT) and species_found.has(depths.BANDIT), "First floors contain advanced enemies")
		if depth >= 51:
			verify(species_found.keys().all(func(species): return species < depths.RAT and species >= (20 if depth >= 101 else 14)), "Deep region reused beginner enemies")
		var giver: Vector2i = Hunts.npc_cell(floor.features, "hunt_offer")
		var site: Vector2i = Hunts.npc_cell(floor.features, "hunt_site")
		verify((giver.x >= 0) == (depth % 2 == 0), "Hunt missing on scheduled floor or present on odd floor")
		if giver.x >= 0:
			var reached := reachable_tiles(floor.tiles, Vector2i(2, 3))
			verify(site != giver and reached.has(giver) and reached.has(site), "Quest giver or target is unreachable")
	var game := Model.new()
	game.campaign_mode = true
	game.save_path = "user://hunt-test.dat"
	game.floor_no = 2
	game.base = false
	game.generate(35)
	var mouse: Dictionary = game.enemies.values().filter(func(enemy): return enemy.species == depths.RAT)[0]
	verify(mouse.hp == 20 and mouse.max_hp == mouse.hp and mouse.damage == 2, "Early mouse did not receive its introductory stats")
	var giver: Vector2i = Hunts.npc_cell(game.features, "hunt_offer")
	var site: Vector2i = Hunts.npc_cell(game.features, "hunt_site")
	game.hero = giver
	verify(game.resolve_encounter(Hunts.ENCOUNTER, 1) and game.features[giver] == "hunt_offer", "Declining removed a quest")
	verify(game.resolve_encounter(Hunts.ENCOUNTER, 0) and game.enemies[site].hunt_target, "Hunt acceptance did not spawn a marked target")
	verify(game.enemies[site].species == depths.BRIGAND, "First hunt did not spawn the bandit chief")
	var restored := Model.new()
	restored.campaign_mode = true
	restored.save_path = game.save_path
	restored.load_game()
	verify(restored.features.get(giver) == "hunt_active" and restored.enemies[site].hunt_target, "Active hunt did not survive reload")
	restored.defeat_enemy(site)
	verify(restored.features[giver] == "hunt_done", "Target death did not complete the hunt")
	var before: int = restored.pending
	var rewards := restored.hunt_rewards()
	var armor_before := restored.item_count(rewards[0])
	var weapon_before := restored.item_count(rewards[1])
	verify(restored.resolve_encounter(Hunts.ENCOUNTER, 2) and restored.features[giver] == "hunt_done" and restored.pending == before, "Postponing claimed the reward")
	restored.save_game()
	restored.resolve_encounter(Hunts.ENCOUNTER, 0)
	verify(restored.pending > before and restored.features[giver] == "hunt_paid", "Hunt reward was not paid")
	verify(restored.item_count(rewards[0]) == armor_before + 1 and restored.item_count(rewards[1]) == weapon_before, "Armor reward also granted the weapon")
	before = restored.pending
	restored.resolve_encounter(Hunts.ENCOUNTER, 1)
	verify(restored.pending == before and restored.item_count(rewards[1]) == weapon_before, "Hunt reward can be claimed twice")
	var alternative := Model.new()
	alternative.campaign_mode = true
	alternative.save_path = game.save_path
	alternative.load_game()
	verify(alternative.features[giver] == "hunt_paid", "Chosen reward did not survive reload")
	alternative.features[giver] = "hunt_done"
	for item in [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]:
		alternative.give_pack_item(item, {})
	var chosen: int = alternative.hunt_rewards()[1]
	alternative.resolve_encounter(Hunts.ENCOUNTER, 1)
	verify(alternative.features[giver] == "hunt_paid" and alternative.ground.get(giver, {}).get(chosen, 0) == 1, "Weapon reward was lost with a full backpack")
	verify(alternative.ground_traits[giver][chosen].size() == 1, "Dropped weapon reward lost its affix")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_talent_tree() -> void:
	var game := Model.new()
	game.save_path = "user://talent-tree.dat"
	game.campaign_mode = true
	game.choose_class(0)
	var tree = game.TalentTree
	verify(tree.nodes().size() == 80, "Talent tree is missing nodes")
	for id in tree.nodes():
		var node: Dictionary = tree.nodes()[id]
		for parent in node.parents:
			verify(tree.nodes().has(parent) and tree.nodes()[parent].level <= node.level, "Talent dependency is inaccessible")
		for effect in node.effects:
			verify(tree.EFFECT_LABELS.has(effect), "Talent has no effect description")
	verify(not game.learn_talent("force_0"), "First level granted a free node")
	game.level = 18
	game.spend_perk(game.Balance.CLEAR_VISION_PERK)
	verify(not game.learn_talent("force_9") and not game.learn_talent("force_1"), "A talent ignored its prerequisites")
	var previous_damage := game.normal_attack_damage(game.attack_power(), 0)
	var points := game.free_perks()
	verify(game.learn_talent("force_0") and game.learn_talent("force_1") and game.learn_talent("force_2"), "Could not learn connected talents")
	verify(game.free_perks() == points - 3 and not game.learn_talent("force_2"), "Talent points were duplicated")
	verify(game.normal_attack_damage(game.attack_power(), 0) == previous_damage + 2 and game.talent_bonus("crit") == 8 and game.talent_bonus("crit_power") == 15, "Combat bonuses did not reach the model")
	verify(game.learn_talent("heal_0") and game.learn_talent("blood_0") and game.learn_talent("speed_0"), "Could not learn recovery, leech and speed")
	game.start_run()
	game.enemies.clear()
	game.hp = game.max_hp() - 6
	var injured: int = game.hp
	for step in range(4):
		game.turn()
	verify(game.hp == injured, "Recovery healed too early")
	game.turn()
	verify(game.hp == injured + 2 and game.movement_speed_bonus() == 10, "Recovery or travel speed did not apply")
	var target: Vector2i = game.hero + Vector2i.RIGHT
	game.tiles[target] = true
	game.enemies[target] = {"id": 88, "kind": 0, "hp": 900, "max_hp": 900, "damage": 1, "alert": true, "facing": Vector2i.LEFT}
	verify(game.movement_speed_bonus() == 0, "Travel speed applied in combat")
	var dice := RandomNumberGenerator.new()
	for seed_value in range(300):
		dice.seed = seed_value
		if dice.randi_range(1, 100) <= 8:
			game.rng.seed = seed_value
			break
	game.resolve_attack(target, 20, 0)
	verify(game.combat[0].get("critical", false) and game.combat[0].damage == 33, "Critical chance or damage did not affect an attack")
	var loaded := Model.new()
	loaded.campaign_mode = true
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.learned_talents.size() == 6 and loaded.talent_bonus("leech") == 10 and loaded.perks[game.Balance.CLEAR_VISION_PERK] == 1, "Reload lost learned or legacy talents")

func check_enemy_role_balance() -> void:
	var previous := Vector2i.ZERO
	for depth in range(1, 151):
		var melee := Balance.campaign_enemy_stats(0, depth, false, false)
		var ranged := Balance.campaign_enemy_stats(1, depth, false, false)
		var heavy := Balance.campaign_enemy_stats(2, depth, false, false)
		var elite := Balance.campaign_enemy_stats(2, depth, true, false)
		var boss := Balance.campaign_enemy_stats(3, depth, false, false)
		verify(ranged.x < melee.x and melee.x < heavy.x and heavy.x < elite.x and elite.x < boss.x, "Enemy roles collapsed on floor %d" % depth)
		verify(heavy.y >= melee.y and melee.y > ranged.y and elite.y > heavy.y, "Enemy role damage collapsed on floor %d" % depth)
		verify(melee.x >= previous.x and melee.y >= previous.y, "Enemy scaling reversed on floor %d" % depth)
		previous = melee
	var game := Model.new()
	game.campaign_mode = true
	game.base = false
	game.floor_no = 3
	var cell := Vector2i(4, 4)
	var enemy := {"id": 0, "kind": 1, "hp": 9, "max_hp": 18, "damage": 2, "balance_revision": 3}
	var record := {"floor_no": 3, "enemies": {cell: enemy}, "tiles": {cell: true}}
	game.read_floor_features(record)
	var expected := Balance.campaign_enemy_stats(1, 3, false, false)
	verify(enemy.max_hp == expected.x and enemy.hp == ceili(expected.x / 2.0) and enemy.damage == expected.y, "Enemy rebalance did not preserve the damaged enemy's remaining health")
	var hp: int = enemy.hp
	game.read_floor_features(record)
	verify(enemy.hp == hp, "Reload applied the enemy rebalance twice")

func check_campaign_build_balance() -> void:
	for example in [[12, 10], [30, 50], [50, 100]]:
		var depth: int = example[1]
		var enemy := Balance.campaign_enemy_stats(0, depth, false, false)
		var hp := Balance.campaign_max_hp(example[0], 0, 0)
		var untrained := Balance.campaign_incoming_damage(enemy.y, depth, 40, 0)
		var trained := Balance.campaign_incoming_damage(enemy.y, depth, 40, 0, 3)
		verify(trained < untrained and trained >= 1, "Armor erased the trained defense, or defense erased damage")
		verify(Balance.campaign_incoming_damage(enemy.y, depth, 40, 3, 3) < trained or trained == 1, "Timed block did not stack after passive guard")
		verify(Balance.campaign_leech_limit(hp) <= maxi(4, hp / 10), "Vampirism allowed a full heal from a large critical hit")
	var game := Model.new()
	game.campaign_mode = true
	game.base = false
	game.attributes[2] = 2
	verify(game.status_damage({"poison": 1, "fire": 1}, true) == 3 and game.status_damage({"poison": 1, "fire": 1}) == 5, "Endurance did not reduce hazardous damage for the hero only")
	game.talent_totals = {"leech": 90, "leech_power": 24}
	verify(game.equipment_effect_chance("leech") == 38, "Equipment and talents exceeded the leech chance cap")
	verify(game.vampirism_heal(1000, 1000) == Balance.campaign_leech_limit(game.max_hp()) and game.vampirism_heal(1000, 3) < 3, "Vampirism ignored healing or remaining HP caps")

func _initialize():
	check_campaign_build_balance()
	check_enemy_role_balance()
	check_talent_tree()
	check_optional_hunts()
	check_audio_streams()
	check_android_native_stack()
	check_frost_combat_actions()
	check_floor_locks()
	check_selective_chest_and_artifacts()
	check_new_items()
	var render = preload("res://main.gd")
	var cardinal: float = render.duration_for_step(Vector2.RIGHT)
	var diagonal: float = render.duration_for_step(Vector2.ONE)
	verify(is_equal_approx(1.0 / cardinal, sqrt(2.0) / diagonal), "Diagonal movement did not match the cardinal speed")
	var frames := {}
	for index in range(8):
		frames[render.walk_frame((index + 0.5) / 8.0, 0)] = true
	verify(frames.size() == 8, "Hero gait did not use all eight frames")

	check_campaign()
	check_first_descent()
	check_descent_weapon_effects()
	check_salt_fork()
	check_weapon_preview()
	check_first_descent_rooms()
	check_boss_telegraphs()
	check_deep_chapters()
	check_campaign_floor_variety()
	check_stair_persistence_and_thrown_traps()
	check_campaign_trap_placement()
	check_hud_safe_area()
	check_living_dungeon()
	check_resonance_bell()
	check_bell_does_not_unlock_vaults()
	check_deep_loot()
	check_campaign_loot_quality()
	check_opening_balance()
	check_fifty_floors()
	check_settlement_redesign()
	check_home_economy()
	check_portal_shipping()
	check_chest_swap_and_fatal_report()
	check_stealth_combat()
	check_pursuit_memory()
	check_distinct_progression()
	check_expedition_recovery()
	check_legacy_weapon_slot()
	check_defeat_event()
	check_contracts()
	check_patrol_and_doors()
	check_cloud_combat_and_doors()
	check_poison_cloud()
	check_dungeon_lighting()
	check_dungeon_decor()
	check_save_upgrade()
	check_dungeon_features()
	check_inventory_and_town()
	check_class_kits()
	check_specializations()
	check_progression()
	check_economy_and_forge()
	check_world_expansion()
	check_branches_combat_and_companion()
	check_pre_release_save()
	check_full_pack_departure()
	check_equipment_storage()
	check_storage_copies()
	check_item_instances_and_staff()
	var model := Model.new()
	model.save_path = "user://smoke.dat"
	DirAccess.remove_absolute(model.save_path)
	DirAccess.remove_absolute(model.save_path + ".bak")
	var chest_items := {}
	var ground_items := {}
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
			verify(model.tall_grass.size() >= 8 and model.tall_grass.keys().all(func(pos): return reachable.has(pos) and pos not in [model.exit_pos, model.stairs]), "Tall grass generated off the playable floor")
			chest_items[model.chests.values()[0].item] = true
			for stack in model.ground.values():
				for item in stack:
					ground_items[item] = true
			verify(model.features.keys().all(func(pos): return reachable.has(pos)), "Interaction is outside generated terrain")
			var types := {}
			for enemy in model.enemies.values():
				types[enemy.kind] = true
			verify(types.has(0) and types.has(1) and types.has(2) and types.has(3) == (model.floor_no == 3), "Unexpected enemy roster")
			var snapshot := model.floor_snapshot().duplicate(true)
			model.generate(seed_value)
			verify(snapshot == model.floor_snapshot(), "Seed changed floor contents")
			verify(reachable.size() == model.tiles.size() and model.tiles.keys().all(func(pos): return reachable.has(pos)), "Seed changed the layout")
	verify(chest_items.size() >= 10 and ground_items.size() == 13, "Dungeon loot pools did not cover the expected range")
	model.floor_no = 1
	model.hero = Vector2i(1, 1)
	model.tall_grass.clear()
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
	model.tall_grass.clear()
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
	model.tall_grass.clear()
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
	verify(game.pick_ground_item() and game.pack_trait(9, 1).get("uid") == uid and game.use_return_scroll(), "Pickup did not recover the same instance")
	game.load_game()
	verify(game.pack_trait(9, 1).level == 2 and game.staff.has(2), "Final save lost crafting progress")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_storage_copies() -> void:
	var game := Model.new()
	game.save_path = "user://storage-copies-smoke.dat"
	game.plots[Vector2i(4, 4)] = 5
	var first := game.Traits.create(game.rng, "warehouse-first")
	var second := game.Traits.create(game.rng, "warehouse-second")
	game.give_pack_item(9, first)
	game.give_pack_item(9, second)
	verify(game.move_storage(9, false, 1, 1) and game.stored_trait(9, 0).uid == second.uid, "Warehouse deposit ignored the selected copy")
	verify(game.move_storage(9, false, 1, 0) and game.stored_trait(9, 1).uid == first.uid, "Warehouse merged distinct copies")
	var loaded := Model.new()
	loaded.save_path = game.save_path
	loaded.load_game()
	verify(loaded.move_storage(9, true, 1, 0) and loaded.pack_trait(9, 0).uid == second.uid and loaded.stored_trait(9, 0).uid == first.uid, "Warehouse withdrew the wrong copy after reload")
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
	verify(loaded.equip_accessory(12) and loaded.extra_loadout().get(8, -1) == 12, "First artifact slot failed")
	loaded.return_base(false)
	verify(not loaded.extra_loadout().has(8) and loaded.item_count(12) == 1, "Death changed the banked accessory loadout")
	loaded.start_run()
	loaded.enemies.clear()
	verify(loaded.equip_accessory(12) and loaded.use_return_scroll(), "Could not equip and evacuate")
	verify(loaded.extra_loadout().get(8, -1) == 12 and loaded.item_count(12) == 0, "Evacuation did not bank the new loadout")
	verify(loaded.remove_accessory(8) and loaded.item_count(12) == 1, "Accessory could not be removed")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_full_pack_departure() -> void:
	var game := Model.new()
	game.save_path = "user://full-pack-departure-smoke.dat"
	game.banked_gear = [Balance.PACK_CAPACITY, 0]
	game.start_run()
	verify(game.pack_slots().size() == Balance.PACK_CAPACITY, "Starter supplies overflowed a full pack")
	verify(game.gear[0] == Balance.PACK_CAPACITY, "Starting a run lost permanent equipment")
	game.return_base(true)
	game.banked_gear = [Balance.PACK_CAPACITY - 1, 0]
	game.banked_supplies = [1, 0]
	game.start_run()
	verify(game.pack_slots().size() == Balance.PACK_CAPACITY and game.potions == 2 and game.knives == 0, "Starter refill did not respect the existing stack")
	game.potions = 1
	game.return_base(true)
	game.start_run(true)
	verify(game.potions == 1 and game.knives == 0, "A resumed expedition incorrectly replenished supplies")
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
	var broken_stack := original.duplicate(true)
	broken_stack.floors[1].ground[Vector2i(2, 2)] = {99: 1}
	verify(SaveStore.write_snapshot(game.save_path, broken_stack) == OK, "Failed to create corrupted ground stack")
	game.load_game()
	verify(game.message == "Восстановлено из резервной копии" and game.floors[1].ground == original.floors[1].ground, "Invalid ground item did not recover from backup")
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
	var fork: Vector2i = game.features.find_key("fork")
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

func check_class_kits() -> void:
	var expected_damage := [5, 6, 4, 9, 5, 5]
	var expected_hp := [36, 30, 30, 30, 32, 30]
	var expected_guard := [1, 0, 0, 0, 0, 2]
	for class_index in Balance.CLASSES.size():
		var game := Model.new()
		game.save_path = "user://class-kit-%d.dat" % class_index
		verify(game.choose_class(class_index), "First class was unavailable")
		verify(game.max_hp() == expected_hp[class_index], "Starter health mismatch")
		verify(game.max_mana() == (14 if class_index == 2 else 8), "Starter mana mismatch")
		verify(game.spells.has("bolt") == (class_index == 2), "Starter spell mismatch")
		verify(game.potion_healing() == (18 if class_index == 4 else 14), "Class healing mismatch")
		var ranged := class_index in [1, 2]
		verify(Balance.attack_damage(game.attack_power(), ranged, class_index, 0) == expected_damage[class_index], "Starter attack mismatch")
		var damage := Balance.incoming_damage(8, game.equipment[1], class_index, 0, game.accessory_defense())
		verify(8 - damage == expected_guard[class_index], "Starter defense mismatch")
		var supply := 4 if class_index == 4 else 2
		verify(game.banked_supplies == [supply, 2], "Starter supply mismatch")
		var reload := Model.new()
		reload.save_path = game.save_path
		reload.load_game()
		verify(reload.hero_class == class_index and reload.max_hp() == game.max_hp() and reload.max_mana() == game.max_mana(), "Class and equipment did not survive reload")
		reload.start_run()
		verify(reload.potions == supply and reload.max_mana() == game.max_mana() and reload.attack_power() == game.attack_power(), "Starter kit did not carry into the dungeon")
		reload.return_base(false)
		verify(reload.equipment == game.equipment and reload.banked_accessory_slots == game.banked_accessory_slots and reload.banked_hands == game.banked_hands, "Death lost starter equipment")
		reload.banked_supplies[0] = 0
		var other := (class_index + 1) % Balance.CLASSES.size()
		verify(not reload.choose_class(other) and not reload.choose_class(class_index), "Permanent class changed after creation")
		verify(reload.hero_class == class_index and reload.banked_supplies[0] == 0 and reload.banked_accessory_slots == game.banked_accessory_slots and reload.banked_hands == game.banked_hands and reload.equipment == game.equipment, "Rejecting a class change altered the hero")
		DirAccess.remove_absolute(reload.save_path)
		DirAccess.remove_absolute(reload.save_path + ".bak")

func check_specializations() -> void:
	for index in Specializations.BY_CLASS.size():
		for option in Specializations.BY_CLASS[index]:
			var game := Model.new()
			game.save_path = "user://specialization-test.dat"
			game.choose_class(index)
			game.level = Specializations.REQUIRED_LEVEL - 1
			verify(not game.choose_specialization(option.id), "Subclass opened too early")
			game.level += 1
			verify(not game.choose_specialization("invalid") and game.choose_specialization(option.id), "Subclass selection failed")
			verify(not game.choose_specialization(option.id), "Subclass was applied twice")
			var loaded := Model.new()
			loaded.save_path = game.save_path
			loaded.load_game()
			verify(loaded.specialization_id == option.id and loaded.specialization() == option, "Subclass did not survive reload")
			verify(loaded.max_hp() == game.max_hp() and loaded.max_mana() == game.max_mana(), "Subclass stats changed after reload")
			if index == 2:
				loaded.start_run()
				loaded.enemies = {loaded.hero + Vector2i.RIGHT: {"id": 99, "kind": 0, "hp": 1, "damage": 1}}
				var before := loaded.mana
				verify(loaded.ability(1, loaded.hero + Vector2i.RIGHT), "Mage could not cast Spark")
				verify(loaded.combat[0].damage == (12 if option.id == "fire" else 8), "Fire bonus failed")
				verify(loaded.mana == before - (1 if option.id == "necromancer" else 3), "Necromancer did not regain mana on kill")
				verify(loaded.potion_healing() == (22 if option.id == "healer" else 14), "Healer bonus failed")
			DirAccess.remove_absolute(game.save_path)
			DirAccess.remove_absolute(game.save_path + ".bak")

func check_progression() -> void:
	var game := Model.new()
	game.save_path = "user://progression-smoke.dat"
	verify(game.choose_class(0) and not game.choose_class(2), "Class lock or starter choice failed")
	game.level = 3
	verify(game.raise_attribute(0) and game.raise_attribute(4) and not game.raise_attribute(1), "Attribute point allocation failed")
	game.start_run()
	game.tall_grass.clear()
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
	verify(game.mastery[2] == 5 and game.spells.has("bolt") and not game.choose_class(2), "Staff mastery or spell training failed")
	game.enemies = {target: {"id": 3, "kind": 0, "hp": 20, "damage": 1}}
	var mana: int = game.mana
	game.hero_class = 2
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
	verify(not restored.choose_class(2) and restored.spells.has("ward") and restored.mastery[2] >= 5, "Death lost permanent progress or allowed a class change")
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.save_path + ".bak")

func check_inventory_and_town() -> void:
	var game := Model.new()
	game.save_path = "user://inventory-town-smoke.dat"
	game.wood = 30
	game.stone = 20
	game.gold = 30
	game.successful_returns = 1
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
	verify(game.equip_item(2) and game.banked_hands == [2, -1], "Could not equip the weapon slot")
	game.banked_greatswords = 1
	verify(game.equip_item(4) and game.banked_hands == [4, -1] and game.banked_gear[0] == 14, "Heavy weapon did not replace the previous weapon")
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
	var ordinary_max_hp: int = game.max_hp()
	game.perks[7] = 1
	game.traps[trap] = true
	game.hero = trap + Vector2i.UP
	var hardened_hp: int = game.hp
	game.step(Vector2i.DOWN)
	verify(game.max_hp() == ordinary_max_hp and game.hp == hardened_hp - 1, "Hardening did not reduce trap damage independently of Vitality")
	game.perks[7] = 0
	game.step(Vector2i.UP)
	game.step(Vector2i.DOWN)
	verify(game.hp == hardened_hp - 1, "Spent plate fired again")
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
	reloaded.tall_grass.clear()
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
	scene.campaign_enabled = false
	scene.game.save_path = "user://scene-smoke.dat"
	DirAccess.remove_absolute(scene.game.save_path)
	DirAccess.remove_absolute(scene.game.save_path + ".bak")
	root.add_child(scene)
	var particle_test = scene.Particles.new()
	for sample in 100:
		particle_test.emit("impact", Vector2i(sample, 1), 0.1, Color.WHITE)
	verify(particle_test.bursts.size() == scene.Particles.LIMIT and particle_test.bursts.back().cell == Vector2i(99, 1), "Particle bursts exceeded their cap")
	particle_test.emit("splash", Vector2i(3, 5), 1.0, Color.CYAN)
	particle_test.expire(0.9)
	verify(particle_test.bursts.size() == 1 and particle_test.bursts[0].kind == "splash", "Scheduled burst expired too early")
	particle_test.expire(2.0)
	verify(particle_test.bursts.is_empty(), "Particles persisted after their lifetime")
	scene.add_combat_particles({"from": Vector2i(1, 1), "to": Vector2i(1, 1), "style": 0, "hero_hit": true, "damage": 3, "impact": 0.1, "armor_blocked": 2})
	verify(scene.particles.bursts.size() == 2 and scene.particles.bursts.back().kind == "guard", "Blocked hit did not create its own effects")
	scene.add_combat_particles({"from": Vector2i(1, 1), "to": Vector2i(1, 1), "style": 1, "hero_hit": true, "damage": 0, "impact": 0.1, "potion": 43})
	verify(scene.particles.bursts.back().kind == "splash" and scene.particles.bursts.back().color == Color(scene.Equipment.POTIONS[43][0]), "Thrown potion did not retain its palette")
	var visible_bursts: int = scene.particles.bursts.size()
	scene.add_combat_particles({"from": Vector2i(300, 300), "to": Vector2i(300, 300), "style": 0, "hero_hit": false, "damage": 9, "impact": 0.1})
	verify(scene.particles.bursts.size() == visible_bursts, "Hidden attack emitted particles")
	scene.particles.bursts.clear()
	var bandit: int = scene.Depths.BANDIT
	var bandit_entry := scene.bestiary_enemy(scene.Bestiary.KEYS.size() + bandit) as Vector2i
	var sentinel_entry := scene.bestiary_enemy(2) as Vector2i
	verify(bandit_entry == Vector2i(2, bandit) and sentinel_entry == Vector2i(2, -1), "Bestiary mixed bandits and sentinels")
	var bandit_art: Array = scene.enemy_art(bandit_entry.x, bandit_entry.y, 0)
	verify(bandit_art == scene.enemy_art(2, bandit, 0) and bandit_art[0] != scene.RETRO_CAST, "Bandit reused the cartographer sprite or diverged from its portrait")
	var journal_model := Model.new()
	journal_model.base = false
	var bandit_cell := Vector2i(3, 3)
	journal_model.enemies[bandit_cell] = {"id": 0, "kind": 2, "species": bandit, "hp": 1}
	journal_model.defeat_enemy(bandit_cell)
	verify(journal_model.bestiary.get("species_%d" % bandit) == 1 and not journal_model.bestiary.has("2"), "A bandit victory opened the sentinel entry")
	journal_model.enemies[bandit_cell] = {"id": 1, "kind": 2, "hp": 1}
	journal_model.defeat_enemy(bandit_cell)
	verify(journal_model.bestiary.get("2") == 1, "A sentinel victory failed to open the sentinel entry")
	var walking := {}
	for foot in 2:
		for sample in 12:
			var frame: int = scene.stride_frame((sample + 0.5) / 12.0, foot)
			walking[frame] = true
			verify(scene.pose_key(frame) == 1 + foot * 4 + sample / 3, "Walking skipped its key poses")
	verify(walking.size() == 24, "Walking did not use all 24 poses")
	for sequence in [[9, 8], [17, 4]]:
		var samples := {}
		for sample in sequence[1] * 3:
			var pose: int = scene.motion_frame((sample + 0.5) / (sequence[1] * 3), sequence[0], sequence[1])
			samples[pose] = true
			verify(scene.pose_key(pose) == sequence[0] + sample / 3, "Combat pose left its source atlas range")
		verify(samples.size() == sequence[1] * 3, "Combat animation did not triple its pose count")
	# Check the pixels selected by the real renderer, including non-inventory materials.
	var icons := {}
	var textures := {}
	var item_ids := range(Balance.ITEM_NAMES.size()) + range(112, 128)
	for item in item_ids:
		var region: Array = scene.item_art_region(item)
		if not textures.has(region[0]):
			textures[region[0]] = region[0].get_image()
		var atlas: Image = textures[region[0]]
		verify(Rect2i(Vector2i.ZERO, atlas.get_size()).encloses(region[1]), "Item icon outside its atlas: %d" % item)
		var tile := atlas.get_region(region[1])
		tile.convert(Image.FORMAT_RGBA8)
		verify(tile.get_used_rect().has_area(), "Missing item icon: %d" % item)
		var pixels := tile.get_data()
		for offset in range(0, pixels.size(), 4):
			if pixels[offset + 3] == 0:
				pixels[offset] = 0
				pixels[offset + 1] = 0
				pixels[offset + 2] = 0
		verify(not icons.has(pixels), "Duplicate item sprites: %d and %d" % [item, icons.get(pixels, -1)])
		icons[pixels] = item
	for item in Balance.ITEM_POWER:
		verify(scene.weapon_sprite_index(item) >= 0, "Missing weapon sprite for %d" % item)
	verify(scene.weapon_sprite_index(1) >= 0, "Weapon atlas omitted the throwing knife")
	var stage_door := Vector2i(4, 1)
	scene.game.doors[stage_door] = false
	scene.previous_doors[stage_door] = true
	scene.effects.append({"to": Vector2i(5, 1), "defeated": true, "impact": scene.clock + 0.2})
	scene.delay_closing_doors(scene.clock + 0.3)
	verify(scene.door_open_for_draw(stage_door) and is_equal_approx(scene.door_close_at[stage_door], scene.clock + 0.66), "Door rendering ignored the death animation deadline")
	scene.effects.clear()
	scene.game.doors.erase(stage_door)
	scene.door_close_at.clear()
	scene.previous_doors.clear()
	verify(scene.cloud_opacity(10.0, -1, 10.0) == 0.0 and scene.cloud_opacity(10.0, -1, 10.2) > 0.0 and scene.cloud_opacity(10.0, -1, 11.0) == 1.0, "Potion cloud had no growth phase")
	verify(scene.cloud_opacity(10.0, 12.0, 12.0) == 1.0 and scene.cloud_opacity(10.0, 12.0, 12.4) < 1.0 and scene.cloud_opacity(10.0, 12.0, 13.0) == 0.0, "Potion cloud had no fade phase")
	var original_model = scene.game
	scene.game = Model.new()
	scene.game.save_path = "user://tree-touch.dat"
	scene.inventory_open = true
	scene.inventory_page = 1
	scene.attribute_tab = false
	scene.game.level = 3
	var post: Vector2 = scene.tree_branch_bounds(3).get_center()
	scene.development_tap(post)
	verify(scene.tree_focus == "heal_0" and scene.tree_goal.length() > 0.0, "Branch shortcut did not focus the tree")
	scene.tree_pan = scene.tree_goal
	var start_drag: Vector2 = scene.tree_map().get_center()
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = scene.inventory_transform() * start_drag
	scene._unhandled_input(down)
	var motion := InputEventMouseMotion.new()
	motion.position = scene.inventory_transform() * (start_drag + Vector2(30, 0))
	var pan_before: Vector2 = scene.tree_pan
	scene._unhandled_input(motion)
	down.pressed = false
	down.position = motion.position
	scene._unhandled_input(down)
	verify(scene.tree_pan.x > pan_before.x and scene.tree_focus == "heal_0", "Dragging selected a node or failed to pan")
	var pinch_origin: Vector2 = scene.tree_map().get_center()
	for index in 2:
		var touch := InputEventScreenTouch.new()
		touch.index = index
		touch.pressed = true
		touch.position = scene.expanded_transform() * (pinch_origin + Vector2(30 * (2 * index - 1), 0))
		verify(scene.tree_touch_input(touch), "Tree ignored a pinch finger")
	var before_zoom: float = scene.tree_zoom
	var pinch_drag := InputEventScreenDrag.new()
	pinch_drag.index = 1
	pinch_drag.position = scene.expanded_transform() * (pinch_origin + Vector2(85, 0))
	verify(scene.tree_touch_input(pinch_drag) and scene.tree_zoom > before_zoom, "Pinch did not zoom the tree")
	scene.tree_touches.clear()
	scene.development_tap(scene.tree_control("learn").get_center())
	verify(scene.game.learned_talents.has("heal_0"), "Learn button did not purchase the focused talent")
	scene.inventory_open = false
	scene.inventory_page = 0
	scene.game = original_model
	var long_label := "Острова · победите дозорного"
	var fitted: String = scene.fit_label(long_label, 15, 195)
	verify(fitted.ends_with("…") and scene.font.get_string_size(fitted, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x <= 195, "Long labels escaped their card")
	verify(scene.fit_label("Мир", 15, 195) == "Мир", "A short label was unnecessarily shortened")
	for character in Balance.CLASSES.size():
		for page_index in range(3):
			var rows: Array = scene.class_detail_rows(character, page_index)
			for row in rows:
				var height: float = scene.wrapped_height(row.text, row.size, row.width)
				var descent: float = scene.font.get_ascent(row.size)
				var bottom: float = row.at.y - descent + height
				verify(row.at.x + row.width <= 470 and bottom <= scene.class_bounds(0).position.y - 1, "Class text escaped its area: " + row.text)
				for next in rows:
					if next.at.y > row.at.y and row.at.x < next.at.x + next.width and row.at.x + row.width > next.at.x:
						verify(bottom <= next.at.y - scene.font.get_ascent(next.size), "Class text overlaps: " + row.text)
	var previous_language: String = scene.locale.language
	scene.locale.language = "en"
	verify(scene.locale.text("Настройки") == "Settings" and scene.locale.text("Здоровье 26 / 30") == "Health 26 / 30", "English strings failed to resolve")
	for character in Balance.CLASSES.size():
		for page_index in range(3):
			for row in scene.class_detail_rows(character, page_index):
				var height: float = scene.wrapped_height(row.text, row.size, row.width)
				var bottom: float = row.at.y - scene.font.get_ascent(row.size) + height
				verify(bottom <= scene.class_bounds(0).position.y - 1, "English class text overlaps class buttons: " + row.text)
	scene.locale.language = previous_language
	scene.audio_muted = true
	verify(scene.ART_TILE == 48 and scene.WORLD_ART.get_size() == Vector2(768, 576), "Native art atlas dimensions changed")
	verify(scene.sounds.has_all(["stone", "grass", "strike", "arrow", "spell", "loot", "transition", "impact", "dodge", "potion"]) and scene.sounds["impact"] != scene.sounds["strike"], "Distinct sound effects were not loaded")
	scene.audio_level = 1
	scene.apply_sound_level()
	verify(scene.sfx.volume_db == -20.0 and not scene.sfx.playing, "Mute or volume state failed")
	verify(scene.main_menu and not scene.choosing, "Main menu did not open")
	var tap := InputEventMouseButton.new()
	tap.pressed = false
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.position = scene.overlay_offset() + scene.MENU_PLAY.get_center()
	scene._unhandled_input(tap)
	verify(not scene.choosing and not scene.slots_open, "Continue was available without a save")
	tap.position = scene.overlay_offset() + scene.MENU_SETTINGS.get_center()
	scene._unhandled_input(tap)
	verify(scene.settings_open and scene.main_menu, "Main menu did not open settings")
	scene.command(KEY_ESCAPE)
	verify(not scene.settings_open and scene.main_menu, "Back from settings did not return to main menu")
	tap.position = scene.overlay_offset() + scene.MENU_HERO.get_center()
	scene._unhandled_input(tap)
	verify(scene.choosing and Balance.CLASSES.size() == 6, "New game did not open six-class preview")
	for page in [1, 2, 0]:
		tap.position = scene.overlay_offset() + scene.class_tab_bounds(page).get_center()
		scene._unhandled_input(tap)
		verify(scene.choosing and scene.class_page == page, "Class information tab did not respond")
	tap.position = scene.overlay_offset() + Vector2(230, 370)
	scene._unhandled_input(tap)
	tap.position = scene.overlay_offset() + Vector2(200, 560)
	scene._unhandled_input(tap)
	verify(scene.game.hero_class == 1 and not scene.choosing, "Ranger choice did not save")
	verify(scene.game.plots.is_empty() and scene.game.timber_at == 0, "Town does not start empty")
	tap.position = scene.town_offset() + Vector2(352, 304)
	scene._unhandled_input(tap)
	scene._process(0.01)
	var first_step: Vector2i = scene.town_hero
	verify(first_step == scene.TOWN_START + Vector2i.RIGHT and scene.game.tutorial_step == 1, "Tutorial did not advance on the first town step")
	for repeat in range(12):
		scene._unhandled_input(tap)
		scene._process(0.01)
	verify(scene.town_hero == first_step, "Repeated taps bypassed movement timing")
	scene._process(0.18)
	verify(scene.town_hero == first_step + Vector2i.RIGHT, "Normal movement did not resume at the step deadline")
	tap.position = scene.town_offset() + Vector2(256, 304)
	scene._unhandled_input(tap)
	for repeat in range(8):
		scene._process(0.15)
	verify(scene.town_hero == scene.TOWN_START, "Retargeted route did not return to the town spawn")
	var anchor: Vector2 = scene.town_offset() + Vector2(256, 260)
	var first_finger := InputEventScreenTouch.new()
	first_finger.index = 0
	first_finger.position = anchor - Vector2(40, 0)
	first_finger.pressed = true
	scene._input(first_finger)
	var second_finger := InputEventScreenTouch.new()
	second_finger.index = 1
	second_finger.position = anchor + Vector2(40, 0)
	second_finger.pressed = true
	scene._input(second_finger)
	var zoom_drag := InputEventScreenDrag.new()
	zoom_drag.index = 1
	zoom_drag.position = anchor + Vector2(60, 0)
	scene._input(zoom_drag)
	verify(scene.town_scale > 1.0 and scene.dungeon_scale == 1.5, "Pinching in camp did not zoom camp independently")
	first_finger.pressed = false
	scene._input(first_finger)
	second_finger.pressed = false
	scene._input(second_finger)
	scene._unhandled_input(tap)
	var zoom_wheel := InputEventMouseButton.new()
	zoom_wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom_wheel.pressed = true
	zoom_wheel.position = anchor
	var anchored_cell: Vector2 = scene.town_view().affine_inverse() * anchor
	scene._unhandled_input(zoom_wheel)
	verify((scene.town_view() * anchored_cell).is_equal_approx(anchor), "Town zoom shifted the point under the cursor")
	scene.command(KEY_B)
	tap.position = scene.town_view() * Vector2(160, 195)
	scene._unhandled_input(tap)
	verify(scene.selected == Vector2i(4, 4), "Free plot did not open construction menu")
	tap.position = scene.town_offset() + scene.build_card(0).get_center()
	scene._unhandled_input(tap)
	verify(scene.game.construction_queue.is_empty(), "Previewing a building started construction")
	tap.position = scene.town_offset() + scene.BUILD_CONFIRM.get_center()
	scene._unhandled_input(tap)
	verify(scene.game.construction_queue.size() == 1, "Sawmill was not queued")
	scene.game.settle_town(scene.game.construction_queue[0].end)
	verify(scene.game.plots.get(Vector2i(4, 4)) == 0, "Sawmill was not built on selected plot")
	scene.town_scale = 1.0
	scene.town_pan = Vector2.ZERO
	var timber_time: int = scene.game.timber_at
	verify(scene.game.settle_town(timber_time + 55) and scene.game.wood == 1, "Sawmill did not produce wood")
	verify(not scene.game.settle_town(timber_time + 55), "Sawmill payout duplicated")
	tap.position = scene.town_offset() + scene.MERCHANT_BOUNDS.get_center()
	scene._unhandled_input(tap)
	verify(scene.ability_open and scene.game.tutorial_step == 2, "Town merchant tap did not open the shop or advance the tutorial")
	tap.position = scene.overlay_offset() + scene.merchant_item_bounds(1).get_center()
	scene._unhandled_input(tap)
	verify(scene.shop_item == 1, "Merchant icon did not select the item")
	tap.position = scene.overlay_offset() + scene.merchant_item_bounds(0).get_center()
	scene._unhandled_input(tap)
	scene.game.gold = 4
	var starting_potions: int = scene.game.item_count(0)
	tap.position = scene.overlay_offset() + scene.shop_row(1).get_center()
	scene._unhandled_input(tap)
	verify(scene.game.gold == 0 and scene.game.item_count(0) == starting_potions + 1, "Buy button did not complete a sale")
	tap.position = scene.overlay_offset() + scene.shop_row(2).get_center()
	scene._unhandled_input(tap)
	verify(scene.game.gold == 2 and scene.game.item_count(0) == starting_potions, "Sell button did not complete a sale")
	tap.position = scene.overlay_offset() + scene.merchant_close_bounds().get_center()
	scene._unhandled_input(tap)
	scene.command(KEY_I)
	verify(scene.inventory_open and scene.game.tutorial_step == 3, "Tutorial did not highlight the inventory")
	tap.position = scene.inventory_transform() * scene.pack_bounds(0).get_center()
	scene._unhandled_input(tap)
	verify(scene.game.tutorial_step == 4, "Selecting a pack icon did not advance the tutorial")
	scene.command(KEY_I)
	tap.position = scene.town_offset() + Vector2(256, 175)
	scene._unhandled_input(tap)
	for i in range(8):
		scene._process(0.15)
	verify(scene.game.base and scene.gate_open, "Town gate did not open the route board")
	tap.position = scene.overlay_offset() + Vector2(340, 440)
	scene._unhandled_input(tap)
	verify(not scene.game.base and scene.game.hero == scene.game.exit_pos, "Route board did not start a run")
	scene.game.enemies.clear()
	scene.game.tall_grass.clear()
	scene.game.tiles = {}
	scene.game.seen = {}
	scene.game.doors = {Vector2i(3, 2): false}
	for x in range(2, 6):
		var pos := Vector2i(x, 2)
		scene.game.tiles[pos] = true
		scene.game.seen[pos] = true
	tap.position = scene.map_origin() + (Vector2(5.5, 2.5) - scene.camera_cell) * scene.TILE * scene.dungeon_scale
	scene._unhandled_input(tap)
	scene._process(1.0)
	verify(not scene.route_paused and scene.game.doors[Vector2i(3, 2)] and not scene.route.is_empty(), "Door interrupted the automatic route")
	var route_before_pan: Array = scene.route.duplicate()
	var grab := InputEventMouseButton.new()
	grab.button_index = MOUSE_BUTTON_LEFT
	grab.pressed = true
	grab.position = scene.world_rect().get_center()
	scene._unhandled_input(grab)
	var pan := InputEventMouseMotion.new()
	pan.button_mask = MOUSE_BUTTON_MASK_LEFT
	pan.position = grab.position + Vector2(42, 0)
	scene._unhandled_input(pan)
	grab.position = pan.position
	grab.pressed = false
	scene._unhandled_input(grab)
	verify(scene.camera_panned and scene.route == route_before_pan, "Panning cancelled the route")
	for i in range(8):
		scene._process(0.15)
	verify(scene.game.hero == Vector2i(5, 2) and scene.game.tutorial_step == 6, "Map tap or tutorial did not complete")
	verify(scene.find_path(Vector2i(2, 2)).all(func(at): return at.y == 2), "Clear corridor route zigzags")
	scene.command(KEY_I)
	verify(scene.inventory_open, "Backpack did not open")
	tap.position = scene.inventory_transform() * scene.pack_action_bounds(1).get_center()
	scene._unhandled_input(tap)
	verify(scene.game.potions == 1 and scene.game.ground[Vector2i(5, 2)][0] == 1, "Dropping did not place a potion at the hero")
	scene.command(KEY_I)
	tap.position = scene.inventory_transform() * scene.pack_bounds(1).get_center()
	scene._unhandled_input(tap)
	tap.position = scene.inventory_transform() * scene.pack_action_bounds(2).get_center()
	scene._unhandled_input(tap)
	tap.position = scene.map_origin() + (Vector2(3.5, 2.5) - scene.camera_cell) * scene.TILE * scene.dungeon_scale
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
	finger.pressed = false
	scene._input(finger)
	finger.index = 0
	scene._input(finger)
	scene._unhandled_input(tap)
	scene.zoom_at(3.0, Vector2(150, 170))
	verify(scene.dungeon_scale == 3.0, "Zoom remained clamped to old gameplay limit")
	scene.zoom_at(0.2, Vector2(150, 170))
	verify(scene.dungeon_scale == 0.2, "Zoom-out remained clamped to old gameplay limit")
	scene.zoom_at(1.0e25, Vector2(150, 170))
	verify(scene.dungeon_scale == 4.0 and scene.camera_cell.is_finite(), "Outlier pinch generated an unsafe camera transform")
	verify(scene.clamp_camera(Vector2(-23, -17)) == Vector2(-23, -17), "Camera cannot pan left and up")
	scene.game.gear = [1, 1]
	scene.game.enemies.clear()
	verify(scene.game.item_action(3, "use", scene.game.hero) and scene.game.worn[1], "Armor did not equip")
	scene.game.level = 2
	scene.game.spend_perk(1)
	verify(scene.game.free_perks() == 0 and scene.game.perks[1] == 1, "Perk allocation failed")
	scene.game.hero = Vector2i(2, 2)
	scene.game.doors.clear()
	scene.game.enemies = {Vector2i(5, 2): {"id": 4, "kind": 1, "damage": 2, "hp": 20}}
	scene.game.attack(Vector2i(5, 2), true)
	verify(scene.game.combat.size() == 2 and scene.game.combat[0].style == 1 and scene.game.combat[1].hero_hit, "Ranged attack and enemy projectile were not recorded separately")
	var original_enemy := Vector2i(5, 2)
	var moved_enemy := original_enemy + Vector2i.RIGHT
	scene.enemy_last[4] = original_enemy
	scene.game.enemies[moved_enemy] = scene.game.enemies[original_enemy]
	scene.game.enemies.erase(original_enemy)
	scene.play_combat()
	verify(scene.effects[0].impact > scene.clock and scene.enemy_motion[moved_enemy][1] > scene.effects[0].impact, "Target moved visually before projectile impact")
	scene.game.enemies[original_enemy] = scene.game.enemies[moved_enemy]
	scene.game.enemies.erase(moved_enemy)
	scene.effects.clear()
	scene.game.combat.clear()
	scene.effects_until = 0
	scene.game.hero = scene.game.stairs
	scene.command(KEY_ENTER)
	verify(scene.game.floor_no == 2, "Downstairs did not enter floor 2")
	var saved_again := Model.new()
	saved_again.save_path = scene.game.save_path
	saved_again.load_game()
	verify(saved_again.floor_no == 2 and saved_again.floors.has(1) and saved_again.tutorial_step == 6, "Upper floor or tutorial progress was not written to disk")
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
	var original_path: String = scene.game.save_path
	for slot in range(1, 3):
		DirAccess.remove_absolute(scene.slot_path(slot))
		DirAccess.remove_absolute(scene.slot_path(slot) + ".bak")
		scene.command(KEY_ESCAPE)
		tap.position = scene.overlay_offset() + scene.MENU_HERO.get_center()
		scene._unhandled_input(tap)
		tap.position = scene.overlay_offset() + scene.slot_bounds(slot).get_center()
		scene._unhandled_input(tap)
		verify(scene.choosing, "Empty profile did not open class picker")
		tap.position = scene.overlay_offset() + scene.class_bounds(slot + 1).get_center()
		scene._unhandled_input(tap)
		tap.position = scene.overlay_offset() + Vector2(200, 560)
		scene._unhandled_input(tap)
		verify(scene.active_slot == slot and scene.game.hero_class == slot + 1 and scene.game.level == 1 and scene.game.base and scene.game.plots.is_empty(), "Profile did not start independently")
		if slot == 1:
			scene.command(KEY_I)
			verify(scene.wardrobe_item(0) == scene.GearMark.STAFF and scene.wardrobe_item(1) == scene.GearMark.EMPTY and scene.wardrobe_item(8) == 10, "Mage wardrobe hid the innate staff or the equipped necklace")
			tap.position = scene.inventory_transform() * scene.wardrobe_bounds(8).get_center()
			scene._unhandled_input(tap)
			verify(scene.gear_focus == 8 and scene.game.extra_loadout().get(5) == 10, "Inspecting equipped gear removed it")
			tap.position = scene.inventory_transform() * scene.GEAR_REMOVE.get_center()
			scene._unhandled_input(tap)
			verify(not scene.game.extra_loadout().has(5) and scene.game.item_count(10) == 1, "Explicit remove did not return equipped gear to the pack")
			scene.game.banked_gear[1] = 1
			var armor_cell: int = scene.visible_pack_slots().find(Balance.Item.MAIL)
			verify(armor_cell >= 0, "Test armor missing from inventory")
			tap.position = scene.inventory_transform() * scene.pack_bounds(armor_cell).get_center()
			scene._unhandled_input(tap)
			tap.position = scene.inventory_transform() * scene.pack_action_bounds(0).get_center()
			scene._unhandled_input(tap)
			verify(scene.inventory_open and scene.inventory_page == 0 and not scene.gear_selected and scene.wardrobe_item(2) == Balance.Item.MAIL, "Equipping armor did not refresh the unified view")
			scene.game.banked_greatswords = 1
			verify(scene.game.equip_item(Balance.Item.GREATSWORD), "Could not equip test greatsword")
			verify(scene.wardrobe_item(0) == Balance.Item.GREATSWORD and not scene.wardrobe_bounds(1).has_area() and scene.wardrobe_can_remove(0, Balance.Item.GREATSWORD), "Wardrobe did not show a single weapon slot")
			scene.command(KEY_I)
			scene.game.level = 20
			scene.command(KEY_I)
			tap.position = scene.inventory_transform() * scene.inventory_tab_bounds(1).get_center()
			scene._unhandled_input(tap)
			tap.position = scene.inventory_transform() * scene.tree_control("subclass").get_center()
			scene._unhandled_input(tap)
			verify(scene.subclass_open, "Character pane did not open subclasses")
			tap.position = scene.overlay_offset() + scene.subclass_bounds(1).get_center()
			scene._unhandled_input(tap)
			verify(scene.game.specialization_id.is_empty(), "Preview committed the subclass")
			tap.position = scene.overlay_offset() + scene.SUBCLASS_CONFIRM.get_center()
			scene._unhandled_input(tap)
			verify(scene.game.specialization_id == "water" and not scene.subclass_open, "Touch confirmation did not save subclass")
	scene.command(KEY_ESCAPE)
	tap.position = scene.overlay_offset() + scene.MENU_HERO.get_center()
	scene._unhandled_input(tap)
	tap.position = scene.overlay_offset() + scene.slot_bounds(0).get_center()
	scene._unhandled_input(tap)
	verify(scene.slots_open and not scene.choosing and scene.managed_slot == 0, "New game did not open occupied-slot management")
	scene.command(KEY_ESCAPE)
	scene.command(KEY_ESCAPE)
	tap.position = scene.overlay_offset() + scene.MENU_PLAY.get_center()
	scene._unhandled_input(tap)
	tap.position = scene.overlay_offset() + scene.slot_bounds(0).get_center()
	scene._unhandled_input(tap)
	verify(scene.game.save_path == original_path and scene.game.hero_class == 1 and scene.game.level == 2 and not scene.game.base and scene.game.run_id == saved_id, "Switching profiles lost the original expedition")
	scene.game.tall_grass.clear()
	scene.game.tiles = {Vector2i(5, 5): true, Vector2i(6, 5): true, Vector2i(7, 5): true}
	scene.game.hero = Vector2i(5, 5)
	scene.game.seen = scene.game.tiles.duplicate()
	scene.game.doors.clear()
	scene.game.traps.clear()
	scene.game.loot.clear()
	scene.game.ground.clear()
	scene.game.chests.clear()
	scene.game.hands[0] = Balance.Item.BLADE
	scene.game.bestiary.clear()
	var enemy_cell := Vector2i(7, 5)
	scene.game.enemies = {enemy_cell: {"id": 77, "uid": "queued-target", "kind": 0, "hp": 1, "damage": 1}}
	scene.dungeon_scale = 1.0
	scene.camera_cell = Vector2(0, 2)
	scene.effects_until = scene.clock + 0.1
	scene.next_step = scene.clock
	scene.enemy_motion = {enemy_cell: [Vector2i(7, 4), scene.clock]}
	tap.position = scene.map_origin() + (Vector2(7.5, 4.5) - scene.camera_cell) * scene.TILE
	scene._unhandled_input(tap)
	verify(scene.attack_target == "queued-target", "Enemy tap during animation was dropped")
	scene._process(0.11)
	verify(scene.game.hero == Vector2i(6, 5), "Queued melee did not approach the enemy")
	scene._process(1.0)
	verify(scene.game.bestiary.get("0", 0) == 1 and scene.attack_target == null, "Queued attack did not unlock the bestiary entry")
	verify(scene.buttons[KEY_J].visible, "Bestiary HUD button is hidden during play")
	scene.command(KEY_J)
	scene.bestiary_tap(scene.bestiary_row(1).get_center())
	verify(scene.bestiary_open and scene.bestiary_entry == -1, "Undefeated enemy entry opened")
	scene.bestiary_tap(scene.bestiary_row(0).get_center())
	verify(scene.bestiary_entry == 0, "Defeated enemy card did not open")
	scene.command(KEY_ESCAPE)
	var journal_reload := Model.new()
	journal_reload.save_path = scene.game.save_path
	journal_reload.load_game()
	verify(journal_reload.bestiary.get("0", 0) == 1, "Bestiary unlock was lost on reload")
	verify(scene.game.quick_items == [Balance.Item.POTION, Balance.Item.KNIFE, -1], "Default quick slots were not restored")
	scene.game.knives = 3
	scene.game.potions = 2
	scene.clock += 1.0
	scene.command(KEY_3)
	verify(scene.inventory_open and scene.inventory_page == 0, "Empty slot did not open the pack")
	var knife_cell: int = scene.visible_pack_slots().find(Balance.Item.KNIFE)
	tap.position = scene.inventory_transform() * scene.pack_bounds(knife_cell).get_center()
	scene._unhandled_input(tap)
	tap.position = scene.inventory_transform() * scene.pack_action_bounds(3).get_center()
	scene._unhandled_input(tap)
	verify(scene.quickbar_edit, "Quick slot assignment did not open")
	tap.position = scene.inventory_transform() * scene.quickbar_clear(1).get_center()
	scene._unhandled_input(tap)
	tap.position = scene.inventory_transform() * scene.quickbar_row(2).get_center()
	scene._unhandled_input(tap)
	verify(not scene.quickbar_edit and scene.game.quick_items == [Balance.Item.POTION, -1, Balance.Item.KNIFE], "Quick slot clear or assignment failed")
	journal_reload.load_game()
	verify(journal_reload.quick_items == scene.game.quick_items, "Assigned quick slots did not persist")
	scene.command(KEY_I)
	scene.command(KEY_3)
	verify(scene.throw_item == Balance.Item.KNIFE and scene.game.knives == 3, "Selecting a knife spent it before targeting")
	scene.command(KEY_3)
	verify(scene.throw_item == -1 and scene.game.knives == 3, "Canceling a throw spent a knife")
	scene.command(KEY_3)
	var knife_target: Vector2i = scene.game.hero + Vector2i.RIGHT
	scene.game.tiles[knife_target] = true
	scene.game.enemies[knife_target] = {"id": 78, "kind": 0, "hp": 1, "damage": 1}
	scene.camera_cell = Vector2(0, 2)
	tap.position = scene.map_origin() + (Vector2(knife_target) + Vector2(0.5, 0.5) - scene.camera_cell) * scene.TILE
	scene._unhandled_input(tap)
	verify(scene.throw_item == -1 and scene.game.knives == 2 and not scene.game.enemies.has(knife_target), "Quick knife did not resolve as one targeted throw")
	scene.clock += 2.0
	scene.game.hp = 10
	scene.command(KEY_1)
	verify(scene.game.potions == 1 and scene.game.hp > 10, "Potion in the quick bar did not heal")
	scene.game.enemies.clear()
	scene.game.features[scene.game.hero] = "lamp_keeper"
	scene.game.hp = 15
	scene.clock += 1.0
	scene.command(KEY_ENTER)
	verify(scene.encounter_open == 2 and not scene.buttons[KEY_I].visible, "Standing on NPC did not open encounter modal")
	tap.position = scene.overlay_offset() + scene.encounter_option_bounds(1).get_center()
	scene._unhandled_input(tap)
	verify(scene.encounter_open == -1 and scene.game.hp == 25 and scene.game.features[scene.game.hero] == "spent", "Touch choice did not resolve encounter exactly once")
	scene.game.hero = scene.game.exit_pos + Vector2i.RIGHT
	scene.game.floor_no = 1
	scene.game.tall_grass.clear()
	scene.game.tiles = {scene.game.hero: true, scene.game.exit_pos: true}
	scene.game.seen = scene.game.tiles.duplicate()
	scene.game.doors.clear()
	scene.game.features.clear()
	scene.game.enemies.clear()
	scene.destination = scene.game.exit_pos
	scene.ascend_pending = true
	scene.route.assign([scene.game.exit_pos])
	scene._process(1.0)
	verify(scene.game.base and scene.town_hero == scene.TOWN_START, "Walking to the stairs did not ascend")
	scene.command(KEY_ESCAPE)
	scene.open_slots(true)
	scene.open_slot(1)
	scene.slot_management_tap(scene.SLOT_REPLACE.get_center())
	verify(scene.choosing and scene.replacing_hero, "Replacement did not open class picker")
	scene.cancel_class_picker()
	var previous := Model.new()
	previous.save_path = scene.slot_path(1)
	previous.load_game()
	verify(previous.hero_class == 2 and previous.level == 20, "Canceling replacement lost the old hero")
	scene.slot_management_tap(scene.SLOT_REPLACE.get_center())
	scene.class_preview = 4
	scene.create_hero()
	verify(scene.active_slot == 1 and scene.game.hero_class == 4 and scene.game.level == 1, "Replacement did not create a clean hero")
	scene.command(KEY_ESCAPE)
	scene.open_slots(true)
	scene.open_slot(1)
	scene.slot_management_tap(scene.SLOT_DELETE.get_center())
	verify(scene.confirm_slot_delete and scene.game.hero_class == 4, "First delete tap removed a hero")
	scene.command(KEY_ESCAPE)
	verify(not scene.confirm_slot_delete and scene.game.hero_class == 4, "Canceling deletion lost the hero")
	scene.slot_management_tap(scene.SLOT_DELETE.get_center())
	scene.slot_management_tap(scene.SLOT_DELETE.get_center())
	verify(scene.main_menu and scene.game.hero_class < 0 and not scene.slot_cards[1].occupied, "Deleting active hero did not free the slot")
	previous = Model.new()
	previous.save_path = scene.slot_path(1)
	previous.load_game()
	verify(previous.hero_class < 0 and not previous.save_write_locked and scene.slot_cards[0].hero_class == 1, "Deleted hero reappeared or another slot changed")
	scene.game.plots[Vector2i(4, 4)] = 5
	scene.game.banked_supplies = [1, 0]
	scene.inventory_open = true
	scene.open_storage()
	var original_size := root.size
	for portrait in [true, false]:
		root.size = Vector2i(560, 1008) if portrait else Vector2i(1008, 560)
		scene.update_screen()
		await process_frame
		verify(scene.is_portrait() == portrait, "Storage layout test used the wrong orientation")
		var wait_button: Button = scene.buttons[KEY_PERIOD]
		var resume_button: Button = scene.buttons[KEY_P]
		var attack_button: Button = scene.buttons[KEY_T]
		var wait_area := Rect2(wait_button.position, wait_button.size)
		var resume_area := Rect2(resume_button.position, resume_button.size)
		var attack_area := Rect2(attack_button.position, attack_button.size)
		verify(not wait_area.intersects(resume_area) and not resume_area.intersects(attack_area), "Turn controls overlap the attack button")
		verify(scene.get_viewport_rect().encloses(wait_area) and scene.get_viewport_rect().encloses(resume_area), "Turn controls leave the viewport")

		var pack_cell: Rect2 = scene.storage_cell(0, 0)
		var chest_cell: Rect2 = scene.storage_cell(1, 0)
		verify(pack_cell.position.y > chest_cell.position.y if portrait else pack_cell.position.x < chest_cell.position.x, "Storage was not above the backpack in portrait or beside it in landscape")
		var drag := InputEventMouseButton.new()
		drag.button_index = MOUSE_BUTTON_LEFT
		drag.pressed = true
		drag.position = scene.inventory_transform() * scene.storage_cell(0, 0).get_center()
		scene._unhandled_input(drag)
		var mouse := InputEventMouseMotion.new()
		mouse.position = scene.inventory_transform() * scene.storage_cell(1, 0).get_center()
		scene._unhandled_input(mouse)
		drag.pressed = false
		drag.position = mouse.position
		scene._unhandled_input(drag)
		verify(scene.game.storage.get(0, 0) == 1 and scene.game.item_count(0) == 0, "Warehouse drag did not deposit the item")
		scene.inventory_tap(scene.storage_cell(1, 0).get_center())
		scene.inventory_tap(scene.STORAGE_ACTION.get_center())
		verify(scene.game.storage.get(0, 0) == 0 and scene.game.item_count(0) == 1, "Warehouse button did not withdraw the item")
		for item in Balance.ITEM_POWER:
			var title: String = Balance.ITEM_NAMES[item]
			verify(scene.wrapped_height(title, 24, 324) <= 60, "Weapon name overflowed: " + title)
			verify(scene.wrapped_height(scene.Equipment.weapon_description(item), 16, 414) <= 47, "Weapon usage text overflowed")
		for key in scene.Equipment.WEAPON_EFFECTS:
			var bottom: float = 453 - scene.font.get_ascent(16) + scene.wrapped_height(scene.Equipment.WEAPON_EFFECTS[key], 16, 412)
			verify(bottom <= 510, "Weapon effect text overflowed: " + key)
		scene.weapon_inspect = true
		var weapon_transform: Transform2D = scene.inventory_transform()
		verify(is_equal_approx(weapon_transform.x.length(), weapon_transform.y.length()), "Weapon text was stretched")
		var inventory_bounds: Rect2 = weapon_transform * scene.INVENTORY_PANEL
		scene.weapon_inspect = false
		verify(scene.get_viewport_rect().encloses(inventory_bounds), "Weapon card is clipped on screen")
	scene.storage_tab = false
	scene.game.give_pack_item(57, {})
	var pack: Array = scene.visible_pack_slots()
	scene.inventory_tap(scene.pack_bounds(pack.find(57)).get_center())
	verify(scene.weapon_inspect and scene.chosen_item == 57, "Long weapon name could not open its full card")
	scene.inventory_tap(scene.WEAPON_COMPARE.get_center())
	verify(scene.compare_open, "Weapon comparison could not be opened")
	scene.inventory_tap(scene.WEAPON_BACK.get_center())
	verify(scene.weapon_inspect and not scene.compare_open, "Comparison did not return to the selected weapon")
	scene.inventory_tap(scene.WEAPON_PRIMARY.get_center())
	verify(scene.inventory_open and not scene.weapon_inspect and scene.game.banked_hands[0] == 57, "Equipping from a weapon card closed the backpack")
	root.size = original_size
	scene.main_menu = false
	scene.slots_open = false
	scene.inventory_open = false
	scene.game.base = false
	scene.game.hero = Vector2i(4, 4)
	var door := Vector2i(5, 4)
	var beyond := Vector2i(6, 4)
	scene.game.tiles = {scene.game.hero: true, door: true, beyond: true}
	scene.game.doors = {door: false}
	scene.game.enemies.clear()
	scene.game.update_seen()
	scene.route.assign([door, beyond])
	scene.destination = beyond
	scene.route_paused = false
	scene._process(1.0)
	verify(scene.game.doors[door] and not scene.route_paused and scene.route.front() == beyond and scene.game.hero == door, "Opening the door did not enter its cell on the same step")
	scene._process(1.0)
	scene._process(1.0)
	verify(scene.game.hero == beyond and scene.route.is_empty(), "Hero did not continue beyond the opened door")
	scene.game.hero = Vector2i(4, 4)
	scene.game.doors[door] = false
	scene.game.enemies[beyond] = {"id": 77, "kind": 3, "hp": 15, "damage": 1}
	scene.route.assign([door, beyond])
	scene._process(1.0)
	verify(scene.route_paused and scene.game.hero == door, "Enemy revealed by entering the door did not pause the route")
	scene.game.floor_no = 1
	scene.game.enemies.clear()
	scene.game.session_trace.enabled = true
	scene.game.chests[scene.game.hero] = {"item": 0, "gold": 3, "opened": false}
	var potion_count: int = scene.game.item_count(0)
	var gold_before: int = scene.game.pending
	scene.command(KEY_ENTER)
	verify(scene.chest_open, "Chest did not open after moving on floor one")
	var claim := InputEventMouseButton.new()
	claim.button_index = MOUSE_BUTTON_LEFT
	claim.position = scene.expanded_transform() * scene.mission_button(0).get_center()
	scene._unhandled_input(claim)
	verify(scene.chest_open and scene.game.pending == gold_before, "Taking the item took gold too")
	claim.position = scene.expanded_transform() * scene.mission_button(1).get_center()
	scene._unhandled_input(claim)
	verify(not scene.chest_open and scene.game.item_count(0) == potion_count + 1, "Floor one chest claim did not return the player to the map")
	scene._unhandled_input(claim)
	verify(scene.game.pending == gold_before + 3, "A second tap claimed the chest twice")
	var trace = preload("res://systems/session_trace.gd").new()
	trace.enabled = true
	trace.begin_session()
	verify("этаж 1 | Сбор из сундука | Ход завершён" in trace.report(), "Restart did not recover the chest checkpoint")
	scene.game.ground[scene.game.hero] = {Balance.Item.POTION: 2, Balance.Item.KNIFE: 1}
	var potion_before := int(scene.game.item_count(Balance.Item.POTION))
	scene.refresh()
	verify(scene.buttons[KEY_Q].visible, "Pickup control not visible over floor loot")
	scene.buttons[KEY_Q].pressed.emit()
	verify(scene.game.item_count(Balance.Item.POTION) == potion_before + 1 and scene.game.ground[scene.game.hero][Balance.Item.POTION] == 1 and scene.game.ground[scene.game.hero][Balance.Item.KNIFE] == 1, "Pickup button did not take exactly one item")
	scene.game.ground.erase(scene.game.hero)
	scene.refresh()
	verify(not scene.buttons[KEY_Q].visible, "Pickup button remained after the floor was cleared")
	var trace_system = preload("res://systems/session_trace.gd")
	var exit_system = preload("res://systems/android_exit_report.gd")
	var native_exit: String = exit_system.format_exit(1700000000000, 5, 11, 32768)
	var combined: String = trace_system.combined_report(trace.report(), [native_exit])
	verify("Нативный сбой [5]" in combined and "RSS 32 МиБ" in combined and "Сбор из сундука" in combined, "Report omitted Android's exit reason or gameplay context")
	for index in 15:
		trace.checkpoint(1, "Тест %d" % index)
	trace.begin_session()
	verify(trace.report().split("\n").size() == 12 and "Тест 14" in trace.report(), "Diagnostic trail was not bounded or did not retain the latest event")
	var persisted := SaveStore.read_snapshot(scene.game.save_path)
	verify(persisted.get("pending") == gold_before + 3 and persisted.get("chests", {}).get(scene.game.hero, {}).get("opened", false), "Autosave lost the chest claim")
	scene.main_menu = true
	for size in [Vector2i(560, 1008), Vector2i(1008, 560)]:
		root.size = size
		scene.update_screen()
		await process_frame
		var diagnostic_area: Rect2 = scene.MENU_DIAGNOSTIC
		diagnostic_area.position += scene.overlay_offset()
		verify(scene.get_viewport_rect().encloses(diagnostic_area), "Diagnostics button is clipped")
		scene.diagnostic_copied = false
		var tap_diagnostics := InputEventMouseButton.new()
		tap_diagnostics.button_index = MOUSE_BUTTON_LEFT
		tap_diagnostics.position = diagnostic_area.get_center()
		scene._unhandled_input(tap_diagnostics)
		verify(scene.diagnostic_copied, "Diagnostics button did not react on the main menu")
	root.size = original_size
	scene.game.campaign_mode = true
	scene.game.base = true
	scene.shop_page = 3
	verify(scene.shop_world_start(3) == 4 and scene.shop_row(4) == scene.shop_grid_row(0), "Campaign world page did not remove and compact route controls")
	verify(not scene.game.select_route(1), "Campaign accepted a route selection it would discard")
	scene.shop_page = -1
	var stations: Array = scene.home_service_cells()
	verify(stations.size() == 6 and scene.home_service(Vector2i(7, 6))[2] == 0, "Cave directory omitted a services tile")
	scene.shop_tap(scene.home_service_row(stations.find(Vector2i(10, 6))).get_center())
	verify(scene.shop_page == 1 and scene.ability_open, "Workshop did not open from the station directory")
	scene.bench_tap(scene.bench_tabs(1).get_center())
	verify(scene.shop_page == 4 and scene.shop_actions(4) == [0, 1, 2, 3, 4], "Workbench does not isolate recipes")
	var old_studied: bool = scene.game.studied
	var old_wood: int = scene.game.wood
	var old_workshop: bool = scene.game.workshop
	scene.game.studied = true
	scene.game.workshop = true
	scene.game.wood = 3
	var old_tasks: int = scene.game.artisan_tasks.size()
	scene.bench_tap(scene.bench_card(0).get_center())
	verify(scene.game.wood == 3 and scene.game.artisan_tasks.size() == old_tasks, "Recipe selection spent resources")
	scene.bench_tap(scene.bench_action().get_center())
	verify(scene.game.wood == 0 and scene.game.artisan_tasks.size() == old_tasks + 1 and scene.game.artisan_tasks.back().kind == "plank", "Workbench did not confirm the selected recipe")
	scene.game.artisan_tasks.pop_back()
	scene.game.workshop = old_workshop
	scene.game.studied = old_studied
	scene.game.wood = old_wood
	for width in [142.0, 202.0, 304.0]:
		for sample in ["HP 0 / 999", "HP 742 / 999", "HP 9999 / 9999"]:
			var size: int = scene.hud_text_size(sample, 20, width)
			verify(size >= 12 and scene.font.get_string_size(sample, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width, "Full HUD text did not fit at a readable size")
	var title := "50/50 · Расколотый базальт"
	var title_size: int = scene.hud_text_size(title, 20, 202)
	verify(title_size >= 14 and scene.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x <= 202, "Long floor title did not fit")
	for screen_size in [Vector2i(560, 1008), Vector2i(1008, 560)]:
		root.size = screen_size
		scene.update_screen()
		await process_frame
		verify(scene.get_viewport_rect().encloses(scene.expanded_transform() * scene.expanded_canvas()), "Workbench outside viewport")
		verify(not scene.bench_card(7).intersects(scene.bench_result()) and not scene.bench_result().intersects(scene.bench_queue()), "Workbench panels overlap")
		for index in 3:
			verify(scene.bench_queue().encloses(scene.bench_collect(index)), "Ready product is outside workbench")
			verify(scene.expanded_canvas().encloses(scene.companion_card(index)), "Companion preview is outside the viewport")
		var center := Vector2(17.5, 11.5)
		scene.camera_cell = center - scene.view_cells() / 2.0
		var origin: Vector2 = scene.camera_cell
		scene.show_hero(Vector2(17.25, 11.25))
		scene.follow_camera(1.0 / 60.0)
		verify(scene.camera_cell.is_equal_approx(origin), "Camera moved inside the central zone")
		scene.show_hero(Vector2(22, 11))
		scene.follow_camera(1.0 / 60.0)
		verify(scene.camera_cell.x > origin.x and scene.camera_cell.x < origin.x + 2.0, "Camera did not ease when the hero left the central zone")
		for _frame in 90:
			scene.follow_camera(1.0 / 60.0)
		verify(absf(scene.camera_cell.x + scene.view_cells().x / 2.0 - 22.5) <= 1.66, "Camera did not settle within the tighter horizontal zone")
		var settled: Vector2 = scene.camera_cell
		scene.follow_camera(1.0 / 60.0)
		verify(scene.camera_cell.is_equal_approx(settled), "Camera did not settle smoothly")
	root.size = original_size
	scene.update_screen()
	scene.shop_tap(scene.HOME_BACK.get_center())
	verify(scene.shop_page == -1, "Back link did not open the directory")
	scene.open_home_service(Vector2i(7, 6))
	scene.game.gold = 12
	var bought: int = scene.game.item_count(0)
	var buy_cost: int = scene.game.buy_price(0)
	scene.trade_grid_tap(scene.trade_slot(0, 0).get_center())
	verify(scene.game.item_count(0) == bought and not scene.trade_drafts[0].is_empty(), "Selection purchased a merchant item before confirmation")
	scene.trade_grid_tap(scene.trade_stage(0).get_center())
	verify(scene.game.item_count(0) == bought + 1 and scene.game.gold == 12 - buy_cost and scene.trade_drafts[0].is_empty(), "Trade confirmation failed")
	scene.shop_tap(scene.HOME_TRADE_SUPPLIES.get_center())
	verify(scene.shop_page == 6, "Mira did not open the materials shop")
	scene.game.gold = 12
	var wood: int = scene.game.wood
	scene.shop_tap(scene.home_supply_row(0).get_center())
	verify(scene.game.wood == wood + 3 and scene.game.gold == 8, "Mira's supply purchase used the wrong cost")
	scene.open_home_service(Vector2i(4, 6))
	scene.game.relic = {}
	scene.shop_tap(scene.HOME_RELIC_TO_BENCH.get_center())
	verify(scene.shop_page == 1, "Locked seal station did not point to the bench")
	scene.open_home_service(Vector2i(7, 9))
	verify(scene.shop_page == 3 and scene.shop_actions(3) == [4, 5, 6, 7, 10], "Companion station still exposed unrelated options")
	scene.game.frontier_cleared = false
	scene.game.campaign_entry = 11
	verify(scene.game.fox_unlocked_by_progress() and scene.game.recruit_companion(2), "Campaign extraction did not unlock the fox")
	scene.ability_open = false
	scene.game.campaign_mode = false
	verify(scene.shop_world_start(3) == 0 and scene.shop_row(4) == scene.shop_grid_row(4), "Legacy world page lost its route controls")
	scene.game.base = false
	scene.game.hero = Vector2i(4, 4)
	var goal := Vector2i(6, 4)
	var armed := Vector2i(5, 4)
	scene.game.tiles = {scene.game.hero: true, armed: true, goal: true, Vector2i(5, 5): true}
	scene.game.seen = scene.game.tiles.duplicate()
	scene.game.doors.clear()
	scene.game.enemies.clear()
	scene.game.traps = {armed: true}
	scene.game.perks[Balance.CLEAR_VISION_PERK] = 0
	verify(not scene.game.trap_visible(armed) and armed in scene.find_path(goal), "Routing revealed a hidden trap")
	scene.game.perks[Balance.CLEAR_VISION_PERK] = 1
	verify(scene.game.trap_visible(armed), "Clear sight did not reveal the trap")
	var safe_route: Array[Vector2i] = scene.find_path(goal)
	verify(not safe_route.is_empty() and armed not in safe_route and safe_route.back() == goal, "Path did not detour around a known trap")
	scene.game.tiles.erase(Vector2i(5, 5))
	verify(scene.find_path(goal).is_empty(), "Path crossed a known trap when no detour existed")
	verify(scene.find_path(armed) == [armed], "Intentional trap-cell selection became impossible")
	scene.game.campaign_mode = true
	scene.game.floor_no = 10
	scene.game.highest_floor = 10
	scene.game.features[scene.game.hero] = "boss_portal"
	scene.game.enemies.clear()
	scene.game.run_id = "portal-ui-test"
	scene.game.hero_class = 0
	scene.main_menu = false
	scene.choosing = false
	scene.command(KEY_ENTER)
	verify(scene.run_overlay == "portal" and not scene.game.base, "Portal skipped its choices and evacuated")
	scene.mission_tap(scene.mission_button(2).get_center())
	verify(scene.run_overlay.is_empty() and not scene.game.base, "Continue unexpectedly ended the expedition")
	scene.command(KEY_ENTER)
	scene.mission_tap(scene.mission_button(0).get_center())
	scene._process(0.01)
	verify(scene.game.base and scene.run_overlay == "report", "Successful evacuation did not show a report: %s %s %s %s" % [scene.game.base, scene.run_overlay, scene.choosing, scene.game.run_report.get("id")])
	scene.mission_tap(scene.mission_button(1).get_center())
	verify(scene.inventory_open and scene.storage_tab, "Expedition report did not link to the warehouse")
	DirAccess.remove_absolute(original_path)
	DirAccess.remove_absolute(original_path + ".bak")
	for slot in range(1, 3):
		DirAccess.remove_absolute(scene.slot_path(slot))
		DirAccess.remove_absolute(scene.slot_path(slot) + ".bak")
	DirAccess.remove_absolute(scene.game.save_path)
	DirAccess.remove_absolute(scene.game.save_path + ".bak")
	scene.free()
	if failures == 0:
		print("PASS Godot scene: touch routing, quick slots, evacuation, three profiles and subclass selection")
	quit(int(failures > 0))
