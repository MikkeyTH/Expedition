extends RefCounted

const SHADE := Color("08090d")
const Depths = preload("res://systems/depths.gd")
const SAMPLES_PER_CELL := 6
var signature := []
var texture: ImageTexture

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
			var distance: float = game.hero.distance_to(cell)
			var alpha := 0.98
			if game.seen.has(cell):
				if game.visible(cell):
					alpha = lerpf(0.015 + depth_shade, 0.31 + depth_shade * 0.45, smoothstep(1.0, float(radius) + 0.5, distance))
				else:
					alpha = 0.59
			lights[y * width + x] = alpha
	var fog := Image.create(width * SAMPLES_PER_CELL, height * SAMPLES_PER_CELL, false, Image.FORMAT_RGBA8)
	var ink := SHADE
	for y in range(fog.get_height()):
		var fy := clampf((float(y) + 0.5) / SAMPLES_PER_CELL - 0.5, 0.0, height - 1.001)
		var row := floori(fy) * width
		var ty := smoothstep(0.0, 1.0, fy - floorf(fy))
		for x in range(fog.get_width()):
			var fx := clampf((float(x) + 0.5) / SAMPLES_PER_CELL - 0.5, 0.0, width - 1.001)
			var column := floori(fx)
			var tx := smoothstep(0.0, 1.0, fx - column)
			var top := lerpf(lights[row + column], lights[row + column + 1], tx)
			var bottom := lerpf(lights[row + width + column], lights[row + width + column + 1], tx)
			ink.a = lerpf(top, bottom, ty)
			fog.set_pixel(x, y, ink)
	fog.resize(fog.get_width() * 3, fog.get_height() * 3, Image.INTERPOLATE_CUBIC)
	if texture == null:
		texture = ImageTexture.create_from_image(fog)
	else:
		texture.update(fog)
