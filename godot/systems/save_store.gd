extends RefCounted

const VERSION := 2
const Balance = preload("res://systems/balance.gd")
const Dungeon = preload("res://systems/dungeon.gd")
const Depths = preload("res://systems/depths.gd")

static func read_raw(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var data = file.get_var()
	if not data is Dictionary:
		return {}
	return data

static func read_snapshot(path: String) -> Dictionary:
	return decode(read_raw(path))

static func decode(data: Dictionary) -> Dictionary:
	match data.get("version"):
		1: return migrate_v1(data)
		VERSION: return data
	return {}

static func migrate_v1(data: Dictionary) -> Dictionary:
	var run_id := "legacy-%s" % str(data.get("rng_state", 0))
	data["version"] = VERSION
	data["run_id"] = run_id
	migrate_floor(data, data.get("floor_no", 1), run_id)
	if data.get("saved_dungeon") is Dictionary and not data.saved_dungeon.is_empty():
		data.saved_dungeon["run_id"] = run_id
		migrate_floor(data.saved_dungeon, data.saved_dungeon.get("floor_no", 1), run_id)
	return data

static func migrate_floor(record: Dictionary, depth, run_id: String) -> void:
	if not depth is int:
		return
	if record.get("enemies") is Dictionary:
		for enemy in record.enemies.values():
			if enemy is Dictionary and enemy.get("id") is int:
				enemy["uid"] = Dungeon.enemy_uid(run_id, depth, enemy.id)
	if record.get("floors") is Dictionary:
		for number in record.floors:
			var floor_data = record.floors[number]
			if floor_data is Dictionary:
				migrate_floor(floor_data, number, run_id)

static func clear_slot(path: String) -> Error:
	var marker := {"version": VERSION, "deleted_hero": true}
	var result := write_snapshot(path, marker)
	if result != OK:
		return result
	# Replacing the primary blocks recovery of the removed hero or legacy save.
	if write_snapshot(path + ".bak", marker) != OK:
		DirAccess.remove_absolute(path + ".bak")
	return OK

static func write_snapshot(path: String, state: Dictionary) -> Error:
	return write_payload(path, var_to_bytes(state))

static func write_payload(path: String, payload: PackedByteArray) -> Error:
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	# FileAccess.get_var expects the serialized payload length first.
	file.store_32(payload.size())
	var stored := file.store_buffer(payload)
	file.flush()
	var result := file.get_error()
	if not stored and result == OK:
		result = ERR_CANT_CREATE
	file.close()
	return DirAccess.rename_absolute(temporary, path) if result == OK else result

static func valid_floor(record: Dictionary, require_terrain: bool) -> bool:
	for key in ["tiles", "seen", "enemies", "loot"]:
		if (require_terrain or record.has(key)) and not record.get(key) is Dictionary:
			return false
	if record.has("stairs") and (not record.stairs is Vector2i or not record.get("tiles", {}).has(record.stairs)):
		return false
	for pos in record.get("enemies", {}):
		var enemy = record.enemies[pos]
		if not pos is Vector2i or not record.get("tiles", {}).has(pos) or not enemy is Dictionary:
			return false
		for field in ["id", "kind", "hp", "damage"]:
			if not enemy.get(field) is int:
				return false
		if enemy.has("facing") and (not enemy.facing is Vector2i or enemy.facing == Vector2i.ZERO or enemy.facing.abs().x > 1 or enemy.facing.abs().y > 1):
			return false
		if enemy.has("last_seen") and (not enemy.last_seen is Vector2i or not record.get("tiles", {}).has(enemy.last_seen)):
			return false
		if enemy.has("shot_target") and (not enemy.shot_target is Vector2i or not record.get("tiles", {}).has(enemy.shot_target)):
			return false
		if enemy.has("species") and (not enemy.species is int or enemy.species < 0 or enemy.species >= Depths.species_count()):
			return false
		if enemy.kind not in [0, 1, 2, 3] or enemy.hp <= 0:
			return false
	for key in ["ground", "doors", "chests", "traps", "floors", "ground_traits", "tall_grass"]:
		if record.has(key) and not record[key] is Dictionary:
			return false
	for table in ["doors", "traps", "tall_grass"]:
		for pos in record.get(table, {}):
			if not pos is Vector2i or not record[table][pos] is bool:
				return false
			if table == "tall_grass" and not record.get("tiles", {}).has(pos):
				return false
	for pos in record.get("ground", {}):
		var stack = record.ground[pos]
		if not pos is Vector2i or not stack is Dictionary:
			return false
		for item in stack:
			if not item is int or item < 0 or item >= Balance.ITEM_NAMES.size() or not stack[item] is int or stack[item] <= 0:
				return false
	for pos in record.get("loot", {}):
		var drop = record.loot[pos]
		if not pos is Vector2i:
			return false
		if drop is int:
			if drop <= 0:
				return false
		elif not drop is Dictionary or not drop.get("kind") is int or drop.kind not in [0, 1, 2] or not drop.get("count") is int or drop.count <= 0:
			return false
	for pos in record.get("chests", {}):
		var chest = record.chests[pos]
		if not chest is Dictionary or not chest.get("gold") is int or not chest.get("item") is int or not chest.get("opened") is bool:
			return false
		if chest.gold < 0 or chest.item < 0 or chest.item >= Balance.ITEM_NAMES.size():
			return false
	for floor_id in record.get("floors", {}):
		var floor_data = record.floors[floor_id]
		if not floor_id is int or floor_id < 1 or not floor_data is Dictionary or floor_data.has("floors") or not valid_floor(floor_data, true):
			return false
	return true
