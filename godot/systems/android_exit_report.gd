extends RefCounted

const NativeStack = preload("res://systems/android_native_stack.gd")
const MAX_TRACE_BYTES := 1048576

const REASONS := {
	0: "Неизвестная причина", 1: "Приложение завершилось само", 2: "Сигнал ОС",
	3: "Нехватка памяти", 4: "Сбой Java", 5: "Нативный сбой",
	6: "Приложение не отвечает (ANR)", 7: "Ошибка запуска",
	8: "Изменение разрешений", 9: "Чрезмерное использование ресурсов",
	10: "Остановлено пользователем", 11: "Пользователь остановлен",
	12: "Зависимый процесс завершён", 13: "Другая причина",
	14: "Приложение заморожено ОС", 15: "Изменилось состояние пакета",
	16: "Обновление приложения",
}

static func format_exit(timestamp_ms: int, reason: int, status: int, rss_kib: int) -> String:
	var date := Time.get_datetime_string_from_unix_time(timestamp_ms / 1000, true)
	return "%s UTC · %s [%d] · статус %d · RSS %d МиБ" % [
		date, REASONS.get(reason, "Причина не распознана"), reason, status, rss_kib / 1024]

static func collect() -> Array[String]:
	var entries: Array[String] = []
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return entries
	var android_version = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if android_version == null:
		return entries
	var sdk := int(android_version.SDK_INT)
	if sdk < 30:
		return entries
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity == null:
		return entries
	var manager = activity.getSystemService("activity")
	if manager == null:
		return entries
	# Android exposes this app's own exit history without extra permissions.
	var history = manager.getHistoricalProcessExitReasons(activity.getPackageName(), 0, 5)
	if history == null:
		return entries
	var iterator = history.iterator()
	if iterator == null:
		return entries
	var native_seen := false
	for _index in 5:
		if not iterator.hasNext():
			break
		var exit_info = iterator.next()
		if exit_info == null:
			continue
		var reason := int(exit_info.getReason())
		entries.append(format_exit(int(exit_info.getTimestamp()), reason,
			int(exit_info.getStatus()), int(exit_info.getRss())))
		if reason == 5 and not native_seen and sdk >= 33:
			native_seen = true
			var stream = exit_info.getTraceInputStream()
			if stream == null:
				entries.append("Android не сохранил стек этого нативного сбоя.")
				continue
			var bytes = stream.readNBytes(MAX_TRACE_BYTES)
			stream.close()
			var stack: Array[String] = NativeStack.frames(bytes) if bytes is PackedByteArray else []
			entries.append_array(stack if not stack.is_empty() else ["Стек нативного сбоя недоступен."])
	return entries
