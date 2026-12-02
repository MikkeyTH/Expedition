extends RefCounted

const Equipment = preload("res://systems/equipment.gd")
const Traits = preload("res://systems/item_traits.gd")

enum Source { FLOOR, CHEST, VAULT, ELITE, BOSS, HUNT }
const BASE_RARE_CHANCE := [7, 17, 33, 26, 100, 26]
const STANDARD_GEAR := [2, 3, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 20, 21, 23, 27, 29, 35, 36, 39, 52, 54, 56]
const RARE_GEAR := [4, 12, 14, 16, 18, 22, 24, 25, 26, 28, 30, 31, 32, 33, 34, 37, 38, 40, 53, 55, 57]
const BOSS_GEAR := [16, 18, 30, 31, 32, 53, 55, 57]
const EARLY_GEAR := [2, 3, 5, 6, 7, 8, 9, 10, 11, 15, 20, 35, 36]
const EARLY_SUPPLIES := [0, 1, 41, 46, 47, 49]
const FLOOR_SUPPLIES := [0, 1, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51]

static func rare_chance(depth: int, source: int) -> int:
	if source == Source.BOSS:
		return 100
	if depth <= 4:
		return 0
	var progression := clampi(depth - 1, 0, 29) + maxi(0, depth - 30) / 2
	return mini(92, (BASE_RARE_CHANCE[source] + progression) * mini(10, depth - 4) / 10)

static func roll_item(rng: RandomNumberGenerator, depth: int, source: int) -> int:
	if source == Source.BOSS:
		return BOSS_GEAR[rng.randi_range(0, BOSS_GEAR.size() - 1)]
	if depth <= 4:
		var early_pool := EARLY_SUPPLIES if source == Source.FLOOR and rng.randi_range(1, 100) <= 60 else EARLY_GEAR
		return early_pool[rng.randi_range(0, early_pool.size() - 1)]
	if source == Source.FLOOR and rng.randi_range(1, 100) <= 20:
		return FLOOR_SUPPLIES[rng.randi_range(0, FLOOR_SUPPLIES.size() - 1)]
	var pool := RARE_GEAR if rng.randi_range(1, 100) <= rare_chance(depth, source) else STANDARD_GEAR
	return pool[rng.randi_range(0, pool.size() - 1)]

static func roll_profile(rng: RandomNumberGenerator, item: int, depth: int, source: int, uid := "") -> Dictionary:
	if Equipment.is_supply(item):
		return {}
	var profile := Traits.create(rng, uid)
	if depth <= 4 and source != Source.BOSS:
		profile.rank = 1
		return profile
	profile.level = 1 + int(depth >= 10) + depth / 25
	if source in [Source.VAULT, Source.BOSS] and depth >= 20:
		profile.level += 1
	var rank_three_chance := clampi((depth - 10) / 2 + (15 if source in [Source.VAULT, Source.BOSS] else 0), 0, 80)
	if rng.randi_range(1, 100) <= rank_three_chance:
		profile.rank = 3
	elif depth >= 55:
		profile.rank = 2
	return profile
