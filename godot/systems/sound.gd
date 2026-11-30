extends RefCounted

const VOICES := {
	"bell": preload("res://audio/bell.ogg"),
	"arrow": preload("res://audio/arrow.ogg"),
	"bottle": preload("res://audio/bottle.ogg"),
	"crossbow": preload("res://audio/crossbow.ogg"),
	"dodge": preload("res://audio/dodge.ogg"),
	"grass": preload("res://audio/grass.ogg"),
	"impact": preload("res://audio/impact.ogg"),
	"loot": preload("res://audio/loot.ogg"),
	"potion": preload("res://audio/potion.ogg"),
	"spell": preload("res://audio/spell.ogg"),
	"stone": preload("res://audio/stone.ogg"),
	"strike": preload("res://audio/strike.ogg"),
	"transition": preload("res://audio/transition.ogg"),
}

const DUNGEON_MUSIC = preload("res://audio/dungeon.ogg")

static func dungeon_music() -> AudioStreamOggVorbis:
	var music := DUNGEON_MUSIC.duplicate() as AudioStreamOggVorbis
	music.loop = true
	return music
