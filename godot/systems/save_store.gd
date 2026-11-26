extends RefCounted

const VERSION := 2
const Dungeon = preload("res://systems/dungeon.gd")

static func read_snapshot(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var data = file.get_var()
	if not data is Dictionary:
		return {}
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

static func write_snapshot(path: String, state: Dictionary) -> Error:
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_var(state)
	file.flush()
	var result := file.get_error()
	file.close()
	return DirAccess.rename_absolute(temporary, path) if result == OK else result
