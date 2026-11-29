extends RefCounted

const PATH := "user://last_gameplay_phase.txt"
const LIMIT := 12
var checkpoints: Array[String] = []
var enabled := OS.has_feature("android")
var previous := ""
var action := "Загрузка"

func begin_session() -> void:
	if enabled and FileAccess.file_exists(PATH):
		previous = FileAccess.get_file_as_string(PATH).strip_edges().left(2400)

func checkpoint(floor_no: int, phase: String) -> void:
	if not enabled:
		return
	checkpoints.append("%s UTC | Shadows Hero %s | этаж %d | %s | %s" % [
		Time.get_datetime_string_from_system(true, true),
		ProjectSettings.get_setting("application/config/version"), floor_no, action, phase])
	if checkpoints.size() > LIMIT:
		checkpoints.pop_front()
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string("\n".join(checkpoints))
		file.close()

func report() -> String:
	return previous if not previous.is_empty() else "Предыдущая сессия пока не записана."

static func combined_report(previous_session: String, exits: Array[String]) -> String:
	var heading := "Shadows Hero %s · диагностика" % ProjectSettings.get_setting("application/config/version")
	var device := "%s · %s %s · GPU %s" % [OS.get_model_name(), OS.get_name(), OS.get_version(),
		RenderingServer.get_video_adapter_name()]
	var graphics := "Рендерер: %s · API %s" % [RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_api_version()]
	var system_report := "\n".join(exits) if not exits.is_empty() else "Android не предоставил записи о завершении процесса."
	return "\n".join([heading, device, graphics, "", "Завершения процесса по данным Android:", system_report,
		"", "Последние события предыдущего запуска:", previous_session])
