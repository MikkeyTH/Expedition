extends RefCounted

var language := "ru"
var catalog := {}
var dynamic := []
var cache := {}

func _init() -> void:
	for line in FileAccess.get_file_as_string("res://systems/english.txt").split("\n", false):
		var pair := line.split("|", false, 1)
		if pair.size() != 2:
			continue
		catalog[pair[0]] = pair[1]
		if "%d" in pair[0] and "%s" not in pair[0]:
			var pattern := RegEx.new()
			var escaped := ""
			for character in pair[0]:
				escaped += ("\\" if character in "\\.^$|()[]{}*+?" else "") + character
			if pattern.compile("^" + escaped.replace("%d", "(-?[0-9]+)") + "$") == OK:
				dynamic.append([pattern, pair[1]])

func text(value: String) -> String:
	if language != "en":
		return value
	if catalog.has(value):
		return catalog[value]
	if cache.has(value):
		return cache[value]
	var result := translate_dynamic(value)
	if cache.size() >= 512:
		cache.clear()
	cache[value] = result
	return result

func translate_dynamic(value: String) -> String:
	for entry in dynamic:
		var result: RegExMatch = entry[0].search(value)
		if result:
			var translated: String = entry[1]
			for index in range(1, result.get_group_count() + 1):
				var at := translated.find("%d")
				if at >= 0:
					translated = translated.substr(0, at) + result.get_string(index) + translated.substr(at + 2)
			return translated
	var separator := value.find(": ")
	if separator >= 0:
		var prefix := value.left(separator + 2)
		if catalog.has(prefix):
			var tail := value.substr(separator + 2)
			return catalog[prefix] + catalog.get(tail, tail)
	return value
