extends RefCounted
const Balance = preload("res://systems/balance.gd")
const TalentTree = preload("res://systems/talent_tree.gd")
const LootQuality = preload("res://systems/loot_quality.gd")
const Dungeon = preload("res://systems/dungeon.gd")
const SaveStore = preload("res://systems/save_store.gd")
const ClassTalents = preload("res://systems/class_talents.gd")
const Settlement = preload("res://systems/settlement.gd")
const Turns = preload("res://systems/turns.gd")
const W = Dungeon.W
const H = Dungeon.H
var run_id := ""
const LEGACY_SAVE = "user://expedition.json"
var save_path := "user://expedition-v1.dat"
var last_save_error := OK
var session_trace = preload("res://systems/session_trace.gd").new()
var rng = RandomNumberGenerator.new()
var tiles = {}
var seen = {}
var enemies = {}
var loot = {}
var hero = Vector2i(2,2)
var exit_pos = Vector2i(2,2)
const LEGACY_STAIRS := Vector2i(22, 16)
const LEGACY_CAMPAIGN_STAIRS := Vector2i(34, 24)
var stairs := LEGACY_STAIRS
var floor_no = 1
var hp = Balance.START_HP
var level = 1
var xp = 0
var gold = 0
const PORTAL_STACK_LIMIT := 3
var portal_shipments := {}
var portal_sent_items := {}
var new_storage_copies := {}
var run_report := {}
var combat_log: Array = []
var incoming_detail := {}
var pending = 0
var weapon = Balance.START_WEAPON
var scroll = 1
const DEFAULT_QUICK_ITEMS := [Balance.Item.POTION, Balance.Item.KNIFE, -1]
var town_upgrades := {}
var town_specializations := {}
var successful_returns := 0
const Contracts = preload("res://systems/contracts.gd")
var next_contract := -1
var run_contract := -1
var contract_progress := 0
var quick_items: Array = DEFAULT_QUICK_ITEMS.duplicate()
var potions := 2
var knives := 2
var ground := {}
var floors := {}
var chests := {}
var traps := {}
var special_room := Rect2i()
var room_kind := ""
var doors := {}
var inspect_chests := false
var potion_clouds := {}
var hero_status := {}
var chill_skip := false
var equipment: Array = [false, false]
var worn: Array = [false, false]
var gear := [0, 0]
var banked_gear := [0, 0]
var greatswords := 0
var banked_greatswords := 0
const Equipment = preload("res://systems/equipment.gd")
const Traits = preload("res://systems/item_traits.gd")
var pack_traits := {}
var banked_traits := {}
var equipped_traits := {}
var banked_equipped_traits := {}
var stored_traits := {}
var ground_traits := {}
var selected_copy := -1
var craft_outputs := []
var staff := {}
var planks := 0
var ingots := 0
var accessories := {}
var banked_accessories := {}
var accessory_slots := {}
var banked_accessory_slots := {}
var storage := {}
var protected_types := {}
var hands := [-1, -1]
var banked_hands := [-1, -1]
var ranged_style := 0
var banked_supplies := [0, 0]
var carried_supplies := [0, 0]
var perks := [0, 0, 0, 0, 0, 0, 0, 0, 0]
var learned_talents := {}
var talent_totals := {}
var quiet_turns := 0
var study_xp_remainder := 0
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
var construction_queue: Array = []
var production_queue: Array = []
var resident_assignment := -1
var crafted_blades := 0
var town_clock := 0
var saved_dungeon := {}
const OLD_PLOTS := [Vector2i(11, 6), Vector2i(3, 6), Vector2i(3, 11), Vector2i(11, 11), Vector2i(7, 11)]
const Progression = preload("res://systems/progression.gd")
const Economy = preload("res://systems/economy.gd")
const Forge = preload("res://systems/forge.gd")
var artisan_tasks: Array = []
var studied := false
var relic_blueprint := false
var relic := {}
var pending_blueprint := false
var finished_potions := 0
var enchant_scrolls := 0
var inserts := [[0, 0], [0, 0]]
var forge_mastery := 0
var auto_tidy := 0
const FirstDescent = preload("res://systems/first_descent.gd")
const Hunts = preload("res://systems/hunts.gd")
const Campaign = preload("res://systems/campaign.gd")
var campaign_mode := false
var campaign_entry := 1
var run_experience := 0

const World = preload("res://systems/world.gd")
var route_kind := 0
var next_route := 0
var highest_floor := 1
var frontier_cleared := false
var pending_frontier_clear := false
var egg := 0
var pending_egg := false
var companion := 0
var recruited: Array = []
var companion_active := true
var rebirths := 0
var features := {}
var tall_grass := {}
var concealed_step := false
var bracing := false
var courier_following := false
var courier_cell := Vector2i.ZERO
var courier_previous := Vector2i.ZERO
var courier_home := false
var branch := false
var companion_xp := {}
var companion_modes := {}
var companion_timer := 0
const Encounters = preload("res://systems/encounters.gd")
const Depths = preload("res://systems/depths.gd")
const Stealth = preload("res://systems/stealth.gd")
const Bestiary = preload("res://systems/bestiary.gd")
var bestiary := {}

const Specializations = preload("res://systems/specializations.gd")
var hero_class := -1
var tutorial_step := 0
var specialization_id := ""
var attributes := [0, 0, 0, 0, 0, 0, 0]
var mastery := [0, 0, 0, 0, 0, 0]
var spells: Array = []
var mana := 8
var power_cooldown := 0
var ward_turns := 0
var weakened_turns := 0
var timber_at := 0
var combat: Array[Dictionary] = []
var message = "Добро пожаловать"
var save_write_locked := false
var last_backup_error := OK

func save_game() -> Error:
	if save_write_locked:
		last_save_error = ERR_INVALID_DATA
		return last_save_error
	var state := {
		"version": SaveStore.VERSION, "campaign": campaign_mode, "campaign_entry": campaign_entry, "run_experience": run_experience, "run_contract": run_contract, "contract_progress": contract_progress, "courier_following": courier_following, "courier_cell": courier_cell, "courier_home": courier_home, "run_id": run_id, "level": level, "xp": xp, "gold": gold, "weapon": weapon,
		"base": base, "floor_no": floor_no, "pending": pending, "scroll": scroll,
		"portal_shipments": portal_shipments, "portal_sent_items": portal_sent_items, "new_storage_copies": new_storage_copies, "run_report": run_report,
		"hp": hp, "hero": hero, "hero_status": hero_status, "potion_clouds": potion_clouds, "chill_skip": chill_skip, "tiles": tiles, "seen": seen, "enemies": enemies,
		"loot": loot, "rng_state": rng.state,
		"wood": wood, "stone": stone, "pending_wood": pending_wood,
		"pending_stone": pending_stone, "workshop": workshop,
		"quarry_at": quarry_at, "town_job": town_job, "potions": potions, "quick_items": quick_items, "town_upgrades": town_upgrades, "town_specializations": town_specializations, "successful_returns": successful_returns,
		"artisan_tasks": artisan_tasks, "studied": studied, "relic_blueprint": relic_blueprint, "relic": relic,
		"pending_blueprint": pending_blueprint, "finished_potions": finished_potions, "enchant_scrolls": enchant_scrolls,
		"inserts": inserts, "forge_mastery": forge_mastery, "auto_tidy": auto_tidy,
		"route_kind": route_kind, "next_route": next_route, "highest_floor": highest_floor, "frontier_cleared": frontier_cleared, "pending_frontier_clear": pending_frontier_clear,
		"egg": egg, "pending_egg": pending_egg, "companion": companion, "recruited": recruited, "companion_active": companion_active, "rebirths": rebirths,
		"features": features, "tall_grass": tall_grass, "branch": branch, "companion_xp": companion_xp, "companion_modes": companion_modes,
		"companion_timer": companion_timer, "bestiary": bestiary, "attributes": attributes, "mastery": mastery,
		"spells": spells, "mana": mana, "power_cooldown": power_cooldown, "ward_turns": ward_turns,
		"weakened_turns": weakened_turns, "saved_dungeon": saved_dungeon, "hero_class": hero_class, "tutorial_step": tutorial_step, "specialization": specialization_id, "timber_at": timber_at,
		"knives": knives, "ground": ground,
		"construction_queue": construction_queue, "production_queue": production_queue,
		"crafted_blades": crafted_blades, "resident_assignment": resident_assignment, "town_clock": town_clock,
		"chests": chests, "traps": traps, "special_room": special_room, "room_kind": room_kind, "ground_traits": ground_traits,
		"banked_gear": banked_gear, "greatswords": greatswords, "banked_greatswords": banked_greatswords,
		"accessories": accessories, "banked_accessories": banked_accessories,
		"accessory_slots": accessory_slots, "banked_accessory_slots": banked_accessory_slots,
		"storage": storage, "protected_types": protected_types,
		"pack_traits": pack_traits, "banked_traits": banked_traits, "stored_traits": stored_traits,
		"equipped_traits": equipped_traits, "banked_equipped_traits": banked_equipped_traits,
		"craft_outputs": craft_outputs, "staff": staff, "planks": planks, "ingots": ingots,
		"ranged_style": ranged_style, "hands": hands, "banked_hands": banked_hands,
		"banked_supplies": banked_supplies, "carried_supplies": carried_supplies, "doors": doors, "equipment": equipment, "worn": worn, "gear": gear,
		"perks": perks, "learned_talents": learned_talents, "quiet_turns": quiet_turns, "study_xp_remainder": study_xp_remainder, "floors": floors, "plots": plots, "ore": ore, "production": production,
	}
	if tiles.has(stairs):
		state["stairs"] = stairs
	var snapshot := var_to_bytes(state)
	last_save_error = SaveStore.write_payload(save_path, snapshot)
	if last_save_error == OK:
		last_backup_error = SaveStore.write_payload(save_path + ".bak", snapshot)
	return last_save_error

func load_game() -> void:
	save_write_locked = false
	last_save_error = OK
	last_backup_error = OK
	var found := false
	for path in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		found = true
		var raw := SaveStore.read_raw(path)
		var version = raw.get("version")
		if version is int and version > SaveStore.VERSION:
			save_write_locked = true
			message = "Сохранение создано более новой версией игры"
			return
		var state := SaveStore.decode(raw)
		if state.get("deleted_hero", false) == true:
			return
		if not state.is_empty() and restore(state):
			if path != save_path:
				message = "Восстановлено из резервной копии"
			return
	if found:
		save_write_locked = true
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
	var saved_returns = state.get("successful_returns", 0)
	var saved_upgrades = state.get("town_upgrades", {})
	if not saved_returns is int or saved_returns < 0 or not saved_upgrades is Dictionary:
		return false
	for kind in saved_upgrades:
		if not kind is int or kind < 0 or kind >= Balance.BUILD_NAMES.size() or not saved_upgrades[kind] is bool:
			return false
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
	var loaded_route = state.get("route_kind", 0)
	if not loaded_route is int:
		return false
	if loaded_route < 0 or loaded_route >= World.ROUTES.size() or state.floor_no < 1 or not (state.floor_no <= Campaign.FLOORS if campaign_mode and state.get("campaign", false) else World.allows_depth(loaded_route, state.floor_no)):
		return false
	for key in ["attributes", "mastery"]:
		if state.has(key):
			var ranks = state[key]
			var count := Progression.ATTRIBUTES.size() if key == "attributes" else Progression.TRAINS.size()
			if not ranks is Array or ranks.size() != count or ranks.any(func(rank): return not rank is int or rank < 0):
				return false
	for key in ["spells", "craft_outputs", "recruited"]:
		if state.has(key) and not state[key] is Array:
			return false
	for key in ["wood", "stone", "pending_wood", "pending_stone", "tutorial_step", "mana", "hero_class", "town_clock"]:
		if state.has(key) and not state[key] is int:
			return false
	var saved_inserts = state.get("inserts", [[0, 0], [0, 0]])
	if not saved_inserts is Array or saved_inserts.size() != 2:
		return false
	for counts in saved_inserts:
		if not counts is Array or counts.size() != 2 or counts.any(func(count): return not count is int or count < 0):
			return false
	if not state.base and not state.tiles.has(state.hero):
		return false
	if not SaveStore.valid_floor(state, true):
		return false
	var parked = state.get("saved_dungeon", {})
	if not parked is Dictionary:
		return false
	if not parked.is_empty():
		if not parked.get("floor_no") is int or not SaveStore.valid_floor(parked, true):
			return false
		var parked_route = parked.get("route_kind", 0)
		if not parked_route is int or parked_route < 0 or parked_route >= World.ROUTES.size() or parked.floor_no < 1 or not World.allows_depth(parked_route, parked.floor_no):
			return false
		var returned = parked.get("return_pos", exit_pos)
		if not returned is Vector2i or not parked.tiles.has(returned):
			return false
	for key in ["gear", "banked_gear", "banked_supplies", "carried_supplies", "hands", "banked_hands", "equipment", "worn"]:
		if state.has(key):
			var pair = state[key]
			if not pair is Array or pair.size() != 2:
				return false
			for entry in pair:
				if key in ["equipment", "worn"]:
					if not entry is bool:
						return false
				elif not entry is int:
					return false
	for key in ["plots", "production", "relic", "pack_traits", "banked_traits", "stored_traits", "equipped_traits", "banked_equipped_traits", "ground_traits", "staff", "accessories", "banked_accessories", "accessory_slots", "banked_accessory_slots", "storage", "protected_types"]:
		if state.has(key) and not state[key] is Dictionary:
			return false
	for name in ["artisan_tasks", "construction_queue", "production_queue"]:
		if not state.get(name, []) is Array:
			return false
		for task in state.get(name, []):
			if not task is Dictionary or not task.get("end") is int:
				return false
			if name == "construction_queue" and (not task.get("cell") is Vector2i or not task.get("kind") is int or task.kind < 0 or task.kind >= Balance.BUILD_NAMES.size()):
				return false
			if name == "artisan_tasks" and not Economy.ORDERS.has(task.get("kind")):
				return false
	for key in ["accessory_slots", "banked_accessory_slots"]:
		for slot in state.get(key, {}):
			var item = state[key][slot]
			if not slot is int or not item is int or slot not in Equipment.slots_for(item):
				return false
	for key in ["accessories", "banked_accessories", "storage"]:
		for item in state.get(key, {}):
			var count = state[key][item]
			if not item is int or item < (0 if key == "storage" else Equipment.FIRST_ITEM) or item >= Balance.ITEM_NAMES.size() or not count is int or count < 0:
				return false
	run_id = str(state.get("run_id", ""))
	read_floor_features(state)
	hero_status = state.get("hero_status", {})
	chill_skip = bool(state.get("chill_skip", false))
	doors = state.get("doors", {})
	equipment = state.get("equipment", [false, false])
	worn = state.get("worn", equipment.duplicate())
	gear = state.get("gear", [0, 0])
	banked_gear = state.get("banked_gear", [0, 0])
	greatswords = int(state.get("greatswords", 0))
	pack_traits = state.get("pack_traits", {})
	banked_traits = state.get("banked_traits", {})
	stored_traits = state.get("stored_traits", {})
	equipped_traits = state.get("equipped_traits", {})
	banked_equipped_traits = state.get("banked_equipped_traits", {})
	craft_outputs = state.get("craft_outputs", [])
	staff = state.get("staff", {})
	planks = int(state.get("planks", 0))
	ingots = int(state.get("ingots", 0))
	accessories = state.get("accessories", {})
	banked_accessories = state.get("banked_accessories", {})
	accessory_slots = state.get("accessory_slots", {})
	banked_accessory_slots = state.get("banked_accessory_slots", {})
	storage = state.get("storage", {})
	protected_types = state.get("protected_types", {})
	banked_greatswords = int(state.get("banked_greatswords", 0))
	hands = state.get("hands", [Balance.Item.BLADE if worn[0] else -1, -1])
	banked_hands = state.get("banked_hands", [Balance.Item.BLADE if equipment[0] else -1, -1])
	ranged_style = clampi(int(state.get("ranged_style", 0)), 0, 2)
	var saved_hand := clampi(int(state.get("active_hand", 0)), 0, 1)
	greatswords += merge_legacy_hands(hands, gear, pack_traits, equipped_traits, worn, saved_hand)
	banked_greatswords += merge_legacy_hands(banked_hands, banked_gear, banked_traits, banked_equipped_traits, equipment, saved_hand)
	banked_supplies = state.get("banked_supplies", [0, 0])
	carried_supplies = state.get("carried_supplies", [0, 0])
	perks.fill(0)
	var prior_perks = state.get("perks", [])
	if prior_perks is Array:
		for i in range(mini(prior_perks.size(), perks.size())):
			perks[i] = maxi(0, int(prior_perks[i]))
	learned_talents.clear()
	var saved_talents: Variant = state.get("learned_talents", {})
	if saved_talents is Dictionary:
		for id in saved_talents:
			if id is String and TalentTree.nodes().has(id) and saved_talents[id] == true:
				learned_talents[id] = true
	talent_totals = TalentTree.bonuses(learned_talents)
	quiet_turns = clampi(int(state.get("quiet_turns", 0)), 0, 4)
	study_xp_remainder = clampi(int(state.get("study_xp_remainder", 0)), 0, 99)
	floors = state.get("floors", {}) if state.get("floors") is Dictionary else {}
	plots = state.get("plots", {})
	ore = maxi(0, int(state.get("ore", 0)))
	production = state.get("production", {})
	hero_class = clampi(int(state.get("hero_class", -1)), -1, Balance.CLASSES.size() - 1)
	tutorial_step = clampi(int(state.get("tutorial_step", 0)), 0, 6)
	construction_queue = state.get("construction_queue", [])
	production_queue = state.get("production_queue", [])
	crafted_blades = int(state.get("crafted_blades", 0))
	resident_assignment = int(state.get("resident_assignment", -1))
	town_clock = int(state.get("town_clock", 0))
	artisan_tasks = state.get("artisan_tasks", [])
	studied = state.get("studied", false) == true
	relic_blueprint = state.get("relic_blueprint", false) == true
	relic = state.get("relic", {})
	pending_blueprint = state.get("pending_blueprint", false) == true
	finished_potions = int(state.get("finished_potions", 0))
	enchant_scrolls = int(state.get("enchant_scrolls", 0))
	inserts = saved_inserts
	forge_mastery = int(state.get("forge_mastery", 0))
	auto_tidy = int(state.get("auto_tidy", 0))
	route_kind = loaded_route
	next_route = clampi(int(state.get("next_route", 0)), 0, World.ROUTES.size() - 1)
	highest_floor = maxi(state.floor_no, int(state.get("highest_floor", 1)))
	portal_shipments = state.get("portal_shipments", {}) if state.get("portal_shipments") is Dictionary else {}
	new_storage_copies = state.get("new_storage_copies", {}) if state.get("new_storage_copies") is Dictionary else {}
	portal_sent_items = state.get("portal_sent_items", {}) if state.get("portal_sent_items") is Dictionary else {}
	run_report = state.get("run_report", {}) if state.get("run_report") is Dictionary else {}
	combat_log.clear()
	frontier_cleared = state.get("frontier_cleared", false) == true
	pending_frontier_clear = state.get("pending_frontier_clear", false) == true
	egg = int(state.get("egg", 0))
	pending_egg = state.get("pending_egg", false) == true
	companion = clampi(int(state.get("companion", 0)), 0, 3)
	recruited = state.get("recruited", [companion] if companion > 0 else [])
	companion_active = state.get("companion_active", true) == true
	rebirths = maxi(0, int(state.get("rebirths", 0)))
	companion_xp = state.get("companion_xp", {}) if state.get("companion_xp") is Dictionary else {}
	companion_modes = state.get("companion_modes", {}) if state.get("companion_modes") is Dictionary else {}
	bestiary = state.get("bestiary", {}) if state.get("bestiary") is Dictionary else {}
	companion_timer = maxi(0, int(state.get("companion_timer", 0)))
	attributes = state.get("attributes", [0, 0, 0, 0, 0, 0, 0])
	for index in Progression.ATTRIBUTE_CAPS:
		attributes[index] = mini(attributes[index], Progression.ATTRIBUTE_CAPS[index])
	mastery = state.get("mastery", [0, 0, 0, 0, 0, 0])
	var saved_specialization := str(state.get("specialization", ""))
	specialization_id = saved_specialization if not Specializations.find(hero_class, saved_specialization).is_empty() else ""
	spells = state.get("spells", ["bolt"] if hero_class == 2 else [])
	
	power_cooldown = int(state.get("power_cooldown", 0))
	ward_turns = int(state.get("ward_turns", 0))
	weakened_turns = int(state.get("weakened_turns", 0))
	timber_at = maxi(0, int(state.get("timber_at", 0)))
	level = state.level
	xp = state.xp
	gold = state.gold
	weapon = state.weapon
	courier_following = state.get("courier_following", false) == true
	var saved_courier = state.get("courier_cell", state.hero)
	courier_cell = saved_courier if saved_courier is Vector2i and state.tiles.has(saved_courier) else state.hero
	courier_previous = courier_cell
	courier_home = state.get("courier_home", false) == true
	base = state.base
	mana = clampi(int(state.get("mana", max_mana())), 0, max_mana())
	floor_no = state.floor_no
	pending = state.pending
	scroll = state.scroll
	hp = mini(state.hp, max_hp())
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
	town_upgrades = saved_upgrades
	town_specializations = state.get("town_specializations", {}) if state.get("town_specializations") is Dictionary else {}
	successful_returns = saved_returns
	restore_contract(state if not base else {})
	quick_items = DEFAULT_QUICK_ITEMS.duplicate()
	var shortcuts = state.get("quick_items", [])
	if shortcuts is Array and shortcuts.size() == quick_items.size():
		for slot in quick_items.size():
			var item = shortcuts[slot]
			if item is int and item >= -1 and item < Balance.ITEM_NAMES.size():
				quick_items[slot] = item
	wood = maxi(0, int(state.get("wood", 0)))
	stone = maxi(0, int(state.get("stone", 0)))
	pending_wood = maxi(0, int(state.get("pending_wood", 0)))
	pending_stone = maxi(0, int(state.get("pending_stone", 0)))
	workshop = state.get("workshop", false) == true
	quarry_at = maxi(0, int(state.get("quarry_at", 0)))
	town_job = {}
	var job = state.get("town_job", {})
	if job is Dictionary and job.get("kind") in ["workshop", "quarry", "sword"] and job.get("end") is int:
		town_job = job
	saved_dungeon = {}
	combat.clear()
	selected_copy = -1
	var dungeon = parked
	if dungeon is Dictionary and dungeon.get("floor_no") is int:
		if dungeon.get("tiles") is Dictionary and dungeon.get("seen") is Dictionary and dungeon.get("loot") is Dictionary and dungeon.get("enemies") is Dictionary:
			saved_dungeon = dungeon
			if not state.has("banked_supplies"):
				banked_supplies = [dungeon.get("potions", 2), dungeon.get("knives", 2)]
			if not state.has("banked_gear"):
				banked_gear = dungeon.get("gear", [0, 0])
	if not base:
		ensure_zone_portal()
	message = "Поселение" if base else "Вылазка восстановлена"
	if campaign_mode:
		campaign_entry = clampi(int(state.get("campaign_entry", 1)), 1, Campaign.FLOORS)
		run_experience = maxi(0, int(state.get("run_experience", 0)))
		saved_dungeon.clear()
		scroll = 0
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
	if campaign_mode:
		prepare_campaign_home()
		if not state.get("campaign", false) and not base:
			return_base(false)
	return true

const HOME_FACILITIES := {Vector2i(4, 6): 3, Vector2i(10, 6): 4, Vector2i(10, 9): 5}

func prepare_campaign_home() -> void:
	if not campaign_mode:
		return
	workshop = true
	for station in HOME_FACILITIES:
		var kind: int = HOME_FACILITIES[station]
		if not plots.values().has(kind):
			plots[station] = kind

func choose_class(index: int) -> bool:
	if not base or save_write_locked or hero_class >= 0 or index < 0 or index >= Balance.CLASSES.size():
		return false
	var kit: Dictionary = Balance.CLASS_KITS[index]
	if kit.has("slot"):
		banked_accessory_slots[kit.slot] = kit.item
	elif kit.has("hand"):
		banked_hands[0] = kit.item
		equipment[0] = true
	elif kit.has("armor"):
		equipment[1] = true
	banked_supplies[0] = maxi(banked_supplies[0], int(kit.get("potions", 2)))
	banked_supplies[1] = maxi(banked_supplies[1], 2)
	hero_class = index
	if index == 2 and not spells.has("bolt"):
		spells.append("bolt")
	hp = max_hp()
	mana = max_mana()
	save_game()
	return true

func specialization() -> Dictionary:
	return Specializations.find(hero_class, specialization_id)

func specialization_bonus(stat: String) -> int:
	return int(specialization().get(stat, 0))

func choose_specialization(id: String) -> bool:
	if not base or save_write_locked or level < Specializations.REQUIRED_LEVEL or not specialization_id.is_empty() or Specializations.find(hero_class, id).is_empty():
		return false
	var previous_hp: int = hp
	var previous_mana := mana
	specialization_id = id
	hp = max_hp()
	mana = max_mana()
	if save_game() == OK:
		return true
	hp = previous_hp
	mana = previous_mana
	specialization_id = ""
	return false

func train(skill: int) -> void:
	mastery[skill] += 1
	if mastery[2] >= Progression.SPELL_THRESHOLD and not spells.has("bolt"):
		spells.append("bolt")
	if mastery[5] >= Progression.SPELL_THRESHOLD and not spells.has("ward"):
		spells.append("ward")

func attribute_points() -> int:
	var available: int = level - 1
	for rank in attributes:
		available -= rank
	return maxi(0, available)

func can_raise_attribute(index: int) -> bool:
	return (base or not campaign_mode) and index >= 0 and index < attributes.size() and attribute_points() > 0 and attributes[index] < Progression.ATTRIBUTE_CAPS.get(index, 2147483647)

func raise_attribute(index: int) -> bool:
	if not can_raise_attribute(index):
		return false
	attributes[index] += 1
	if index == 4:
		mana += 2
	update_seen()
	save_game()
	return true

func max_mana() -> int:
	return 8 + talent_bonus("mana") + specialization_bonus("mana") + Balance.class_bonus(hero_class, "mana") + trait_bonus(2) + 2 * int(attributes[4]) + base_equipment_bonus(2) + (2 if companion_active and companion == 3 else 0)

func ability_block(action: int) -> String:
	if base:
		return "Доступно в вылазке"
	match action:
		0:
			if power_cooldown > 0:
				return "Перезарядка: %d ход." % power_cooldown
			if hero_class == 2 and mana < 2 - int(perks[3] > 0):
				return "Не хватает маны для рунного разряда"
			if hero_class == 4:
				if campaign_mode and mana < 2:
					return "Настойка требует 2 маны"
				if hp >= max_hp() and (campaign_mode or mana >= max_mana()):
					return "Здоровье уже полное"
		3:
			if hero_class in [0, 3, 4, 5]:
				return "Этот приём предназначен для бойцов дальнего боя"
		1, 2:
			if action == 1 and hero_class in [0, 3, 5]:
				return "У этого класса свой боевой приём"
			var spell := "bolt" if action == 1 else "ward"
			var cost := spark_cost() if action == 1 else Progression.WARD_COST
			if not spells.has(spell):
				return "Нужно 3 действия магией" if action == 1 else "Нужно получить 3 удара"
			if mana < cost:
				return "Нужно маны: %d" % cost
		4:
			if companion <= 0 or not companion_active:
				return "Возьми спутника в вылазку"
			if companion_timer > 0:
				return "Перезарядка: %d ход." % companion_timer
			if companion_mode() == 2 and hp >= max_hp() and mana >= max_mana():
				return "Здоровье и мана уже полны"
	return ""

func ability_needs_target(action: int) -> bool:
	return action == 1 or (action == 0 and hero_class not in [4, 5]) or (action == 4 and companion_mode() == 0)

func valid_ability_target(action: int, target: Vector2i) -> bool:
	if not enemies.has(target) or not visible(target):
		return false
	match action:
		0:
			if hero_class in [1, 2]:
				var delta: Vector2i = (target - hero).abs()
				return maxi(delta.x, delta.y) <= 5 + int(perks[8] > 0)
			return legal(hero, target)
		1:
			var delta: Vector2i = (target - hero).abs()
			return maxi(delta.x, delta.y) <= spark_range()
		4: return hero.distance_to(target) <= 4
	return false

func ability(action: int, target: Vector2i) -> bool:
	if not ability_block(action).is_empty():
		return false
	if ability_needs_target(action) and not valid_ability_target(action, target):
		return false
	if action in [0, 1, 2, 4] and skip_chilled_action():
		return true
	match action:
		0:
			use_class_ability(target)
		1:
			mana -= spark_cost()
			train(2)
			if specialization_bonus("bolt_ward") > 0:
				ward_turns = maxi(ward_turns, specialization_bonus("bolt_ward"))
			resolve_attack(target, spell_damage(6) + int(attributes[3]) + specialization_bonus("bolt"), 2)
		2:
			mana -= Progression.WARD_COST
			ward_turns = ward_duration()
			train(2)
			message = "Оберег наложен"
			turn()
		4:
			return companion_skill(target)
		_:
			return false
	return true

func use_class_ability(target: Vector2i) -> void:
	var first := int(perks[3] > 0)
	var second := int(perks[8] > 0)
	power_cooldown = maxi(2, 4 - practice_bonus(Progression.Practice.BLADE) - talent_bonus("cooldown"))
	match hero_class:
		1:
			train(Progression.Practice.BOW)
			var cover_bonus := (3 + 2 * first) if tall_grass.has(hero) else int(campaign_mode) * 2
			if tall_grass.has(hero):
				enemies[target].marked = true
			resolve_attack(target, attack_power() + int(attributes[1]) + cover_bonus, 1)
		2:
			mana -= 2 - first
			train(Progression.Practice.MAGIC)
			resolve_attack(target, spell_damage(7 if campaign_mode else 5) + int(attributes[3]), 2, true)
		4:
			hp = mini(max_hp(), hp + 4 + 3 * first + (mini(15, level / 2) if campaign_mode else 0))
			mana = mana - 2 + second if campaign_mode else mini(max_mana(), mana + 1 + 2 * second)
			message = ClassTalents.NAMES[4]
			turn()
		5:
			ward_turns = maxi(ward_turns, 3 + 2 * first)
			for pos in enemies:
				if visible(pos) and enemies[pos].get("windup", false):
					enemies[pos].staggered = true
					enemies[pos].windup = false
			hp = mini(max_hp(), hp + 4 * second)
			message = ClassTalents.NAMES[5]
			turn()
		_:
			train(Progression.Practice.BLADE)
			if hero_class == 0:
				ward_turns = maxi(ward_turns, 2 + first + second)
			if hero_class == 3:
				power_cooldown = maxi(1, power_cooldown - first)
			var shield_interrupt: bool = hero_class == 0 and enemies[target].get("windup", false)
			if shield_interrupt:
				enemies[target].windup = false
			resolve_attack(target, attack_power() + 3 + int(attributes[0]) + specialization_bonus("melee") + specialization_bonus("power"), 0, shield_interrupt or (hero_class == 3 and second > 0))
			if hero_class == 3 and not base and not combat.is_empty() and combat[0].get("defeated", false):
				power_cooldown = 0
				save_game()

func attack_power() -> int:
	var equipped: Array = banked_hands if base else hands
	var selected: int = equipped[0]
	var extra_growth: int = Balance.campaign_attack_growth(level) - int((level - 1) / 3.0) if campaign_mode else 0
	return 3 * int(hero_status.get("might", 0) > 0) - 2 * int(hero_status.get("dull", 0) > 0) + extra_growth + Balance.attack_power(weapon, level, 0, false) + int(Balance.ITEM_POWER.get(selected, 0)) + relic_damage() + trait_bonus(0) + base_equipment_bonus(0, false) + (companion_rank() if companion_active and companion == 2 else 0)

func spell_damage(base_power: int) -> int:
	return talent_bonus("magic") + (Balance.campaign_spell_power(base_power, level, attack_power()) if campaign_mode else base_power)

func relic_damage() -> int:
	if relic.is_empty() or not relic.equipped:
		return 0
	var bonus: int = relic.level + relic.temper + int(relic.enchant)
	if relic.affix == 0:
		bonus += int(relic.roll)
	for slot in relic.sockets:
		if not slot.is_empty() and slot[0] == 0:
			bonus += 1 + int(slot[1])
	if (equipment if base else worn)[1]:
		bonus += int(relic.tier)
	return bonus

func relic_guard() -> int:
	if relic.is_empty() or not relic.equipped:
		return 0
	var bonus := 0
	for slot in relic.sockets:
		if not slot.is_empty() and slot[0] == 1:
			bonus += 1 + int(slot[1])
	return bonus

func max_hp():
	var core_hp := Balance.campaign_max_hp(level, perks[1], hero_class) if campaign_mode else Balance.max_hp(level, perks[1], hero_class)
	return talent_bonus("hp") + specialization_bonus("hp") + core_hp + 3 * rebirths + base_equipment_bonus(3)
func generate(seed_value = null):
	if seed_value != null:
		rng.seed = seed_value
	if run_id.is_empty():
		run_id = new_run_id()
	var floor_data := Dungeon.generate(rng, exit_pos, LEGACY_CAMPAIGN_STAIRS if campaign_mode else LEGACY_STAIRS, floor_no, level, run_id, route_kind, branch, campaign_mode)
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
	stairs = record.get("stairs", LEGACY_CAMPAIGN_STAIRS if campaign_mode else LEGACY_STAIRS)
	potion_clouds = record.get("potion_clouds", {})
	tall_grass = record.get("tall_grass", {})
	for cell in record.get("enemies", {}):
		var enemy: Dictionary = record.enemies[cell]
		if campaign_mode and enemy.has("boss_name"):
			enemy.boss_profile = Campaign.BOSS_PATTERNS[Campaign.boss_index(int(record.get("floor_no", floor_no)))]
			if enemy.get("balance_revision", 0) < Balance.BOSS_PATTERN_REVISION:
				enemy.erase("windup")
				enemy.erase("shot_target")
		if not enemy.has("facing"):
			enemy.facing = Stealth.initial_facing(enemy.id, cell)
		if not enemy.has("max_hp"):
			var old_depth := int(record.get("floor_no", floor_no))
			var old_level := mini(int(record.get("level", level)), 8 + old_depth / 2) + maxi(0, (old_depth - 3) / 2)
			enemy.max_hp = maxi(enemy.hp, Balance.enemy_stats(enemy.kind, old_level, mini(3, old_depth)).x)
		if campaign_mode and enemy.get("balance_revision", 0) < Balance.CAMPAIGN_BALANCE_REVISION:
			var depth := int(record.get("floor_no", floor_no))
			var stats := Balance.campaign_enemy_stats(enemy.kind, depth, enemy.get("elite", false), enemy.get("reliquary_guard", false), enemy.get("species", -1))
			var fraction := float(enemy.hp) / maxf(1.0, float(enemy.max_hp))
			enemy.hp = clampi(ceili(stats.x * fraction), 1, stats.x)
			enemy.max_hp = stats.x
			enemy.damage = stats.y
			enemy.balance_revision = Balance.CAMPAIGN_BALANCE_REVISION
	features = record.get("features", {}) if record.get("features") is Dictionary else {}
	branch = record.get("branch", false) == true
	ground_traits = record.get("ground_traits", {})
	chests = record.get("chests", {}) if record.get("chests") is Dictionary else {}
	traps = record.get("traps", {}) if record.get("traps") is Dictionary else {}
	special_room = record.get("special_room", Rect2i()) if record.get("special_room") is Rect2i else Rect2i()
	room_kind = str(record.get("room_kind", ""))
	if campaign_mode:
		var arena := {}
		if Campaign.is_boss(int(record.get("floor_no", floor_no))):
			var floor_tiles: Dictionary = record.get("tiles", {})
			var floor_enemies: Dictionary = record.get("enemies", {})
			for cell in floor_tiles:
				if special_room.has_point(cell):
					arena[cell] = true
			for cell in floor_enemies.keys():
				var enemy: Dictionary = floor_enemies[cell]
				if arena.has(cell) == (enemy.kind == 3):
					continue
				var destination: Vector2i = cell
				var nearest := INF
				for option: Vector2i in floor_tiles:
					if arena.has(option) != (enemy.kind == 3) or option in [record.get("hero", hero), stairs, exit_pos] or floor_enemies.has(option) or features.has(option) or chests.has(option) or traps.has(option):
						continue
					var distance := option.distance_squared_to(cell)
					if distance < nearest:
						nearest = distance
						destination = option
				if destination != cell:
					floor_enemies.erase(cell)
					floor_enemies[destination] = enemy

		Hunts.place(int(record.get("floor_no", floor_no)), record.get("tiles", {}), features, exit_pos, stairs,
			[record.get("enemies", {}), record.get("loot", {}), record.get("ground", {}), traps,
				record.get("doors", {}), chests, tall_grass, arena])
	if campaign_mode and features.values().has("clean_water") and not features.values().has("water_stream") and not features.values().has("water_pool"):
		var old_pools := features.keys().filter(func(cell): return features[cell] == "clean_water")
		Dungeon.add_water(record.get("tiles", {}), features, old_pools,
			[record.get("doors", {}), chests, traps, record.get("ground", {}), record.get("loot", {}), tall_grass,
			{exit_pos: true, stairs: true}], int(record.get("floor_no", floor_no)))

func ensure_zone_portal() -> void:
	if not campaign_mode and World.cavern_checkpoint(route_kind, floor_no):
		Dungeon.place_zone_portal(tiles, features, stairs, exit_pos, [doors, enemies, chests, traps, loot, ground, tall_grass])

func floor_snapshot() -> Dictionary:
	var snapshot := {
		"tiles": tiles, "seen": seen, "loot": loot, "ground": ground, "doors": doors, "enemies": enemies,
		"chests": chests, "traps": traps, "special_room": special_room, "room_kind": room_kind, "ground_traits": ground_traits, "features": features, "tall_grass": tall_grass, "branch": branch, "potion_clouds": potion_clouds,
	}

	if tiles.has(stairs):
		snapshot["stairs"] = stairs
	return snapshot

func new_run_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

func door_axis(pos: Vector2i) -> int:
	return Dungeon.door_axis(tiles, pos)

func validate_doors():
	for pos in doors.keys():
		if not pos is Vector2i or door_axis(pos) == 0:
			doors.erase(pos)

func visible(pos: Vector2i, radius := -1) -> bool:
	var reach := sight_radius() if radius < 0 else radius
	return hero.distance_squared_to(pos) <= reach * reach and clear_sight(hero, pos)

func clear_sight(origin: Vector2i, pos: Vector2i) -> bool:
	var count := maxi(absi(pos.x - origin.x), absi(pos.y - origin.y))
	var previous := origin
	for i in range(1, count + 1):
		var at := Vector2i(Vector2(origin).lerp(Vector2(pos), float(i) / count).round())
		if at.x != previous.x and at.y != previous.y and not sight_open(Vector2i(at.x, previous.y)) and not sight_open(Vector2i(previous.x, at.y)):
			return false
		if i < count and not sight_open(at):
			return false
		previous = at
	return true

func sight_open(pos: Vector2i) -> bool:
	return tiles.has(pos) and doors.get(pos, true)

func sight_radius() -> int:
	return 6 + talent_bonus("sight") + specialization_bonus("sight") + mini(4, int(attributes[5])) + base_equipment_bonus(4)

func update_seen():
	var radius := sight_radius()
	for y in range(maxi(0, hero.y - radius), mini(H, hero.y + radius + 1)):
		for x in range(maxi(0, hero.x - radius), mini(W, hero.x + radius + 1)):
			var pos := Vector2i(x, y)
			if visible(pos):
				seen[pos] = true
func start_run(resume := false):
	portal_shipments.clear()
	portal_sent_items.clear()
	combat_log.clear()
	if campaign_mode:
		resume = false
		next_route = World.Route.CAVERNS
		saved_dungeon.clear()
		run_experience = 0
	run_contract = next_contract
	contract_progress = 1 if run_contract == Contracts.Kind.SCOUT else 0
	branch = false
	companion_timer = 0
	pending_frontier_clear = false
	pending_egg = false
	route_kind = next_route
	highest_floor = 1
	pending_blueprint = false
	base = false
	floor_no = campaign_entry if campaign_mode else 1
	highest_floor = floor_no
	floors = {}
	pending = 0
	pending_wood = 0
	pending_stone = 0
	potions = banked_supplies[0]
	knives = banked_supplies[1]
	gear = banked_gear.duplicate()
	greatswords = banked_greatswords
	pack_traits = banked_traits.duplicate(true)
	equipped_traits = banked_equipped_traits.duplicate(true)
	selected_copy = -1
	accessories = banked_accessories.duplicate()
	accessory_slots = banked_accessory_slots.duplicate()
	hands = banked_hands.duplicate()
	carried_supplies = banked_supplies.duplicate()
	worn = equipment.duplicate()
	scroll = 0 if campaign_mode else 1
	hp = max_hp()
	mana = max_mana()
	power_cooldown = 0
	ward_turns = 0
	hero_status.clear()
	quiet_turns = 0
	chill_skip = false
	weakened_turns = 0
	if resume and not saved_dungeon.is_empty():
		restore_contract(saved_dungeon)
		run_id = saved_dungeon.get("run_id", run_id)
		route_kind = int(saved_dungeon.get("route_kind", 0))
		floor_no = saved_dungeon.floor_no
		highest_floor = int(saved_dungeon.get("highest_floor", floor_no))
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
		hero = saved_dungeon.get("return_pos", exit_pos)
		ensure_zone_portal()
		update_seen()
	else:
		run_id = new_run_id()
		generate()
	if not resume or saved_dungeon.is_empty():
		refill_starter_supply(Balance.Item.POTION, maxi(2, Balance.class_bonus(hero_class, "potions")))
		refill_starter_supply(Balance.Item.KNIFE, 2)
	saved_dungeon.clear()
	message = "Вылазка началась"
	save_game()
func refill_starter_supply(item: int, minimum: int) -> void:
	while item_count(item) < minimum and can_take_item(item):
		change_item_count(item, 1)

func use_return_scroll() -> bool:
	if campaign_mode:
		return false
	if base or scroll <= 0:
		return false
	scroll -= 1
	combat.clear()
	return_base(true)
	return true

func portal_is_open() -> bool:
	return campaign_mode and not base and Campaign.is_boss(floor_no) and features.get(hero) == "boss_portal" and not enemies.values().any(func(enemy): return enemy.kind == 3)

func equipped_item_ids(permanent: bool) -> Dictionary:
	var weapon_slots := banked_hands if permanent else hands
	var armor_slots := equipment if permanent else worn
	var loadout := banked_accessory_slots if permanent else accessory_slots
	var ids := {0: weapon_slots[0], 1: Balance.Item.MAIL if armor_slots[1] else -1}
	for slot in loadout:
		ids[slot + 3] = loadout[slot]
	return ids

func new_run_copies(item: int, include_worn := false) -> Array:
	var result := []
	var permanent_count: int
	match item:
		0: permanent_count = maxi(banked_supplies[0], maxi(2, Balance.class_bonus(hero_class, "potions")))
		1: permanent_count = maxi(banked_supplies[1], 2)
		2, 3: permanent_count = banked_gear[item - 2]
		4: permanent_count = banked_greatswords
		_: permanent_count = banked_accessories.get(item, 0)
	var profiles: Array = banked_traits.get(item, []).duplicate()
	var permanent_equipped := equipped_item_ids(true)
	for slot in permanent_equipped:
		if permanent_equipped[slot] == item:
			permanent_count += 1
			var profile: Dictionary = banked_equipped_traits.get(slot, {})
			if not profile.is_empty():
				profiles.append(profile)
	var known_uids := {}
	for profile in profiles:
		var uid: String = profile.get("uid", "")
		if not uid.is_empty():
			known_uids[uid] = true
	var unidentified := permanent_count - known_uids.size()
	var current: Array = []
	for copy in item_count(item):
		current.append([copy, pack_trait(item, copy)])
	if include_worn:
		var ids := equipped_item_ids(false)
		for slot in ids:
			if ids[slot] == item:
				current.append([-1, equipped_traits.get(slot, {})])
	for candidate in current:
		var uid: String = candidate[1].get("uid", "")
		if not uid.is_empty() and known_uids.has(uid):
			continue
		if uid.is_empty() and unidentified > 0:
			unidentified -= 1
		else:
			result.append(candidate[0])
	return result

func portal_stacks() -> Array:
	var candidates := {}
	var result := []
	for entry in pack_entries():
		var item: int = entry[0]
		if not candidates.has(item):
			candidates[item] = new_run_copies(item)
		var fresh: Array = stack_copies(item, entry[1]).filter(func(copy): return copy in candidates[item])
		if not fresh.is_empty():
			result.append([item, fresh])
	return result

func portal_stack_space() -> int:
	return maxi(0, PORTAL_STACK_LIMIT - int(portal_shipments.get(floor_no, 0)))

func ship_portal_stacks(selection: Array) -> bool:
	if not portal_is_open() or selection.is_empty() or selection.size() > portal_stack_space():
		message = "Доступно стопок для отправки: %d" % portal_stack_space()
		return false
	var entries := portal_stacks()
	var copies := {}
	for index in selection:
		if not index is int or index < 0 or index >= entries.size():
			return false
		var entry: Array = entries[index]
		if not copies.has(entry[0]):
			copies[entry[0]] = []
		for copy in entry[1]:
			if copy in copies[entry[0]]:
				return false
			copies[entry[0]].append(copy)
	var previous := [storage.duplicate(), stored_traits.duplicate(true), pack_traits.duplicate(true), accessories.duplicate(), gear.duplicate(), greatswords, potions, knives, selected_copy, portal_shipments.duplicate(), portal_sent_items.duplicate(), new_storage_copies.duplicate(true)]
	var sent := 0
	for item in copies:
		copies[item].sort()
		copies[item].reverse()
		for copy in copies[item]:
			selected_copy = copy
			append_trait(stored_traits, item, take_pack_item(item))
			var marks: Array = new_storage_copies.get(item, [])
			marks.append(int(storage.get(item, 0)))
			new_storage_copies[item] = marks
			storage[item] = int(storage.get(item, 0)) + 1
			portal_sent_items[item] = int(portal_sent_items.get(item, 0)) + 1
			sent += 1
	portal_shipments[floor_no] = int(portal_shipments.get(floor_no, 0)) + selection.size()
	if save_game() != OK:
		storage = previous[0]
		stored_traits = previous[1]
		pack_traits = previous[2]
		accessories = previous[3]
		gear = previous[4]
		greatswords = previous[5]
		potions = previous[6]
		knives = previous[7]
		selected_copy = previous[8]
		portal_shipments = previous[9]
		portal_sent_items = previous[10]
		new_storage_copies = previous[11]
		message = "Не удалось сохранить отправку"
		return false
	message = "На склад отправлено: %d шт." % sent
	return true

func expedition_report(success: bool, earned: int) -> Dictionary:
	var finds := {}
	for item in Balance.ITEM_NAMES.size():
		var count := new_run_copies(item, true).size()
		if count > 0:
			finds[item] = count
	var last_hits := []
	if not success:
		var recent: Array = combat.duplicate()
		recent.reverse()
		recent.append_array(combat_log)
		for event in recent:
			if not event.get("hero_hit", false):
				continue
			last_hits.append(event.duplicate())
			if last_hits.size() == 3:
				break
	var shipped := 0
	for count in portal_shipments.values():
		shipped += int(count)
	return {"id": run_id, "success": success, "depth": highest_floor, "xp": earned,
		"gold": pending, "wood": pending_wood, "stone": pending_stone, "items": finds, "shipped": shipped, "sent_items": portal_sent_items.duplicate(), "last_hits": last_hits}

func return_base(success: bool, completed := false):
	var earned := 0
	if campaign_mode:
		if base:
			return
		if success and not portal_is_open():
			return
		completed = true
		saved_dungeon.clear()
		floors.clear()
		earned = run_experience
		run_experience = 0
		award_experience(earned)
		if success:
			campaign_entry = mini(floor_no + 1, Campaign.FLOORS - 9)
	var paid_contract := -1
	if success and run_contract >= 0 and contract_progress >= Contracts.GOALS[run_contract]:
		paid_contract = run_contract
		match run_contract:
			Contracts.Kind.HUNT: pending += 12
			Contracts.Kind.SUPPLIES: pending_wood += 6
			Contracts.Kind.SCOUT: pending_stone += 6
		run_contract = -1
		contract_progress = 0
	if campaign_mode:
		run_report = expedition_report(success, earned)
	if success and not completed:
		saved_dungeon = floor_snapshot()
		saved_dungeon.merge({
			"run_contract": run_contract, "contract_progress": contract_progress,
			"floor_no": floor_no, "run_id": run_id, "route_kind": route_kind, "highest_floor": highest_floor, "potions": potions, "knives": knives,
			"scroll": scroll, "return_pos": hero, "floors": floors,
		})
	if success:
		courier_home = courier_home or courier_following
		if pending > 0 or pending_wood > 0 or pending_stone > 0 or completed:
			successful_returns += 1
		frontier_cleared = frontier_cleared or pending_frontier_clear
		if pending_egg:
			egg = 1
		relic_blueprint = relic_blueprint or pending_blueprint
		banked_gear = gear.duplicate()
		banked_greatswords = greatswords
		banked_traits = pack_traits.duplicate(true)
		banked_equipped_traits = equipped_traits.duplicate(true)
		banked_accessories = accessories.duplicate()
		banked_accessory_slots = accessory_slots.duplicate()
		banked_hands = hands.duplicate()
		banked_supplies = [potions, knives]
		equipment = worn.duplicate()
		gold += pending
		wood += pending_wood
		stone += pending_stone
	else:
		banked_supplies = carried_supplies.duplicate()
	if campaign_mode and not success:
		gear = banked_gear.duplicate()
		greatswords = banked_greatswords
		pack_traits = banked_traits.duplicate(true)
		equipped_traits = banked_equipped_traits.duplicate(true)
		accessories = banked_accessories.duplicate()
		accessory_slots = banked_accessory_slots.duplicate()
		hands = banked_hands.duplicate()
		worn = equipment.duplicate()
		potions = banked_supplies[0]
		knives = banked_supplies[1]
	courier_following = false
	pending_wood = 0
	pending_stone = 0
	message = Contracts.PAYOUTS[paid_contract] if paid_contract >= 0 else ("Добыча сохранена" if success else "Гибель: добыча потеряна")
	run_contract = -1
	contract_progress = 0
	if campaign_mode:
		message += " · опыт +%d" % earned
	pending = 0
	base = true
	hp = max_hp()
	mana = max_mana()
	ward_turns = 0
	hero_status.clear()
	quiet_turns = 0
	chill_skip = false
	weakened_turns = 0
	power_cooldown = 0
	pending_egg = false
	pending_frontier_clear = false
	pending_blueprint = false
	if success and auto_tidy > 0 and not protected_item(1):
		var surplus := maxi(0, knives - 5)
		banked_supplies[1] -= surplus
		if auto_tidy == 1:
			gold += surplus * Economy.SELL[1]
		else:
			ore += surplus
	save_game()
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

func locked_door(cell: Vector2i) -> bool:
	return features.get(cell) == "vault_lock"

func has_floor_key(kind: String) -> bool:
	return features.values().has(kind + "_key_taken")

func consume_floor_key(kind: String) -> void:
	features.erase(features.find_key(kind + "_key_taken"))

func enemy_arena_allows(to: Vector2i, enemy: Dictionary) -> bool:
	if not campaign_mode or not Campaign.is_boss(floor_no):
		return true
	return special_room.has_point(to) == (enemy.kind == 3)

func enemy_can_step(from: Vector2i, to: Vector2i) -> bool:
	return not locked_door(to) and legal(from, to) and (not enemies.has(from) or enemy_arena_allows(to, enemies[from]))

func trap_visible(cell: Vector2i) -> bool:
	return seen.has(cell) and traps.has(cell) and (not traps[cell] or perks[Balance.CLEAR_VISION_PERK] > 0)

func step(d:Vector2i):
	var p=hero+d
	if not legal(hero, p): return
	session_trace.action = "Шаг"
	if doors.has(p) and not doors[p]:
		if locked_door(p):
			if not has_floor_key("vault"):
				message = "Заперто · найдите ключ от тайника на этом этаже"
				return
			consume_floor_key("vault")
			features.erase(p)
			message = "Тайник открыт"
		else:
			message = "Дверь открыта"
		doors[p] = true
	if enemies.has(p):
		attack(p)
		return
	else:
		var entering_room := not room_kind.is_empty() and not special_room.has_point(hero) and special_room.has_point(p)
		var meeting := encounter_index(p)
		var was_in_cover := tall_grass.has(hero)
		if courier_following:
			courier_previous = courier_cell
			courier_cell = hero
		hero = p
		concealed_step = was_in_cover and not tall_grass.has(p) and extra_loadout().get(4, -1) == 9
		if tall_grass.has(p) and not was_in_cover:
			message = "Высокая трава скрывает вас на расстоянии"
		elif was_in_cover and not tall_grass.has(p) and message == "Высокая трава скрывает вас на расстоянии":
			message = "Вы вышли из укрытия"
		if meeting >= 0:
			message = encounter_name(meeting, p) + " · коснитесь клетки ещё раз"
		match features.get(p, ""):
			"altar": message = "Алтарь · коснитесь клетки ещё раз"
			"portal": message = "Портал · коснитесь клетки ещё раз"
			"zone_portal": message = "Портал в убежище · коснитесь клетки ещё раз"
			"fork": message = "Спуск в крипту · коснитесь клетки ещё раз"
		if entering_room:
			message = room_kind
		var key: String = features.get(p, "")
		if campaign_mode and key == Campaign.HAZARD:
			apply_chapter_hazard()
		if key in ["vault_key", "chest_key"]:
			features[p] = key + "_taken"
			message = "Найден ключ от тайника" if key == "vault_key" else "Найден ключ от сундука"
		if traps.get(p, false):
			combat.clear()
			trigger_plate(p)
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

		if not inspect_chests:
			obtained.append_array(open_floor_chest(p))
		elif chests.has(p) and not chests[p].opened:
			message = "Сундук · коснитесь ещё раз, чтобы осмотреть"
		if not obtained.is_empty():
			message = "Подобрано: " + ", ".join(obtained)
	turn()
func ground_pickup_item(cell: Vector2i) -> int:
	var stack: Dictionary = ground.get(cell, {})
	return -1 if stack.is_empty() else int(stack.keys()[0])

func pick_ground_item() -> bool:
	if base:
		return false
	var item := ground_pickup_item(hero)
	if item < 0:
		return false
	var stack: Dictionary = ground[hero]
	var count: int = stack[item]
	var profiles: Dictionary = ground_traits.get(hero, {})
	var copies: Array = profiles.get(item, [])
	var incoming: Dictionary = copies[0] if copies.size() == count else {}
	if not can_take_item(item, incoming):
		message = "Рюкзак заполнен · предмет остался на полу"
		return false
	give_pack_item(item, take_trait(profiles, item, count, 0))
	if count == 1:
		stack.erase(item)
		profiles.erase(item)
	else:
		stack[item] = count - 1
	if stack.is_empty():
		ground.erase(hero)
		ground_traits.erase(hero)
	if profiles.is_empty():
		ground_traits.erase(hero)
	message = "Подобрано: " + Balance.ITEM_NAMES[item]
	save_game()
	return true

func chest_access_issue(cell: Vector2i) -> String:
	var chest: Dictionary = chests.get(cell, {})
	if chest.get("sealed", false) and enemies.values().any(func(enemy): return enemy.get("reliquary_guard", false)):
		return "Сначала победите стража сокровищницы"
	if chest.get("keyed", false) and not chest.get("unlocked", false) and not has_floor_key("chest"):
		return "Сундук заперт · найдите ключ на этом этаже"
	return ""

func chest_profile(cell: Vector2i) -> Dictionary:
	var chest: Dictionary = chests[cell]
	if not chest.has("item_trait"):
		var item: int = chest.item
		var source := LootQuality.Source.VAULT if chest.get("sealed", false) or chest.get("vault_reward", false) else LootQuality.Source.CHEST
		var profile := {}
		if campaign_mode:
			profile = LootQuality.roll_profile(rng, item, floor_no, source)
		elif not Equipment.is_supply(item):
			profile = Traits.create(rng)
		if not profile.is_empty() and attributes[6] > 0 and rng.randi_range(1, 100) <= mini(30, 5 * attributes[6]):
			profile.rank = mini(3, profile.rank + 1)
		chest.item_trait = profile
	return chest.item_trait

func swap_chest_item(cell: Vector2i, item: int, copy: int) -> bool:
	if base or hero != cell or not chests.has(cell) or chests[cell].get("item_taken", false) or chests[cell].opened:
		return false
	message = chest_access_issue(cell)
	if not message.is_empty():
		return false
	if stack_copies(item, copy).size() != 1:
		message = "Для обмена выберите предмет, занимающий свою ячейку"
		return false
	var chest: Dictionary = chests[cell]
	var reward: int = chest.item
	var profile := chest_profile(cell)
	selected_copy = copy
	var offered := take_pack_item(item)
	give_pack_item(reward, profile)
	if not chest.get("unlocked", false):
		if chest.get("keyed", false):
			consume_floor_key("chest")
		chest.unlocked = true
		if campaign_mode:
			record_experience(3)
		advance_contract(Contracts.Kind.SUPPLIES)
	chest.item = item
	chest.item_trait = offered
	message = "Взято: %s · в сундуке: %s" % [Balance.ITEM_NAMES[reward], Balance.ITEM_NAMES[item]]
	return true

func chest_armor_comparison(item: int, profile: Dictionary) -> Dictionary:
	var current := equipped_item_ids(base)
	var armor_slot := 1 if item == Balance.Item.MAIL else accessory_destination(item) + 3
	var existing: int = current.get(armor_slot, -1)
	var old_trait: Dictionary = worn_traits().get(armor_slot, {})
	var before: Array = current.values()
	var after := current.duplicate()
	after[armor_slot] = item
	var names := []
	var lost := []
	var set_defense := 0
	for pieces in Equipment.SET_BONUSES:
		var old_count := 0
		var new_count := 0
		for piece in pieces:
			old_count += int(piece in before)
			new_count += int(piece in after.values())
		var name := "Мшистый дозор" if 17 in pieces else "Бастион"
		if new_count >= 3 and old_count < 3:
			names.append(name)
			set_defense += int(Equipment.SET_BONUSES[pieces][1])
		if old_count >= 3 and new_count < 3:
			lost.append(name)
			set_defense -= int(Equipment.SET_BONUSES[pieces][1])
	var defense: int = Equipment.base_stats(item)[1] + int(item == Balance.Item.MAIL) - Equipment.base_stats(existing)[1] - int(existing == Balance.Item.MAIL)
	defense += set_defense
	if armor_slot != 1:
		for pair in [[profile, 1], [old_trait, -1]]:
			var trait_data: Dictionary = pair[0]
			if trait_data.is_empty():
				continue
			var bonus: int = int(trait_data.affix == 1) * int(trait_data.rank) + trait_data.level - 1 + trait_data.temper + int(trait_data.enchanted)
			if not trait_data.gem.is_empty() and trait_data.gem[0] == 1:
				bonus += 1 + int(trait_data.gem[1])
			defense += bonus * int(pair[1])
	return {"item": existing, "defense": defense, "set": names, "lost_set": lost}

func open_floor_chest(cell: Vector2i, take_item := true, take_gold := true) -> Array[String]:
	if not chests.has(cell) or chests[cell].opened:
		return []
	session_trace.action = "Сбор из сундука"
	var chest: Dictionary = chests[cell]
	var item: int = chest.item
	var blocked := chest_access_issue(cell)
	if not blocked.is_empty():
		message = blocked
		return []
	var needs_key: bool = chest.get("keyed", false) and not chest.get("unlocked", false)
	take_item = take_item and not chest.get("item_taken", false)
	take_gold = take_gold and not chest.get("gold_taken", false)
	var loot: Array[String] = []
	if take_item:
		var generated_profile := not chest.has("item_trait")
		chest_profile(cell)
		if can_take_item(item, chest.item_trait):
			give_pack_item(item, chest.item_trait)
			chest.item_taken = true
			loot.append(Balance.ITEM_NAMES[item])
		else:
			message = "Рюкзак заполнен · предмет остался в сундуке"
			if generated_profile and not take_gold:
				save_game()
	if take_gold:
		pending += int(chest.gold)
		chest.gold_taken = true
		loot.append("Золото ×%d" % chest.gold)
	if loot.is_empty():
		return loot
	if needs_key:
		consume_floor_key("chest")
	if not chest.get("unlocked", false):
		chest.unlocked = true
		if campaign_mode:
			record_experience(3)
		advance_contract(Contracts.Kind.SUPPLIES)
	chest.opened = chest.get("item_taken", false) and chest.get("gold_taken", false)
	return loot

func shot_style() -> int:
	if Equipment.RANGED_WEAPONS.has(hands[0]):
		return Equipment.RANGED_WEAPONS[hands[0]][0]
	return hero_class if ranged_style == 0 else ranged_style

func cycle_ranged_style() -> void:
	ranged_style = (ranged_style + 1) % 3
	message = ["Режим по классу", "Лук в свободном слоте", "Посох в свободном слоте"][ranged_style]
	save_game()

func practice_bonus(skill: int) -> int:
	return int(mastery[skill] >= Progression.MASTERY_THRESHOLD)

func spark_range() -> int:
	return 5

func ward_block() -> int:
	return 2 + talent_bonus("ward") + (floor_no / 25 if campaign_mode else 0)

func brace_block() -> int:
	return 3 + (floor_no / 25 if campaign_mode else 0) + talent_bonus("brace")

func spark_cost() -> int:
	return Progression.BOLT_COST - practice_bonus(Progression.Practice.MAGIC)

func ward_duration() -> int:
	return 3 + 2 * int(perks[5]) + talent_bonus("ward_time")

func ranged_range() -> int:
	if Equipment.RANGED_WEAPONS.has(hands[0]):
		return Equipment.RANGED_WEAPONS[hands[0]][1] + talent_bonus("reach")
	var style := shot_style()
	if style == 1:
		return Balance.ATTACK_RANGE[style] + talent_bonus("reach") + practice_bonus(Progression.Practice.BOW) + specialization_bonus("arrow_range")
	return Balance.ATTACK_RANGE[style] + int(style == 2) * talent_bonus("reach")

func can_shoot(target: Vector2i) -> bool:
	if base or (hands[0] >= 0 and not Equipment.RANGED_WEAPONS.has(hands[0])) or shot_style() not in [1, 2] or not enemies.has(target) or not visible(target):
		return false
	var delta: Vector2i = target - hero
	return maxi(absi(delta.x), absi(delta.y)) <= ranged_range()

func set_quick_item(slot: int, item: int) -> bool:
	if slot < 0 or slot >= quick_items.size() or item < -1 or item >= Balance.ITEM_NAMES.size():
		return false
	if item >= 0 and item_count(item) <= 0:
		return false
	var previous := quick_items.duplicate()
	quick_items[slot] = item
	if save_game() != OK:
		quick_items = previous
		return false
	return true

func item_count(item: int) -> int:
	match item:
		0: return banked_supplies[0] if base else potions
		1: return banked_supplies[1] if base else knives
		2, 3: return (banked_gear if base else gear)[item - 2]
		4: return banked_greatswords if base else greatswords
	return int((banked_accessories if base else accessories).get(item, 0))

func pack_entries() -> Array:
	var entries := []
	for item in Balance.ITEM_NAMES.size():
		var groups := {}
		for copy in item_count(item):
			var profile := pack_trait(item, copy).duplicate()
			profile.erase("uid")
			var key := str(copy) if not Equipment.is_supply(item) and not campaign_mode else JSON.stringify(profile, "", true)
			var previous: Array = groups.get(key, [])
			if previous.is_empty() or previous[2] >= Balance.STACK_LIMIT:
				previous = [item, copy, 0]
				groups[key] = previous
				entries.append(previous)
			previous[2] += 1
	return entries

func pack_slots() -> Array[int]:
	var slots: Array[int] = []
	for entry in pack_entries():
		slots.append(entry[0])
	return slots

func can_take_item(item: int, incoming: Dictionary = {}) -> bool:
	var entries := pack_entries()
	if entries.size() < Balance.PACK_CAPACITY:
		return true
	if not Equipment.is_supply(item) and not campaign_mode:
		return false
	var profile := incoming.duplicate()
	profile.erase("uid")
	for entry in entries:
		if entry[0] != item or entry[2] >= Balance.STACK_LIMIT:
			continue
		var existing := pack_trait(item, entry[1]).duplicate()
		existing.erase("uid")
		if existing == profile:
			return true
	return false

func can_swap_pack_item(item: int, replacement: int, profile: Dictionary) -> bool:
	if replacement < 0 or can_take_item(replacement, profile):
		return true
	var copy := maxi(0, selected_copy)
	var selected_profile := pack_trait(item, copy).duplicate()
	selected_profile.erase("uid")
	for entry in pack_entries():
		if entry[0] == item and entry[2] == 1:
			var entry_profile := pack_trait(item, entry[1]).duplicate()
			entry_profile.erase("uid")
			if entry_profile == selected_profile:
				return true
	message = "Освободите ячейку для снятой экипировки"
	return false

func change_item_count(item: int, amount: int) -> void:
	match item:
		0, 1:
			if base:
				banked_supplies[item] += amount
				return
			if amount < 0 and item_count(item) <= carried_supplies[item]:
				carried_supplies[item] += amount
			if item == 0:
				potions += amount
			else:
				knives += amount
		2, 3:
			var items: Array = banked_gear if base else gear
			items[item - 2] += amount
		4:
			if base:
				banked_greatswords += amount
			else:
				greatswords += amount

		_:
			if item >= Equipment.FIRST_ITEM and item < Balance.ITEM_NAMES.size():
				var counts: Dictionary = banked_accessories if base else accessories
				counts[item] = int(counts.get(item, 0)) + amount

func extra_loadout() -> Dictionary:
	return banked_accessory_slots if base else accessory_slots

func equipment_effect_chance(effect: String) -> int:
	var chance := talent_bonus(effect)
	for profile in worn_traits().values():
		var gem: Array = profile.get("gem", [])
		if gem.size() != 2:
			continue
		if (effect == "leech" and gem[0] == 0) or (effect == "dodge" and gem[0] == 1):
			chance += 4 + int(gem[1]) * 4
	var equipped := extra_loadout().values()
	equipped.append((banked_hands if base else hands)[0])
	for item in equipped:
		chance += int(Equipment.PROC_CHANCES.get(item, {}).get(effect, 0))
	if campaign_mode:
		chance = mini(chance, Balance.CAMPAIGN_PROC_CAPS.get(effect, 100))
	return chance

func roll_equipment_effect(effect: String) -> bool:
	var chance := equipment_effect_chance(effect)
	return chance > 0 and rng.randi_range(1, 100) <= chance


func item_traits() -> Dictionary:
	return banked_traits if base else pack_traits

func worn_traits() -> Dictionary:
	return banked_equipped_traits if base else equipped_traits

func append_trait(pool: Dictionary, item: int, instance: Dictionary) -> void:
	if instance.is_empty():
		return
	if not pool.has(item):
		pool[item] = []
	pool[item].append(instance)

func take_trait(pool: Dictionary, item: int, count: int, index: int) -> Dictionary:
	var entries: Array = pool.get(item, [])
	var offset := index - (count - entries.size())
	if offset < 0 or offset >= entries.size():
		return {}
	return entries.pop_at(offset)

func pack_trait(item: int, index: int) -> Dictionary:
	var entries: Array = item_traits().get(item, [])
	var offset := index - (item_count(item) - entries.size())
	return entries[offset] if offset >= 0 and offset < entries.size() else {}

func take_pack_item(item: int) -> Dictionary:
	var count := item_count(item)
	var index := selected_copy if selected_copy >= 0 and selected_copy < count else 0
	var instance := take_trait(item_traits(), item, count, index)
	selected_copy = -1
	change_item_count(item, -1)
	return instance

func give_pack_item(item: int, instance: Dictionary) -> void:
	change_item_count(item, 1)
	append_trait(item_traits(), item, instance)

func set_worn_trait(slot: int, instance: Dictionary) -> void:
	worn_traits().erase(slot)
	if not instance.is_empty():
		worn_traits()[slot] = instance

func trait_bonus(kind: int) -> int:
	var result := 0
	for slot in worn_traits():
		if slot == 1:
			continue
		var instance: Dictionary = worn_traits()[slot]
		if instance.affix == kind:
			result += int(instance.rank)
		if kind == (0 if slot < 2 else 1):
			result += int(instance.level) - 1 + int(instance.temper) + int(instance.enchanted)
		if not instance.gem.is_empty() and instance.gem[0] == kind:
			result += 1 + int(instance.gem[1])
	return result

func improve_pack_item(item: int, index: int, action: int) -> bool:
	if not base or not plots.values().has(3) or item < 2 or index < 0 or index >= item_count(item):
		return false
	var instance := pack_trait(item, index)
	message = Traits.block(self, instance, action, item)
	if not message.is_empty():
		return false
	if not instance.is_empty():
		return Traits.apply(self, instance, action, item)
	if action != 0:
		return false
	var fresh := Traits.create(rng)
	append_trait(item_traits(), item, fresh)
	if Traits.apply(self, fresh, action, item):
		return true
	item_traits()[item].pop_back()
	return false

func accessory_destination(item: int) -> int:
	var choices := Equipment.slots_for(item)
	for candidate in choices:
		if not extra_loadout().has(candidate):
			return candidate
	return -1 if choices.is_empty() else choices[0]

func equip_accessory(item: int) -> bool:
	var slot := accessory_destination(item)
	if slot < 0 or item_count(item) <= 0:
		return false
	var loadout := extra_loadout()
	var previous: int = loadout.get(slot, -1)
	if not can_swap_pack_item(item, previous, worn_traits().get(slot + 3, {})):
		return false
	var instance := take_pack_item(item)
	if previous >= 0:
		give_pack_item(previous, worn_traits().get(slot + 3, {}))
	set_worn_trait(slot + 3, instance)
	loadout[slot] = item
	finish_equipment_change("Надето: " + Balance.ITEM_NAMES[item])
	return true

func remove_accessory(slot: int) -> bool:
	var loadout := extra_loadout()
	if not loadout.has(slot) or not can_take_item(loadout[slot], worn_traits().get(slot + 3, {})):
		return false
	var item: int = loadout[slot]
	loadout.erase(slot)
	give_pack_item(item, worn_traits().get(slot + 3, {}))
	worn_traits().erase(slot + 3)
	finish_equipment_change("Снято: " + Balance.ITEM_NAMES[item])
	return true

func finish_equipment_change(notice: String) -> void:
	hp = mini(hp, max_hp())
	mana = mini(mana, max_mana())
	message = notice
	if base:
		save_game()
	else:
		turn()

func storage_transfer_limit(item: int, withdraw: bool) -> int:
	if not base or not plots.values().has(5) or item < 0 or item >= Balance.ITEM_NAMES.size():
		return 0
	if not withdraw:
		return item_count(item)
	var per_slot := Balance.STACK_LIMIT if Equipment.is_supply(item) else 1
	var spare := posmod(-item_count(item), per_slot)
	var capacity := maxi(0, Balance.PACK_CAPACITY - pack_slots().size()) * per_slot + spare
	return mini(int(storage.get(item, 0)), capacity)

func stored_trait(item: int, index: int) -> Dictionary:
	var entries: Array = stored_traits.get(item, [])
	var offset := index - (int(storage.get(item, 0)) - entries.size())
	return entries[offset] if offset >= 0 and offset < entries.size() else {}

func move_storage(item: int, withdraw: bool, quantity := 1, copy := -1) -> bool:
	if item < 0 or item >= Balance.ITEM_NAMES.size() or not base or not plots.values().has(5):
		return false
	var amount := mini(quantity, storage_transfer_limit(item, withdraw))
	if withdraw and quantity == 1 and copy >= 0 and copy < int(storage.get(item, 0)) and can_take_item(item, stored_trait(item, copy)):
		amount = 1
	if amount <= 0:
		return false
	var count := int(storage.get(item, 0))
	if copy >= 0 and (amount != 1 or copy >= (count if withdraw else item_count(item))):
		return false
	for index in range(amount):
		if withdraw:
			var chosen := copy if copy >= 0 else count - index - 1
			give_pack_item(item, take_trait(stored_traits, item, count - index, chosen))
			if new_storage_copies.has(item):
				var marks: Array = new_storage_copies[item]
				marks.erase(chosen)
				for marker in marks.size():
					if marks[marker] > chosen:
						marks[marker] -= 1
				if marks.is_empty():
					new_storage_copies.erase(item)
		else:
			if copy >= 0:
				selected_copy = copy
			append_trait(stored_traits, item, take_pack_item(item))
	storage[item] = count - amount if withdraw else count + amount
	save_game()
	return true

func toggle_item_protection(item: int) -> void:
	if base and item >= 0 and item < Balance.ITEM_NAMES.size():
		protected_types[item] = not protected_item(item)
		save_game()

func protected_item(item: int) -> bool:
	return protected_types.get(item, item >= Balance.Item.GREATSWORD and not Equipment.is_supply(item))

func base_equipment_bonus(stat: int, include_weapon := true) -> int:
	var result := 0
	var equipped := extra_loadout().values()
	for item in equipped:
		result += Equipment.base_stats(item)[stat]
	for pieces in Equipment.SET_BONUSES:
		var count := 0
		for item in pieces:
			count += int(item in equipped)
		if count >= 3:
			result += Equipment.SET_BONUSES[pieces][stat]
	if include_weapon:
		var loadout: Array = banked_hands if base else hands
		result += Equipment.base_stats(loadout[0])[stat]
	return result

func accessory_defense() -> int:
	return base_equipment_bonus(1) + trait_bonus(1) + specialization_bonus("guard")

# Keep the serialized slot indices stable: index 1 is reserved for old saves.
func merge_legacy_hands(loadout: Array, spare: Array, packed: Dictionary, traits: Dictionary, armor: Array, selected: int) -> int:
	if loadout[1] < 0:
		return 0
	var keep := 0 if loadout[0] == Balance.Item.GREATSWORD else (1 if loadout[0] < 0 else selected)
	var stored := 1 - keep
	var item: int = loadout[stored]
	if item == Balance.Item.BLADE:
		spare[0] += 1
	if item >= 0:
		append_trait(packed, item, traits.get(stored, {}))
	var equipped: Dictionary = traits.get(keep, {})
	traits.erase(0)
	traits.erase(1)
	if not equipped.is_empty():
		traits[0] = equipped
	loadout.assign([loadout[keep], -1])
	armor[0] = loadout[0] == Balance.Item.BLADE
	return int(item == Balance.Item.GREATSWORD)

func equip_item(item: int) -> bool:
	if (not Balance.ITEM_POWER.has(item) and item != Balance.Item.MAIL) or item_count(item) <= 0:
		return false
	var loadout: Array = banked_hands if base else hands
	var armor: Array = equipment if base else worn
	if item == Balance.Item.MAIL and armor[1]:
		return false
	if item != Balance.Item.MAIL and not can_swap_pack_item(item, loadout[0], worn_traits().get(0, {})):
		return false
	var instance := take_pack_item(item)
	if item == Balance.Item.MAIL:
		armor[1] = true
		set_worn_trait(2, instance)
	else:
		if loadout[0] >= 0:
			give_pack_item(loadout[0], worn_traits().get(0, {}))
		loadout[0] = item
		armor[0] = item == Balance.Item.BLADE
		set_worn_trait(0, instance)
	finish_equipment_change("Надето: " + Balance.ITEM_NAMES[item])
	return true

func unequip(slot: int) -> bool:
	var loadout: Array = banked_hands if base else hands
	var armor: Array = equipment if base else worn
	if slot not in [0, 2]:
		return false
	var item: int = loadout[slot] if slot < 2 else (Balance.Item.MAIL if armor[1] else -1)
	if item < 0 or not can_take_item(item, worn_traits().get(slot, {})):
		return false
	give_pack_item(item, worn_traits().get(slot, {}))
	worn_traits().erase(slot)
	if slot == 2:
		armor[1] = false
	else:
		loadout[slot] = -1
		armor[0] = loadout.has(Balance.Item.BLADE)
	message = "Снято: " + Balance.ITEM_NAMES[item]
	if base:
		save_game()
	else:
		turn()
	return true

func can_throw_at(target: Vector2i) -> bool:
	var offset := (target - Vector2i(hero)).abs()
	return maxi(offset.x, offset.y) <= 5 and tiles.has(target) and visible(target)

func item_action(item: int, action: String, target: Vector2i) -> bool:
	if item_count(item) <= 0:
		return false
	if Equipment.POTIONS.has(item) and action in ["use", "throw"]:
		return use_alchemical_potion(item, action == "throw", target)
	if action == "use":
		if item >= Equipment.FIRST_ITEM and not Balance.ITEM_POWER.has(item):
			return equip_accessory(item)
		if item >= Balance.Item.BLADE:
			return equip_item(item)
		if base or item != 0 or hp >= max_hp():
			return false
		drink_potion()
		return true
	if base:
		return false
	if action != "drop" and action != "throw":
		return false
	if action == "drop":
		target = hero
	elif not can_throw_at(target):
		message = "Выберите видимую клетку в пределах 5 шагов"
		return false
	if action == "throw" and item == Balance.Item.KNIFE and skip_chilled_action():
		return true
	var instance := take_pack_item(item)
	if not instance.is_empty():
		if not ground_traits.has(target):
			ground_traits[target] = {}
		append_trait(ground_traits[target], item, instance)
	var stack: Dictionary = ground.get(target, {})
	stack[item] = stack.get(item, 0) + 1
	ground[target] = stack
	if action == "drop":
		combat.clear()
		message = "Предмет оставлен на полу"
		save_game()
	elif item == 1 and enemies.has(target):
		var knife_damage := throwing_damage() + specialization_bonus("knife") + practice_bonus(Progression.Practice.THROWING)
		train(Progression.Practice.THROWING)
		attack(target, false, knife_damage)
	else:
		combat.clear()
		combat.append({"from": hero, "to": target, "damage": 0, "style": 1, "hero_hit": false, "thrown": true, "source_item": item})
		message = "Шум от броска привлёк врагов"
		trigger_plate(target)
		lure_enemies(target, 5.0)
		turn(false)
	return true

func use_alchemical_potion(item: int, thrown: bool, target: Vector2i) -> bool:
	if base or not Equipment.POTIONS.has(item) or item_count(item) <= 0 or (thrown and not can_throw_at(target)):
		return false
	var potion: Array = Equipment.POTIONS[item]
	var cloud: Dictionary = Equipment.POTION_CLOUDS.get(item, {})
	if not thrown and item == Balance.Item.POTION and hp < max_hp():
		drink_potion()
		return true
	if not thrown and ((potion[1] == "heal" and hp >= max_hp()) or (potion[1] == "mana" and mana >= max_mana())):
		return false
	take_pack_item(item)
	combat.clear()
	if thrown:
		combat.append({"from": hero, "to": target, "damage": 0, "style": 1, "hero_hit": false,
			"thrown": true, "potion": item, "proc": potion[3]})
		if not cloud.is_empty():
			potion_clouds[target] = {"item": item, "turns": int(cloud.turns) + 1}
	else:
		potion_visual_tick += 1
		last_potion_visual = item
		target = hero
	if not thrown or cloud.is_empty():
		apply_potion_to_cell(potion, target, potion_healing() if item == 0 else int(potion[2]))
	message = str(potion[3])
	if thrown:
		trigger_plate(target)
	turn(false)
	return true

func apply_potion_to_cell(potion: Array, cell: Vector2i, power: int) -> void:
	var effect: String = potion[1]
	var player: bool = cell == hero
	if not player and not enemies.has(cell):
		return
	var actor: Dictionary = hero_status if player else enemies[cell]
	match effect:
		"heal":
			if player:
				hp = mini(max_hp(), hp + power)
			else:
				actor.hp = mini(actor.get("max_hp", actor.hp), int(actor.hp) + power)
		"mana":
			if player: mana = mini(max_mana(), mana + power)
			else: actor.focus = maxi(actor.get("focus", 0), power)
		"experience":
			if player: record_experience(power)
			else: actor.experience = int(actor.get("experience", 0)) + power
		"ward":
			if player: ward_turns = maxi(ward_turns, power)
			else: actor.ward = maxi(actor.get("ward", 0), power)
		"stagger":
			actor["stagger" if player else "frozen_turns"] = power
		"cleanse":
			cleanse_status(actor)
			if player: weakened_turns = 0
		_:
			actor[effect] = maxi(int(actor.get(effect, 0)), power)

func cleanse_status(actor: Dictionary) -> void:
	for effect in ["poison", "fire", "frost", "frozen_turns", "stagger", "dull"]:
		actor.erase(effect)

func is_water(cell: Vector2i) -> bool:
	return features.get(cell, "") in Dungeon.WATER_KINDS

const SPORE_POTION := 47

func release_spores(center: Vector2i) -> void:
	if not potion_clouds.has(center):
		potion_clouds[center] = {"item": SPORE_POTION, "turns": 4, "spores": true}

func cloud_reaches(center: Vector2i, cell: Vector2i) -> bool:
	return center.distance_squared_to(cell) <= 2 and sight_open(center) and sight_open(cell) and clear_sight(center, cell)

func apply_clouds_at(cell: Vector2i) -> Dictionary:
	if is_water(cell):
		if cell == hero:
			if ["poison", "fire", "frost"].any(func(effect): return hero_status.get(effect, 0) > 0) or weakened_turns > 0:
				message = "Вода смыла яд, огонь и замедление"
			cleanse_status(hero_status)
			weakened_turns = 0
		elif enemies.has(cell):
			cleanse_status(enemies[cell])
		return {}
	var applied := {}
	var damage := 0
	var source := ""
	for center in potion_clouds:
		var cloud: Dictionary = potion_clouds[center]
		var item: int = cloud.item
		if not cloud_reaches(center, cell):
			continue
		var spores: bool = cloud.get("spores", false)
		if spores:
			if cell == hero or enemies.get(cell, {}).get("species", -1) not in [2, 3]:
				apply_potion_to_cell(Equipment.POTIONS[item], cell, 2)
			continue
		if applied.has(item):
			continue
		var potion: Array = Equipment.POTIONS[item]
		var strength: Dictionary = Equipment.POTION_CLOUDS.get(item, {})
		apply_potion_to_cell(potion, cell, strength.get("status", 2))
		applied[item] = true
		if strength.has("damage"):
			damage += int(strength.damage) + (floor_no / 45 if campaign_mode else 0)
			source = potion[3] if source.is_empty() else "Огонь и мороз"
	return {"damage": damage, "proc": source} if damage > 0 else {}

func apply_chapter_hazard() -> void:
	var chapter := Campaign.chapter(floor_no)
	if chapter.is_empty():
		return
	var effect: String = chapter[4]
	var power: int = chapter[5]
	match effect:
		"mana":
			mana = maxi(0, mana - power)
		"shock":
			hp = maxi(0, hp - power)
		"acid", "undertow", "drain":
			hp = maxi(0, hp - power)
			if effect == "drain":
				mana = maxi(0, mana - power)
			else:
				var status := "dull" if effect == "acid" else "frost"
				hero_status[status] = maxi(hero_status.get(status, 0), 2)
		"eclipse":
			mana = maxi(0, mana - power)
			hero_status.dull = maxi(hero_status.get("dull", 0), 2)
		"seal":
			hero_status.fire = maxi(hero_status.get("fire", 0), power)
			hero_status.dull = maxi(hero_status.get("dull", 0), 2)
		_:
			hero_status[effect] = maxi(hero_status.get(effect, 0), power)
	message = chapter[1]

func status_damage(actor: Dictionary, hero_actor := false) -> int:
	var depth_bonus := int(floor_no) / 40 if campaign_mode else 0
	var damage := (2 + depth_bonus) * int(actor.get("poison", 0) > 0)
	damage += (3 + depth_bonus) * int(actor.get("fire", 0) > 0)
	for effect in ["poison", "fire", "frost", "invisible", "ward", "might", "dull"]:
		if actor.get(effect, 0) > 0:
			actor[effect] -= 1
	if hero_actor and damage > 0 and campaign_mode:
		damage = maxi(1, damage - int(attributes[2]))
	return damage

func skip_chilled_action() -> bool:
	if hero_status.erase("stagger"):
		message = "Оглушение · боевое действие пропущено"
		turn()
		return true
	if hero_status.get("frost", 0) <= 0 or not chill_skip:
		return false
	message = "Мороз · боевое действие пропущено"
	turn()
	return true

func normal_attack_damage(power: int, style: int) -> int:
	var damage := Balance.attack_damage(power, style != 0, hero_class, 0)
	damage += int(campaign_mode and style == 2 and hero_class == 2)
	damage += talent_bonus(["melee", "ranged", "magic"][style])
	damage += specialization_bonus(["melee", "arrow", "staff"][style])
	damage += int(attributes[style if style < 2 else 3])
	if not relic.is_empty() and relic.equipped and ((style == 1 and relic.affix == 1) or (style == 2 and relic.affix == 2)):
		damage += int(relic.roll)
	return maxi(1, damage - int(weakened_turns > 0))

func weapon_preview(item: int, profile: Dictionary) -> Dictionary:
	var equipped: Array = banked_hands if base else hands
	var current: int = equipped[0]
	var before := Equipment.bonuses(current, worn_traits().get(0, {}), true)
	var after := Equipment.bonuses(item, profile, true)
	var power := attack_power() - int(before[0]) + int(after[0])
	var style := int(Equipment.RANGED_WEAPONS.get(item, [0])[0])
	var reach := int(Equipment.RANGED_WEAPONS.get(item, [0, 1])[1])
	if item < 0:
		style = ranged_style if ranged_style != 0 else hero_class
		if style == 1:
			reach = Balance.ATTACK_RANGE[style] + practice_bonus(Progression.Practice.BOW) + specialization_bonus("arrow_range")
		elif style == 2:
			reach = Balance.ATTACK_RANGE[style]
		else:
			style = 0
	if style != 0:
		reach += talent_bonus("reach")
	return {"power": after[0], "melee": normal_attack_damage(power, 0),
		"ranged": normal_attack_damage(power, style) if style != 0 else 0, "range": reach,
		"guard": after[1], "mana": after[2], "hp": after[3], "sight": after[4]}

func attack(target: Vector2i, ranged := false, thrown := 0) -> void:
	if not enemies.has(target) or (thrown == 0 and (not can_shoot(target) if ranged else not legal(hero, target))):
		return
	if thrown == 0 and skip_chilled_action():
		return
	hero_status.erase("invisible")
	var style := shot_style() if ranged else 0
	if thrown == 0:
		train(style)
	var damage := thrown if thrown else normal_attack_damage(attack_power(), style)
	resolve_attack(target, damage, 1 if thrown else style, false, thrown > 0, hands[0] if ranged and not thrown else -1)

func critical_multiplier() -> int:
	return 150 + talent_bonus("crit_power")

func vampirism_heal(damage: int, target_health: int) -> int:
	var amount := maxi(1, mini(damage, target_health) * (100 + 3 * talent_bonus("leech_power")) / 300)
	return mini(amount, Balance.campaign_leech_limit(max_hp())) if campaign_mode else amount

func passive_armor() -> int:
	var equipped: Array = equipment if base else worn
	return relic_guard() + accessory_defense() + int(companion_active and companion == 1) + int(equipped[1]) + perks[2] + Balance.class_bonus(hero_class, "guard")

func trained_guard() -> int:
	return talent_bonus("guard") + (talent_bonus("low_guard") if hp * 3 <= max_hp() else 0)

func defended_damage(power: int, block: int) -> int:
	return Balance.campaign_incoming_damage(power, floor_no, passive_armor(), block, trained_guard())

func resolve_attack(target: Vector2i, damage: int, style: int, interrupts := false, thrown := false, source_item := -1) -> void:
	combat.clear()
	var enemy: Dictionary = enemies[target]
	var surprise := style == 0 and Stealth.surprise(self, target, enemy)
	var was_alert: bool = enemy.get("alert", false)
	Stealth.remember(enemy, hero)
	if not was_alert:
		enemy.facing = (hero - target).sign()
	var entry := Bestiary.key_for(enemy.kind, route_kind)
	damage += Bestiary.bonus(entry, style)
	if enemy.kind == 3 or enemy.get("elite", false):
		damage += int(perks[0]) + talent_bonus("boss")
	if style == 0 and enemy.erase("marked"):
		damage += 2
	if enemy.get("ward", 0) > 0:
		damage = maxi(1, damage - 2)
	if enemy.get("behavior", -1) == 3 and style == 1:
		damage = maxi(1, damage - 2)
	if int(enemy.hp) * 4 <= int(enemy.get("max_hp", enemy.hp)):
		damage += talent_bonus("finish")
	if surprise:
		damage += maxi(1, damage / (3 if campaign_mode else 2)) + talent_bonus("surprise")
		if extra_loadout().get(6, -1) == 11 or extra_loadout().get(7, -1) == 11:
			mana = mini(max_mana(), mana + 1)
		message = "Внезапный удар · цель застигнута врасплох"
	var property: String = worn_traits().get(0, {}).get("expedition", "")
	var royal_staff := property == FirstDescent.QUEEN_EFFECT and source_item == FirstDescent.QUEEN_TROPHY
	var shatter: bool = style == 2 and (royal_staff or (property == "shatter" and source_item == 56)) and (enemy.get("frost", 0) > 0 or enemy.get("frozen_turns", 0) > 0)
	if shatter:
		damage += maxi(3, damage / 2)
		enemy.erase("frost")
		enemy.erase("frozen_turns")
	var critical := not thrown and talent_bonus("crit") > 0 and rng.randi_range(1, 100) <= talent_bonus("crit")
	if critical:
		damage = maxi(damage + 1, damage * critical_multiplier() / 100)
	combat.append({"from": hero, "to": target, "damage": damage, "style": style, "hero_hit": false, "thrown": thrown, "source_item": source_item, "surprise": surprise, "interrupts": interrupts,
		"target_id": enemy.get("uid", enemy.id), "target_kind": enemy.kind, "target_species": enemy.get("boss_art", enemy.get("species", -1)), "target_facing": enemy.get("facing", Vector2i.RIGHT).x, "boss_name": enemy.get("boss_name", ""), "defeated": enemy.hp <= damage})
	combat[0].critical = critical
	if not thrown:
		if hp < max_hp() and roll_equipment_effect("leech"):
			var restored := mini(max_hp() - hp, vampirism_heal(damage, enemy.hp))
			hp += restored
			combat[0].proc = "Вампиризм +%d" % restored
		if enemy.hp > damage:
			if roll_equipment_effect("freeze"):
				enemy.frozen_turns = 1 if enemy.kind == 3 else 2
				combat[0].proc = "Заморозка"
			elif roll_equipment_effect("stun"):
				enemy.frozen_turns = 1
				combat[0].proc = "Оглушение"
	if shatter:
		combat[0].proc = "Раскол"
	if property == "ambush" and surprise and hands[0] == Balance.Item.BLADE and enemy.kind != 3 and enemy.hp > damage:
		enemy.frozen_turns = maxi(enemy.get("frozen_turns", 0), 2)
		combat[0].proc = "Оглушение из засады"
	enemies[target].hp -= damage
	if enemies[target].hp <= 0:
		defeat_enemy(target, style)
	if (property == "pierce" and source_item == 54 and style == 1 and not thrown) or (royal_staff and shatter):
		var delta: Vector2i = target - hero
		var direction := delta.sign()
		if delta.x == 0 or delta.y == 0 or absi(delta.x) == absi(delta.y):
			for distance in range(1, 3):
				var second := target + direction * distance
				if not sight_open(second) or not clear_sight(target, second) or not visible(second):
					break
				if enemies.has(second):
					damage_dungeon_enemy(second, maxi(1, damage / 2), target, style, "Осколки Королевы" if royal_staff else "Пробитие")
					break
	if thrown:
		trigger_plate(target)
	turn(false)

func damage_dungeon_enemy(cell: Vector2i, amount: int, from: Vector2i, style: int, cause: String, hazard := false) -> void:
	var enemy: Dictionary = enemies[cell]
	enemy.hp -= amount
	combat.append({"from": from, "to": cell, "damage": amount, "style": style, "hero_hit": false,
		"boss_name": enemy.get("boss_name", ""), "target_id": enemy.get("uid", enemy.id), "target_kind": enemy.kind,
		"target_species": enemy.get("boss_art", enemy.get("species", -1)), "target_facing": enemy.get("facing", Vector2i.RIGHT).x, "defeated": enemy.hp <= 0, "proc": cause, "hazard": hazard})
	if enemy.hp <= 0:
		defeat_enemy(cell, style)

func trigger_plate(cell: Vector2i) -> void:
	if not traps.get(cell, false):
		return
	traps[cell] = false
	var damage: int = Balance.TRAP_DAMAGE[mini(3, floor_no) - 1]
	message = "Плита-ловушка сработала"
	if cell == hero:
		damage = maxi(1, damage - 3 * int(perks[Balance.CLEAR_VISION_PERK]) - talent_bonus("trap_guard"))
		hp -= damage
		message = "Плита-ловушка · −%d HP" % damage
		combat.append({"from": cell, "to": cell, "damage": damage, "style": 0, "hero_hit": true,
			"proc": "Плита-ловушка", "fatal": hp <= 0, "hazard": true, "plate": true})
	elif enemies.has(cell):
		damage_dungeon_enemy(cell, damage, cell, 0, "Плита-ловушка", true)
		combat.back()["plate"] = true
	else:
		combat.append({"from": cell, "to": cell, "damage": 0, "style": 0, "hero_hit": false,
			"proc": "Плита-ловушка", "hazard": true, "plate": true})

func trigger_enemy_plate(cell: Vector2i) -> void:
	if campaign_mode and Campaign.local_floor(floor_no) <= 10:
		trigger_plate(cell)

func defeat_enemy(target: Vector2i, style := -1) -> void:
	var enemy: Dictionary = enemies[target]
	if campaign_mode and floor_no in range(4, 10) and enemy.get("species", -1) == 2:
		release_spores(target)
	var entry := Bestiary.key_for(enemy.kind, route_kind) if not enemy.has("species") else "species_%d" % enemy.species
	var kind: int = enemies[target].kind
	if kind == 3 and (campaign_mode or route_kind == World.Route.FRONTIER) and 1 not in recruited and egg == 0:
		pending_egg = true
	if kind == 3 and route_kind == World.Route.FRONTIER:
		pending_frontier_clear = true
	if kind == 3 and not relic_blueprint:
		pending_blueprint = true
	var first_victory := not bestiary.has(entry)
	bestiary[entry] = int(bestiary.get(entry, 0)) + 1
	if companion_active and companion > 0:
		companion_xp[companion] = int(companion_xp.get(companion, 0)) + (3 if kind == 3 else 1)
	var is_elite: bool = enemy.get("elite", false)
	if is_elite or (campaign_mode and kind == 3):
		if is_elite:
			pending += 4
		var source := LootQuality.Source.BOSS if kind == 3 else LootQuality.Source.ELITE
		var queen: bool = campaign_mode and kind == 3 and floor_no == FirstDescent.QUEEN_FLOOR
		var reward := FirstDescent.QUEEN_TROPHY if queen else (LootQuality.roll_item(rng, floor_no, source) if campaign_mode else 5 + rng.randi_range(0, 7))
		var stack: Dictionary = ground.get(target, {})
		stack[reward] = stack.get(reward, 0) + 1
		ground[target] = stack
		if not ground_traits.has(target):
			ground_traits[target] = {}
		if not Equipment.is_supply(reward):
			var profile := LootQuality.roll_profile(rng, reward, floor_no, source) if campaign_mode else Traits.create(rng)
			if queen:
				profile.expedition = FirstDescent.QUEEN_EFFECT
			append_trait(ground_traits[target], reward, profile)
	enemies.erase(target)
	advance_contract(Contracts.Kind.HUNT)
	if style == 2:
		mana = mini(max_mana(), mana + specialization_bonus("magic_kill_mana"))
	var gold_reward := Balance.campaign_defeat_gold(floor_no, kind == 3) if campaign_mode else (15 if kind == 3 else 3 * mini(12, floor_no))
	pending += gold_reward + 2 * int(perks[6]) + talent_bonus("gold")
	hp = mini(max_hp(), hp + talent_bonus("kill_heal"))
	mana = mini(max_mana(), mana + talent_bonus("kill_mana"))
	record_experience(Balance.campaign_defeat_xp(floor_no, kind == 3, is_elite) if campaign_mode else (8 if kind == 3 else 2))
	message = ("Хранитель побеждён · чертёж найден" if pending_blueprint else "Мини-босс побеждён") if kind == 3 else "Враг побеждён"
	if enemy.has("boss_name"):
		message = "%s повержен · телепорт открыт" % enemy.boss_name
	elif enemy.has("species"):
		message = "%s побеждён" % Depths.name_of(enemy.species)
	elif first_victory:
		message += " · новая запись в бестиарии"
	if enemy.get("hunt_target", false):
		var giver := Hunts.npc_cell(features, "hunt_active")
		if giver.x >= 0:
			features[giver] = "hunt_done"
		message = "%s повержен · вернитесь за наградой" % Hunts.order(floor_no, enemy.get("species", -1))[1]

func record_experience(amount: int) -> void:
	if talent_bonus("xp") > 0:
		study_xp_remainder += amount * talent_bonus("xp")
		amount += study_xp_remainder / 100
		study_xp_remainder %= 100
	if campaign_mode:
		run_experience += amount
	else:
		award_experience(amount)

func award_experience(amount: int) -> void:
	xp += amount
	while xp >= xp_goal():
		xp -= xp_goal()
		level += 1
		hp = mini(max_hp(), hp + 5)

func combat_holds_door(event: Dictionary, cell: Vector2i) -> bool:
	var target: Vector2i = event.to
	if event.get("defeated", false) and target.distance_squared_to(cell) <= 2:
		return true
	var origin: Vector2i = event.from
	if event.style == 0 or origin == target:
		return false
	var path := Geometry2D.get_closest_point_to_segment(Vector2(cell), Vector2(origin), Vector2(target))
	return path.distance_squared_to(Vector2(cell)) <= 0.5

func close_unoccupied_doors() -> void:
	for cell: Vector2i in doors:
		if not doors[cell] or hero.distance_squared_to(cell) <= 2:
			continue
		if enemies.keys().any(func(pos): return Vector2i(pos).distance_squared_to(cell) <= 2):
			continue
		if combat.any(func(event): return combat_holds_door(event, cell)):
			continue
		doors[cell] = false

func turn(reset_combat := true):
	if base:
		return
	session_trace.checkpoint(floor_no, "Обработка хода")
	if reset_combat:
		combat.clear()
	resolve_spore_trial()
	var cloud_hit := apply_clouds_at(hero)
	chill_skip = not chill_skip if hero_status.get("frost", 0) > 0 else false
	var before_health: int = hp
	var status_source := "Яд и горение" if hero_status.get("poison", 0) > 0 and hero_status.get("fire", 0) > 0 else ("Горение" if hero_status.get("fire", 0) > 0 else "Яд")
	var status_hit := status_damage(hero_status, true) + int(cloud_hit.get("damage", 0))
	hp -= status_hit
	if not cloud_hit.is_empty():
		status_source = cloud_hit.proc
	if status_hit > 0:
		combat.append({"from": hero, "to": hero, "damage": status_hit, "style": 0, "hero_hit": true, "proc": status_source, "hazard": true, "fatal": hp <= 0})
	var survived: bool = hp > 0 and Turns.resolve(self)
	for center in potion_clouds.keys():
		potion_clouds[center].turns -= 1
		if potion_clouds[center].turns <= 0:
			potion_clouds.erase(center)
	if survived:
		close_unoccupied_doors()
	concealed_step = false
	bracing = false
	if not survived:
		return_base(false)
		return
	update_quiet_recovery(before_health)
	companion_timer = maxi(0, companion_timer - 1)
	power_cooldown = maxi(0, power_cooldown - 1)
	ward_turns = maxi(0, ward_turns - 1)
	weakened_turns = maxi(0, weakened_turns - 1)
	update_seen()
	session_trace.checkpoint(floor_no, "Автосохранение")
	var result := save_game()
	session_trace.checkpoint(floor_no, "Ход завершён" if result == OK else "Ошибка записи %d" % result)
	session_trace.action = "Другое действие"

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

var potion_visual_tick := 0
var last_potion_visual := 0
var brace_visual_tick := 0

func update_quiet_recovery(before_health: int) -> void:
	var recovery := talent_bonus("regen")
	if recovery <= 0 or hp >= max_hp() or hp < before_health or not combat.is_empty():
		quiet_turns = 0
		return
	for cell in enemies:
		if enemies[cell].get("alert", false) and visible(cell):
			quiet_turns = 0
			return
	quiet_turns += 1
	if quiet_turns >= 5:
		hp = mini(max_hp(), hp + recovery)
		quiet_turns = 0

func movement_speed_bonus() -> int:
	if talent_bonus("speed") == 0:
		return 0
	if not base:
		for cell in enemies:
			if enemies[cell].get("alert", false) and visible(cell):
				return 0
	return talent_bonus("speed")

func throwing_damage() -> int:
	return Balance.KNIFE_DAMAGE + ((int(level) - 1) / 3 if campaign_mode else 0)

func potion_healing() -> int:
	return Balance.POTION_HEAL + talent_bonus("potion") + (mini(36, floor_no / 4) if campaign_mode and not base else 0) + specialization_bonus("heal") + Balance.class_bonus(hero_class, "heal") + 6 * int(perks[4])

func drink_potion() -> void:
	if base or potions <= 0 or hp >= max_hp():
		return
	change_item_count(Balance.Item.POTION, -1)
	hp = mini(max_hp(), hp + potion_healing())
	mana = mini(max_mana(), mana + practice_bonus(Progression.Practice.ALCHEMY))
	if 12 in extra_loadout().values():
		ward_turns = maxi(ward_turns, 2)
	train(Progression.Practice.ALCHEMY)
	potion_visual_tick += 1
	last_potion_visual = Balance.Item.POTION
	message = "Зелье выпито"
	turn()

func brace() -> void:
	if base:
		return
	bracing = true
	brace_visual_tick += 1
	message = "Защита поднята на этот ход"
	turn()

func lure_enemies(target: Vector2i, radius: float) -> void:
	for pos in enemies:
		var enemy: Dictionary = enemies[pos]
		if pos.distance_to(target) <= radius and clear_sight(pos, target) and not Stealth.detects(self, pos, enemy):
			Stealth.remember(enemy, target)
			enemy.heard_noise = true

func ring_resonance_bell() -> void:
	var distance := {hero: 0}
	var wave: Array[Vector2i] = [hero]
	var index := 0
	while index < wave.size():
		var cell: Vector2i = wave[index]
		index += 1
		for direction in Dungeon.CARDINAL:
			var next: Vector2i = cell + direction
			if tiles.has(next) and not distance.has(next):
				distance[next] = distance[cell] + 1
				wave.append(next)
	var listeners := 0
	for pos in enemies:
		var enemy: Dictionary = enemies[pos]
		if enemy.kind == 3:
			continue
		enemy.bell_target = hero
		enemy.bell_turns = 2 * int(distance.get(pos, 0)) + 8
		enemy.erase("shot_target")
		enemy.erase("windup")
		listeners += 1
	features[hero] = "bell_rung"
	turn()
	if not base:
		message = "На звон идут враги: %d" % listeners if listeners > 0 else "Колокол прозвенел · никто на этаже не отозвался"

func live_feature(pos: Vector2i) -> String:
	var feature: String = features.get(pos, "")
	if feature == "frightened_courier" and (courier_following or courier_home):
		return ""
	return feature

func encounter_name(index: int, cell: Vector2i) -> String:
	if index == FirstDescent.ENCOUNTER:
		return FirstDescent.TITLES.get(features.get(cell), "")
	return Hunts.order(floor_no)[0] if index == Hunts.ENCOUNTER else Encounters.NAMES[index]

func first_descent_dialogue() -> Array:
	return FirstDescent.DIALOGUE.get(features.get(hero), [])

func resolve_first_descent(option: int) -> bool:
	match features.get(hero):
		"descent_cache":
			if option < 2:
				var item := 54 if option == 0 else Balance.Item.BLADE
				var profile := Traits.create(rng)
				profile.expedition = "pierce" if option == 0 else "ambush"
				if not can_take_item(item, profile):
					message = "Рюкзак заполнен"
					return false
				give_pack_item(item, profile)
				message = "Получено: " + Balance.ITEM_NAMES[item]
			else:
				hp = mini(max_hp(), hp + 10)
				grant_descent_supply(Balance.Item.POTION)
				message = "Перевязка: +10 здоровья, зелье получено"
			features[hero] = "spent"
			save_game()
		"descent_fork", FirstDescent.SALT_FORK:
			if option == 2:
				return true
			if floors.has(floor_no + 1):
				message = "Маршрут выбран. Используйте обычную лестницу."
				return false
			var salt: bool = features[hero] == FirstDescent.SALT_FORK
			features[hero] = "spent"
			enter_floor(floor_no + 1, false, option == 1)
			if salt:
				message = "Штольня · победите стража, чтобы открыть сундук" if option == 1 else "Батарея лучников · держитесь укрытий"
				return true
			message = "Боковая крипта · найдите сундук с посохом" if option == 1 else "Вы спустились по служебной лестнице"
		"descent_spores":
			if option == 1:
				return true
			features[hero] = FirstDescent.SPORE_ACTIVE
			for offset in [Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1)]:
				if tiles.has(hero + offset) and not features.has(hero + offset):
					features[hero + offset] = FirstDescent.SPORE_MARK
			message = "Споры поднимутся через ход · шагните прямо, не по диагонали"
			save_game()
	return true

func grant_descent_supply(item: int) -> void:
	if can_take_item(item):
		give_pack_item(item, {})
	else:
		var stack: Dictionary = ground.get(hero, {})
		stack[item] = int(stack.get(item, 0)) + 1
		ground[hero] = stack

func resolve_spore_trial() -> void:
	if floor_no != 8 or not features.values().has(FirstDescent.SPORE_ACTIVE):
		return
	var hit: bool = features.get(hero, "") in [FirstDescent.SPORE_ACTIVE, FirstDescent.SPORE_MARK]
	for cell in features.keys():
		if features[cell] == FirstDescent.SPORE_ACTIVE:
			features[cell] = "spent"
		elif features[cell] == FirstDescent.SPORE_MARK:
			features.erase(cell)
	if hit:
		hero_status.poison = maxi(3, hero_status.get("poison", 0))
		message = "Споры отравили героя"
	else:
		record_experience(8)
		grant_descent_supply(49)
		message = "Споры позади · опыт +8 и зелье очищения"

func encounter_index(cell: Vector2i) -> int:
	var feature := live_feature(cell)
	if FirstDescent.TITLES.has(feature):
		return FirstDescent.ENCOUNTER
	return Hunts.ENCOUNTER if feature in Hunts.NPC_STATES else Encounters.index_of(feature)

func encounter_at_hero() -> int:
	return encounter_index(hero)

func hunt_rewards() -> Array[int]:
	return Hunts.reward_choices(floor_no, hero_class, run_id)

func hunt_dialogue() -> Array:
	var order := Hunts.order(floor_no)
	if features.get(hero) == "hunt_active":
		for enemy: Dictionary in enemies.values():
			if enemy.get("hunt_target", false):
				order = Hunts.order(floor_no, enemy.get("species", -1))
				break
	match features.get(hero, ""):
		"hunt_active":
			return ["Цель: %s. Она где-то на этом этаже. %s" % [order[1], order[2]], ["Закрыть"]]
		"hunt_done":
			return ["Цель повержена. Выберите броню или оружие. Золото и опыт входят в обе награды.", ["Броня", "Оружие", "Позже"]]
		"hunt_paid":
			return ["Спасибо за помощь. Заказ выполнен.", ["Закрыть"]]
		_:
			return ["На этом этаже появился %s. %s" % [order[1], order[2]], ["Взять заказ", "Позже"]]

func resolve_hunt(option: int) -> bool:
	match features.get(hero, ""):
		"hunt_offer":
			if option != 0:
				return true
			var site := Hunts.npc_cell(features, "hunt_site")
			if site.x >= 0 and Campaign.is_boss(floor_no) and special_room.has_point(site):
				for candidate: Vector2i in tiles:
					if candidate not in [hero, stairs, exit_pos] and not special_room.has_point(candidate) and not enemies.has(candidate) and not features.has(candidate) and not doors.has(candidate) and not chests.has(candidate) and not traps.has(candidate):
						features.erase(site)
						site = candidate
						break
			if site.x < 0 or enemies.has(site) or (Campaign.is_boss(floor_no) and special_room.has_point(site)):
				message = "Цель пока недоступна. Попробуйте чуть позже."
				return false
			var order := Hunts.order(floor_no)
			var stats := Balance.campaign_enemy_stats(order[3], floor_no, true, false, order[6])
			enemies[site] = {"id": 10000, "uid": Dungeon.enemy_uid(run_id, floor_no, 10000),
				"kind": order[3], "hp": stats.x, "max_hp": stats.x, "damage": stats.y,
				"facing": Stealth.initial_facing(10000, site), "behavior": order[4], "species": order[6],
				"hunt_target": true, "elite": true, "aimed_shot": order[3] == 1,
				"balance_revision": Balance.CAMPAIGN_BALANCE_REVISION}
			features.erase(site)
			features[hero] = "hunt_active"
			message = "Заказ принят · %s" % order[1]
			save_game()
		"hunt_done":
			if option not in [0, 1]:
				return true
			var item: int = hunt_rewards()[option]
			var prize := 10 + int(floor_no) / 4
			var profile := LootQuality.roll_profile(rng, item, floor_no, LootQuality.Source.HUNT, "%s/hunt/%d/%d" % [run_id, floor_no, item])
			pending += prize
			record_experience(6 + int(floor_no) / 15)
			if can_take_item(item, profile):
				give_pack_item(item, profile)
				message = "Награда получена: " + Balance.ITEM_NAMES[item]
			else:
				var stack: Dictionary = ground.get(hero, {})
				stack[item] = int(stack.get(item, 0)) + 1
				ground[hero] = stack
				if not ground_traits.has(hero):
					ground_traits[hero] = {}
				append_trait(ground_traits[hero], item, profile)
				message = "Рюкзак заполнен · награда лежит рядом"
			features[hero] = "hunt_paid"
			save_game()
	return true

func encounter_options(index: int) -> int:
	if index == FirstDescent.ENCOUNTER:
		return first_descent_dialogue()[1].size()
	if index == Hunts.ENCOUNTER:
		return hunt_dialogue()[1].size()
	return 2 if index == 1 and (courier_following or courier_home) else Encounters.OPTIONS[index].size()

func resolve_encounter(index: int, option: int) -> bool:
	if base or index < 0 or index != encounter_at_hero() or option < 0 or option >= encounter_options(index):
		return false
	if index == FirstDescent.ENCOUNTER:
		return resolve_first_descent(option)
	if index == Hunts.ENCOUNTER:
		return resolve_hunt(option)
	if index == 3 and option == 1:
		return true
	match index:
		0:
			if option == 0:
				for cell in tiles:
					seen[cell] = true
				message = "Эйда открыла карту этажа"
			else:
				pending += 8
				message = "Эйда поделилась золотом"
		1:
			if option == 2:
				courier_following = true
				courier_cell = hero
				courier_previous = hero
				message = "Рен следует за вами до выхода"
			elif option == 0:
				var added := 0
				for copy in range(2):
					if can_take_item(Balance.Item.KNIFE):
						change_item_count(Balance.Item.KNIFE, 1)
						added += 1
				if added == 0:
					message = "Рюкзак заполнен"
					return false
				message = "Рен передал ножи"
			else:
				pending += 10
				message = "Рен указал тайник с золотом"
		2:
			if (option == 0 and mana >= max_mana()) or (option == 1 and hp >= max_hp()):
				message = "Этот запас уже полон"
				return false
			if option == 0:
				mana = mini(max_mana(), mana + 5)
			else:
				hp = mini(max_hp(), hp + 10)
			message = "Сев помог восстановить силы"
		3:
			ring_resonance_bell()
			return true
	features[hero] = "spent"
	turn()
	return true

func use_stairs() -> void:
	if base:
		return
	if chests.has(hero) and not chests[hero].opened:
		var obtained := open_floor_chest(hero)
		if not obtained.is_empty():
			message = "Подобрано: " + ", ".join(obtained)
			turn()
		return
	match features.get(hero, ""):
		"boss_portal":
			if enemies.values().any(func(enemy): return enemy.kind == 3):
				message = "Телепорт откроется после победы над боссом"
				return
			combat.clear()
			return_base(true)
			return
		"altar":
			if hp >= max_hp() and mana >= max_mana():
				message = "Алтарь пока не нужен"
				return
			hp = mini(max_hp(), hp + 9)
			mana = mini(max_mana(), mana + 3)
			features[hero] = "spent"
			message = "Алтарь восстановил силы"
			turn()
			return
		"zone_portal":
			combat.clear()
			return_base(true)
			return
		"portal":
			if enemies.values().any(func(enemy): return enemy.kind == 3):
				message = "Портал закрыт, пока жив хранитель яруса"
				return
			features[hero] = "spent"
			combat.clear()
			return_base(true)
			return
		"fork":
			if floors.has(floor_no + 1):
				message = "Маршрут уже выбран. Используйте нижнюю лестницу."
				return
			enter_floor(floor_no + 1, false, true)
			return
	if hero == exit_pos:
		if floor_no == earliest_floor():
			if campaign_mode:
				message = "Добычу можно вынести через телепорт босса"
			else:
				return_base(true)
		else:
			enter_floor(floor_no - 1, true)
	elif hero == stairs:
		if campaign_mode:
			if Campaign.is_boss(floor_no) and enemies.values().any(func(enemy): return enemy.kind == 3):
				message = "Сначала победите босса этого этажа"
				return
			if floor_no % Campaign.REGION_SIZE == 0:
				message = "Воспользуйтесь телепортом босса"
				return
			enter_floor(floor_no + 1, false)
		elif World.allows_depth(route_kind, floor_no + 1):
			enter_floor(floor_no + 1, false)
		else:
			message = "Это последний ярус. Рядом портал в убежище." if World.cavern_checkpoint(route_kind, floor_no) else "Это последний ярус. Обратно — по лестнице вверх."

func earliest_floor() -> int:
	if campaign_mode:
		return maxi(campaign_entry, highest_floor - 9)
	return maxi(1, highest_floor - World.RETAINED_FLOORS + 1) if route_kind == World.Route.ABYSS else 1

func enter_floor(number: int, ascending: bool, side_path := false):
	floors[floor_no] = floor_snapshot()
	floor_no = number
	if campaign_mode and number > highest_floor:
		record_experience(4)
		mana = mini(max_mana(), mana + 2)
	highest_floor = maxi(highest_floor, number)
	if run_contract == Contracts.Kind.SCOUT:
		contract_progress = mini(highest_floor, Contracts.GOALS[run_contract])
	floors.erase(earliest_floor() - 1)
	if floors.has(number):
		var record: Dictionary = floors[number]
		tiles = record.tiles
		seen = record.seen
		loot = record.loot
		ground = record.ground
		doors = record.doors
		enemies = record.enemies
		read_floor_features(record)
		ensure_zone_portal()
		floors.erase(number)
	else:
		branch = side_path or (not campaign_mode and branch and not ascending)
		generate()
	var landing: Vector2i = stairs if ascending else exit_pos
	hero = landing
	if enemies.has(landing):
		for direction in Turns.CHASE_DIRS:
			var nearby: Vector2i = landing + direction
			if legal(landing, nearby) and not enemies.has(nearby) and doors.get(nearby, true):
				hero = nearby
				break
	if courier_following:
		courier_cell = hero
		courier_previous = hero
	update_seen()
	message = "Подъём на ярус %d" % floor_no if ascending else "Спуск на ярус %d" % floor_no
	save_game()

func restore_contract(record: Dictionary) -> void:
	var kind = record.get("run_contract", -1)
	var progress = record.get("contract_progress", 0)
	run_contract = kind if kind is int and kind >= 0 and kind < Contracts.GOALS.size() else -1
	contract_progress = clampi(progress, 0, Contracts.GOALS[run_contract]) if run_contract >= 0 and progress is int else 0

func advance_contract(kind: int) -> void:
	if run_contract == kind:
		contract_progress = mini(contract_progress + 1, Contracts.GOALS[kind])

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
	if now < town_clock:
		return false
	var changed := false
	if not construction_queue.is_empty() or not production_queue.is_empty() or not town_job.is_empty() or not production.is_empty() or not artisan_tasks.is_empty():
		town_clock = now
	while not construction_queue.is_empty() and now >= construction_queue[0].end:
		var build: Dictionary = construction_queue.pop_front()
		complete_building(build.cell, build.kind, build.end)
		changed = true
	while not production_queue.is_empty() and now >= production_queue[0].end:
		production_queue.pop_front()
		crafted_blades += 1
		message = "Житель изготовил клинок"
		changed = true
	while not artisan_tasks.is_empty() and now >= artisan_tasks[0].end:
		var task: Dictionary = artisan_tasks.pop_front()
		match task.kind:
			"research": studied = true
			"potion": finished_potions += 2
			"seal": relic = Forge.create(rng)
			"scroll": enchant_scrolls += 1
			"plank": planks += 1
			"ingot": ingots += 1
			"cloak": craft_outputs.append(9)
			"helmet": craft_outputs.append(5)
		message = "Работа ремесленника завершена"
		changed = true
	var timber_interval := Balance.TIMBER_INTERVAL * 2 / 3 if building_level(0) == 2 else Balance.TIMBER_INTERVAL
	var quarry_interval := Balance.QUARRY_INTERVAL * 2 / 3 if building_level(1) == 2 else Balance.QUARRY_INTERVAL
	if production.has(0) and timber_at > 0 and now >= timber_at + timber_interval:
		var quantity := mini(180, floori((now - timber_at) / float(timber_interval)))
		wood += quantity
		timber_at = now - (now - timber_at) % timber_interval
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
	if production.has(1) and quarry_at > 0 and now >= quarry_at + quarry_interval:
		var quantity := mini(180, floori((now - quarry_at) / float(quarry_interval)))
		stone += quantity
		ore += quantity
		quarry_at = now - (now - quarry_at) % quarry_interval
		changed = true
	if changed:
		save_game()
	return changed

func free_perks() -> int:
	var spent := 0
	for rank in perks:
		spent += int(rank)
	return maxi(0, int(level) - 1 - spent - learned_talents.size())

func talent_bonus(key: String) -> int:
	return int(talent_totals.get(key, 0))

func talent_block(id: String) -> String:
	if not TalentTree.nodes().has(id) or learned_talents.has(id):
		return "Изучено"
	var node: Dictionary = TalentTree.nodes()[id]
	if level < node.level:
		return "Нужен уровень %d" % node.level
	var parents := PackedStringArray()
	for parent in node.parents:
		if not learned_talents.has(parent):
			parents.append(TalentTree.nodes()[parent].title)
	if not parents.is_empty():
		return "Сначала: " + ", ".join(parents)
	if free_perks() == 0:
		return "Нужно очко таланта"
	return ""

func learn_talent(id: String) -> bool:
	if not talent_block(id).is_empty():
		return false
	var old_hp: int = max_hp()
	var old_mana := max_mana()
	learned_talents[id] = true
	talent_totals = TalentTree.bonuses(learned_talents)
	hp += max_hp() - old_hp
	mana += max_mana() - old_mana
	if not base:
		update_seen()
	save_game()
	return true


func can_spend_perk(index: int) -> bool:
	if index < 0 or index >= perks.size() or free_perks() <= 0:
		return false
	if index == 3 or index == Balance.CLEAR_VISION_PERK:
		return perks[index] == 0
	if index == 8:
		return perks[8] == 0 and perks[3] > 0 and level >= 4
	return index < 3 or (perks[index] == 0 and perks[index - 3] >= (2 if index < 6 else 1))

func spend_perk(index: int):
	if not can_spend_perk(index):
		return
	perks[index] += 1
	if index == 1:
		hp = mini(max_hp(), hp + (3 if campaign_mode and perks[1] > 5 else 5))
	save_game()


func can_build_at(plot: Vector2i) -> bool:
	if plot.x < 2 or plot.x > 12 or plot.y < 3 or plot.y > 11 or absi(plot.x - 7) <= 1:
		return false
	for at in plots:
		if absi(at.x - plot.x) < 3 and absi(at.y - plot.y) < 3:
			return false
	for order in construction_queue:
		var at: Vector2i = order.cell
		if absi(at.x - plot.x) < 3 and absi(at.y - plot.y) < 3:
			return false
	return true

func build_plot(plot: Vector2i, kind: int, now := int(Time.get_unix_time_from_system())) -> bool:
	if not base:
		return false
	settle_town(now)
	if not can_build_at(plot) or kind < 0 or kind >= Balance.BUILD_NAMES.size() or plots.values().has(kind):
		return false
	if construction_queue.any(func(order): return order.kind == kind):
		return false
	if successful_returns < Settlement.FIRST_BUILD_RETURNS[kind]:
		message = "Требуется успешных вылазок: %d" % Settlement.FIRST_BUILD_RETURNS[kind]
		return false
	if wood < Balance.BUILD_WOOD[kind] or stone < Balance.BUILD_STONE[kind]:
		message = "Нужно %d дерева и %d камня" % [Balance.BUILD_WOOD[kind], Balance.BUILD_STONE[kind]]
		return false
	wood -= Balance.BUILD_WOOD[kind]
	stone -= Balance.BUILD_STONE[kind]
	var start := next_work_start(now)
	construction_queue.append({"cell": plot, "kind": kind, "start": start, "end": start + Balance.BUILD_SECONDS[kind]})
	message = "В очереди: " + Balance.BUILD_NAMES[kind]
	save_game()
	return true

func building_level(kind: int) -> int:
	return 2 if town_upgrades.get(kind, false) else 1

func building_upgrade_block(kind: int) -> String:
	if not base or not plots.values().has(kind) or kind < 0 or kind >= Settlement.UPGRADE_COSTS.size():
		return "Здание ещё не построено"
	if building_level(kind) == 2:
		return "Достигнут уровень II"
	var cost: Array = Settlement.UPGRADE_COSTS[kind]
	if successful_returns < cost[3]:
		return "Успешные вылазки: %d/%d" % [successful_returns, cost[3]]
	return material_block(cost[0], cost[1], cost[2])

func upgrade_building(kind: int, specialization := 0) -> bool:
	var reason := building_upgrade_block(kind)
	if not reason.is_empty():
		message = reason
		return false
	settle_town()
	var cost: Array = Settlement.UPGRADE_COSTS[kind]
	pay_materials(cost[0], cost[1], cost[2])
	town_upgrades[kind] = true
	if Settlement.SPECIALIZATIONS.has(kind):
		town_specializations[kind] = clampi(specialization, 0, 1)
	message = building_bonus_text(kind)
	save_game()
	return true

func building_bonus_text(kind: int, preview := 0) -> String:
	if Settlement.SPECIALIZATIONS.has(kind):
		var branch: int = town_specializations.get(kind, -1) if building_level(kind) == 2 else preview
		if branch in [0, 1]:
			return Settlement.SPECIALIZATIONS[kind][branch]
	return Settlement.LEVEL_TWO_BONUSES[kind]

func complete_building(plot: Vector2i, kind: int, completed_at: int) -> void:
	plots[plot] = kind
	if kind == 0:
		production[0] = true
		timber_at = completed_at
	elif kind == 1:
		production[1] = true
		quarry_at = completed_at
	elif kind == 4:
		workshop = true
	message = "Построено: " + Balance.BUILD_NAMES[kind]

func queue_recipe(now := int(Time.get_unix_time_from_system())) -> bool:
	if not base or not workshop:
		return false
	settle_town(now)
	var recipe: Dictionary = Balance.JOBS.sword
	var cost: Vector3i = recipe.cost
	if wood < cost.x or stone < cost.y or gold < cost.z:
		message = "Клинок: нужно %d дер., %d кам. и %d зол." % [cost.x, cost.y, cost.z]
		return false
	wood -= cost.x
	stone -= cost.y
	gold -= cost.z
	var start := next_work_start(now)
	production_queue.append({"start": start, "end": start + int(recipe.seconds)})
	message = "Клинок в очереди · %d" % production_queue.size()
	save_game()
	return true

func assign_resident(kind: int, now := int(Time.get_unix_time_from_system())) -> void:
	if not base or kind not in [0, 1] or not production.has(kind):
		return
	settle_town(now)
	if resident_assignment == kind:
		return
	resident_assignment = kind
	if kind == 0:
		timber_at = maxi(now, town_clock)
	else:
		quarry_at = maxi(now, town_clock)
	message = "Тарен назначен: " + Balance.BUILD_NAMES[kind]
	save_game()

func claim_recipe() -> bool:
	if not base or crafted_blades <= 0:
		return false
	if not can_take_item(Balance.Item.BLADE):
		message = "Освободите место для готового клинка"
		return false
	crafted_blades -= 1
	give_pack_item(Balance.Item.BLADE, Traits.create(rng))
	message = "Получен клинок рубежа"
	save_game()
	return true

func next_work_start(now: int) -> int:
	var start := maxi(now, town_clock)
	for queue in [construction_queue, production_queue, artisan_tasks]:
		if not queue.is_empty():
			start = maxi(start, int(queue.back().end))
	if not town_job.is_empty():
		start = maxi(start, int(town_job.end))
	return start

func material_block(timber: int, rock: int, coins: int, metal := 0) -> String:
	var missing := PackedStringArray()
	for entry in [[timber - wood, "дер."], [rock - stone, "кам."], [coins - gold, "зол."], [metal - ore, "руды"]]:
		if entry[0] > 0:
			missing.append("%d %s" % entry)
	return "" if missing.is_empty() else "Не хватает: " + ", ".join(missing)

func pay_materials(timber: int, rock: int, coins: int, metal := 0) -> bool:
	if wood < timber or stone < rock or gold < coins or ore < metal:
		message = "Недостаточно материалов"
		return false
	wood -= timber
	stone -= rock
	gold -= coins
	ore -= metal
	return true

func shop_stock() -> Array:
	var stock := Economy.BUY.keys()
	if campaign_mode:
		for item in Economy.CAMPAIGN_STOCK:
			if campaign_entry >= Economy.CAMPAIGN_STOCK[item][1]:
				stock.append(item)
	return stock

func stack_copies(item: int, first: int) -> Array:
	var result := []
	var count := 0
	for entry in pack_entries():
		if entry[0] == item and entry[1] == first:
			count = entry[2]
			break
	if count == 0:
		return result
	var wanted := pack_trait(item, first).duplicate()
	wanted.erase("uid")
	for copy in range(first, item_count(item)):
		var actual := pack_trait(item, copy).duplicate()
		actual.erase("uid")
		if wanted == actual:
			result.append(copy)
			if result.size() == count:
				break
	return result

func sale_batch_block(lines: Array) -> String:
	if lines.is_empty():
		return "Выберите вещи для продажи"
	for line in lines:
		var block := trade_block(line[0], 1, line[1])
		if not block.is_empty():
			return block
		if stack_copies(line[0], line[1]).size() != line[2]:
			return "Состав рюкзака изменился. Выберите вещи заново."
	return ""

func sell_stacks(lines: Array) -> bool:
	message = sale_batch_block(lines)
	if not message.is_empty():
		return false
	var copies := {}
	var total := 0
	var count := 0
	for line in lines:
		if not copies.has(line[0]):
			copies[line[0]] = []
		for copy in stack_copies(line[0], line[1]):
			if copy not in copies[line[0]]:
				copies[line[0]].append(copy)
				total += sale_price(line[0], copy)
				count += 1
	for item in copies:
		copies[item].sort()
		copies[item].reverse()
		for copy in copies[item]:
			selected_copy = copy
			take_pack_item(item)
	gold += total
	message = "Продано: %d шт. · +%d зол." % [count, total]
	save_game()
	return true

func upgrade_level_limit() -> int:
	return 3 + (campaign_entry - 1) / 20

func upgrade_level_cost(rank: int, seal := false) -> Vector2i:
	var starting := Vector2i(4, 3 if seal else 2)
	if not campaign_mode:
		return starting
	return starting + Vector2i(3, 1) * maxi(0, rank - 1)

func buy_price(item: int) -> int:
	return int(Economy.BUY.get(item, Economy.CAMPAIGN_STOCK.get(item, [0])[0] if campaign_mode else 0)) - int(item == Balance.Item.KNIFE and courier_home) - int(campaign_mode and item == Balance.Item.POTION)

func trade_block(item: int, action: int, copy := 0) -> String:
	if not base or item < 0 or item >= Balance.ITEM_NAMES.size() or action not in [0, 1, 2]:
		return "Торговля доступна в убежище"
	if action == 0:
		if item not in shop_stock():
			return "Мира не продаёт этот предмет"
		if not can_take_item(item):
			return "Рюкзак заполнен"
		return material_block(0, 0, buy_price(item))
	if copy < 0 or copy >= item_count(item):
		return "Предмета нет в рюкзаке. Проверьте экипировку и склад."
	if protected_item(item):
		return "Тип защищён. Снимите защиту для продажи или разбора."
	return ""

func trade(item: int, action: int, copy := 0) -> bool:
	message = trade_block(item, action, copy)
	if not message.is_empty():
		return false
	if action == 0:
		pay_materials(0, 0, buy_price(item))
		change_item_count(item, 1)
	else:
		var price := sale_price(item, copy)
		selected_copy = copy
		take_pack_item(item)
		if action == 1:
			gold += price
		else:
			ore += 2 if item >= 2 else 1
	message = "Сделка завершена"
	save_game()
	return true

func artisan_block(kind: String) -> String:
	if not workshop:
		return "Постройте мастерскую"
	if not Economy.ORDERS.has(kind):
		return "Неизвестный рецепт"
	if kind == "research":
		if studied:
			return "Рецепты уже изучены"
		if artisan_tasks.any(func(task): return task.kind == kind):
			return "Исследование уже в очереди"
	elif not studied:
		return "Сначала изучите рецепты в мастерской"
	if kind == "seal":
		if not relic_blueprint:
			return "Нужен чертёж хранителя"
		if not relic.is_empty() or artisan_tasks.any(func(task): return task.kind == kind):
			return "Печать уже создана или в очереди"
	if kind == "cloak" and planks < 2:
		return "Нужно 2 доски"
	if kind == "helmet" and ingots < 2:
		return "Нужно 2 слитка"
	var cost: Vector3i = Economy.ORDERS[kind].cost
	return material_block(cost.x, cost.y, cost.z, int(kind == "ingot"))

func artisan_duration(kind: String) -> int:
	var duration: int = int(Economy.ORDERS[kind].seconds)
	var speed := 0.75 if staff.has(2) else 1.0
	if building_level(4) == 2:
		var branch: int = town_specializations.get(4, -1)
		var recipe_branch := 0 if kind in ["potion", "scroll"] else 1
		speed = minf(speed, 0.75 if branch < 0 else (0.65 if branch == recipe_branch else 1.0))
	return maxi(1, ceili(duration * speed))

func queue_artisan(kind: String, now := int(Time.get_unix_time_from_system())) -> bool:
	if not base or not Economy.ORDERS.has(kind):
		return false
	settle_town(now)
	message = artisan_block(kind)
	if not message.is_empty():
		return false
	var recipe: Dictionary = Economy.ORDERS[kind]
	var cost: Vector3i = recipe.cost
	var timber_parts := 2 if kind == "cloak" else 0
	var metal_parts := 2 if kind == "helmet" else 0
	pay_materials(cost.x, cost.y, cost.z, int(kind == "ingot"))
	planks -= timber_parts
	ingots -= metal_parts
	var start := next_work_start(now)
	var duration := artisan_duration(kind)
	artisan_tasks.append({"kind": kind, "start": start, "end": start + duration})
	message = "Заказ добавлен в очередь"
	save_game()
	return true

func craft_insert(kind: int, combine := false) -> bool:
	if not base or not studied or not plots.values().has(3) or kind not in [0, 1]:
		return false
	if combine:
		if inserts[kind][0] < 2: return false
		inserts[kind][0] -= 2
		inserts[kind][1] += 1
	else:
		if not pay_materials(0, 1, 3, 1): return false
		inserts[kind][0] += 1
	message = "Вставка готова"
	save_game()
	return true

func claim_potion() -> bool:
	if not base or finished_potions <= 0 or not can_take_item(Balance.Item.POTION):
		return false
	finished_potions -= 1
	change_item_count(Balance.Item.POTION, 1)
	save_game()
	return true

func toggle_relic() -> void:
	if base and not relic.is_empty():
		relic.equipped = not relic.equipped
		save_game()

func cycle_auto_tidy() -> void:
	if base:
		auto_tidy = (auto_tidy + 1) % 3
		save_game()

func select_route(route: int) -> bool:
	if campaign_mode or not base or route < 0 or route >= World.ROUTES.size():
		return false
	if route == World.Route.ISLANDS and not frontier_cleared:
		message = "Победите хранителя Северной тропы"
		return false
	next_route = route
	message = "Маршрут: %s" % World.ROUTES[route]
	save_game()
	return true

func recruit_companion(kind: int) -> bool:
	if not base or companion == kind:
		return false
	if kind not in recruited and not unlock_companion(kind):
		return false
	companion = kind
	companion_active = true
	mana = max_mana()
	save_game()
	return true

func fox_unlocked_by_progress() -> bool:
	return frontier_cleared or (campaign_mode and campaign_entry > Campaign.BOSS_INTERVAL)

func unlock_companion(kind: int) -> bool:
	match kind:
		1:
			if egg <= 0: return false
			egg -= 1
		2:
			if not fox_unlocked_by_progress() or not pay_materials(3, 0, 8): return false
		3:
			if not studied or enchant_scrolls <= 0: return false
			enchant_scrolls -= 1
		_: return false
	recruited.append(kind)
	return true

func toggle_companion() -> void:
	if base and companion > 0:
		companion_active = not companion_active
		mana = max_mana()
		save_game()

func reincarnate() -> bool:
	if not base or level < World.REBIRTH_LEVEL:
		return false
	rebirths += 1
	level = 1
	xp = 0
	attributes.fill(0)
	perks.fill(0)
	learned_talents.clear()
	talent_totals.clear()
	quiet_turns = 0
	study_xp_remainder = 0
	mastery.fill(0)
	hp = max_hp()
	mana = max_mana()
	message = "Реинкарнация · постоянный бонус +3 HP"
	save_game()
	return true

func sale_price(item: int, copy := 0) -> int:
	var base_price: int = Economy.SELL[item] if item < Economy.SELL.size() else 6 + 2 * int(item == 12)
	var modifiers := pack_trait(item, copy)
	return base_price if modifiers.is_empty() else base_price + modifiers.rank + modifiers.temper

func worker_limit() -> int:
	return 1 + building_level(2)

func forge_temper_cost(rank: int, item := -1) -> int:
	var branch: int = town_specializations.get(3, -1)
	var style := 0 if Balance.ITEM_POWER.has(item) else 1
	var discount := building_level(3) == 2 and (branch < 0 or branch == style)
	return 3 + rank * 2 + (rank * rank if campaign_mode else 0) - 2 * int(discount)

func hire_worker(role: int, now := int(Time.get_unix_time_from_system())) -> bool:
	if not base or role not in [0, 1, 2] or not plots.values().has(2) or staff.has(role) or staff.size() >= worker_limit():
		return false
	if (role == 2 and not workshop) or (role < 2 and not production.has(role)):
		return false
	settle_town(now)
	if not pay_materials(2, 0, 12):
		return false
	staff[role] = true
	if role == 0 and resident_assignment != 0:
		timber_at = maxi(now, town_clock)
	if role == 1 and resident_assignment != 1:
		quarry_at = maxi(now, town_clock)
	message = "Нанят: " + Economy.ROLES[role]
	save_game()
	return true

func claim_craft(index := 0) -> bool:
	if not base or index < 0 or index >= craft_outputs.size() or not can_take_item(craft_outputs[index]):
		return false
	var item: int = craft_outputs.pop_at(index)
	give_pack_item(item, Traits.create(rng))
	message = "Получено: " + Balance.ITEM_NAMES[item]
	save_game()
	return true

func buy_material(kind: int) -> bool:
	if not base or kind not in [0, 1, 2] or not pay_materials(0, 0, Economy.MATERIAL_PRICES[kind]):
		return false
	match kind:
		0: wood += 3
		1: stone += 3
		2: ore += 2
	message = "Материалы доставлены на склад"
	save_game()
	return true

func companion_rank() -> int:
	return mini(5, 1 + floori(int(companion_xp.get(companion, 0)) / 4.0))

func companion_mode() -> int:
	return posmod(int(companion_modes.get(companion, 0)), 3)

func cycle_companion_mode() -> void:
	if base and companion > 0:
		companion_modes[companion] = (companion_mode() + 1) % 3
		save_game()

func companion_skill(target: Vector2i) -> bool:
	if base or not companion_active or companion <= 0 or companion_timer > 0:
		return false
	if companion_mode() == 2:
		if hp >= max_hp() and mana >= max_mana():
			return false
		hp = mini(max_hp(), hp + 2 + companion_rank())
		mana = mini(max_mana(), mana + 1)
		companion_timer = 5
		message = "Спутник помог восстановиться"
		turn()
		return true
	if companion_mode() == 1:
		companion_timer = 5
		ward_turns = maxi(ward_turns, 2 + int(companion_rank() >= 3))
		message = "Спутник прикрывает героя"
		turn()
		return true
	if not enemies.has(target) or not visible(target) or hero.distance_to(target) > 4:
		return false
	companion_timer = 5
	resolve_attack(target, 2 + companion_rank(), 1)
	return true
