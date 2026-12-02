extends RefCounted

const SHADE := Color("08090d")
const Depths = preload("res://systems/depths.gd")
const SAMPLES_PER_CELL := 6
const MOBILE_SAMPLES_PER_CELL := 8
var signature := []
var texture: ImageTexture
var mobile_mode := OS.has_feature("android")
var samples := PackedByteArray()
var x_columns := PackedInt32Array()
var x_weights := PackedFloat32Array()

func prepare_columns(width: int, density: int) -> void:
	if x_columns.size() == width * density:
		return
	x_columns.resize(width * density)
	x_weights.resize(x_columns.size())
	for x in range(x_columns.size()):
		var fraction := clampf((float(x) + 0.5) / density - 0.5, 0.0, width - 1.001)
		x_columns[x] = floori(fraction)
		x_weights[x] = smoothstep(0.0, 1.0, fraction - x_columns[x])

func update(game) -> void:
	# This cache is independent of camera pan and zoom.
	var radius: int = game.sight_radius()
	var current := [game.run_id, game.route_kind, game.floor_no, game.hero, radius, game.seen.hash(), game.doors.hash(), game.tiles.hash()]
	if texture != null and current == signature:
		return
	signature = current
	var depth_shade := Depths.ambient(game.floor_no) * 0.32 if game.route_kind == 0 else 0.0
	var width: int = game.W + 2
	var height: int = game.H + 2
	var lights := PackedFloat32Array()
	lights.resize(width * height)
	for y in range(height):
		for x in range(width):
			var cell := Vector2i(x - 1, y - 1)
			var alpha := 0.98
			if game.seen.has(cell):
				if game.visible(cell, radius):
					var distance: float = game.hero.distance_to(cell)
					alpha = lerpf(0.015 + depth_shade, 0.31 + depth_shade * 0.45, smoothstep(1.0, float(radius) + 0.5, distance))
				else:
					alpha = 0.59
			lights[y * width + x] = alpha
	var density := MOBILE_SAMPLES_PER_CELL if mobile_mode else SAMPLES_PER_CELL
	var image_width := width * density
	var image_height := height * density
	prepare_columns(width, density)
	if samples.size() != image_width * image_height * 4:
		samples.resize(image_width * image_height * 4)
		for index in range(0, samples.size(), 4):
			samples[index] = SHADE.r8
			samples[index + 1] = SHADE.g8
			samples[index + 2] = SHADE.b8
	for y in range(image_height):
		var fy := clampf((float(y) + 0.5) / density - 0.5, 0.0, height - 1.001)
		var row := floori(fy) * width
		var ty := smoothstep(0.0, 1.0, fy - floorf(fy))
		var pixel := y * image_width * 4 + 3
		for x in range(image_width):
			var column := x_columns[x]
			var a := lights[row + column]
			var b := lights[row + column + 1]
			var c := lights[row + width + column]
			var d := lights[row + width + column + 1]
			if a == b and a == c and a == d:
				samples[pixel] = 255 if a >= 0.97 else roundi(a * 255.0)
				pixel += 4
				continue
			var tx := x_weights[x]
			var alpha := lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)
			var unknown := lerpf(lerpf(float(a >= 0.97), float(b >= 0.97), tx), lerpf(float(c >= 0.97), float(d >= 0.97), tx), ty)
			alpha = lerpf(alpha, 1.0, smoothstep(0.0, 0.52, unknown))
			samples[pixel] = roundi(alpha * 255.0)
			pixel += 4
	var fog := Image.create_from_data(image_width, image_height, false, Image.FORMAT_RGBA8, samples)
	if not mobile_mode:
		fog.resize(image_width * 3, image_height * 3, Image.INTERPOLATE_CUBIC)
	if texture == null:
		texture = ImageTexture.create_from_image(fog)
	else:
		texture.update(fog)
