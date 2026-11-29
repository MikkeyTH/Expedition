extends RefCounted

const PATH := "user://last_gameplay_phase.txt"
var enabled := OS.has_feature("android")
var previous := ""
var action := "Загрузка"

func begin_session() -> void:
	if enabled and FileAccess.file_exists(PATH):
		previous = FileAccess.get_file_as_string(PATH).strip_edges().left(300)

func checkpoint(floor_no: int, phase: String) -> void:
	if not enabled:
		return
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string("Shadows Hero %s | этаж %d | %s | %s" % [
			ProjectSettings.get_setting("application/config/version"), floor_no, action, phase])
		file.close()

func report() -> String:
	return previous if not previous.is_empty() else "Предыдущая сессия пока не записана."
