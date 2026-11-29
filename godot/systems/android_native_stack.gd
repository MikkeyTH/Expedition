extends RefCounted

# Android debuggerd tombstone.proto. Extract the crashing thread only.
static func frames(data: PackedByteArray) -> Array[String]:
	var report: Array[String] = []
	var tombstone := fields(data, [6, 16])
	var thread_ids: Array = tombstone.get(6, [])
	if thread_ids.is_empty():
		return report
	var crashing_id: int = thread_ids[0]
	for record in tombstone.get(16, []):
		var pair := fields(record, [1, 2])
		if pair.get(1, []) != [crashing_id] or pair.get(2, []).is_empty():
			continue
		var thread := fields(pair[2][0], [2, 4])
		var name: String = string_field(thread, 2)
		if not name.is_empty():
			report.append("Поток: " + name)
		var frame_records: Array = thread.get(4, [])
		for index in mini(frame_records.size(), 12):
			var frame := fields(frame_records[index], [1, 4, 6, 8])
			var pc: int = frame.get(1, [0])[0]
			var library := string_field(frame, 6).get_file()
			var symbol := string_field(frame, 4)
			var build_id := string_field(frame, 8)
			var address := "#%02d pc %x %s" % [index, pc, library]
			if not symbol.is_empty():
				address += " · " + symbol
			if not build_id.is_empty():
				address += " · Build ID " + build_id
			report.append(address)
		break
	return report

static func string_field(record: Dictionary, field: int) -> String:
	var values: Array = record.get(field, [])
	if values.is_empty() or not values[0] is PackedByteArray:
		return ""
	return values[0].slice(0, 180).get_string_from_utf8().strip_edges().replace("\n", " ").replace("\r", " ")

static func fields(data: PackedByteArray, selected: Array) -> Dictionary:
	var result := {}
	var position := 0
	while position < data.size():
		var tag := varint(data, position)
		if tag[1] < 0 or tag[0] <= 0:
			break
		position = tag[1]
		var number := tag[0] >> 3
		var value
		match tag[0] & 7:
			0:
				var integer := varint(data, position)
				if integer[1] < 0:
					break
				value = integer[0]
				position = integer[1]
			1:
				position += 8
			2:
				var length := varint(data, position)
				if length[1] < 0 or length[0] < 0 or length[0] > data.size() - length[1]:
					break
				position = length[1] + length[0]
				if number in selected:
					value = data.slice(length[1], position)
			5:
				position += 4
			_:
				break
		if value != null and number in selected:
			if not result.has(number):
				result[number] = []
			result[number].append(value)
	return result

static func varint(data: PackedByteArray, offset: int) -> Array[int]:
	# The selected integers are thread IDs, locations and file-relative offsets.
	var value := 0
	for index in range(10):
		if offset + index >= data.size():
			break
		var byte := data[offset + index]
		value |= (byte & 0x7f) << (index * 7)
		if byte < 0x80:
			return [value, offset + index + 1]
	return [0, -1]
