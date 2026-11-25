extends RefCounted

const FIGURES := [
	[
		".....hhhhh......",
		"....hhHHHhh.....",
		"...hhHHHHHhh....",
		"...hHfEfEfHh....",
		"....HfffffH.....",
		"....hfffffh.....",
		"...hhaaaaahh....",
		"..hhacccaahhh...",
		"..hfacccaaafh...",
		"..hfaaaaaaafh...",
		"...haaacaah.....",
		"....aaaaaa......",
		"....bbb.bb......",
		"...bbb..bbb.....",
	],
	[
		".....hhhhh......",
		"....hHHHHhh.....",
		"...hHHHHHHhh....",
		"...hHfEfEfHh....",
		"....HfffffH.....",
		"....hfffffh.....",
		"..hhhaaaaahhh...",
		"..hfacccaahfh...",
		"..hfacacaahfh...",
		"...haaaaaah.....",
		"...haaacaah.....",
		"...haaacaah.....",
		"...bbb.bbbb.....",
		"..bbbb.bbbbb....",
	],
	[
		"................",
		"................",
		"......hhh.......",
		"....hhHHHhh.....",
		"...hHHHHHHHh....",
		"..hHHHHHHHHHh...",
		"..hHEHHHEHHHh...",
		".hHHHHHHHHHHHh..",
		".hHHHHfHHHHHHh..",
		".hhhhHHHHHHhhh..",
		"..hhhhhhhhhhh...",
		"................",
		"................",
		"................",
	],
	[
		"..h.........h...",
		"..hh..hhh..hh...",
		"...hhhhhhhhhh...",
		"...hHfEfEfHh....",
		"...HHfffffHH....",
		"..hhhfffffhhh...",
		".hhhaaaaaaahhh..",
		".hfacccccccafh..",
		".hfaaaacaaaafh..",
		".hfaaaaaaaafh...",
		"..haaaaaaaah....",
		"...aaaaaaa......",
		"...bbbbb.bb.....",
		"..bbbb..bbbb....",
	],
	[
		".....hhhhh......",
		"....hHHHHhh.....",
		"....HHHHHHh.....",
		"....HfEfEfH.....",
		".....fffff......",
		".....hfffh......",
		"...hhaaaaahh....",
		"..hhacccaahhh...",
		"..hfacccaaafh...",
		"..hfaaaaaaafh...",
		"...haaacaah.....",
		"....aaaaaa......",
		"....bbb.bb......",
		"...bbb..bbb.....",
	],
]
const PALETTES := [
	{"h": "35482f", "H": "688749", "f": "a7aa65", "E": "f3dc78", "a": "53623e", "c": "85905d", "b": "382e2c"},
	{"h": "493653", "H": "8d6196", "f": "b18a8d", "E": "f3d9af", "a": "684975", "c": "bb91bc", "b": "382e2c"},
	{"h": "276758", "H": "64a58b", "f": "b6d6a2", "E": "e8edbb", "b": "382e2c"},
	{"h": "573131", "H": "b66046", "f": "d68d5e", "E": "fff0a1", "a": "8b423b", "c": "d28652", "b": "382e2c"},
	{"h": "493b3a", "H": "d2ab65", "f": "dfae7b", "E": "fff0c3", "a": "536875", "c": "8aa0a3", "b": "382e2c"},
]

static func build_sprites() -> Array[ImageTexture]:
	var sprites: Array[ImageTexture] = []
	for kind in range(FIGURES.size()):
		var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
		image.fill_rect(Rect2i(5, 28, 22, 3), Color("171b2255"))
		for row in range(FIGURES[kind].size()):
			var pixels: String = FIGURES[kind][row]
			for column in range(pixels.length()):
				var part := pixels[column]
				if part != ".":
					image.fill_rect(Rect2i(column * 2, row * 2 + 2, 2, 2), Color(PALETTES[kind][part]))
		if kind == 1:
			image.fill_rect(Rect2i(25, 9, 2, 19), Color("633f32"))
			image.fill_rect(Rect2i(24, 6, 4, 5), Color("d593e0"))
		if kind == 3:
			image.fill_rect(Rect2i(27, 12, 2, 18), Color("724439"))
			image.fill_rect(Rect2i(25, 10, 7, 9), Color("cfc7b7"))
		sprites.append(ImageTexture.create_from_image(image))
	return sprites
