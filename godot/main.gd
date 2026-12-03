extends Node2D

const Controls = preload("res://systems/controls.gd")
const Balance = preload("res://systems/balance.gd")
const Model = preload("res://expedition_model.gd")
const TOWN_ART = preload("res://art/town_48.png")
const STEALTH = preload("res://systems/stealth.gd")
const GRASS_ART = preload("res://art/tall_grass_48.png")
const CRYPT_ART = preload("res://art/crypt_48.png")
const CAMPAIGN_BOSS_ART = preload("res://art/campaign_bosses_64.png")
const Particles = preload("res://systems/particles.gd")
var particles := Particles.new()
var particle_floor := []
var next_status_particles := 0.0
const DUNGEON_DETAILS = preload("res://art/dungeon_details_48.png")
const DUNGEON_PROPS = preload("res://art/dungeon_props_48.png")
const DungeonDecor = preload("res://systems/dungeon_decor.gd")
const TalentTree = preload("res://systems/talent_tree.gd")
const TALENT_ICONS = preload("res://art/talent_icons.png")
const STAT_SUMMARY := Rect2(49, 154, 174, 37)
const LEGACY_BRANCHES := [0, 3, 2, 5, 3, 2, 7, 7, 5]
const LEGACY_PARENTS := {4: 1, 5: 2, 6: 3, 8: 3}
const TALENT_EFFECT_ICONS := {
	"melee": 0, "crit": 1, "crit_power": 1, "ranged": 1, "reach": 1, "guard": 2, "brace": 2, "low_guard": 2, "ward": 2,
	"hp": 3, "regen": 3, "potion": 3, "kill_heal": 3, "leech": 4, "leech_power": 4, "finish": 4, "surprise": 4,
	"mana": 5, "magic": 5, "kill_mana": 5, "freeze": 5, "ward_time": 5, "speed": 6, "cooldown": 6, "dodge": 6,
	"gold": 7, "xp": 7, "sight": 7, "trap_guard": 7
}
const LANTERN_CAVE_ART = preload("res://art/lantern_caves_48.png")
const DUNGEON_BIOME_ART = preload("res://art/dungeon_biomes_48.png")
const DUNGEON_BIOMES := ["Мшистые своды", "Подземные воды", "Старая шахта", "Грибные сады", "Мозаичный храм", "Пепельные склепы", "Расколотый базальт", "Ледяные гроты", "Кирпичные руины", "Хрустальная жила", "Корневые пещеры", "Мраморные дворы"]
const DungeonLighting = preload("res://systems/dungeon_lighting.gd")
var dungeon_lighting := DungeonLighting.new()
const Contracts = preload("res://systems/contracts.gd")
const FirstDescent = preload("res://systems/first_descent.gd")
const Hunts = preload("res://systems/hunts.gd")
const Encounters = preload("res://systems/encounters.gd")
const Depths = preload("res://systems/depths.gd")
const ITEM_ART = preload("res://art/retro_items_48.png")
const REN_ART = preload("res://art/ren_48.png")
const POTION_ART = preload("res://art/potions_48.png")
const ITEM_DETAILS_ART = preload("res://art/item_details_48.png")
const ICON_ORE := 119
const ICON_INGOT := 123
const ICON_PLANK := 124
const ICON_RECIPE_BOOK := 125
const ICON_RUNE_II := 126
const ICON_GEM_II := 127
const BENCH_CARDS := [
	[["Рецепты", ICON_RECIPE_BOOK], ["Лечебное зелье", 0], ["Печать", 116], ["Свиток чар", 112], ["Руна I", 121], ["Камень I", 122], ["Руна II", ICON_RUNE_II], ["Камень II", ICON_GEM_II]],
	[["Доска", ICON_PLANK], ["Слиток", ICON_INGOT], ["Плащ тени", 9], ["Шлем дозора", 5]],
]
const BENCH_MATERIALS := [["Дерево", 117], ["Камень", 118], ["Золото", 115], ["Руда", ICON_ORE], ["Доски", ICON_PLANK], ["Слитки", ICON_INGOT], ["Руны I", 121], ["Камни I", 122]]
var bench_selection := [0, 0]
const ARTISAN_RECIPES := ["research", "potion", "seal", "scroll"]
const WEAPON_ART = preload("res://art/weapons_48.png")
const WEAPON_SPRITES := [1, 2, 4, 13, 14, 15, 16, 33, 34, 52, 53, 54, 55, 56, 57, 113, 114]
const WEAPON_GRIPS := [
	Vector2(13, 36), Vector2(14, 35), Vector2(13, 36), Vector2(15, 35), Vector2(16, 34),
	Vector2(14, 35), Vector2(13, 35), Vector2(16, 34), Vector2(16, 34), Vector2(32, 25),
	Vector2(32, 25), Vector2(18, 30), Vector2(18, 30), Vector2(17, 33), Vector2(17, 33),
	Vector2(24, 26), Vector2(18, 33),
]
# Hand centers in native atlas pixels, indexed by pose and class.
const HERO_GRIPS := [
	[33, 28, 33, 28, 31, 28, 34, 28, 33, 28, 33, 28],
	[33, 28, 32, 28, 31, 28, 33, 28, 32, 28, 32, 28],
	[33, 27, 32, 27, 31, 27, 33, 27, 32, 27, 32, 27],
	[33, 26, 33, 26, 31, 26, 34, 26, 33, 26, 33, 26],
	[33, 27, 33, 27, 31, 27, 34, 27, 33, 27, 33, 27],
	[33, 28, 33, 28, 32, 28, 34, 28, 33, 28, 33, 28],
	[33, 27, 33, 27, 31, 27, 34, 27, 33, 27, 33, 27],
	[33, 26, 33, 26, 31, 26, 34, 26, 33, 26, 33, 26],
	[33, 27, 32, 27, 31, 27, 33, 27, 32, 27, 32, 27],
	[33, 28, 32, 28, 30, 28, 33, 28, 32, 28, 32, 28],
	[32, 28, 32, 28, 30, 28, 32, 28, 31, 28, 32, 28],
	[33, 28, 32, 28, 30, 28, 33, 28, 32, 28, 32, 28],
	[33, 27, 33, 27, 32, 27, 34, 27, 33, 27, 33, 27],
	[34, 27, 34, 27, 33, 27, 35, 27, 34, 27, 34, 27],
	[34, 27, 35, 27, 34, 27, 36, 27, 35, 27, 35, 27],
	[34, 28, 34, 28, 32, 28, 35, 28, 34, 28, 34, 28],
	[33, 28, 33, 28, 32, 28, 34, 28, 33, 28, 33, 28],
	[32, 28, 32, 28, 30, 28, 32, 28, 31, 28, 32, 28],
	[33, 28, 32, 28, 30, 28, 33, 28, 32, 28, 32, 28],
	[33, 28, 32, 28, 31, 28, 33, 28, 32, 28, 32, 28],
	[33, 28, 33, 28, 31, 28, 34, 28, 33, 28, 33, 28],
	[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
]
const HERO_KNUCKLES = preload("res://art/wardrobe_grip_48.png")
const HERO_CAPE_BACK = preload("res://art/wardrobe_cape_back_48.png")
const HERO_HOOD = preload("res://art/wardrobe_hood_48.png")
const WORN_PALETTE := {
	3: Color("c9d6e0"),
	5: Color("b8d5ed"), 17: Color("89b273"), 18: Color("eab478"),
	6: Color("cc9c70"), 19: Color("b35c65"), 20: Color("eadbc1"),
	35: Color("9abb76"), 37: Color("b3c6d9"),
	7: Color("a6bde2"), 21: Color("73d8a9"), 22: Color("d3dde6"), 36: Color("9eaf64"),
	8: Color("c99874"), 23: Color("7bac74"), 24: Color("ab7965"), 38: Color("90b7cf"),
	9: Color("a78ad8"), 25: Color("ec7776"), 26: Color("8ed4df"),
	10: Color("f5db9a"), 27: Color("fbb352"), 28: Color("a28bda"), 39: Color("c5eeff"),
	11: Color("da945d"), 29: Color("76d298"), 30: Color("f4d369"), 40: Color("abecff"),
	12: Color("b8a2f6"), 31: Color("f3bb76"), 32: Color("a0e266"),
}
const MATERIAL_ART = preload("res://art/ashen_materials_96.png")
const WARDROBE_LAYER_NAMES := ["mail", "helmet", "gloves", "greaves", "boots", "cloak", "pendant", "ring_left", "ring_right", "talisman"]
var wardrobe_layers: Dictionary = {}
const RETRO_HEROES = preload("res://art/retro_heroes_48.png")
const RETRO_CAST = preload("res://art/retro_cast_48.png")
const CAVE_MOUSE = preload("res://art/cave_mouse_48.png")
const BANDITS_ART = preload("res://art/bandits_48.png")
const CARTOGRAPHER_CAST := 40
const RETRO_ENEMIES = preload("res://art/retro_enemies_48.png")
const RETRO_ROOMS = preload("res://art/retro_rooms_48.png")
const WALK_FRAMES := 8
const PIXEL_A = preload("res://art/dungeon_pixel_a.png")
const WORLD_ART = preload("res://art/shadows_world_48.png")
const DUSK_ART = preload("res://art/shadows_dusk.png")
const ART_TILE := 48
const ATLAS = preload("res://art/expedition_atlas.png")
const SOFT_LIGHT = preload("res://art/soft_light.png")
const LANDSCAPE_SIZE := Vector2i(1008, 560)
const PORTRAIT_SIZE := Vector2i(560, 1008)
const BELL_ART = preload("res://art/resonance_bell_48.png")
const GameSound = preload("res://systems/sound.gd")
const TILE := 32
const MAP_ORIGIN := Vector2i(0, 89)
var safe_insets := Vector4.ZERO
var safe_area_elapsed := 0.0
const MERCHANT_BOUNDS := Rect2(392, 315, 46, 46)
const TOWN_OFFSET := Vector2(248, -4)
const OLD_TOWN_ORIGIN := Vector2i(16, 64)
const HUD_BUTTON_SIZE := Vector2(68, 68)
const HUD_FOOTER := 97
const HUD_INK := Color("10141b")
const MAP_SIZE := Vector2i(15, 13)
const DIRECTIONS := [
	Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN,
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
]
const GATE := Vector2i(7, 5)
const FORGE := Vector2i(11, 7)
const WORKSHOP := Vector2i(11, 12)
const QUARRY := Vector2i(7, 11)
const TOWN_START := Vector2i(7, 7)
@export var campaign_enabled := true
var game := Model.new()
const Campaign = preload("res://systems/campaign.gd")
const HOME_GATE := Vector2i(7, 4)
const HOME_BED := Vector2i(5, 8)
const HOME_ROOM := Rect2i(3, 4, 9, 7)
const HOME_ART = preload("res://art/cave_home_48.png")
var home_focus := Vector2i(-1, -1)
const HOME_STATION_ICONS = preload("res://art/home_station_icons.png")
const HOME_SERVICES := {
	Vector2i(7, 6): ["Торговец Мира", "Покупка и продажа предметов", 0, 0],
	Vector2i(10, 6): ["Верстак", "Зелья, руны, материалы и броня", 1, 1],
	Vector2i(4, 6): ["Кузница печати", "Печать хранителя и её гнёзда", 2, 2],
	Vector2i(7, 9): ["Спутники", "Приручение и режим боя", 3, 3],
	Vector2i(10, 9): ["Склад", "Хранение вещей между вылазками", -2, 4],
	Vector2i(4, 9): ["Развитие", "Дерево талантов и характеристики", -3, 5],
}
const HOME_REBIRTH := Vector2i(5, 6)
const HOME_REBIRTH_ENTRY := ["Алтарь возрождения", "Реинкарнация героя", 5, 6]
const HOME_BACK := Rect2(360, 157, 105, 34)
const HOME_BENCH_SWITCH := Rect2(340, 458, 125, 35)
const HOME_RELIC_TO_BENCH := Rect2(55, 350, 399, 51)
const HOME_TRADE_SUPPLIES := Rect2(221, 193, 137, 27)
const HOME_SUPPLY_NAMES := ["Дерево ×3", "Камень ×3", "Руда ×2"]
const HOME_SUPPLY_ICONS := [117, 118, ICON_ORE]
const HOME_REBIRTH_ACTION := Rect2(61, 390, 390, 51)
const HOME_COMPANION_ACTIONS := [4, 5, 6, 7, 10]


func configure_campaign(model) -> void:
	model.campaign_mode = campaign_enabled
	model.inspect_chests = true
	model.prepare_campaign_home()

var town_hero := TOWN_START
var town_seconds := 0.0
var route: Array[Vector2i] = []
const STEP_TIME := 0.175
var step_duration := STEP_TIME
const MAP_HERO_SIZE := 37.0
var step_started := -1.0
var step_foot := 0
const Bestiary = preload("res://systems/bestiary.gd")
var next_step := 0.0

var hero_display := Vector2.ZERO
var hero_facing := 1
var slide_from := Vector2.ZERO
var slide_to := Vector2.ZERO
var sliding := false
var boss_victory_at := -10.0
var boss_victory_name := ""
var boss_victory_floor := -1
var boss_victory_run := ""
var observed_level := -1
var level_notice_until := 0.0
var dungeon_scale := 1.5
var town_scale := 1.0
var town_pan := Vector2.ZERO
var touches := {}
var pinch_span := 0.0
var pinch_scale := 1.5
var pinching := false
var route_paused := false
var chest_open := false
var chest_swap := false
var chest_page := 0
var previous_crash_report := ""
var diagnostic_copied := false
const DIAGNOSTIC_BUTTON := Rect2(48, 437, 416, 41)
var destination := Vector2i(-1, -1)
enum InventoryPage { PACK, DEVELOPMENT }
enum GearMark { EMPTY = -1, BOW = -2, STAFF = -3, SEAL = -4 }
const GEAR_NAMES := ["Оружие", "", "Нагрудник", "Голова", "Перчатки", "Поножи", "Обувь", "Плащ", "Ожерелье", "Кольцо I", "Кольцо II", "Артефакт I", "Артефакт II"]
const INVENTORY_PANEL := Rect2(28, 94, 456, 522)
const INVENTORY_CLOSE := Rect2(428, 103, 44, 42)
const PACK_FILTER := Rect2(216, 365, 109, 28)
const PACK_SORT := Rect2(330, 365, 64, 28)
const PACK_STORE := Rect2(399, 365, 65, 28)
const PACK_SCROLL := Rect2(46, 580, 418, 29)
const VISIBLE_GEAR := [0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
const GEAR_REMOVE := Rect2(349, 538, 115, 36)
var inventory_page := InventoryPage.PACK
var gear_focus := 0
var gear_selected := false
var camera_cell := Vector2.ZERO
var camera_panned := false
var pointer_start := Vector2.ZERO
var camera_start := Vector2.ZERO
var dragging := false
var pointer_down := false
var inventory_open := false
var chosen_item := 0
var chosen_copy := 0
var throw_copy := 0
var upgrade_tab := false
var quickbar_edit := false
var compare_open := false
var weapon_inspect := false
const WEAPON_BACK := Rect2(47, 108, 136, 44)
const WEAPON_PRIMARY := Rect2(47, 546, 180, 54)
const WEAPON_COMPARE := Rect2(239, 546, 225, 54)
const COMPARE := Rect2(319, 491, 145, 38)
const Traits = preload("res://systems/item_traits.gd")
var pack_filter := 0
var pack_sort := false
var storage_tab := false
const Equipment = preload("res://systems/equipment.gd")
var throw_item := -1
const WAREHOUSE_ART = preload("res://art/warehouse.png")
const TITLE_FONT = preload("res://art/fonts/RuslanDisplay.ttf")
const font = preload("res://art/fonts/OpenSans-Regular.ttf")
var buttons := {}
const NO_PLOT := Vector2i(-1, -1)
var selected := NO_PLOT
var build_mode := false
var build_choice := 0
const BUILT_PANEL := Rect2(24, 68, 464, 229)
const BUILD_BRANCH := Rect2(39, 246, 435, 38)
var building_branch := 0
const BUILD_UPGRADE := Rect2(295, 193, 179, 44)
const BUILD_PANEL := Rect2(24, 68, 464, 341)
const BUILD_CONFIRM := Rect2(346, 351, 128, 46)
const BUILD_INFO := [
	"Регулярно приносит дерево для построек и ремесла.",
	"Добывает камень и руду для стройки и улучшений.",
	"Даёт рабочим жильё и открывает улучшения.",
	"Улучшает оружие и открывает перековку вещей.",
	"Открывает рецепты, исследования и очередь ремесла.",
	"Хранит вещи отдельно от рюкзака.",
]
const BUILD_ACTION := ["Работает сам", "Работает сам", "Открыть ремесло", "Улучшить оружие", "Сделать клинок", "Открыть склад"]
var main_menu := true
var from_menu := false
var bell_at := -10.0
var bell_cell := Vector2i.ZERO
var bell_floor := -1
var bell_run := ""
var clock := 0.0
const CLOUD_GROW_TIME := 0.49
const CLOUD_FADE_TIME := 0.86
var door_vfx_floor := []
var previous_doors := {}
var door_close_at := {}
var render_state_dirty := true
var render_sight := {}
var render_sight_radius := 0
var render_theme := -1
var cloud_coverage := {}
var cloud_coverage_dirty := true
var cloud_vfx := {}
var cloud_floor := []

var impact_at := Vector2i.ZERO
var impact_time := -1.0
var impact_color := Color.WHITE
var class_potion_tick := -1
var class_potion_at := -10.0
var class_brace_tick := -1
var class_brace_at := -10.0
var enemy_motion := {}
var enemy_gait := {}
var enemy_last := {}
var effects: Array[Dictionary] = []
var effects_until := 0.0
var class_preview := -1
var class_page := 0
var ability_open := false
var shop_page := 0
var trade_drafts := [[], []]
var sale_basket: Array = []
var trade_pages := [0, 0]
var shop_item := 0
var shop_copy := 0
var merchant_page := 0
const MERCHANT_PAGE_SIZE := 14
const MERCHANT_PREV := Rect2(351, 206, 42, 23)
const MERCHANT_NEXT := Rect2(418, 206, 42, 23)
const STORAGE_PAGE_SIZE := 16
const STORAGE_BACK := Rect2(47, 147, 183, 43)
const STORAGE_ACTION := Rect2(48, 545, 416, 44)
var storage_pages := [0, 0]
var storage_selection := Vector3i(-1, -1, -1)
var storage_pressed := Vector3i(-1, -1, -1)
var storage_press_at := Vector2.ZERO
var storage_pointer := Vector2.ZERO
var storage_dragging := false
var storage_feedback := ""
var ascend_pending := false
var gate_open := false
var shop_socket := 0
var confirm_rebirth := false
var bestiary_open := false
var encounter_open := -1
var bestiary_entry := -1
var bestiary_page := 0
var attack_target = null
var last_attack_target = null
var confirm_new_run := false
const ClassTalents = preload("res://systems/class_talents.gd")
const Settlement = preload("res://systems/settlement.gd")
const Economy = preload("res://systems/economy.gd")
const World = preload("res://systems/world.gd")
const Forge = preload("res://systems/forge.gd")
var pending_ability := -1
var ability_notice := ""
var attribute_tab := false
var stats_summary_open := false
var redraw_elapsed := 0.0
var audio_muted := false
var sfx: AudioStreamPlayer
var voice_players: Dictionary = {}
var music: AudioStreamPlayer
var sounds := {}
var audio_level := 2
const Localizer = preload("res://systems/localizer.gd")
var locale := Localizer.new()
var frame_limit := 60
var settings_open := false
const MENU_SETTINGS := Rect2(96, 510, 320, 44)
const MENU_DIAGNOSTIC := Rect2(96, 560, 320, 44)
const SETTING_LANGUAGE := [Rect2(48, 225, 198, 53), Rect2(266, 225, 198, 53)]
const SETTING_FPS := [Rect2(48, 340, 198, 53), Rect2(266, 340, 198, 53)]
var previous_sound_notice := ""
const Progression = preload("res://systems/progression.gd")
var choosing := false
const SaveStore = preload("res://systems/save_store.gd")
const Specializations = preload("res://systems/specializations.gd")
const HERO_SLOTS := 3
const OVERLAY_BACK := Rect2(35, 112, 66, 38)
const SUBCLASS_BUTTON := Rect2(365, 154, 101, 37)
const SUBCLASS_CONFIRM := Rect2(100, 510, 312, 54)
var active_slot := 0
var primary_save_path := ""
var creating_slot := -1
var managed_slot := -1
var replacing_hero := false
var confirm_slot_delete := false
const SLOT_REPLACE := Rect2(53, 348, 406, 52)
const SLOT_DELETE := Rect2(53, 419, 406, 52)
var slots_open := false
var new_game_slots := false
var slot_cards: Array[Dictionary] = []
var subclass_open := false
var subclass_preview := ""

const MENU_PLAY := Rect2(96, 366, 320, 62)
const MENU_HERO := Rect2(96, 443, 320, 54)
var save_notice := ""
var tree_focus := "force_0"
var tree_zoom := 0.72
var tree_pan := Vector2.ZERO
var tree_goal := Vector2.ZERO
var tree_touches := {}
var tree_touch_panned := false
var tree_touch_origin := Vector2.ZERO
var tree_suppress_mouse_until := -1.0
var tree_pressed := false
var tree_dragged := false
var tree_press := Vector2.ZERO
var tree_press_pan := Vector2.ZERO
var tree_unlock_at := -5.0
var practice_focus := 0
const QUICK_KEYS := [KEY_1, KEY_2, KEY_3]
const HUD_KEYS := [KEY_ENTER, KEY_M, KEY_H, KEY_SPACE, KEY_I, KEY_P, KEY_B, KEY_ESCAPE, KEY_F, KEY_T, KEY_J, KEY_PERIOD] + QUICK_KEYS + [KEY_Q]
const HUD_NAMES := ["Новая вылазка", "Продолжить данж", "Выпить зелье", "Защита на ход", "Рюкзак", "Продолжить маршрут", "Планировка", "Главное меню", "Способности", "Повтор атаки", "Бестиарий", "Пропустить ход", "Быстрый слот 1", "Быстрый слот 2", "Быстрый слот 3", "Подобрать"]

func _ready():
	configure_campaign(game)
	game.session_trace.begin_session()
	previous_crash_report = game.session_trace.report()
	var settings := ConfigFile.new()
	if settings.load("user://settings.cfg") == OK:
		locale.language = "en" if settings.get_value("display", "language", "ru") == "en" else "ru"
		frame_limit = 120 if settings.get_value("display", "fps", 60) == 120 else 60
		audio_muted = bool(settings.get_value("audio", "muted", false))
		audio_level = clampi(int(settings.get_value("audio", "level", 2)), 1, 3)
	Engine.max_fps = frame_limit
	sfx = AudioStreamPlayer.new()
	add_child(sfx)
	music = AudioStreamPlayer.new()
	music.stream = GameSound.dungeon_music()
	add_child(music)
	for voice in GameSound.VOICES:
		sounds[voice] = GameSound.VOICES[voice]
		var player := sfx if voice == "stone" else AudioStreamPlayer.new()
		player.stream = sounds[voice]
		player.max_polyphony = 2
		voice_players[voice] = player
		if player != sfx:
			add_child(player)
	apply_sound_level()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	primary_save_path = game.save_path
	game.rng.randomize()
	game.load_game()
	game.settle_town()
	choosing = false
	hero_display = Vector2(town_hero if game.base else game.hero)
	for i in range(HUD_KEYS.size()):
		var key: int = HUD_KEYS[i]
		var button := Button.new()
		button.position = Vector2(24 + i * 51, 646)
		button.size = Vector2(46, 46)
		button.flat = true
		button.tooltip_text = locale.text(HUD_NAMES[i])
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(command.bind(key))
		buttons[key] = button
		add_child(button)
	get_viewport().size_changed.connect(update_screen)
	update_screen()
	read_slot_cards()
	refresh()

func refresh():
	render_state_dirty = true
	cloud_coverage_dirty = true
	sync_door_floor()
	previous_doors = game.doors.duplicate()
	sync_cloud_vfx()
	if observed_level >= 0 and game.level > observed_level:
		sync_particle_floor()
		particles.emit("level", town_hero if game.base else game.hero, clock, Color("f6d683"))
		level_notice_until = clock + 4.0
	observed_level = game.level
	game.prepare_campaign_home()
	place_hud()
	enemy_last.clear()
	for pos in game.enemies:
		enemy_last[game.enemies[pos].get("uid", game.enemies[pos].id)] = pos
	buttons[KEY_B].visible = game.base and not game.campaign_mode
	buttons[KEY_ESCAPE].visible = true
	if not main_menu and game.base and game.hero_class < 0:
		choosing = true
	buttons[KEY_I].visible = not choosing
	buttons[KEY_M].visible = game.base and not choosing and not game.saved_dungeon.is_empty()
	buttons[KEY_ENTER].visible = false
	buttons[KEY_P].visible = not game.base and (route_paused or camera_panned)
	buttons[KEY_PERIOD].visible = not game.base
	buttons[KEY_Q].visible = not game.base and game.ground_pickup_item(game.hero) >= 0
	buttons[KEY_F].visible = true
	buttons[KEY_T].visible = not game.base
	buttons[KEY_J].visible = game.hero_class >= 0
	for key in QUICK_KEYS + [KEY_SPACE]:
		buttons[key].visible = not game.base
	buttons[KEY_H].visible = false
	for key in buttons:
		if main_menu or choosing or inventory_open or ability_open or subclass_open or bestiary_open or encounter_open >= 0 or chest_open:
			buttons[key].visible = false
	queue_redraw()

func update_screen() -> void:
	var window := get_window()
	var physical_size := window.size
	var scale_size := PORTRAIT_SIZE if physical_size.y > physical_size.x else LANDSCAPE_SIZE
	if window.content_scale_size != scale_size:
		window.content_scale_size = scale_size
	update_safe_area()
	place_hud()
	if not game.base and not camera_panned:
		camera_cell = clamp_camera(hero_display + Vector2(0.5, 0.5) - view_cells() / 2.0)
	queue_redraw()

static func hud_safe_insets(safe_area: Rect2i, window_area: Rect2i, logical_size: Vector2) -> Vector4:
	var visible := window_area.intersection(safe_area)
	if not visible.has_area():
		return Vector4.ZERO
	var scale := logical_size / Vector2(window_area.size)
	var start := (Vector2(visible.position - window_area.position) * scale).ceil()
	var end := (Vector2(window_area.end - visible.end) * scale).ceil()
	return Vector4(start.x, start.y, end.x, end.y)

func update_safe_area() -> bool:
	if not OS.has_feature("android"):
		return false
	var window := get_window()
	var insets := hud_safe_insets(DisplayServer.get_display_safe_area(), Rect2i(window.position, window.size), get_viewport_rect().size)
	if insets == safe_insets:
		return false
	var old_origin := map_origin()
	safe_insets = insets
	if camera_panned and not game.base:
		camera_cell += (map_origin() - old_origin) / (TILE * dungeon_scale)
	return true

func map_origin() -> Vector2:
	var header_height := MAP_ORIGIN.y
	if is_portrait():
		header_height = 116 if game.base or game.run_contract < 0 else 137
	return Vector2(MAP_ORIGIN.x, header_height + safe_insets.y)

func overlay_offset() -> Vector2:
	return (get_viewport_rect().size - Vector2(LANDSCAPE_SIZE)) / 2.0 + Vector2(248, -72)

func expanded_canvas() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(512, 800) if is_portrait() else Vector2(928, 504))

func expanded_transform() -> Transform2D:
	var display := get_viewport_rect().size
	var area := Rect2(Vector2(safe_insets.x + 8, safe_insets.y + 8),
		display - Vector2(safe_insets.x + safe_insets.z + 16, safe_insets.y + safe_insets.w + 16))
	var canvas := expanded_canvas()
	var factor := minf(area.size.x / canvas.size.x, area.size.y / canvas.size.y)
	return Transform2D(0.0, Vector2.ONE * factor, 0.0, area.get_center() - canvas.get_center() * factor)

func tree_map() -> Rect2:
	return Rect2(14, 88, 484, 551) if is_portrait() else Rect2(14, 88, 611, 402)

func tree_control(key: String) -> Rect2:
	var end := expanded_canvas().size.x
	match key:
		"close": return Rect2(end - 58, 12, 44, 35)
		"attributes": return Rect2(end - 190, 12, 126, 35)
		"subclass": return Rect2(end - 295, 12, 100, 35)
		"back": return Rect2(14, 12, 94, 35)
	var at := Vector2(14, 742) if is_portrait() else Vector2(640, 423)
	match key:
		"minus": return Rect2(at, Vector2(48, 41))
		"plus": return Rect2(at + Vector2(55, 0), Vector2(48, 41))
		"overview": return Rect2(at + Vector2(110, 0), Vector2(125 if is_portrait() else 163, 41))
	return Rect2(258, 742, 240, 41) if is_portrait() else Rect2(640, 470, 274, 24)

func inventory_transform() -> Transform2D:
	if tree_is_open():
		return expanded_transform()
	var viewport := get_viewport_rect().size
	var scale := Vector2(1.19, 1.19) if is_portrait() else (Vector2(1.045, 1.045) if weapon_inspect or tree_is_open() else Vector2(1.48, 1.045))
	return Transform2D(0.0, scale, 0.0, viewport / 2.0 - INVENTORY_PANEL.get_center() * scale)

func is_portrait() -> bool:
	var viewport := get_viewport_rect().size
	return viewport.y > viewport.x

func town_offset() -> Vector2:
	return TOWN_OFFSET + (get_viewport_rect().size - Vector2(LANDSCAPE_SIZE)) / 2.0

func town_view() -> Transform2D:
	return Transform2D(0.0, Vector2.ONE * town_scale, 0.0, town_offset() + town_pan)

func town_plot_panel() -> Rect2:
	if selected == NO_PLOT:
		return Rect2()
	return BUILT_PANEL if game.plots.has(selected) else BUILD_PANEL

func clamp_town_pan(offset: Vector2) -> Vector2:
	var map_size := Vector2(MAP_SIZE * TILE) * town_scale
	var map_start := town_offset() + Vector2(OLD_TOWN_ORIGIN) * town_scale
	var view := world_rect()
	var margin := Vector2.ONE * 72.0
	return offset.clamp(view.position + margin - map_start - map_size, view.end - margin - map_start)

func zoom_map(value: float, point: Vector2) -> void:
	if not game.base:
		zoom_at(value, point)
		return
	if not is_finite(value) or value <= 0.0:
		return
	var anchor := town_view().affine_inverse() * point
	town_scale = clampf(value, 0.65, 3.0)
	town_pan = clamp_town_pan(point - town_offset() - anchor * town_scale)
	queue_redraw()

func place_hud():
	var viewport := get_viewport_rect().size
	var bottom := viewport.y - safe_insets.w - 76
	var spacing := 68 if is_portrait() else 74
	var positions := {
		KEY_SPACE: Vector2(10, bottom),
		KEY_P: Vector2(10 + spacing, bottom - 116),
		KEY_PERIOD: Vector2(10, bottom - 116),
		KEY_Q: Vector2(viewport.x - 78, bottom - 116),
		KEY_ENTER: Vector2(10, bottom),
		KEY_M: Vector2(84, bottom),
		KEY_B: Vector2(158, bottom),
		KEY_I: Vector2(viewport.x - 78, bottom),
		KEY_F: Vector2(viewport.x - 78 - spacing, bottom),
		KEY_H: Vector2(viewport.x - 226, bottom),
		KEY_ESCAPE: Vector2(viewport.x - 64, 10),
		KEY_J: Vector2(viewport.x - 124, 10),
		KEY_T: Vector2((viewport.x - HUD_BUTTON_SIZE.x) / 2.0 if game.base else viewport.x - 78 - spacing * 5, bottom),
	}
	for slot in QUICK_KEYS.size():
		positions[QUICK_KEYS[slot]] = Vector2(viewport.x - 78 - spacing * (4 - slot), bottom)
	for key in HUD_KEYS:
		buttons[key].position = positions[key]
		if key in [KEY_ESCAPE, KEY_J]:
			buttons[key].position += Vector2(-safe_insets.z, safe_insets.y)
		elif key in [KEY_SPACE, KEY_P, KEY_PERIOD, KEY_ENTER, KEY_M, KEY_B]:
			buttons[key].position.x += safe_insets.x
		elif key != KEY_T or not game.base:
			buttons[key].position.x -= safe_insets.z
		buttons[key].size = Vector2(54, 54) if key in [KEY_ESCAPE, KEY_J] else Vector2(spacing - 4, HUD_BUTTON_SIZE.y)

func world_rect() -> Rect2:
	return Rect2(map_origin(), get_viewport_rect().size - Vector2(0, map_origin().y + safe_insets.w + (116 if is_portrait() else HUD_FOOTER)))

func view_cells() -> Vector2:
	return world_rect().size / (TILE * dungeon_scale)

func follow_camera(delta: float) -> void:
	var size := view_cells()
	var center := camera_cell + size / 2.0
	var offset := hero_display + Vector2(0.5, 0.5) - center
	var padding := (size * Vector2(0.13, 0.16)).min(Vector2(1.65, 2.0))
	var correction := offset - offset.clamp(-padding, padding)
	var edge := size * 0.37
	var near_edge := absf(offset.x) > edge.x or absf(offset.y) > edge.y
	var weight := 1.0 - exp(-delta * (17.0 if near_edge else 8.0))
	camera_cell = clamp_camera(camera_cell + correction * weight)

func clamp_camera(value: Vector2) -> Vector2:
	return value.clamp(Vector2(-32768, -32768), Vector2(32768, 32768))

func prepare_throw(item: int, copy: int) -> void:
	route.clear()
	route_paused = false
	pending_ability = -1
	throw_copy = copy
	throw_item = item
	game.message = "Куда кинуть? Тап по видимой клетке"

func cancel_throw() -> void:
	if throw_item >= 0:
		throw_item = -1
		if game.message == "Куда кинуть? Тап по видимой клетке":
			game.message = "Бросок отменён"

func use_quick_item(slot: int) -> void:
	var item: int = game.quick_items[slot]
	if item < 0:
		command(KEY_I)
		inventory_page = InventoryPage.PACK
		gear_selected = false
		storage_tab = false
		upgrade_tab = false
		select_pack_item_after_action()
		return
	if item == Balance.Item.KNIFE and throw_item == item:
		cancel_throw()
	elif game.item_count(item) <= 0:
		game.message = "Предмет закончился"
	elif item == Balance.Item.KNIFE:
		prepare_throw(item, 0)
	elif clock >= maxf(effects_until, next_step):
		cancel_throw()
		pending_ability = -1
		route.clear()
		route_paused = false
		game.selected_copy = 0
		if game.item_action(item, "use", game.hero):
			play_combat()
			if game.base:
				reset_town_after_route()
		elif item == Balance.Item.POTION:
			game.message = "Здоровье уже полное"
		else:
			game.message = "Этот предмет сейчас нельзя надеть"
		game.selected_copy = -1
	refresh()

var run_overlay := ""
var overlay_page := 0
var report_seen := ""
var ship_choices: Array = []
var last_logged_combat := {}

func open_run_overlay(mode: String) -> void:
	run_overlay = mode
	overlay_page = 0
	ship_choices.clear()
	queue_redraw()

func mission_button(index: int) -> Rect2:
	var canvas := expanded_canvas().size
	var width := (canvas.x - 42) / 3.0
	return Rect2(13 + index * (width + 7), canvas.y - 63, width, 48)

func mission_row(index: int) -> Rect2:
	return Rect2(14, 131 + index * 44, expanded_canvas().size.x - 28, 41)

func mission_pages(index: int) -> Rect2:
	return Rect2(expanded_canvas().size.x - 107 + 46 * index, 76, 41, 38)

func mission_rows() -> Array:
	match run_overlay:
		"portal": return game.portal_stacks()
		"journal": return game.combat_log
		"report":
			var rows := []
			var report: Dictionary = game.run_report
			var sent: Dictionary = report.get("sent_items", {})
			var unpacked: Dictionary = report.get("items", {})
			for item in sent:
				rows.append([item, sent[item], "На складе"])
			for item in unpacked:
				rows.append([item, unpacked[item], "Сохранено" if report.get("success", false) else "Потеряно"])
			return rows
	return []

func mission_tap(at: Vector2) -> void:
	var rows := mission_rows()
	var page_size := mission_page_size()
	if not expanded_canvas().has_point(at) or Rect2(expanded_canvas().size.x - 61, 13, 47, 42).has_point(at):
		run_overlay = ""
	elif mission_pages(0).has_point(at):
		overlay_page = maxi(0, overlay_page - 1)
	elif mission_pages(1).has_point(at):
		overlay_page = mini(overlay_page + 1, maxi(0, (rows.size() - 1) / page_size))
	elif run_overlay == "portal":
		if mission_button(0).has_point(at):
			game.combat.clear()
			game.return_base(true)
			if game.base:
				effects.clear()
				enemy_motion.clear()
				enemy_gait.clear()
				effects_until = clock
				run_overlay = ""
				reset_town_after_route()
		elif mission_button(1).has_point(at):
			if game.ship_portal_stacks(ship_choices):
				ship_choices.clear()
				overlay_page = 0
		else:
			for row in page_size:
				var index := overlay_page * page_size + row
				if index < rows.size() and mission_row(row).has_point(at):
					if index in ship_choices:
						ship_choices.erase(index)
					elif ship_choices.size() < game.portal_stack_space():
						ship_choices.append(index)
	elif run_overlay == "report":
		if mission_button(0).has_point(at) or mission_button(1).has_point(at):
			var storage := mission_button(1).has_point(at)
			run_overlay = ""
			command(KEY_I)
			if inventory_open:
				if storage:
					open_storage()
				else:
					inventory_page = InventoryPage.DEVELOPMENT
					attribute_tab = false
	elif run_overlay == "journal" and mission_button(0).has_point(at) and game.base and not game.run_report.is_empty():
		open_run_overlay("report")
	if mission_button(2).has_point(at):
		run_overlay = ""
	refresh()

func combat_event_notice(event: Dictionary) -> String:
	var notice := "Уклонение" if event.get("dodged", false) else str(event.get("proc", ""))
	if event.get("surprise", false):
		notice = "Удар из засады" if notice.is_empty() else "Засада · " + notice
	if event.get("critical", false):
		notice = "Критический удар" if notice.is_empty() else "Крит · " + notice
	return notice

func mission_page_size() -> int:
	return 4 if run_overlay == "report" and not game.run_report.get("last_hits", []).is_empty() else 6

func incoming_event_label(event: Dictionary) -> String:
	var name: String = event.get("source_name", "")
	var species: int = event.get("source_species", -1)
	if name.is_empty() and species >= 0:
		name = Depths.name_of(species)
	if name.is_empty():
		name = event.get("proc", "Удар противника")
	return "%s · %d урона" % [name, event.damage]

func draw_mission() -> void:
	var canvas := expanded_canvas()
	panel(canvas)
	var title := "Журнал боя"
	var subtitle := "Последние события вылазки"
	var extra := ""
	var captions := ["Итог вылазки" if game.base and not game.run_report.is_empty() else "", "", "Закрыть"]
	if run_overlay == "portal":
		title = "Портал босса"
		var freed := 0
		var entries: Array = game.portal_stacks()
		for selected in ship_choices:
			if selected < entries.size() and game.stack_copies(entries[selected][0], entries[selected][1][0]).size() == entries[selected][1].size():
				freed += 1
		subtitle = "Новые находки → склад · освободится ячеек: %d" % freed
		extra = "Выбрано %d / %d · уже отправлено %d" % [ship_choices.size(), game.portal_stack_space(), Model.PORTAL_STACK_LIMIT - game.portal_stack_space()]
		captions = ["Домой", "Отправить", "Продолжить"]
	elif run_overlay == "report":
		var report: Dictionary = game.run_report
		title = "Вылазка завершена" if report.get("success", false) else "Гибель в подземелье"
		subtitle = "Этаж %d · опыт +%d · на склад отправлено %d стопок" % [report.get("depth", 0), report.get("xp", 0), report.get("shipped", 0)]
		extra = "%s: %d зол. · %d дерева · %d камня" % ["Сохранено" if report.get("success", false) else "Потеряно", report.get("gold", 0), report.get("wood", 0), report.get("stone", 0)]
		captions = ["Дерево навыков", "Склад", "Закрыть"]
	label_at(Vector2(15, 44), title, 26, canvas.size.x - 81)
	label_at(Vector2(15, 71), subtitle, 15, canvas.size.x - 30)
	label_at(Vector2(15, 103), extra, 15, canvas.size.x - 126, Color("e6c187"))
	var close := Rect2(canvas.size.x - 61, 13, 47, 42)
	panel(close)
	label_at(close.position + Vector2(15, 27), "×", 21)
	var rows := mission_rows()
	var page_size := mission_page_size()
	if rows.size() > page_size:
		for index in 2:
			var button := mission_pages(index)
			panel(button)
			label_at(button.position + Vector2(13, 25), ["‹", "›"][index], 19)
	if rows.is_empty():
		var empty := "Нет записей о боях" if run_overlay == "journal" else ("Нет новых вещей для отправки" if run_overlay == "portal" else "Новых вещей в рюкзаке не осталось")
		label_at(Vector2(15, 158), empty, 17, canvas.size.x - 30)
	for row in page_size:
		var index := overlay_page * page_size + row
		if index >= rows.size():
			break
		var bounds := mission_row(row)
		panel(bounds)
		if run_overlay == "journal":
			var event: Dictionary = rows[index]
			var text := "%s · %d урона" % ["По герою" if event.hero_hit else "По врагу", event.damage]
			var notice := combat_event_notice(event)
			if not notice.is_empty():
				text += " · " + notice
			label_at(bounds.position + Vector2(9, 17), text, 14, bounds.size.x - 18)
			if event.has("force"):
				label_at(bounds.position + Vector2(9, 34), "Удар %d · броня −%d · прочая защита −%d" % [event.force, event.armor_blocked, event.guard_blocked], 13, bounds.size.x - 18, Color("d2b88e"))
		else:
			var item: int = rows[index][0]
			var count: int = rows[index][1].size() if run_overlay == "portal" else rows[index][1]
			var suffix: String = "" if run_overlay == "portal" else " · " + rows[index][2]
			if index in ship_choices:
				draw_rect(bounds, Color("e4b976"), false, 2)
			item_sprite(bounds.position + Vector2(7, 4), item, Vector2(34, 34))
			label_at(bounds.position + Vector2(48, 26), "%s ×%d%s" % [Balance.ITEM_NAMES[item], count, suffix], 16, bounds.size.x - 59)
	if run_overlay == "portal":
		label_at(Vector2(15, canvas.size.y - 77), game.message, 14, canvas.size.x - 30)
	if run_overlay == "report":
		var hits: Array = game.run_report.get("last_hits", [])
		for index in hits.size():
			var hit: Dictionary = hits[index]
			var prefix := "Смертельный удар: " if hit.get("fatal", false) else "До этого: "
			label_at(Vector2(15, 333 + index * 24), prefix + incoming_event_label(hit), 15, canvas.size.x - 30, Color("f49e87") if hit.get("fatal", false) else Color("d5bd98"))
	for index in 3:
		if captions[index].is_empty():
			continue
		var bounds := mission_button(index)
		panel(bounds)
		label_at(bounds.position + Vector2(8, 29), captions[index], 15, bounds.size.x - 14)

func command(key):
	if not run_overlay.is_empty():
		if key == KEY_ESCAPE:
			run_overlay = ""
			refresh()
		return
	if key == KEY_L and not (main_menu or choosing):
		open_run_overlay("journal")
		return
	if key == KEY_ENTER and game.portal_is_open():
		route.clear()
		open_run_overlay("portal")
		return
	if chest_open:
		if key == KEY_ESCAPE:
			chest_open = false
			refresh()
		return
	if encounter_open >= 0:
		if key == KEY_ESCAPE:
			encounter_open = -1
			refresh()
		return
	if bestiary_open:
		if key in [KEY_ESCAPE, KEY_J]:
			bestiary_open = false
			refresh()
		return
	if key == KEY_J and not (main_menu or choosing or inventory_open or ability_open or subclass_open) and game.hero_class >= 0:
		open_bestiary()
		return
	if key != KEY_T:
		attack_target = null
	if settings_open:
		if key == KEY_ESCAPE:
			settings_open = false
			refresh()
		return
	if key != KEY_ENTER:
		confirm_new_run = false
	if key == KEY_T and not (game.base or main_menu or choosing or inventory_open or ability_open or subclass_open or bestiary_open):
		repeat_attack()
		return
	if key == KEY_ESCAPE and compare_open:
		compare_open = false
		refresh()
		return
	if key == KEY_ESCAPE and weapon_inspect:
		weapon_inspect = false
		refresh()
		return
	if key == KEY_ESCAPE and quickbar_edit:
		quickbar_edit = false
		refresh()
		return
	if key == KEY_ESCAPE and throw_item >= 0:
		cancel_throw()
		refresh()
		return
	if key == KEY_ESCAPE and (ability_open or pending_ability >= 0):
		confirm_rebirth = false
		ability_open = false
		gate_open = false
		pending_ability = -1
		refresh()
		return
	if key == KEY_F:
		if not main_menu and not choosing and not inventory_open and not subclass_open and (game.base or clock >= effects_until):
			route.clear()
			pending_ability = -1
			cancel_throw()
			ability_open = not ability_open
			gate_open = false
			ability_notice = ""
			if ability_open and game.base:
				shop_page = -1 if game.campaign_mode else 0
				if game.tutorial_step == 1:
					set_tutorial_step(2)
			refresh()
		return
	if ability_open:
		return
	if key == KEY_ESCAPE:
		if subclass_open:
			subclass_open = false
		elif choosing:
			cancel_class_picker()
		elif slots_open:
			if managed_slot >= 0:
				if confirm_slot_delete:
					confirm_slot_delete = false
				else:
					managed_slot = -1
			else:
				slots_open = false
		else:
			main_menu = not main_menu
			inventory_open = false
			if main_menu:
				read_slot_cards()
		route.clear()
		refresh()
		return
	if main_menu:
		if key == KEY_ENTER and not slots_open:
			if has_saved_hero():
				open_slots(false)
			else:
				open_slots(true)
		return
	if choosing or subclass_open:
		return
	if key == KEY_B and game.base and not game.campaign_mode:
		build_mode = not build_mode
		selected = NO_PLOT
		route.clear()
		game.message = "Выберите свободную клетку для постройки" if build_mode else "Режим планировки выключен"
		return
	if key == KEY_P and not game.base:
		camera_panned = false
		if route_paused:
			route = find_path(destination)
			route_paused = false
		refresh()
		return
	if key == KEY_I:
		route.clear()
		quickbar_edit = false
		compare_open = false
		weapon_inspect = false
		stats_summary_open = false
		tree_touches.clear()
		tree_pressed = false
		inventory_open = not inventory_open
		if inventory_open and game.tutorial_step == 2:
			inventory_page = InventoryPage.PACK
			gear_selected = false
			attribute_tab = false
			storage_tab = false
			upgrade_tab = false
			set_tutorial_step(3 if not visible_pack_slots().is_empty() else 4)
		throw_item = -1
		refresh()
		return
	if inventory_open:
		return
	if key == KEY_Q and not game.base:
		if game.ground_pickup_item(game.hero) >= 0:
			route.clear()
			route_paused = false
			if game.pick_ground_item():
				sync_particle_floor()
				particles.emit("loot", game.hero, clock, Color("e6c187"), Vector2.UP)
				play_sound("loot")
			refresh()
		return
	if key in QUICK_KEYS:
		if not game.base:
			use_quick_item(QUICK_KEYS.find(key))
		return
	if Controls.MOVE_KEYS.has(key) and clock < next_step:
		return
	var uses_zone_portal: bool = key == KEY_ENTER and not game.base and game.features.get(game.hero) in ["zone_portal", "boss_portal"]
	if not game.base and clock < effects_until and key != KEY_R and not uses_zone_portal:
		return
	if game.base and key == KEY_ENTER and not game.saved_dungeon.is_empty():
		if not confirm_new_run:
			confirm_new_run = true
			game.message = "Новая вылазка заменит сохранённую. Нажмите ещё раз или выберите продолжение."
			queue_redraw()
			return
	confirm_new_run = false
	ascend_pending = false
	route.clear()
	if not game.base and key == KEY_ENTER and game.encounter_at_hero() >= 0:
		encounter_open = game.encounter_at_hero()
		refresh()
		return
	if not game.base and key == KEY_ENTER and game.chests.has(game.hero) and not game.chests[game.hero].opened:
		chest_open = true
		chest_swap = false
		chest_page = 0
		if game.chest_access_issue(game.hero).is_empty() and not game.chests[game.hero].get("item_taken", false) and not game.chests[game.hero].has("item_trait"):
			game.chest_profile(game.hero)
			game.save_game()
		game.session_trace.action = "Открытие окна сундука"
		game.session_trace.checkpoint(game.floor_no, "Окно открыто")
		route.clear()
		refresh()
		return
	var before: Vector2i = game.hero
	var previous_floor: int = game.floor_no
	var was_base: bool = game.base
	var previous_hp: int = game.hp
	if key == KEY_PERIOD and not game.base:
		route_paused = not route.is_empty()
		game.message = "Ход пропущен"
		game.turn()
	else:
		Controls.dispatch(game, key)
	play_combat()
	if not game.base and game.hp != previous_hp:
		show_impact(game.hero, Color("ed826f") if game.hp < previous_hp else Color("9fd7ab"))
	if game.base != was_base or previous_floor != game.floor_no:
		home_focus = Vector2i(-1, -1)
		if not game.base and game.tutorial_step < 5:
			set_tutorial_step(5)
		play_sound("transition")
		if key == KEY_R or uses_zone_portal or previous_floor != game.floor_no:
			effects.clear()
			effects_until = clock
		enemy_motion.clear()
		enemy_gait.clear()
		camera_panned = false
		camera_cell = Vector2.ZERO
		route_paused = false
		throw_item = -1
		sliding = false
		town_hero = TOWN_START
		selected = NO_PLOT
		hero_display = Vector2(town_hero if game.base else game.hero)
		if not game.base:
			camera_cell = clamp_camera(hero_display + Vector2(0.5, 0.5) - view_cells() / 2.0)
	elif before != game.hero:
		slide(before)
		if game.tutorial_step == 5:
			set_tutorial_step(6)
	refresh()

func apply_sound_level() -> void:
	sfx.volume_db = [-20.0, -10.0, -4.0][audio_level - 1]
	for player: AudioStreamPlayer in voice_players.values():
		player.volume_db = sfx.volume_db
		if audio_muted:
			player.stop()
	if music:
		music.volume_db = sfx.volume_db - 12.0
		if audio_muted:
			music.stop()
		elif not music.playing:
			music.play()

func play_sound(name: String) -> void:
	if not audio_muted and voice_players.has(name):
		voice_players[name].play()

static func duration_for_step(delta: Vector2) -> float:
	return STEP_TIME * maxf(1.0, delta.length())

func slide(from_cell: Vector2i):
	sync_particle_floor()
	var walking_to: Vector2i = town_hero if game.base else game.hero
	var water: bool = not game.base and game.is_water(walking_to)
	var moving := Vector2(walking_to - from_cell).normalized()
	particles.emit("water" if water else "foot", walking_to if water else from_cell, clock + (0.08 if water else 0.0),
		Color("83c8d6") if water else Color("adab89"), -moving, Vector2(16, 26))
	if not game.base and game.doors.has(walking_to):
		particles.emit("door", walking_to, clock + 0.05, Color("d1a26d"))
	camera_panned = false
	var destination_cell := Vector2(town_hero if game.base else game.hero)
	var horizontal := destination_cell.x - hero_display.x
	if absf(horizontal) > 0.05:
		hero_facing = 1 if horizontal > 0.0 else -1
	step_duration = duration_for_step(destination_cell - Vector2(from_cell)) / (1.0 + game.movement_speed_bonus() / 100.0)
	next_step = clock + step_duration
	step_started = clock
	step_foot = 1 - step_foot
	play_sound("grass" if game.base or (game.route_kind == World.Route.FRONTIER and game.floor_no == 1) else "stone")
	sliding = false
	slide_from = hero_display
	slide_to = destination_cell
	sliding = true

func show_hero(pos: Vector2):
	hero_display = pos
	if game.base:
		var point := town_view() * (Vector2(OLD_TOWN_ORIGIN) + (pos + Vector2(0.5, 0.5)) * TILE)
		var room := world_rect().grow(-54)
		town_pan = clamp_town_pan(town_pan + point.clamp(room.position, room.end) - point)
	queue_redraw()

func _unhandled_key_input(event):
	if event.pressed and not event.echo:
		command(event.keycode)

func _input(event):
	if tree_is_open() and tree_touch_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and not event.pressed:
		touches.erase(event.index)
		return
	if inventory_open or ability_open or main_menu or choosing or subclass_open or bestiary_open or encounter_open >= 0 or chest_open:
		return
	if event is InputEventScreenTouch:
		if event.pressed and world_rect().has_point(event.position) and not (game.base and town_plot_panel().has_point(event.position - town_offset())):
			touches[event.index] = event.position
			if touches.size() == 2:
				var points := touches.values()
				pinch_span = maxf(1.0, points[0].distance_to(points[1]))
				pinch_scale = town_scale if game.base else dungeon_scale
				pinching = true
	elif event is InputEventScreenDrag and touches.has(event.index):
		touches[event.index] = event.position
		if touches.size() == 2:
			var points := touches.values()
			zoom_map(pinch_scale * points[0].distance_to(points[1]) / pinch_span, (points[0] + points[1]) / 2.0)

func zoom_at(value: float, point: Vector2):
	var local := point - map_origin()
	var at := camera_cell + local / (TILE * dungeon_scale)
	if not is_finite(value) or value <= 0:
		return
	dungeon_scale = clampf(value, 0.2, 4.0)
	camera_cell = clamp_camera(at - local / (TILE * dungeon_scale))
	camera_panned = true

func _unhandled_input(event):
	if tree_is_open() and tree_pointer_input(event):
		return
	if inventory_open and storage_tab:
		if event is InputEventMouseMotion and storage_pressed.x >= 0:
			storage_pointer = inventory_transform().affine_inverse() * event.position
			storage_dragging = storage_dragging or storage_pointer.distance_to(storage_press_at) > 10
			queue_redraw()
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			var at: Vector2 = inventory_transform().affine_inverse() * event.position
			if event.pressed:
				storage_pressed = storage_at(at)
				storage_press_at = at
				storage_pointer = at
				storage_dragging = false
			else:
				if storage_dragging:
					var target_side := storage_grid_side(at)
					if target_side >= 0 and target_side != storage_pressed.x:
						transfer_storage_entry(storage_pressed)
				else:
					inventory_tap(at)
				storage_pressed = Vector3i(-1, -1, -1)
				storage_dragging = false
				refresh()
			return
	if pinching:
		if touches.is_empty() and event is InputEventMouseButton and not event.pressed:
			pinching = false
		elif touches.is_empty() and event is InputEventMouseButton and event.pressed:
			pinching = false
		else:
			return
		if not event.pressed:
			return
	if not main_menu and not choosing and not subclass_open and not inventory_open and not ability_open and not bestiary_open and encounter_open < 0 and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if world_rect().has_point(event.position) and not (game.base and town_plot_panel().has_point(event.position - town_offset())):
			var scale := town_scale if game.base else dungeon_scale
			zoom_map(scale * (1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.89), event.position)
		return
	if event is InputEventMouseMotion and pointer_down and not inventory_open and not ability_open and not main_menu and not subclass_open and not bestiary_open and encounter_open < 0:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			pointer_down = false
			return
		var movement_delta: Vector2 = event.position - pointer_start
		if movement_delta.length() > 8:
			dragging = true
			if game.base:
				town_pan = clamp_town_pan(camera_start + movement_delta)
			else:
				camera_panned = true
				camera_cell = clamp_camera(camera_start - movement_delta / (TILE * dungeon_scale))
			queue_redraw()
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		pointer_down = world_rect().has_point(event.position) and not (game.base and town_plot_panel().has_point(event.position - town_offset()))
		pointer_start = event.position
		camera_start = town_pan if game.base else camera_cell
		dragging = false
		return
	pointer_down = false
	if dragging:
		dragging = false
		refresh()
		return
	if inventory_open:
		inventory_tap(inventory_transform().affine_inverse() * event.position)
		refresh()
		return
	if not run_overlay.is_empty():
		mission_tap(expanded_transform().affine_inverse() * event.position)
		return
	var overlay_point: Vector2 = event.position - overlay_offset()
	if chest_open:
		chest_tap(expanded_transform().affine_inverse() * event.position)
		return
	if encounter_open >= 0:
		encounter_tap(overlay_point)
		return
	if bestiary_open:
		bestiary_tap(overlay_point)
		return
	if ability_open:
		if gate_open:
			gate_tap(overlay_point)
			return
		if game.base:
			if game.campaign_mode and shop_page == 0:
				trade_grid_tap(expanded_transform().affine_inverse() * event.position)
			elif game.campaign_mode and shop_page in [1, 4]:
				bench_tap(expanded_transform().affine_inverse() * event.position)
			elif game.campaign_mode and shop_page in [2, 3]:
				service_card_tap(expanded_transform().affine_inverse() * event.position)
			else:
				shop_tap(overlay_point)
			return
		for action in range(5):
			if ability_bounds(action).has_point(overlay_point):
				select_ability(action)
				refresh()
				return
		ability_open = false
		refresh()
		return
	if subclass_open:
		subclass_tap(overlay_point)
		refresh()
		return
	if settings_open:
		settings_tap(overlay_point)
		refresh()
		return
	if main_menu and not choosing:
		if slots_open:
			if managed_slot >= 0:
				slot_management_tap(overlay_point)
				return
			if OVERLAY_BACK.has_point(overlay_point):
				slots_open = false
			for index in HERO_SLOTS:
				if slot_bounds(index).has_point(overlay_point):
					open_slot(index)
					break
		elif MENU_PLAY.has_point(overlay_point) and has_saved_hero():
			open_slots(false)
		elif MENU_HERO.has_point(overlay_point):
			open_slots(true)
		elif MENU_DIAGNOSTIC.has_point(overlay_point):
			copy_diagnostics()
			refresh()
		elif MENU_SETTINGS.has_point(overlay_point):
			settings_open = true
			refresh()
		return
	if choosing:
		if OVERLAY_BACK.has_point(overlay_point):
			cancel_class_picker()
			refresh()
			return
		for i in range(Balance.CLASSES.size()):
			if class_bounds(i).has_point(overlay_point):
				class_preview = i
				return
		for page in range(3):
			if class_tab_bounds(page).has_point(overlay_point):
				class_page = page
				return
		if class_preview >= 0 and Rect2(100, 549, 312, 47).has_point(overlay_point):
			create_hero()
		return
	if not world_rect().has_point(event.position):
		return
	var point: Vector2 = event.position - map_origin()
	var target: Vector2i
	if game.base:
		var panel_point: Vector2 = event.position - town_offset()
		var town_point: Vector2 = town_view().affine_inverse() * event.position
		target = Vector2i(((town_point - Vector2(OLD_TOWN_ORIGIN)) / TILE).floor())
		if selected != NO_PLOT and not game.plots.has(selected) and BUILD_PANEL.has_point(panel_point):
			for kind in Balance.BUILD_NAMES.size():
				if build_card(kind).has_point(panel_point):
					build_choice = kind
					return
			if BUILD_CONFIRM.has_point(panel_point) and game.build_plot(selected, build_choice):
				selected = NO_PLOT
				build_mode = false
			return
		if selected != NO_PLOT and game.plots.has(selected) and BUILT_PANEL.has_point(panel_point):
			if Rect2(295, 121, 179, 41).has_point(panel_point):
				building_action()
			elif BUILD_UPGRADE.has_point(panel_point):
				game.upgrade_building(game.plots[selected], building_branch)
			elif BUILD_BRANCH.has_point(panel_point) and game.building_level(game.plots[selected]) == 1 and Settlement.SPECIALIZATIONS.has(game.plots[selected]):
				building_branch = 1 - building_branch
			return
		if game.campaign_mode:
			home_focus = Vector2i(-1, -1)
		if game.campaign_mode and not home_service(target).is_empty():
			open_home_service(target)
			return
		if not game.campaign_mode and not build_mode and merchant_hit().has_point(town_point):
			command(KEY_F)
			return
		for at in ([] if game.campaign_mode else game.plots.keys()):
			if building_bounds(at).has_point(town_point):
				route.clear()
				selected = at
				building_branch = 0
				return
		selected = NO_PLOT
		if build_mode:
			if target.distance_to(town_hero) >= 2 and game.can_build_at(target):
				selected = target
				build_choice = 0
			else:
				game.message = "Эта клетка занята или слишком близко к дороге"
			return
		if not game.campaign_mode and Rect2(224, 155, 64, 85).has_point(town_point):
			target = GATE
		if not town_floor(target):
			return
	if not game.base:
		target = Vector2i((point / (TILE * dungeon_scale) + camera_cell).floor())
		if pending_ability < 0 and (throw_item < 0 or throw_item == Balance.Item.KNIFE or Equipment.POTIONS.has(throw_item)):
			target = enemy_at_pointer(target, point / dungeon_scale + camera_cell * TILE)
		if pending_ability < 0 and throw_item < 0 and game.enemies.has(target) and game.visible(target) and game.enemies[target].get("invisible", 0) <= 0:
			attack_target = game.enemies[target].get("uid", game.enemies[target].id)
			last_attack_target = attack_target
			route.clear()
			route_paused = false
			if clock >= maxf(next_step, effects_until):
				advance_attack()
			return
		attack_target = null
		if target == game.hero and pending_ability < 0 and throw_item < 0 and game.features.get(target) in ["zone_portal", "boss_portal"]:
			command(KEY_ENTER)
			return
		if clock < effects_until:
			return
		if pending_ability >= 0:
			if game.ability(pending_ability, target):
				pending_ability = -1
				play_combat()
				refresh()
			else:
				game.message = "Способность недоступна для этой цели"
			return
		if throw_item >= 0:
			game.selected_copy = throw_copy
			if game.item_action(throw_item, "throw", target):
				throw_item = -1
				play_combat()
				if game.base:
					reset_town_after_route()
			game.selected_copy = -1
			refresh()
			return
	if target == destination and (not route.is_empty() or route_paused):
		return
	route.clear()
	if target == (town_hero if game.base else game.hero):
		if clock < next_step:
			return
		if game.base:
			town_action(target)
		else:
			command(KEY_ENTER)
		return
	destination = target
	ascend_pending = not game.base and target == game.exit_pos
	route_paused = false
	route = find_path(target)
	if not route.is_empty():
		camera_panned = false
	elif not game.base:
		game.message = "Нет безопасного маршрута"

func find_path(target: Vector2i) -> Array[Vector2i]:
	var start: Vector2i = town_hero if game.base else game.hero
	var open: Array[Vector2i] = [start]
	var parent := {start: start}
	var costs := {start: 0}
	while not open.is_empty():
		var best := 0
		var estimate := 2147483647
		for i in range(open.size()):
			var delta := (target - open[i]).abs()
			var score: int = costs[open[i]] + 10 * maxi(delta.x, delta.y) + 4 * mini(delta.x, delta.y)
			if score < estimate:
				best = i
				estimate = score
		var at: Vector2i = open.pop_at(best)
		if at == target:
			var path: Array[Vector2i] = []
			while at != start:
				path.push_front(at)
				at = parent[at]
			return path
		for direction in DIRECTIONS:
			var next: Vector2i = at + direction
			if game.base:
				if not town_floor(next) or (direction.x != 0 and direction.y != 0 and not town_floor(Vector2i(next.x, at.y)) and not town_floor(Vector2i(at.x, next.y))):
					continue
			elif not game.legal(at, next) or (game.seen.has(target) and not game.seen.has(next)) or (game.enemies.has(next) and next != target) or (game.locked_door(next) and next != target and not game.has_floor_key("vault")):
				continue
			if not game.base and next != target and known_armed_trap(next):
				continue
			var cost: int = costs[at] + (14 if direction.x and direction.y else 10)
			if cost >= costs.get(next, 2147483647):
				continue
			costs[next] = cost
			parent[next] = at
			if not open.has(next):
				open.append(next)
	return []

func known_armed_trap(cell: Vector2i) -> bool:
	return game.trap_visible(cell) and game.traps.get(cell, false)

func attribute_bounds(index: int) -> Rect2:
	return Rect2(49, 265 + index * 30, 414, 28)

func inventory_tab_bounds(index: int) -> Rect2:
	return Rect2(45 if index == InventoryPage.PACK else 300, 103, 245 if index == InventoryPage.PACK else 119, 42)

func wardrobe_bounds(slot: int) -> Rect2:
	var position := VISIBLE_GEAR.find(slot)
	if position < 0:
		return Rect2()
	if position < 8:
		return Rect2(46 if position < 4 else 336, 154 + (position % 4) * 40, 128, 37)
	return Rect2(46 + (position - 8) * 106, 315, 100, 43)

func pack_action_bounds(index: int) -> Rect2:
	return Rect2(46 + index * 105, 536, 101, 39)

func quickbar_row(index: int) -> Rect2:
	return Rect2(48, 232 + index * 78, 326, 64)

func quickbar_clear(index: int) -> Rect2:
	return Rect2(385, 232 + index * 78, 77, 64)

func storage_count(side: int, item: int) -> int:
	return game.item_count(item) if side == 0 else int(game.storage.get(item, 0))

func storage_page_count(side: int) -> int:
	var total := 0
	for item in Balance.ITEM_NAMES.size():
		total += storage_count(side, item)
	return maxi(1, ceili(float(total) / STORAGE_PAGE_SIZE))

func storage_grid(side: int) -> Rect2:
	if is_portrait():
		return Rect2(48, 245 if side == 1 else 391, 408, 98)
	return Rect2(48 + side * 212, 245, 204, 196)

func storage_cell(side: int, index: int) -> Rect2:
	var columns := 8 if is_portrait() else 4
	var grid := storage_grid(side)
	return Rect2(grid.position + Vector2((index % columns) * 51, (index / columns) * 49), Vector2(47, 45))

func storage_entry(side: int, index: int) -> Vector3i:
	var offset: int = storage_pages[side] * STORAGE_PAGE_SIZE + index
	for item in Balance.ITEM_NAMES.size():
		var count := storage_count(side, item)
		if offset < count:
			return Vector3i(side, item, offset)
		offset -= count
	return Vector3i(-1, -1, -1)

func storage_grid_side(at: Vector2) -> int:
	for side in range(2):
		if storage_grid(side).has_point(at):
			return side
	return -1

func storage_at(at: Vector2) -> Vector3i:
	var side := storage_grid_side(at)
	if side >= 0:
		for index in STORAGE_PAGE_SIZE:
			if storage_cell(side, index).has_point(at):
				return storage_entry(side, index)
	return Vector3i(-1, -1, -1)

func storage_page_button(side: int, forward: bool) -> Rect2:
	var grid := storage_grid(side)
	if is_portrait():
		return Rect2(grid.end.x - (40 if forward else 138), grid.position.y - 42, 40, 36)
	return Rect2(grid.position.x + (158 if forward else 0), 449, 40, 36)

func open_storage() -> void:
	storage_tab = true
	storage_pages = [0, 0]
	storage_selection = Vector3i(-1, -1, -1)
	storage_pressed = storage_selection
	storage_dragging = false
	storage_feedback = ""

func transfer_storage_entry(entry: Vector3i) -> void:
	if entry.x < 0 or entry.z >= storage_count(entry.x, entry.y):
		return
	var withdraw := entry.x == 1
	if game.move_storage(entry.y, withdraw, 1, entry.z):
		storage_feedback = "В рюкзаке" if withdraw else "На складе"
		storage_selection = Vector3i(-1, -1, -1)
		for side in range(2):
			storage_pages[side] = mini(storage_pages[side], storage_page_count(side) - 1)
	else:
		storage_feedback = "В рюкзаке нет места" if withdraw else "Перенос недоступен"

func storage_tap(at: Vector2) -> void:
	if STORAGE_BACK.has_point(at):
		storage_tab = false
		return
	if STORAGE_ACTION.has_point(at):
		transfer_storage_entry(storage_selection)
		return
	for side in range(2):
		for forward in [false, true]:
			if storage_page_button(side, forward).has_point(at):
				storage_pages[side] = clampi(storage_pages[side] + (1 if forward else -1), 0, storage_page_count(side) - 1)
				storage_selection = Vector3i(-1, -1, -1)
				return
	storage_feedback = ""
	storage_selection = storage_at(at)

func practice_bounds(index: int) -> Rect2:
	return Rect2(49 + (index % 3) * 138, 506 + floori(index / 3.0) * 34, 131, 31)

func visible_pack_entries() -> Array:
	var entries: Array = game.pack_entries()
	if pack_filter != 0:
		entries = entries.filter(func(entry): return Equipment.is_supply(entry[0]) == (pack_filter == 1))
	if pack_sort:
		entries.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	return entries

func visible_pack_slots() -> Array[int]:
	var slots: Array[int] = []
	for entry in visible_pack_entries():
		slots.append(entry[0])
	return slots

func inventory_tap(at: Vector2):
	if tree_is_open():
		development_tap(at)
		return
	if compare_open:
		var back := WEAPON_BACK if weapon_inspect else Rect2(47, 147, 151, 43)
		if INVENTORY_CLOSE.has_point(at) or back.has_point(at) or not INVENTORY_PANEL.has_point(at):
			compare_open = false
		return
	if weapon_inspect:
		if INVENTORY_CLOSE.has_point(at) or WEAPON_BACK.has_point(at) or not INVENTORY_PANEL.has_point(at):
			weapon_inspect = false
		elif not gear_selected and WEAPON_COMPARE.has_point(at):
			compare_open = true
		elif WEAPON_PRIMARY.has_point(at):
			weapon_inspect = false
			if gear_selected:
				wardrobe_tap(GEAR_REMOVE.get_center())
			else:
				inventory_tap(pack_action_bounds(0).get_center())
		return
	if INVENTORY_CLOSE.has_point(at) or not INVENTORY_PANEL.has_point(at):
		inventory_open = false
		storage_tab = false
		upgrade_tab = false
		quickbar_edit = false
		return
	if quickbar_edit:
		if Rect2(48, 488, 151, 50).has_point(at):
			quickbar_edit = false
			return
		for slot in QUICK_KEYS.size():
			if quickbar_row(slot).has_point(at) and game.set_quick_item(slot, chosen_item):
				quickbar_edit = false
				return
			if quickbar_clear(slot).has_point(at):
				game.set_quick_item(slot, -1)
				return
		return
	if upgrade_tab:
		if Rect2(47, 147, 183, 43).has_point(at):
			upgrade_tab = false
			return
		for action in range(Traits.ACTIONS.size()):
			if shop_grid_row(action + 2).has_point(at):
				var plain: bool = game.pack_trait(chosen_item, chosen_copy).is_empty()
				if game.improve_pack_item(chosen_item, chosen_copy, action) and plain:
					chosen_copy = game.item_count(chosen_item) - 1
				return
		return
	if storage_tab:
		storage_tap(at)
		return
	for page in range(2):
		if inventory_tab_bounds(page).has_point(at):
			inventory_page = page
			return
	if inventory_page == InventoryPage.DEVELOPMENT:
		development_tap(at)
		return
	for slot in VISIBLE_GEAR:
		if wardrobe_bounds(slot).has_point(at):
			gear_focus = slot
			gear_selected = true
			weapon_inspect = slot == 0 and Balance.ITEM_POWER.has(wardrobe_item(0))
			return
	if gear_selected and GEAR_REMOVE.has_point(at):
		wardrobe_tap(at)
		return
	if PACK_FILTER.has_point(at):
		pack_filter = (pack_filter + 1) % 3
		select_pack_item_after_action()
		return
	if PACK_SORT.has_point(at):
		pack_sort = not pack_sort
		return
	if game.base and game.plots.values().has(5) and PACK_STORE.has_point(at):
		open_storage()
		return
	if not game.base and game.scroll > 0 and PACK_SCROLL.has_point(at):
		inventory_open = false
		command(KEY_R)
		return
	var slots := visible_pack_slots()
	for i in range(slots.size()):
		if pack_bounds(i).has_point(at):
			gear_selected = false
			chosen_item = slots[i]
			chosen_copy = visible_pack_entries()[i][1] if chosen_item >= 2 else 0
			weapon_inspect = Balance.ITEM_POWER.has(chosen_item)
			if game.tutorial_step == 3:
				set_tutorial_step(4)
			return
	if not gear_selected and not Equipment.is_supply(chosen_item) and chosen_item in slots and COMPARE.has_point(at):
		if Balance.ITEM_POWER.has(chosen_item):
			weapon_inspect = true
		else:
			compare_open = true
		return
	if not gear_selected and chosen_item in slots and pack_action_bounds(3).has_point(at):
		quickbar_edit = true
		return
	for i in range(3):
		if gear_selected or not pack_action_bounds(i).has_point(at) or chosen_item not in slots:
			continue
		if game.base and i == 2 and not Equipment.is_supply(chosen_item) and chosen_copy < game.item_count(chosen_item) and game.plots.values().has(3):
			upgrade_tab = true
			return
		if not game.base and clock < effects_until:
			return
		game.selected_copy = chosen_copy
		if i == 2 and not game.base and game.item_count(chosen_item) > 0:
			prepare_throw(chosen_item, chosen_copy)
			inventory_open = false
		elif i < 2 and game.item_action(chosen_item, "use" if i == 0 else "drop", game.hero):
			play_combat()
			if i == 0 and not Equipment.is_supply(chosen_item) and not (game.base and death_replay()):
				select_pack_item_after_action()
			else:
				inventory_open = false
		game.selected_copy = -1
		refresh()
		return

func select_pack_item_after_action() -> void:
	var slots := visible_pack_slots()
	if not slots.is_empty() and chosen_item not in slots:
		chosen_item = slots[0]
	chosen_copy = clampi(chosen_copy, 0, maxi(0, game.item_count(chosen_item) - 1))

func pack_bounds(index: int) -> Rect2:
	var columns := 9 if game.pack_slots().size() > Balance.PACK_CAPACITY else 8
	var width := 418.0 / columns
	return Rect2(46 + (index % columns) * width, 399 + floori(float(index) / columns) * 44, width - 4, 40)

func resource_sprite(point: Vector2, kind: int, size: Vector2) -> void:
	item_sprite(point, 115 if kind == 0 else 116 + kind, size)

func item_art_region(item: int) -> Array:
	if Equipment.POTIONS.has(item):
		var index := 0 if item == Balance.Item.POTION else item - 40
		return [POTION_ART, Rect2i(index * ART_TILE, 0, ART_TILE, ART_TILE)]
	if item == 112:
		return [ITEM_DETAILS_ART, Rect2i(10 * ART_TILE, 0, ART_TILE, ART_TILE)]
	var weapon_index := weapon_sprite_index(item)
	if weapon_index >= 0:
		return [WEAPON_ART, weapon_art_region(weapon_index)]
	if item in range(35, 41):
		return [ITEM_DETAILS_ART, Rect2i((item - 31) * ART_TILE, 0, ART_TILE, ART_TILE)]
	if item in range(ICON_PLANK, ICON_GEM_II + 1):
		return [ITEM_DETAILS_ART, Rect2i((item - ICON_PLANK) * ART_TILE, 0, ART_TILE, ART_TILE)]
	var sprite := item - 100 if item >= 100 else (item + 11 if Equipment.NEW_ITEMS.has(item) else item)
	return [ITEM_ART, Rect2i((sprite % 8) * ART_TILE, (sprite / 8) * ART_TILE, ART_TILE, ART_TILE)]

func item_sprite(point: Vector2, item: int, size := Vector2(32, 32), tint := Color.WHITE, mirror := false) -> void:
	var art := item_art_region(item)
	draw_texture_rect_region(art[0], Rect2(point.round(), Vector2(-size.x, size.y) if mirror else size), art[1], tint)

func draw_quickbar_editor() -> void:
	draw_inventory_close()
	label_at(Vector2(48, 159), "Быстрые слоты", 23)
	label_at(Vector2(48, 194), locale.text("Назначить: %s") % locale.text(Balance.ITEM_NAMES[chosen_item]), 17, 412)
	for slot in QUICK_KEYS.size():
		var bounds := quickbar_row(slot)
		var clear := quickbar_clear(slot)
		var item: int = game.quick_items[slot]
		panel(bounds)
		label_at(bounds.position + Vector2(15, 37), str(slot + 1), 19)
		if item >= 0:
			item_sprite(bounds.position + Vector2(47, 9), item, Vector2(45, 45))
		label_at(bounds.position + Vector2(106, 37), Balance.ITEM_NAMES[item] if item >= 0 else "Свободный слот", 16, 210)
		if item >= 0:
			panel(clear)
			label_at(clear.position + Vector2(10, 36), "Убрать", 13, 59)
	var back := Rect2(48, 488, 151, 50)
	panel(back)
	label_at(back.position + Vector2(15, 32), "К рюкзаку", 16)
	draw_wrapped(Vector2(48, 551), "Слот запоминает тип предмета. Для экипировки берётся первый экземпляр.", 15, 412)

func draw_quick_slot(key: int, at: Vector2) -> void:
	var slot := QUICK_KEYS.find(key)
	var item: int = game.quick_items[slot]
	label_at(at + Vector2(6, 16), str(slot + 1), 12)
	if item < 0:
		label_at(at + Vector2(24, 43), "+", 26)
		return
	var quantity: int = game.item_count(item)
	item_sprite(at + Vector2(12, 9), item, Vector2(40, 40), Color("78848c") if quantity == 0 else Color.WHITE)
	label_at(at + Vector2(10, 58), "×%d" % quantity, 14, 46)
	if item == throw_item:
		draw_rect(Rect2(at + Vector2.ONE * 2, buttons[key].size - Vector2.ONE * 4), Color("ebc88e"), false, 2)

func draw_storage() -> void:
	panel(STORAGE_BACK)
	label_at(Vector2(56, 176), "Назад", 19)
	draw_inventory_close()
	for side in range(2):
		var grid := storage_grid(side)
		label_at(grid.position - Vector2(0, 15), "Рюкзак %d/%d" % [game.pack_slots().size(), Balance.PACK_CAPACITY] if side == 0 else ("Склад · ● новое" if not game.new_storage_copies.is_empty() else "Склад"), 19, 198)
		for index in STORAGE_PAGE_SIZE:
			var bounds := storage_cell(side, index)
			var entry := storage_entry(side, index)
			panel(bounds)
			if entry.x >= 0:
				item_sprite(bounds.position + Vector2(6, 4), entry.y, Vector2(35, 35))
				if side == 1 and entry.z in game.new_storage_copies.get(entry.y, []):
					draw_circle(bounds.position + Vector2(bounds.size.x - 8, 8), 3.5, Color("f5c96f"))
				if entry == storage_selection or (storage_dragging and entry == storage_pressed):
					draw_rect(bounds, Color("e9be84"), false, 2)
		for forward in [false, true]:
			var arrow := storage_page_button(side, forward)
			panel(arrow)
			label_at(arrow.position + Vector2(13, 25), "›" if forward else "‹", 20)
		var page_label := storage_page_button(side, false).position + Vector2(49, 25)
		label_at(page_label, "%d / %d" % [storage_pages[side] + 1, storage_page_count(side)], 16, 83)
	var entry := storage_selection
	if entry.x >= 0:
		label_at(Vector2(49, 510), Balance.ITEM_NAMES[entry.y], 18, 414)
		var item: Dictionary = game.pack_trait(entry.y, entry.z) if entry.x == 0 else game.stored_trait(entry.y, entry.z)
		label_at(Vector2(49, 531), describe_trait(item), 14, 414)
		panel(STORAGE_ACTION)
		label_at(STORAGE_ACTION.position + Vector2(12, 28), "Положить на склад" if entry.x == 0 else "Забрать в рюкзак", 17, 390)
	else:
		label_at(Vector2(49, 519), "Выберите предмет или перетащите его в соседнюю сетку.", 14, 414)
	if not storage_feedback.is_empty():
		label_at(Vector2(49, 606), storage_feedback, 14, 414)
	if storage_dragging and storage_pressed.x >= 0:
		item_sprite(storage_pointer - Vector2(19, 19), storage_pressed.y, Vector2(38, 38))

func draw_inventory():
	if tree_is_open():
		draw_talent_tree()
		return
	panel(INVENTORY_PANEL)
	if weapon_inspect:
		if compare_open:
			draw_weapon_comparison()
		else:
			draw_weapon_inspect()
		return
	if compare_open:
		draw_equipment_comparison()
		return
	if quickbar_edit:
		draw_quickbar_editor()
		return
	if upgrade_tab:
		panel(Rect2(47, 147, 183, 43))
		label_at(Vector2(56, 176), "Назад", 19)
		draw_inventory_close()
		draw_string(TITLE_FONT, Vector2(49, 219), locale.text("Кузница"), HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("f4e5c2"))
		label_at(Vector2(49, 245), Balance.ITEM_NAMES[chosen_item], 17, 410)
		label_at(Vector2(49, 269), describe_copy(chosen_item, chosen_copy), 15, 414)
		var item: Dictionary = game.pack_trait(chosen_item, chosen_copy)
		var stat := "урон" if Balance.ITEM_POWER.has(chosen_item) else "защита"
		var captions := [
			"Уровень · +1 " + stat, "Заточка · +1 " + stat, "Сменить свойство", "Зачаровать · +1 " + stat,
			"Руна · урон +1 или +2", "Камень · защита +1 или +2", "Извлечь вставку",
		]
		var level_cost: Vector2i = game.upgrade_level_cost(item.get("level", 1))
		var prices := ["%d зол. · %d руды" % [level_cost.x, level_cost.y], "%d зол. · 1 руда" % game.forge_temper_cost(item.get("temper", 0), chosen_item), "5 зол.", "1 свиток", "1 руна", "1 камень", "4 зол."]
		for action in range(captions.size()):
			var bounds := shop_grid_row(action + 2)
			panel(bounds)
			label_at(bounds.position + Vector2(6, 17), captions[action], 14, bounds.size.x - 12)
			label_at(bounds.position + Vector2(6, 35), prices[action], 13, bounds.size.x - 12)
		draw_fitted_note(Vector2(49, 478), game.message, 15, 414, 47)
		if not item.is_empty():
			label_at(Vector2(49, 556), "Перековок %d · свитков %d" % [item.reforges, game.enchant_scrolls], 15, 414)
		return
	if storage_tab:
		draw_storage()
		return
	draw_inventory_tabs()
	if inventory_page == InventoryPage.DEVELOPMENT:
		draw_development()
		return
	draw_wardrobe()
	var slots := visible_pack_slots()
	var entries := visible_pack_entries()
	for i in range(maxi(slots.size(), Balance.PACK_CAPACITY)):
		var bounds := pack_bounds(i)
		panel(bounds)
		if i >= slots.size():
			continue
		var item := slots[i]
		var copy: int = entries[i][1]
		if not gear_selected and chosen_item == item and (item < 2 or chosen_copy == copy):
			draw_rect(bounds, Color("e9be84"), false, 2)
		if not game.pack_trait(item, copy).is_empty():
			draw_circle(bounds.position + Vector2(bounds.size.x - 7, 7), 3, Color("e4bb77"))
		item_sprite(bounds.position + Vector2(3, 3), item, Vector2(35, 35))
		var quantity: int = entries[i][2]
		if quantity > 1:
			label_at(bounds.position + Vector2(bounds.size.x - 23, 37), "×%d" % quantity, 13, 23)
	label_at(Vector2(47, 385), locale.text("Рюкзак") + "  %d/%d" % [game.pack_slots().size(), Balance.PACK_CAPACITY], 16, 164)
	panel(PACK_FILTER)
	label_at(PACK_FILTER.position + Vector2(7, 20), ["Все", "Расходники", "Экипировка"][pack_filter], 13, 95)
	panel(PACK_SORT)
	label_at(PACK_SORT.position + Vector2(6, 20), "Тип −" if pack_sort else "Тип +", 12, 54)
	if game.base and game.plots.values().has(5):
		panel(PACK_STORE)
		label_at(PACK_STORE.position + Vector2(5, 20), "Склад", 14, 55)
	if gear_selected:
		draw_gear_details()
	elif chosen_item in slots:
		draw_pack_details()
	else:
		label_at(Vector2(48, 518), "В этой категории нет предметов", 16, 416)
	if not game.base and game.scroll > 0:
		panel(PACK_SCROLL)
		item_sprite(PACK_SCROLL.position + Vector2(6, 2), 120, Vector2(25, 25))
		label_at(PACK_SCROLL.position + Vector2(40, 21), "Свиток возвращения ×1 · Использовать", 15, 367)
	elif game.tutorial_step == 3 and not slots.is_empty():
		draw_rect(pack_bounds(0).grow(2), Color("e7be79"), false, 2)
		label_at(Vector2(49, 601), "Коснись предмета, чтобы увидеть действия", 15, 416)

func draw_pack_details() -> void:
	var weapon_item := Balance.ITEM_POWER.has(chosen_item)
	var title := locale.text(Balance.ITEM_NAMES[chosen_item])
	if not weapon_item:
		title += " · " + locale.text(Balance.rarity(chosen_item))
	label_at(Vector2(47, 507), title, 17, 266 if not Equipment.is_supply(chosen_item) else 414)
	if not Equipment.is_supply(chosen_item):
		panel(COMPARE)
		label_at(COMPARE.position + Vector2(11, 25), "Свойства" if weapon_item else "Сравнить", 15, 123)
	var details: String = "Восстанавливает до %d HP." % game.potion_healing() if chosen_item == Balance.Item.POTION else (Equipment.item_detail(chosen_item) if Equipment.NEW_ITEMS.has(chosen_item) else Balance.ITEM_DETAILS[chosen_item])
	if chosen_item == Balance.Item.KNIFE:
		details = "Урон при броске: %d" % (game.throwing_damage() + game.specialization_bonus("knife") + game.practice_bonus(Progression.Practice.THROWING))
	if Equipment.POTIONS.has(chosen_item):
		details = ("Восстанавливает до %d HP цели" % game.potion_healing()) if chosen_item == Balance.Item.POTION else Equipment.potion_detail(chosen_item)
	if not Equipment.NEW_ITEMS.has(chosen_item):
		if not game.pack_trait(chosen_item, chosen_copy).is_empty():
			details = describe_copy(chosen_item, chosen_copy)
		elif Balance.ITEM_POWER.has(chosen_item):
			var current := wardrobe_item(0)
			var difference: int = Balance.ITEM_POWER[chosen_item] - int(Balance.ITEM_POWER.get(current, 0))
			details = locale.text("Смена оружия: %+d урона") % difference
	if Equipment.NEW_ITEMS.has(chosen_item) and not Equipment.is_supply(chosen_item):
		var item_level: int = game.pack_trait(chosen_item, chosen_copy).get("level", 1)
		if item_level > 1:
			details = "Ур. %d · %s" % [item_level, details]
	label_at(Vector2(47, 527), details, 14, 265 if not Equipment.is_supply(chosen_item) else 414)
	for index in range(4):
		if index == 2 and game.base and (Equipment.is_supply(chosen_item) or not game.plots.values().has(3)):
			continue
		var bounds := pack_action_bounds(index)
		panel(bounds)
		var caption: String = ["Надеть" if not Equipment.is_supply(chosen_item) else "Применить", "Выбросить", "Улучшить" if game.base else "Кинуть", "Быстрый слот"][index]
		label_at(bounds.position + Vector2(6, 25), caption, 13, 89)

func draw_weapon_header(title: String) -> void:
	panel(WEAPON_BACK)
	label_at(WEAPON_BACK.position + Vector2(13, 29), "‹ Назад", 17, 114)
	label_at(Vector2(196, 135), title, 19, 210, Color("d6b889"))
	draw_inventory_close()

func draw_weapon_inspect() -> void:
	var item := wardrobe_item(0) if gear_selected else chosen_item
	var profile: Dictionary = game.worn_traits().get(0, {}) if gear_selected else game.pack_trait(item, chosen_copy)
	var weapon: Dictionary = game.weapon_preview(item, profile)
	draw_weapon_header("Оружие")
	panel(Rect2(47, 164, 75, 76))
	item_sprite(Vector2(50, 168), item, Vector2(69, 69))
	draw_wrapped(Vector2(134, 178), Balance.ITEM_NAMES[item], 24, 324)
	var rarity: String = Balance.rarity(item)
	var rarity_color := Color("8bcbf0") if rarity == "Редкое" else Color("b7d99a") if rarity == "Необычное" else Color("d1c1a8")
	label_at(Vector2(134, 233), "%s · %s" % [locale.text(Equipment.WEAPON_TYPES[item]), locale.text(rarity)], 15, 328, rarity_color)
	draw_wrapped(Vector2(49, 259), Equipment.weapon_description(item), 16, 414, Color("e5d6bc"))

	var captions := ["Удар вблизи", "Выстрел", "Дальность"]
	var cross := "—" if weapon.ranged == 0 else "%d" % weapon.ranged
	var values := [str(weapon.melee), cross, "%d кл." % weapon.range]
	for index in range(3):
		var card := Rect2(47 + index * 140, 307, 137, 67)
		panel(card)
		label_at(card.position + Vector2(11, 22), captions[index], 14, 114, Color("cfb899"))
		label_at(card.position + Vector2(11, 52), values[index], 25, 114, Color("f5d494"))
	var base_power: int = Balance.ITEM_POWER[item]
	var bonuses := PackedStringArray(["Урон оружия +%d" % base_power])
	if weapon.power > base_power:
		bonuses.append("улучшения +%d" % (weapon.power - base_power))
	for stat in [[weapon.guard, "защита"], [weapon.mana, "мана"], [weapon.hp, "здоровье"], [weapon.sight, "обзор"]]:
		if stat[0] > 0:
			bonuses.append("%s +%d" % [stat[1], stat[0]])
	draw_wrapped(Vector2(49, 395), " · ".join(bonuses), 16, 411)
	var effects := PackedStringArray()
	var inherent: String = Equipment.SPECIAL_EFFECTS.get(item, "")
	var unique: String = Equipment.WEAPON_EFFECTS.get(profile.get("expedition", ""), "")
	for effect in [inherent, unique]:
		if not effect.is_empty():
			effects.append(effect)
	if not effects.is_empty():
		label_at(Vector2(49, 428), "Особые свойства", 17, 412, Color("f1cd8f"))
		draw_wrapped(Vector2(49, 453), " ".join(effects), 16, 412)
	var upgrade := "Без улучшений" if profile.is_empty() else "Ур. %d · заточка +%d%s" % [profile.level, profile.temper, " · зачаровано" if profile.enchanted else ""]
	label_at(Vector2(49, 525), upgrade, 15, 412, Color("d5bd9c"))
	var can_remove := gear_selected and wardrobe_can_remove(0, item)
	if not gear_selected or can_remove:
		panel(WEAPON_PRIMARY)
		label_at(WEAPON_PRIMARY.position + Vector2(14, 34), "Снять" if gear_selected else "Надеть", 18, 149)
	elif gear_selected:
		label_at(Vector2(49, 580), "Рюкзак заполнен", 17, 400)
	if not gear_selected:
		panel(WEAPON_COMPARE)
		label_at(WEAPON_COMPARE.position + Vector2(14, 34), "Сравнить с надетым", 17, 202)

func draw_weapon_comparison() -> void:
	draw_weapon_header("Сравнение оружия")
	var current := wardrobe_item(0)
	var worn_item := current if Balance.ITEM_POWER.has(current) else -1
	var old: Dictionary = game.weapon_preview(worn_item, game.worn_traits().get(0, {}))
	var incoming: Dictionary = game.weapon_preview(chosen_item, game.pack_trait(chosen_item, chosen_copy))
	var items := [current, chosen_item]
	for index in range(2):
		var column := Rect2(47 + index * 211, 165, 205, 139)
		panel(column)
		label_at(column.position + Vector2(11, 24), "Надето" if index == 0 else "В рюкзаке", 15, 180, Color("cfb899"))
		wardrobe_icon(column.position + Vector2(78, 30), items[index], 49)
		draw_wrapped(column.position + Vector2(11, 95), "Без оружия" if items[index] == GearMark.EMPTY else wardrobe_name(items[index]), 18, 183)
	var stats := ["melee", "ranged", "range", "power", "guard", "mana", "hp", "sight"]
	var captions := ["Удар вблизи", "Выстрел", "Дальность", "Бонус оружия", "Защита", "Мана", "Здоровье", "Обзор"]
	for index in range(stats.size()):
		var key: String = stats[index]
		var row := Rect2(47, 312 + index * 25, 416, 23)
		if index % 2 == 0:
			draw_rect(row, Color("503b32"))
		var delta: int = incoming[key] - old[key]
		var old_text := "—" if key == "ranged" and old[key] == 0 else str(old[key])
		var new_text := "—" if key == "ranged" and incoming[key] == 0 else str(incoming[key])
		label_at(row.position + Vector2(9, 17), captions[index], 15, 160)
		label_at(row.position + Vector2(175, 17), "%s  →  %s" % [old_text, new_text], 16, 129)
		label_at(row.position + Vector2(337, 17), "%+d" % delta if delta != 0 else "=", 16, 67, Color("a8d598") if delta > 0 else (Color("efa798") if delta < 0 else Color("d8bd9c")))
	draw_wrapped(Vector2(49, 540), "Урон указан для обычной атаки. Защита врага, внезапные удары и особые эффекты меняют результат.", 15, 414, Color("d7c1a6"))

func draw_equipment_comparison() -> void:
	var back := Rect2(47, 147, 151, 43)
	panel(back)
	label_at(back.position + Vector2(10, 28), "К рюкзаку", 16)
	draw_inventory_close()
	var slot: int = 2 if chosen_item == Balance.Item.MAIL else (0 if Balance.ITEM_POWER.has(chosen_item) else game.accessory_destination(chosen_item) + 3)
	var current := wardrobe_item(slot)
	var hand := slot == 0
	var old := Equipment.bonuses(current, game.worn_traits().get(slot, {}), hand)
	var incoming := Equipment.bonuses(chosen_item, game.pack_trait(chosen_item, chosen_copy), hand)
	var names := ["Надето", "В рюкзаке"]
	var items := [current, chosen_item]
	for index in range(2):
		var x := 48 + 211 * index
		panel(Rect2(x, 205, 203, 147))
		label_at(Vector2(x + 10, 229), names[index], 16, 183)
		wardrobe_icon(Vector2(x + 70, 235), items[index], 57)
		draw_wrapped(Vector2(x + 10, 298), "Пустой слот" if items[index] == GearMark.EMPTY else wardrobe_name(items[index]), 16, 181)
	var labels := ["Урон", "Защита", "Мана", "Здоровье", "Обзор"]
	for index in labels.size():
		var y := 379 + index * 24
		var delta: int = incoming[index] - old[index]
		label_at(Vector2(51, y), labels[index], 15, 156)
		label_at(Vector2(214, y), "%d → %d   (%+d)" % [old[index], incoming[index], delta], 15, 226, Color("a8cd91") if delta > 0 else (Color("e9a18d") if delta < 0 else Color("e6d4b5")))
	var current_effect: String = Equipment.SPECIAL_EFFECTS.get(current, "")
	var new_effect: String = Equipment.SPECIAL_EFFECTS.get(chosen_item, "")
	if not current_effect.is_empty():
		draw_wrapped(Vector2(49, 508), locale.text("Надето") + " · " + locale.text(current_effect), 14, 412)
	if not new_effect.is_empty():
		draw_wrapped(Vector2(49, 550), locale.text("В рюкзаке") + " · " + locale.text(new_effect), 14, 412)

func draw_inventory_close() -> void:
	panel(INVENTORY_CLOSE)
	tile(INVENTORY_CLOSE.position + Vector2(6, 5), 8, 206)

func draw_inventory_tabs() -> void:
	var names := ["Снаряжение и рюкзак", "Развитие"]
	for page in names.size():
		var bounds := inventory_tab_bounds(page)
		panel(bounds)
		if inventory_page == page:
			draw_rect(bounds, Color("d4b784"), false, 2)
		label_at(bounds.position + Vector2(8, 26), names[page], 16, bounds.size.x - 16)
	draw_inventory_close()

func wardrobe_item(slot: int) -> int:
	var hands: Array = game.banked_hands if game.base and not death_replay() else game.hands
	if slot == 0:
		if hands[0] >= 0:
			return hands[0]
		match game.shot_style():
			1: return GearMark.BOW
			2: return GearMark.STAFF
		return GearMark.EMPTY
	if slot == 1:
		return GearMark.EMPTY
	if slot == 2:
		var armor: Array = game.equipment if game.base and not death_replay() else game.worn
		return Balance.Item.MAIL if armor[1] else GearMark.EMPTY
	return game.extra_loadout().get(slot - 3, GearMark.EMPTY)

func wardrobe_name(item: int) -> String:
	match item:
		GearMark.BOW: return "Лук"
		GearMark.STAFF: return "Посох"
		GearMark.SEAL: return "Печать хранителя"
		GearMark.EMPTY: return ""
	return Balance.ITEM_NAMES[item]

func wardrobe_icon(point: Vector2, item: int, size: float) -> void:
	var icons := {GearMark.BOW: 113, GearMark.STAFF: 114, GearMark.SEAL: 116}
	if item != GearMark.EMPTY:
		item_sprite(point, icons.get(item, item), Vector2.ONE * size)

func weapon_sprite_index(item: int) -> int:
	if item == GearMark.BOW:
		item = 113
	elif item == GearMark.STAFF:
		item = 114
	return WEAPON_SPRITES.find(item)

func weapon_art_region(index: int) -> Rect2i:
	return Rect2i(index % 5 * ART_TILE, (index / 5) * ART_TILE, ART_TILE, ART_TILE)

func held_gear(body: Rect2, item: int, tint: Color, frame: int, facing: int, view: Transform2D) -> void:
	var index := weapon_sprite_index(item)
	var key := pose_key(frame)
	var hand: Array = HERO_GRIPS[key]
	var column := maxi(0, game.hero_class) * 2
	if index < 0 or hand[column] == 0:
		return
	var pivot := body.position + Vector2(hand[column] if facing > 0 else ART_TILE - hand[column], hand[column + 1]) / ART_TILE * body.size.abs()
	var angle := 0.0
	var scale_factor := 0.66
	if index in [9, 10, 15]:
		scale_factor = 0.69
		angle = -0.10
	elif index in [11, 12]:
		scale_factor = 0.68
		angle = 0.37
	elif index in [13, 14, 16]:
		scale_factor = 0.86
		angle = -0.30
	else:
		scale_factor = 0.55 if index in [0, 5] else (0.79 if index == 2 else 0.68)
		angle = 0.91
		if key >= 9 and key <= 16:
			var sample := float(frame - DETAILED_POSE_START) / MOTION_VARIANTS if frame >= DETAILED_POSE_START else float(frame)
			var progress := clampf((sample - 9.0) / 8.0, 0.0, 1.0)
			angle += sin(progress * PI) * (1.5 * progress - 0.90)
	var transform := Transform2D(angle * facing, pivot).scaled_local(Vector2(facing, 1))
	draw_set_transform_matrix(view * transform)
	var size := Vector2.ONE * body.size.y * scale_factor
	draw_texture_rect_region(WEAPON_ART, Rect2(-WEAPON_GRIPS[index] / ART_TILE * size, size), weapon_art_region(index), tint)
	draw_set_transform_matrix(view)

func draw_equipped_hero(point: Vector2, size: float, frame: int, tint := Color.WHITE, facing := 1, view := Transform2D.IDENTITY) -> void:
	var kind := maxi(0, game.hero_class)
	var source := Rect2(kind * ART_TILE, pose_key(frame) * ART_TILE, ART_TILE, ART_TILE)
	var body := pose_bounds(Rect2(point, Vector2(size * facing, size)), frame)
	var cloak := wardrobe_item(7)
	if cloak != GearMark.EMPTY:
		draw_texture_rect_region(HERO_CAPE_BACK, body, source, WORN_PALETTE.get(cloak, Color.WHITE) * tint)
	draw_texture_rect_region(RETRO_HEROES, body, source, tint)
	# Paint clothing from the back toward the hands on the same pose grid.
	var slots := [7, 5, 6, 2, 3, 8, 11, 12, 4, 9, 10]
	var layers := [5, 3, 4, 0, 1, 6, 9, 9, 2, 7, 8]
	var weapon := wardrobe_item(0)
	for index in slots.size():
		if index == 8:
			held_gear(body, weapon, tint, frame, facing, view)
			if weapon_sprite_index(weapon) >= 0:
				draw_texture_rect_region(HERO_KNUCKLES, body, source, tint)
		var item := wardrobe_item(slots[index])
		if item == GearMark.EMPTY:
			continue
		var texture := HERO_HOOD if item == 17 else wardrobe_layer_texture(layers[index])
		if texture != null:
			draw_texture_rect_region(texture, body, source, WORN_PALETTE.get(item, Color.WHITE) * tint)

func wardrobe_layer_texture(layer: int) -> Texture2D:
	if not wardrobe_layers.has(layer):
		var path := "res://art/wardrobe_%s_48.png" % WARDROBE_LAYER_NAMES[layer]
		wardrobe_layers[layer] = load(path) as Texture2D if ResourceLoader.exists(path, "Texture2D") else null
	return wardrobe_layers[layer]

func wardrobe_tap(at: Vector2) -> void:
	var item := wardrobe_item(gear_focus)
	if GEAR_REMOVE.has_point(at) and (game.base or clock >= effects_until) and wardrobe_can_remove(gear_focus, item):
		var removed := game.unequip(gear_focus) if gear_focus < 3 else game.remove_accessory(gear_focus - 3)
		if removed:
			play_combat()
			if game.base and death_replay():
				inventory_open = false

func wardrobe_can_remove(slot: int, item: int) -> bool:
	if item == GearMark.SEAL:
		return game.base
	return slot in VISIBLE_GEAR and item >= 0 and game.can_take_item(item, game.worn_traits().get(slot, {}))

func draw_wardrobe() -> void:
	var outfit := Rect2(180, 154, 150, 157)
	panel(outfit)
	soft_mask(outfit.grow(-9), true)
	var character := maxi(0, game.hero_class)
	label_at(Vector2(189, 173), Balance.CLASSES[character], 17, 130)
	draw_equipped_hero(Vector2(197, 176), 110, 0, Color.WHITE, 1, inventory_transform())
	label_at(Vector2(189, 291), "HP %d/%d · ур. %d" % [game.hp, game.max_hp(), game.level], 13, 130)
	label_at(Vector2(189, 305), "Мана %d/%d · урон %d" % [game.mana, game.max_mana(), game.attack_power()], 12, 130)
	for slot in VISIBLE_GEAR:
		var bounds := wardrobe_bounds(slot)
		panel(bounds)
		if gear_selected and slot == gear_focus:
			draw_rect(bounds, Color("d4b784"), false, 2)
		var item := wardrobe_item(slot)
		if slot <= 8:
			var title: String = locale.text(GEAR_NAMES[slot])
			label_at(bounds.position + Vector2(6, 13), title, 12, 116)
			wardrobe_icon(bounds.position + Vector2(4, 14), item, 22)
			var value := wardrobe_name(item) if item != GearMark.EMPTY else ("Без оружия" if slot == 0 else "Не надето")
			label_at(bounds.position + Vector2(26 if item != GearMark.EMPTY else 6, 29), value, 13, 96 if item != GearMark.EMPTY else 116)
		else:
			wardrobe_icon(bounds.position + Vector2(35, 1), item, 29)
			if item == GearMark.EMPTY:
				draw_line(bounds.position + Vector2(45, 16), bounds.position + Vector2(55, 16), Color("7f827b"), 2)
			label_at(bounds.position + Vector2(5, 38), GEAR_NAMES[slot], 12, 68)

func draw_gear_details() -> void:
	var item := wardrobe_item(gear_focus)
	var caption: String = GEAR_NAMES[gear_focus] if item == GearMark.EMPTY else wardrobe_name(item)
	label_at(Vector2(47, 507), caption, 17, 206)
	var details := "Надень предмет из рюкзака"
	var affixes: Dictionary = {}
	if gear_focus == 0 and item == GearMark.EMPTY:
		details = "Без оружия"
	elif item in [GearMark.BOW, GearMark.STAFF]:
		details = "Дальний бой · %d клеток" % (game.ranged_range())
	elif item == GearMark.SEAL:
		details = "Урон +%d · защита +%d" % [game.relic_damage(), game.relic_guard()]
	elif item >= 0:
		details = Equipment.item_detail(item) if Equipment.NEW_ITEMS.has(item) else Balance.ITEM_DETAILS[item]
		var trait_slot := 0 if item == Balance.Item.GREATSWORD else gear_focus
		affixes = game.worn_traits().get(trait_slot, {})
	label_at(Vector2(47, 526), details, 13, 206)
	if not affixes.is_empty():
		label_at(Vector2(47, 548), "%s +%d · ур. %d · заточка +%d" % [Traits.AFFIXES[affixes.affix], affixes.rank, affixes.level, affixes.temper], 11, 206)
	if wardrobe_can_remove(gear_focus, item):
		panel(GEAR_REMOVE)
		label_at(GEAR_REMOVE.position + Vector2(12, 23), "Снять", 15)
	elif item >= 0:
		label_at(Vector2(254, 562), "Рюкзак заполнен", 15, 194)
	elif item == GearMark.SEAL:
		label_at(Vector2(254, 562), "Снимается в убежище", 14, 194)

func tree_is_open() -> bool:
	return inventory_open and inventory_page == InventoryPage.DEVELOPMENT and not attribute_tab and not stats_summary_open

func tree_touch_input(event: InputEvent) -> bool:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return false
	var at: Vector2 = expanded_transform().affine_inverse() * event.position
	if event is InputEventScreenTouch:
		if event.pressed:
			if not tree_map().has_point(at) or tree_touches.size() >= 2:
				return false
			if tree_touches.is_empty():
				tree_touch_origin = at
				tree_touch_panned = false
			else:
				tree_touch_panned = true
			tree_touches[event.index] = at
		elif tree_touches.has(event.index):
			tree_touches.erase(event.index)
			if tree_touches.is_empty() and not tree_touch_panned:
				development_tap(at)
		else:
			return false
	elif tree_touches.has(event.index):
		var last: Vector2 = tree_touches[event.index]
		if tree_touches.size() == 2:
			var other: Vector2 = tree_touches.values()[1] if tree_touches.keys()[0] == event.index else tree_touches.values()[0]
			tree_change_zoom(at.distance_to(other) / maxf(1, last.distance_to(other)), (last + other) / 2.0)
			tree_pan += (at - last) / 2.0
		else:
			tree_touch_panned = tree_touch_panned or tree_touch_origin.distance_to(at) > 5.0
			if tree_touch_panned:
				tree_pan += at - last
		tree_pan = tree_pan.clamp(Vector2.ONE * -520, Vector2.ONE * 520)
		tree_goal = tree_pan
		tree_touches[event.index] = at
	else:
		return false
	tree_suppress_mouse_until = clock + 0.12
	queue_redraw()
	return true

func tree_pointer_input(event: InputEvent) -> bool:
	if event.device == InputEvent.DEVICE_ID_EMULATION and (not tree_touches.is_empty() or clock < tree_suppress_mouse_until):
		return true
	if event is InputEventMouseMotion and tree_pressed:
		var point: Vector2 = inventory_transform().affine_inverse() * event.position
		var delta := point - tree_press
		if delta.length() > 5.0:
			tree_dragged = true
		if tree_dragged:
			tree_pan = (tree_press_pan + delta).clamp(Vector2.ONE * -520, Vector2.ONE * 520)
			tree_goal = tree_pan
			queue_redraw()
		return true
	if not event is InputEventMouseButton:
		return false
	var at: Vector2 = inventory_transform().affine_inverse() * event.position
	if event.pressed and tree_map().has_point(at) and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		tree_change_zoom(1.18 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.85, at)
		return true
	if event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if event.pressed and tree_map().has_point(at):
		tree_pressed = true
		tree_dragged = false
		tree_press = at
		tree_press_pan = tree_pan
		return true
	if not event.pressed and tree_pressed:
		tree_pressed = false
		if not tree_dragged:
			development_tap(at)
		tree_dragged = false
		refresh()
		return true
	return false

func tree_change_zoom(multiplier: float, anchor: Vector2) -> void:
	var position := anchor - tree_map().get_center() - tree_pan
	var old := tree_zoom
	tree_zoom = clampf(tree_zoom * multiplier, 0.24, 1.48)
	tree_pan += position * (1.0 - tree_zoom / old)
	tree_pan = tree_pan.clamp(Vector2.ONE * -520, Vector2.ONE * 520)
	tree_goal = tree_pan
	queue_redraw()

func tree_branch_bounds(index: int) -> Rect2:
	var width := (tree_map().size.x - 7 * 4) / 8.0
	return Rect2(14 + (width + 4) * index, 52, width, 31)

func tree_position(id: String) -> Vector2:
	if id.begins_with("old_"):
		var index := int(id.substr(4))
		if index == 8:
			return Vector2(-37, -38)
		return Vector2.from_angle(-PI / 2.0 + index * TAU / 8.0) * 90
	return TalentTree.nodes()[id].point

func tree_screen_point(id: String) -> Vector2:
	return tree_map().get_center() + tree_pan + tree_position(id) * tree_zoom

func tree_all_ids() -> Array:
	var result := TalentTree.nodes().keys()
	for index in game.perks.size():
		result.append("old_%d" % index)
	return result

func tree_learned(id: String) -> bool:
	if id.begins_with("old_"):
		return game.perks[int(id.substr(4))] > 0
	return game.learned_talents.has(id)

func tree_available(id: String) -> bool:
	if id.begins_with("old_"):
		return game.can_spend_perk(int(id.substr(4)))
	return game.talent_block(id).is_empty()

func development_tap(at: Vector2) -> void:
	if tree_is_open() and tree_control("close").has_point(at):
		tree_touches.clear()
		inventory_open = false
		return
	if tree_is_open() and tree_control("back").has_point(at):
		inventory_page = InventoryPage.PACK
		return
	if (tree_control("subclass") if tree_is_open() else SUBCLASS_BUTTON).has_point(at) and game.hero_class >= 0:
		inventory_open = false
		open_subclass()
		return
	if stats_summary_open or attribute_tab:
		if STAT_SUMMARY.has_point(at):
			stats_summary_open = not stats_summary_open
			return
		if stats_summary_open:
			return
	if not attribute_tab:
		if tree_control("attributes").has_point(at):
			attribute_tab = true
			return
		for branch in TalentTree.BRANCHES.size():
			if tree_branch_bounds(branch).has_point(at):
				tree_focus = "%s_0" % TalentTree.KEYS[branch]
				tree_zoom = 0.8
				tree_goal = -tree_position(tree_focus).normalized() * 247 * tree_zoom
				return
		if tree_control("minus").has_point(at) or tree_control("plus").has_point(at):
			tree_change_zoom(0.82 if tree_control("minus").has_point(at) else 1.22, tree_map().get_center())
		elif tree_control("overview").has_point(at):
			tree_zoom = 0.53 if is_portrait() else 0.43
			tree_goal = Vector2.ZERO
		elif tree_control("learn").has_point(at) and tree_available(tree_focus):
			if tree_focus.begins_with("old_"):
				game.spend_perk(int(tree_focus.substr(4)))
			else:
				game.learn_talent(tree_focus)
			tree_unlock_at = clock
		elif tree_map().has_point(at):
			var distance := 19.0
			for id in tree_all_ids():
				var point := tree_screen_point(id)
				if not tree_map().grow(-8).has_point(point):
					continue
				var candidate := point.distance_to(at)
				if candidate < distance:
					tree_focus = id
					distance = candidate
		return
	if Rect2(188, 199, 136, 38).has_point(at):
		attribute_tab = false
	else:
		for index in Progression.ATTRIBUTES.size():
			if attribute_bounds(index).has_point(at):
				game.raise_attribute(index)
				return
		for index in Progression.TRAINS.size():
			if practice_bounds(index).has_point(at):
				practice_focus = index
				return

func talent_name(index: int) -> String:
	if index in [3, 8] and game.hero_class >= 0:
		return ClassTalents.NAMES[game.hero_class] if index == 3 else "Приём II"
	return Balance.PERK_NAMES[index]

func talent_detail(index: int) -> String:
	if index in [3, 8] and game.hero_class >= 0:
		return ClassTalents.RANKS[game.hero_class][int(index == 8)]
	return Balance.PERK_INFO[index]

func draw_tree_link(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var clip := tree_map().grow(-4)
	if not clip.has_point(from) or not clip.has_point(to):
		var points: Array[Vector2] = []
		if clip.has_point(from):
			points.append(from)
		if clip.has_point(to):
			points.append(to)
		var border := [clip.position, Vector2(clip.end.x, clip.position.y), clip.end, Vector2(clip.position.x, clip.end.y)]
		for side in range(4):
			var intersection: Variant = Geometry2D.segment_intersects_segment(from, to, border[side], border[(side + 1) % 4])
			if intersection is Vector2:
				points.append(intersection)
		if points.size() < 2:
			return
		from = points[0]
		to = points[1]
	draw_line(from, to, color, width, true)

func draw_talent_icon(at: Vector2, branch: int, size: float, tint := Color.WHITE) -> void:
	draw_texture_rect_region(TALENT_ICONS, Rect2(at - Vector2.ONE * size / 2.0, Vector2.ONE * size),
		Rect2(branch * 24, 0, 24, 24), tint)

func draw_talent_tree() -> void:
	panel(expanded_canvas())
	label_at(Vector2(117, 36), "Дерево · %d" % game.free_perks(), 15, 98)
	for entry in [["back", "‹ Рюкзак"], ["attributes", "Характеристики"], ["subclass", "Подкласс"], ["close", "×"]]:
		var button := tree_control(entry[0])
		panel(button)
		label_at(button.position + Vector2(8, 23), entry[1], 13, button.size.x - 14)
	for branch in TalentTree.BRANCHES.size():
		var tab := tree_branch_bounds(branch)
		draw_rect(tab, Color("25232e"))
		draw_rect(tab, Color(TalentTree.COLORS[branch]), false)
		label_at(tab.position + Vector2(4, 20), TalentTree.SHORT_NAMES[branch], 11, tab.size.x - 7)
	panel(tree_map())
	draw_rect(tree_map().grow(-3), Color("171722"))
	var center := tree_map().get_center() + tree_pan
	var ids := tree_all_ids()
	for id in ids:
		var target := tree_screen_point(id)
		var parents: Array = []
		if id.begins_with("old_"):
			var legacy := int(id.substr(4))
			if LEGACY_PARENTS.has(legacy):
				parents.append("old_%d" % LEGACY_PARENTS[legacy])
		else:
			parents = TalentTree.nodes()[id].parents
		if parents.is_empty():
			draw_tree_link(center, target, Color("494251"), 1.0)
		for parent in parents:
			var live := tree_learned(id) and tree_learned(parent)
			draw_tree_link(tree_screen_point(parent), target, Color("b19566") if live else Color("524553"), 2.0 if live else 1.0)
	if tree_map().grow(-12).has_point(center):
		draw_circle(center, maxf(5, 13 * tree_zoom), Color("885f4c"))
		draw_circle(center, maxf(3, 8 * tree_zoom), Color("e4b779"))
	for id in ids:
		var at := tree_screen_point(id)
		var legacy: bool = id.begins_with("old_")
		var learned := tree_learned(id)
		var available := tree_available(id)
		var branch: int = LEGACY_BRANCHES[int(id.substr(4))] if legacy else TalentTree.nodes()[id].branch
		var radius := maxf(5, (20 if not legacy and TalentTree.nodes()[id].major else 15) * tree_zoom)
		if not tree_map().grow(-radius - 6).has_point(at):
			continue
		var color := Color(TalentTree.COLORS[branch])
		draw_circle(at, radius + 1.5, Color(color, 0.95 if learned or available else 0.40))
		draw_circle(at, radius, Color("392e39") if learned else Color("20202b"))
		var icon := branch
		if not legacy:
			var effects: Dictionary = TalentTree.nodes()[id].effects
			icon = int(TALENT_EFFECT_ICONS.get(effects.keys()[0], branch))
		draw_talent_icon(at, icon, radius * 1.75, Color.WHITE if learned or available else Color("b0a7b3b0"))
		if id == tree_focus:
			var pulse := 1.4 + sin(clock * 5.0) * 1.0
			draw_arc(at, radius + 4 + pulse, 0.0, TAU, 30, Color("f6dc9a"), 1.3, true)
			var time := clock - tree_unlock_at
			if learned and time < 0.55 and time >= 0:
				draw_arc(at, radius + 5 + time * 23, 0, TAU, 24, Color(color, 1.0 - time / 0.55), 2)
	draw_tree_details()

func draw_tree_details() -> void:
	var selected := Rect2(14, 648, 484, 87) if is_portrait() else Rect2(640, 88, 274, 324)
	panel(selected)
	var title: String
	var description := PackedStringArray()
	var requirement := ""
	if tree_focus.begins_with("old_"):
		var index := int(tree_focus.substr(4))
		title = talent_name(index)
		if game.perks[index] > 0:
			title += " · %d" % game.perks[index]
		description.append(talent_detail(index))
		if not game.can_spend_perk(index):
			if index < 3 or game.perks[index] == 0:
				requirement = "Нужно очко или изученный предыдущий талант"
			else:
				requirement = "Изучено"
	else:
		var node: Dictionary = TalentTree.nodes()[tree_focus]
		title = node.title
		for effect in node.effects:
			description.append(TalentTree.EFFECT_LABELS[effect] % node.effects[effect])
		requirement = game.talent_block(tree_focus)
	var at := selected.position + Vector2(11, 0)
	var width := selected.size.x - 22
	draw_wrapped(at + Vector2(0, 20), title, 17, width, Color("f3d9a4"))
	var offset := 41.0 if is_portrait() else 76.0
	draw_wrapped(at + Vector2(0, offset), " · ".join(description), 14, width)
	if not requirement.is_empty():
		draw_fitted_note(at + Vector2(0, 68 if is_portrait() else 155), requirement, 12, width, 27)
	for button in [[tree_control("minus"), "−"], [tree_control("plus"), "+"], [tree_control("overview"), "Весь план"], [tree_control("learn"), "Изучить · 1 очко" if tree_available(tree_focus) else ("Изучено" if tree_learned(tree_focus) else "Недоступно")]]:
		var rect: Rect2 = button[0]
		panel(rect)
		label_at(rect.position + Vector2(9, mini(25, int(rect.size.y) - 6)), button[1], 14, rect.size.x - 16)

func draw_development_subclass() -> void:
	panel(SUBCLASS_BUTTON)
	label_at(SUBCLASS_BUTTON.position + Vector2(8, 24), "Подкласс", 13, 86)

func combat_summary_rows() -> Array:
	var weapon: Dictionary = game.weapon_preview((game.banked_hands if game.base else game.hands)[0], game.worn_traits().get(0, {}))
	var leech: int = game.equipment_effect_chance("leech")
	var dodge: int = game.equipment_effect_chance("dodge")
	var recovery: int = game.talent_bonus("regen")
	return [
		["Удар вблизи", str(weapon.melee)],
		["Выстрел", "%d · %d кл." % [weapon.ranged, weapon.range] if weapon.ranged > 0 else "—"],
		["Здоровье", str(game.max_hp())],
		["Мана", str(game.max_mana())],
		["Броня", str(game.passive_armor())],
		["Защита талантами", "%d%s" % [game.talent_bonus("guard"), " · +%d при низком HP" % game.talent_bonus("low_guard") if game.talent_bonus("low_guard") > 0 else ""]],
		["Шанс крита", "%d%%" % game.talent_bonus("crit")],
		["Урон крита", "%d%% от удара" % game.critical_multiplier()],
		["Уклонение", "%d%%" % dodge],
		["Вампиризм", "%d%% · до %d HP" % [leech, Balance.campaign_leech_limit(game.max_hp())] if leech > 0 and game.campaign_mode else "%d%%" % leech],
		["Восстановление", "+%d HP за 5 тихих ходов" % recovery if recovery > 0 else "—"],
		["Темп вне боя", "+%d%%" % game.talent_bonus("speed")],
		["Зелье лечения", "+%d HP" % game.potion_healing()],
		["Обзор", "%d кл." % game.sight_radius()],
	]

func draw_combat_summary() -> void:
	panel(STAT_SUMMARY)
	label_at(STAT_SUMMARY.position + Vector2(8, 24), "‹ Характеристики", 14, 156)
	label_at(Vector2(243, 181), "Итоги сборки", 17, 214, Color("f1d29a"))
	var rows := combat_summary_rows()
	for index in rows.size():
		var card := Rect2(47 + (index % 2) * 211, 207 + index / 2 * 51, 205, 47)
		panel(card)
		label_at(card.position + Vector2(8, 17), rows[index][0], 12, 187, Color("ccb390"))
		label_at(card.position + Vector2(8, 37), rows[index][1], 16, 187)
	draw_fitted_note(Vector2(48, 583), "Броня и защита талантов имеют отдельные пределы. Оберег и блок применяются после них.", 13, 410, 30)

func draw_development() -> void:
	if stats_summary_open:
		draw_combat_summary()
		return
	if not attribute_tab:
		draw_talent_tree()
		return
	draw_development_subclass()
	panel(STAT_SUMMARY)
	label_at(STAT_SUMMARY.position + Vector2(8, 24), "Итоги сборки", 14, 155)
	for index in range(2):
		var bounds := Rect2(49 + index * 139, 199, 136, 38)
		panel(bounds)
		if index == 0:
			draw_rect(bounds, Color("d4b784"), false, 2)
		label_at(bounds.position + Vector2(7, 24), ["Характеристики", "Дерево талантов"][index], 14, 121)
	if attribute_tab:
		label_at(Vector2(49, 256), "Ур. %d · Опыт %d/%d · Очки: %d" % [game.level, game.xp, game.xp_goal(), game.attribute_points()], 16, 414)
		for index in Progression.ATTRIBUTES.size():
			var bounds := attribute_bounds(index)
			panel(bounds)
			label_at(bounds.position + Vector2(7, 20), "%s %d" % [locale.text(Progression.ATTRIBUTES[index]), game.attributes[index]], 14, 130)
			label_at(bounds.position + Vector2(139, 20), "Ослабление короче на 1 ход (до 2)" if index == 2 and not game.campaign_mode else Progression.ATTRIBUTE_TIPS[index], 12, 246)
			if game.can_raise_attribute(index):
				label_at(bounds.position + Vector2(392, 20), "+", 18)
		label_at(Vector2(49, 497), "Новый уровень даёт очко. Дома нажмите «+» у характеристики.", 13, 414)
		for index in Progression.TRAINS.size():
			var bounds := practice_bounds(index)
			panel(bounds)
			if practice_focus == index:
				draw_rect(bounds, Color("d4b784"), false, 2)
			label_at(bounds.position + Vector2(6, 20), "%s %d" % [locale.text(Progression.TRAINS[index]), game.mastery[index]], 14, 119)
		label_at(Vector2(49, 590), Progression.TRAIN_TIPS[practice_focus], 14, 414)
func describe_copy(item: int, copy: int) -> String:
	return describe_trait(game.pack_trait(item, copy))

func describe_trait(instance: Dictionary) -> String:
	if instance.is_empty():
		return "Без свойств"
	if FirstDescent.PERKS.has(instance.get("expedition")):
		return FirstDescent.PERKS[instance.expedition]
	return "%s +%d · ур. %d · заточка +%d%s" % [Traits.AFFIXES[instance.affix], instance.rank, instance.level, instance.temper, " · зачаровано" if instance.enchanted else ""]

func town_floor(pos: Vector2i) -> bool:
	if game.campaign_mode:
		return pos == HOME_GATE or HOME_ROOM.grow(-1).has_point(pos)
	return Rect2i(Vector2i.ZERO, MAP_SIZE).has_point(pos) and not game.plots.has(pos)

func building_bounds(at: Vector2i) -> Rect2:
	return Rect2(Vector2(OLD_TOWN_ORIGIN + at * TILE) - Vector2(27, 51), Vector2(86, 82))

func town_action(pos: Vector2i):
	if game.campaign_mode and pos == HOME_BED:
		game.hp = game.max_hp()
		game.mana = game.max_mana()
		game.message = "Отдых · здоровье и мана восстановлены"
		game.save_game()
		refresh()
		return
	if pos == (HOME_GATE if game.campaign_mode else GATE):
		if game.campaign_mode:
			home_focus = HOME_GATE
		ability_open = true
		gate_open = true
		confirm_new_run = false
		refresh()

func home_service(cell: Vector2i) -> Array:
	if cell == HOME_REBIRTH and game.level >= World.REBIRTH_LEVEL:
		return HOME_REBIRTH_ENTRY
	return HOME_SERVICES.get(cell, [])

func home_service_cells() -> Array:
	var result := HOME_SERVICES.keys()
	if game.level >= World.REBIRTH_LEVEL:
		result.append(HOME_REBIRTH)
	return result

func home_service_row(index: int) -> Rect2:
	return Rect2(45 + index % 2 * 213, 215 + (index / 2) * 70, 207, 63)

func open_home_service(cell: Vector2i) -> void:
	var service := home_service(cell)
	if service.is_empty():
		return
	home_focus = cell
	route.clear()
	route_paused = false
	confirm_rebirth = false
	game.message = ""
	if int(service[2]) >= 0:
		ability_open = true
		gate_open = false
		shop_page = service[2]
		if shop_page == 0:
			trade_drafts = [[], []]
			sale_basket.clear()
			trade_pages = [0, 0]
			if game.tutorial_step == 1:
				set_tutorial_step(2)
	else:
		ability_open = false
		command(KEY_I)
		if inventory_open:
			if int(service[2]) == -2:
				open_storage()
			else:
				inventory_page = InventoryPage.DEVELOPMENT
				attribute_tab = false
	refresh()

func gate_tap(at: Vector2) -> void:
	if game.campaign_mode:
		if Rect2(48, 417, 369, 53).has_point(at):
			gate_open = false
			ability_open = false
			command(KEY_ENTER)
		elif merchant_close_bounds().has_point(at) or not Rect2(28, 146, 456, 409).has_point(at):
			gate_open = false
			ability_open = false
			refresh()
		return
	if Rect2(48, 477, 369, 58).has_point(at):
		game.next_contract = (game.next_contract + 2) % (Contracts.NAMES.size() + 1) - 1
		queue_redraw()
		return
	for index in World.ROUTES.size():
		if Rect2(48, 211 + index * 48, 416, 42).has_point(at):
			game.select_route(index)
			confirm_new_run = false
			return
	if Rect2(48, 417, 199, 53).has_point(at) and not game.saved_dungeon.is_empty():
		ability_open = false
		gate_open = false
		command(KEY_M)
	elif Rect2(258, 417, 207, 53).has_point(at):
		ability_open = false
		gate_open = false
		command(KEY_ENTER)
		if game.base and confirm_new_run:
			ability_open = true
			gate_open = true
			refresh()
	elif merchant_close_bounds().has_point(at) or not Rect2(28, 146, 456, 409).has_point(at):
		ability_open = false
		gate_open = false
		refresh()

func draw_gate() -> void:
	panel(Rect2(28, 146, 456, 409))
	if game.campaign_mode:
		label_at(Vector2(48, 190), "Вылазка", 27, 400)
		label_at(Vector2(48, 235), Campaign.progress_text(game.campaign_entry), 19, 400)
		draw_wrapped(Vector2(48, 275), "Побеждайте врагов, открывайте сундуки и исследуйте этажи. Опыт начисляется после вылазки.", 17, 409)
		draw_wrapped(Vector2(48, 342), "Чтобы вынести добычу, победите босса и войдите в его телепорт.", 17, 409)
		panel(Rect2(48, 417, 369, 53))
		label_at(Vector2(60, 452), "Начать вылазку", 20, 340)
		draw_shop_close()
		return
	draw_string(TITLE_FONT, Vector2(47, 186), locale.text("Ворота экспедиций"), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("f4e5c2"))
	for index in World.ROUTES.size():
		var bounds := Rect2(48, 211 + index * 48, 416, 42)
		panel(bounds)
		if index == game.next_route:
			draw_rect(bounds, Color("e8bd76"), false, 2)
		var detail: String = ["50 ярусов · 17 зон", "3 яруса · северные руины", "3 яруса · грозовой хранитель" if game.frontier_cleared else "Закрыто: победите хранителя Севера", "Бесконечные ярусы"][index]
		label_at(bounds.position + Vector2(9, 17), World.ROUTES[index], 16, 397)
		label_at(bounds.position + Vector2(9, 35), detail, 13, 397)
	if not game.saved_dungeon.is_empty():
		panel(Rect2(48, 417, 199, 53))
		label_at(Vector2(58, 448), "Продолжить · ярус %d" % game.saved_dungeon.floor_no, 15, 177)
	panel(Rect2(258, 417, 207, 53))
	label_at(Vector2(268, 448), "Заменить вылазку" if confirm_new_run else "Начать новую", 16, 187)
	panel(Rect2(48, 477, 369, 58))
	var order := game.next_contract
	label_at(Vector2(58, 500), locale.text("Заказ: %s") % locale.text(Contracts.NAMES[order]) if order >= 0 else "Заказ: без задания", 16, 380)
	label_at(Vector2(58, 523), Contracts.DETAILS[order] if order >= 0 else "Коснитесь, чтобы выбрать заказ", 14, 380)
	label_at(Vector2(391, 500), "›", 20, 20)
	draw_shop_close()

func building_action():
	match game.plots.get(selected, -1):
		0, 1: game.message = "Работает автоматически"
		2:
			command(KEY_F)
			if ability_open:
				shop_page = 4
		3:
			command(KEY_I)
			inventory_page = InventoryPage.PACK
			game.message = "Выберите вещь в рюкзаке и нажмите «Улучшить»."
		4:
			command(KEY_F)
			if ability_open:
				shop_page = 1
		5:
			inventory_page = InventoryPage.PACK
			inventory_open = true
			open_storage()
			refresh()
	queue_redraw()

func show_impact(pos: Vector2i, color: Color):
	impact_at = pos
	impact_time = clock
	impact_color = color

func enemy_motion_progress(trace: Array) -> float:
	return clampf((clock - trace[1]) / (trace[2] if trace.size() > 2 else STEP_TIME), 0.0, 1.0)

func enemy_at_pointer(cell: Vector2i, world_pixels: Vector2) -> Vector2i:
	# During movement the sprite can still be drawn over its previous cell.
	for destination_cell in enemy_motion:
		if not game.enemies.has(destination_cell) or not game.visible(destination_cell):
			continue
		var trace: Array = enemy_motion[destination_cell]
		var drawn := Vector2(trace[0]).lerp(Vector2(destination_cell), enemy_motion_progress(trace)) * TILE
		if Rect2(drawn, Vector2.ONE * TILE).has_point(world_pixels):
			return destination_cell
	if not game.enemies.has(cell):
		for boss_cell: Vector2i in game.enemies:
			var boss: Dictionary = game.enemies[boss_cell]
			if boss.has("boss_profile") and game.visible(boss_cell) and Rect2(Vector2(boss_cell) * TILE + Vector2(-10, -25), Vector2(52, 57)).has_point(world_pixels):
				return boss_cell
	return cell

func repeat_attack() -> void:
	var nearest := Vector2i.ZERO
	var best := INF
	for cell in game.enemies:
		if not game.visible(cell) or game.enemies[cell].get("invisible", 0) > 0:
			continue
		var enemy: Dictionary = game.enemies[cell]
		if enemy.get("uid", enemy.id) == last_attack_target:
			nearest = cell
			best = 0.0
			break
		var distance: float = game.hero.distance_squared_to(cell)
		if distance < best:
			best = distance
			nearest = cell
	if best == INF:
		game.message = "Нет видимой цели"
		return
	route.clear()
	route_paused = false
	pending_ability = -1
	throw_item = -1
	var enemy: Dictionary = game.enemies[nearest]
	attack_target = enemy.get("uid", enemy.id)
	last_attack_target = attack_target
	if clock >= maxf(next_step, effects_until):
		advance_attack()

func advance_attack() -> void:
	for cell in game.enemies:
		var enemy: Dictionary = game.enemies[cell]
		if enemy.get("uid", enemy.id) != attack_target:
			continue
		if not game.visible(cell):
			break
		var ranged: bool = game.can_shoot(cell)
		if ranged or game.legal(game.hero, cell):
			attack_target = null
			game.attack(cell, ranged)
			play_combat()
			if game.base:
				reset_town_after_route()
			refresh()
			return
		var approach := find_path(cell)
		if not approach.is_empty():
			var before: Vector2i = game.hero
			game.step(approach.front() - before)
			play_combat()
			if game.base:
				reset_town_after_route()
			elif before != game.hero:
				slide(before)
			else:
				next_step = clock + STEP_TIME
			refresh()
			return
		break
	attack_target = null

func _process(delta):
	clock += delta
	sync_particle_floor()
	particles.expire(clock)
	update_status_particles()
	if game.base and not main_menu and not choosing and not death_replay() and not game.run_report.is_empty() and report_seen != game.run_report.get("id", ""):
		report_seen = game.run_report.id
		open_run_overlay("report")
	if tree_is_open() and not tree_pressed and tree_touches.is_empty():
		tree_pan = tree_pan.lerp(tree_goal, 1.0 - exp(-float(delta) * 13.0))
	for center in cloud_vfx.keys():
		var fading: float = cloud_vfx[center].fading
		if fading >= 0 and clock >= fading + CLOUD_FADE_TIME:
			cloud_vfx.erase(center)
			cloud_coverage_dirty = true
	if sliding:
		var phase := clampf((clock - step_started) / step_duration, 0.0, 1.0)
		show_hero(slide_from.lerp(slide_to, phase))
		sliding = phase < 1.0
	if not game.base and not camera_panned:
		follow_camera(delta)
	for cell in enemy_motion.keys():
		if enemy_motion_progress(enemy_motion[cell]) >= 1.0:
			enemy_motion.erase(cell)
	if OS.has_feature("android"):
		safe_area_elapsed += delta
		if safe_area_elapsed >= 0.5:
			safe_area_elapsed = 0.0
			if update_safe_area():
				place_hud()
				queue_redraw()
	redraw_elapsed += delta
	for event in effects:
		if clock >= event.start and not event.get("played_launch", false):
			event.played_launch = true
			play_sound("crossbow" if event.get("source_item", -1) in [54, 55] else ["strike", "arrow", "spell"][event.style])
		if clock >= event.impact and not event.get("played_impact", false):
			event.played_impact = true
			if event.get("defeated", false) and not event.get("boss_name", "").is_empty():
				play_sound("transition")
			elif event.has("potion"):
				play_sound("bottle")
			elif event.damage > 0 or event.hero_hit:
				play_sound("impact" if event.damage > 0 else "dodge")
	effects = effects.filter(func(event): return clock < event.impact + (1.1 if event.get("defeated", false) and not event.get("boss_name", "").is_empty() else 0.48))
	if sliding or not enemy_motion.is_empty() or not effects.is_empty() or not particles.bursts.is_empty() or redraw_elapsed >= 1.0 / frame_limit:
		redraw_elapsed = fmod(redraw_elapsed, 1.0 / frame_limit)
		queue_redraw()
	town_seconds += delta
	if town_seconds >= 1.0:
		town_seconds -= 1.0
		var had_order: bool = not game.artisan_tasks.is_empty()
		var order_count: int = game.artisan_tasks.size()
		if game.settle_town() or (game.base and not game.town_job.is_empty()):
			if game.base and had_order and game.artisan_tasks.size() < order_count:
				particles.emit("loot", Vector2i(10, 6), clock, Color("e5b47c"), Vector2.UP)
			queue_redraw()
	if attack_target != null and not game.base and run_overlay.is_empty() and not (inventory_open or main_menu or choosing or ability_open or subclass_open or bestiary_open or encounter_open >= 0 or chest_open):
		if clock >= maxf(next_step, effects_until):
			advance_attack()
		return
	if not run_overlay.is_empty() or route.is_empty() or route_paused or inventory_open or main_menu or choosing or ability_open or subclass_open or bestiary_open or encounter_open >= 0 or chest_open:
		return
	if clock < next_step or (not game.base and clock < effects_until):
		return
	if game.base:
		var previous := town_hero
		town_hero = route.pop_front()
		slide(previous)
		if game.tutorial_step == 0:
			set_tutorial_step(1)
		if route.is_empty():
			town_action(town_hero)
		return
	var known := visible_enemy_ids()
	var before: Vector2i = game.hero
	var next: Vector2i = route.front()
	if next != destination and known_armed_trap(next):
		route = find_path(destination)
		if route.is_empty():
			game.message = "Путь перекрыт ловушкой"
			refresh()
			return
		next = route.front()
	if game.enemies.has(next):
		route_paused = true
		refresh()
		return
	var previous_hp: int = game.hp
	game.step(next - before)
	play_combat()
	if previous_hp > game.hp:
		show_impact(game.hero, Color("ed826f"))
	if game.base:
		reset_town_after_route()
	elif game.hero != before:
		route.pop_front()
		slide(before)
		if game.tutorial_step == 5:
			set_tutorial_step(6)
	elif game.locked_door(next) and not game.has_floor_key("vault"):
		route.clear()
	else:
		route = find_path(destination)
		if route.is_empty():
			game.message = "Маршрут недоступен"
	if not game.base and not route.is_empty():
		for id in visible_enemy_ids():
			if not known.has(id):
				route_paused = true
				break
	if not game.base and ascend_pending and game.hero == game.exit_pos and game.combat.is_empty():
		command(KEY_ENTER)
		return
	if before == game.hero:
		next_step = clock + STEP_TIME
	refresh()

func visible_enemy_ids() -> Dictionary:
	var ids := {}
	for cell in game.enemies:
		if game.visible(cell):
			var enemy: Dictionary = game.enemies[cell]
			ids[enemy.get("uid", enemy.id)] = true
	return ids

func reset_town_after_route() -> void:
	home_focus = Vector2i(-1, -1)
	sliding = false
	town_hero = TOWN_START
	hero_display = Vector2(town_hero)
	route.clear()
	route_paused = false
	attack_target = null

func set_tutorial_step(step: int) -> void:
	if game.tutorial_step != step:
		game.tutorial_step = step
		game.save_game()

func tutorial_focus(bounds: Rect2) -> void:
	var alpha := 0.65 + 0.3 * sin(clock * 4.0)
	draw_rect(bounds.grow(3), Color(1.0, 0.83, 0.44, alpha), false, 2.0)
	var pointer := Vector2(bounds.get_center().x, bounds.position.y - 9)
	draw_colored_polygon(PackedVector2Array([pointer + Vector2(-6, -6), pointer + Vector2(6, -6), pointer + Vector2(0, 2)]), Color("f1cc83"))

func label_at(point: Vector2, value: String, size: int = 20, max_width: float = -1.0, ink := Color("f4e6c3")):
	value = locale.text(value)
	if max_width > 0:
		value = fit_label(value, size, max_width)
	draw_string(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)

func fit_label(value: String, size: int, max_width: float) -> String:
	if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_width:
		return value
	var suffix := "…"
	if font.get_string_size(suffix, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_width:
		return ""
	var low := 0
	var high := value.length()
	while low < high:
		var middle := (low + high + 1) >> 1
		var candidate := value.left(middle).strip_edges(false, true) + suffix
		if font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_width:
			low = middle
		else:
			high = middle - 1
	return value.left(low).strip_edges(false, true) + suffix

func tile_position(pos: Vector2i) -> Vector2:
	return map_origin() + (Vector2(pos) - camera_cell) * TILE

func tile(point: Vector2, index: int, row := 0, size := Vector2(32, 32)):
	draw_texture_rect_region(ATLAS, Rect2(point.round(), size), Rect2(index * 32, row, 32, 32))

func world_sprite(point: Vector2, index: int, row: int, size := Vector2(32, 32), tint := Color.WHITE):
	draw_texture_rect_region(WORLD_ART, Rect2(point.round(), size), Rect2(index * ART_TILE, row * ART_TILE, ART_TILE, ART_TILE), tint)

func hero_sprite(point: Vector2, index: int, pose: int, size: Vector2, tint := Color.WHITE):
	draw_texture_rect_region(RETRO_HEROES, Rect2(point.round(), size), Rect2(index * ART_TILE, pose * ART_TILE, ART_TILE, ART_TILE), tint)

func pixel_sprite(point: Vector2, kind: int, moving := false, pose := 0, tint := Color.WHITE, facing := 1, view := Transform2D.IDENTITY):
	soft_mask(Rect2(point + Vector2(0, 22), Vector2(32, 12)))
	if pose == 0 and moving:
		if kind == 4:
			var phase := clampf((clock - step_started) / step_duration, 0, 1)
			pose = stride_frame(phase, step_foot)
		else:
			pose = 1 + int(clock * 14) % WALK_FRAMES
	if kind != 4:
		draw_retro_cast(Rect2(point, Vector2(32 * facing, 32)), [36, 41, 30, 42][kind], pose, tint)
	else:
		draw_equipped_hero(point + Vector2((TILE - MAP_HERO_SIZE) * 0.5, 30 - MAP_HERO_SIZE * 119.0 / 128.0), MAP_HERO_SIZE, pose, tint, hero_facing, view)

const MOTION_VARIANTS := 3
const DETAILED_POSE_START := 64

static func motion_frame(phase: float, first: int, poses: int) -> int:
	return DETAILED_POSE_START + first * MOTION_VARIANTS + clampi(floori(phase * poses * MOTION_VARIANTS), 0, poses * MOTION_VARIANTS - 1)

static func pose_key(frame: int) -> int:
	return (frame - DETAILED_POSE_START) / MOTION_VARIANTS if frame >= DETAILED_POSE_START else frame

static func stride_frame(phase: float, foot: int) -> int:
	var half := WALK_FRAMES / 2
	return motion_frame(phase, 1 + foot * half, half)

static func pose_bounds(bounds: Rect2, frame: int) -> Rect2:
	if frame < DETAILED_POSE_START:
		return bounds
	var key := pose_key(frame)
	var sample := float(frame - DETAILED_POSE_START) / MOTION_VARIANTS
	var rise := 0.0
	var stretch := 0.0
	var lean := 0.0
	if key <= 8:
		var cycle := (sample - 1.0) / 8.0
		rise = 0.022 * absf(sin(cycle * TAU))
		stretch = 0.016 * sin(cycle * TAU * 2.0)
		lean = 0.009 * sin(cycle * TAU)
	elif key <= 16:
		var phase := (sample - 9.0) / 8.0
		lean = -0.024 * sin(phase * TAU) + 0.042 * sin(phase * PI)
		stretch = -0.04 * sin(phase * TAU)
	else:
		var phase := (sample - 17.0) / 4.0
		lean = -0.034 * sin(phase * PI)
		stretch = -0.055 * sin(phase * PI)
	bounds.position.x += bounds.size.x * (lean - stretch * 0.2)
	bounds.position.y -= bounds.size.y * (rise + stretch)
	bounds.size.x *= 1.0 - stretch * 0.4
	bounds.size.y *= 1.0 + stretch
	return bounds

static func walk_frame(phase: float, foot: int) -> int:
	return 1 + posmod(clampi(floori(phase * WALK_FRAMES), 0, WALK_FRAMES - 1) + foot * 4, WALK_FRAMES)

func soft_mask(bounds: Rect2, glow := false):
	draw_texture_rect(SOFT_LIGHT, bounds, false, Color("edb66b60") if glow else Color("07091380"))

func panel(bounds: Rect2):
	draw_rect(Rect2(bounds.position + Vector2(0, 2), bounds.size), Color("080e18a0"))
	draw_rect(bounds, Color("29221eef"))
	draw_rect(bounds.grow(-2), Color("504239"), false, 1)
	draw_rect(bounds, Color("82705b"), false, 1)
	draw_line(bounds.position + Vector2(5, 1), bounds.position + Vector2(bounds.size.x - 5, 1), Color("bc9c72"))

func prepare_dungeon_render() -> void:
	if render_state_dirty:
		render_state_dirty = false
		render_sight.clear()
		render_sight_radius = game.sight_radius()
		render_theme = Model.Dungeon.campaign_material(game.run_id, game.floor_no) if game.campaign_mode else -1
		update_decor()
		dungeon_lighting.update(game)
	if cloud_coverage_dirty:
		cloud_coverage_dirty = false
		cloud_coverage.clear()
		for center: Vector2i in cloud_vfx:
			for y in range(-1, 2):
				for x in range(-1, 2):
					var cell := center + Vector2i(x, y)
					if not game.cloud_reaches(center, cell):
						continue
					if not cloud_coverage.has(cell):
						cloud_coverage[cell] = []
					cloud_coverage[cell].append(center)

func render_visible(cell: Vector2i) -> bool:
	if not render_sight.has(cell):
		render_sight[cell] = game.visible(cell, render_sight_radius)
	return render_sight[cell]

func _draw():
	draw_rect(get_viewport_rect(), HUD_INK)
	draw_rect(world_rect(), DungeonLighting.SHADE if not game.base or death_replay() else Color("151d19"))
	if game.base and not death_replay():
		draw_town()
	else:
		draw_dungeon()
		draw_combat()
	draw_particles()
	var bounds := world_rect()
	var viewport := get_viewport_rect().size
	draw_rect(Rect2(0, 0, viewport.x, bounds.position.y), HUD_INK)
	draw_rect(Rect2(0, bounds.end.y, viewport.x, viewport.y - bounds.end.y), HUD_INK)
	draw_hud()
	draw_boss_hud()
	if not run_overlay.is_empty() or inventory_open or choosing or main_menu or ability_open or subclass_open or bestiary_open or encounter_open >= 0 or chest_open:
		if main_menu or choosing:
			var art_size := DUSK_ART.get_size()
			var cover := maxf(viewport.x / art_size.x, viewport.y / art_size.y)
			var scaled := art_size * cover
			draw_texture_rect(DUSK_ART, Rect2((viewport - scaled) / 2.0, scaled), false)
			draw_rect(get_viewport_rect(), Color("10172468"))
		else:
			draw_rect(get_viewport_rect(), Color("101824df"))
		draw_set_transform(overlay_offset())
		if not run_overlay.is_empty():
			draw_set_transform_matrix(expanded_transform())
			draw_mission()
		elif chest_open:
			draw_set_transform_matrix(expanded_transform())
			draw_chest_card()
		elif encounter_open >= 0:
			draw_encounter()
		elif bestiary_open:
			draw_bestiary()
		elif ability_open:
			if gate_open:
				draw_gate()
			elif game.base:
				if game.campaign_mode and shop_page == 0:
					draw_set_transform_matrix(expanded_transform())
					draw_trade_grid()
				elif game.campaign_mode and shop_page in [1, 4]:
					draw_set_transform_matrix(expanded_transform())
					draw_bench()
				elif game.campaign_mode and shop_page in [2, 3]:
					draw_set_transform_matrix(expanded_transform())
					draw_service_cards()
				else:
					draw_shop()
			else:
				draw_abilities()
		elif inventory_open:
			draw_set_transform_matrix(inventory_transform())
			draw_inventory()
		elif choosing:
			draw_classes()
		elif subclass_open:
			draw_subclasses()
		elif settings_open:
			draw_settings()
		elif slots_open:
			draw_slots()
		else:
			draw_main_menu()
		draw_set_transform(Vector2.ZERO)

func hud_frame(bounds: Rect2, accent: Color) -> void:
	draw_rect(bounds, Color("1b2129"))
	draw_rect(bounds.grow(-2), Color("11151b"), false, 1)
	draw_rect(bounds, Color("575851"), false, 1)
	draw_line(bounds.position + Vector2(3, 1), bounds.position + Vector2(bounds.size.x - 4, 1), accent)

func hud_meter(bounds: Rect2, value: int, maximum: int, fill: Color) -> void:
	draw_rect(bounds, Color("292634"))
	var fraction := clampf(float(value) / maxi(1, maximum), 0.0, 1.0)
	draw_rect(Rect2(bounds.position, Vector2(bounds.size.x * fraction, bounds.size.y)), fill)

func chest_replacements() -> Array:
	return game.pack_entries().filter(func(entry): return entry[2] == 1)

func chest_tap(at: Vector2) -> void:
	var canvas := expanded_canvas()
	if not canvas.has_point(at) or Rect2(canvas.size.x - 61, 13, 47, 42).has_point(at):
		chest_open = false
		refresh()
		return
	if chest_swap:
		if mission_button(2).has_point(at):
			chest_swap = false
		else:
			var entries := chest_replacements()
			for index in 2:
				if mission_pages(index).has_point(at):
					chest_page = clampi(chest_page + (1 if index == 1 else -1), 0, maxi(0, (entries.size() - 1) / 6))
			for row in 6:
				var entry_index := chest_page * 6 + row
				if entry_index < entries.size() and mission_row(row).has_point(at):
					var entry: Array = entries[entry_index]
					if game.swap_chest_item(game.hero, entry[0], entry[1]):
						chest_swap = false
						game.turn()
						play_combat()
		if game.base:
			chest_open = false
			reset_town_after_route()
		refresh()
		return
	if game.chest_access_issue(game.hero).is_empty():
		var chest: Dictionary = game.chests.get(game.hero, {})
		if mission_button(2).has_point(at) and not chest.get("item_taken", false):
			chest_swap = true
			chest_page = 0
		elif mission_button(0).has_point(at) or mission_button(1).has_point(at):
			var take_item := mission_button(0).has_point(at)
			var loot: Array[String] = game.open_floor_chest(game.hero, take_item, not take_item)
			if not loot.is_empty():
				sync_particle_floor()
				particles.emit("loot", game.hero, clock, Color("e6c187"), Vector2.UP)
				chest_open = not game.chests[game.hero].opened
				game.message = "Подобрано: " + ", ".join(loot)
				game.turn()
				play_combat()
				if game.base:
					chest_open = false
					reset_town_after_route()
	refresh()

func draw_chest_card() -> void:
	var canvas := expanded_canvas()
	panel(canvas)
	var close := Rect2(canvas.size.x - 61, 13, 47, 42)
	panel(close)
	label_at(close.position + Vector2(15, 27), "×", 21)
	label_at(Vector2(15, 45), "Освободить ячейку" if chest_swap else "Сундук", 25, canvas.size.x - 81)
	var chest: Dictionary = game.chests.get(game.hero, {})
	if chest.is_empty():
		return
	var blocked: String = game.chest_access_issue(game.hero)
	if not blocked.is_empty():
		draw_wrapped(Vector2(15, 97), blocked, 18, canvas.size.x - 30)
		return
	if chest_swap:
		var entries := chest_replacements()
		label_at(Vector2(15, 73), "Тап по вещи: она останется в сундуке вместо находки.", 15, canvas.size.x - 30)
		for index in 2:
			if entries.size() > 6:
				var arrow := mission_pages(index)
				panel(arrow)
				label_at(arrow.position + Vector2(13, 25), ["‹", "›"][index], 19)
		for row in 6:
			var index := chest_page * 6 + row
			if index < entries.size():
				var entry: Array = entries[index]
				var box := mission_row(row)
				panel(box)
				item_sprite(box.position + Vector2(8, 4), entry[0], Vector2(32, 32))
				label_at(box.position + Vector2(47, 26), Balance.ITEM_NAMES[entry[0]], 16, box.size.x - 53)
		if entries.is_empty():
			draw_wrapped(Vector2(15, 151), "Освободить ячейку можно вещью, которая лежит отдельно. В рюкзаке сейчас только стопки.", 16, canvas.size.x - 30)
		var back := mission_button(2)
		panel(back)
		label_at(back.position + Vector2(8, 29), "Назад", 16)
		return
	var item: int = chest.item
	var profile: Dictionary = chest.get("item_trait", {})
	var box := Rect2(14, 77, canvas.size.x - 28, 186)
	panel(box)
	item_sprite(Vector2(23, 88), item, Vector2(48, 48))
	label_at(Vector2(82, 105), Balance.ITEM_NAMES[item], 20, canvas.size.x - 110)
	label_at(Vector2(82, 131), describe_trait(profile), 14, canvas.size.x - 111, Color("d9b786"))
	if Balance.ITEM_POWER.has(item):
		var worn: Array = game.hands
		var current: Dictionary = game.weapon_preview(worn[0], game.worn_traits().get(0, {}))
		var reward: Dictionary = game.weapon_preview(item, profile)
		label_at(Vector2(24, 153), "Удар %d → %d · дальний %d → %d · дальность %d → %d" % [current.melee, reward.melee, current.ranged, reward.ranged, current.range, reward.range], 15, canvas.size.x - 50)
		var effect: String = Equipment.WEAPON_EFFECTS.get(profile.get("expedition", ""), Equipment.SPECIAL_EFFECTS.get(item, ""))
		if not effect.is_empty():
			draw_fitted_note(Vector2(24, 181), effect, 14, canvas.size.x - 50, 54)
	elif not Equipment.is_supply(item):
		var comparison: Dictionary = game.chest_armor_comparison(item, profile)
		label_at(Vector2(24, 154), "Защита %+d" % comparison.defense, 16, canvas.size.x - 50)
		for key in ["set", "lost_set"]:
			if not comparison[key].is_empty():
				label_at(Vector2(24, 183 if key == "set" else 208), ("Комплект: " if key == "set" else "Потеря комплекта: ") + ", ".join(comparison[key]), 15, canvas.size.x - 50)
	else:
		draw_fitted_note(Vector2(24, 156), Balance.ITEM_DETAILS[item], 15, canvas.size.x - 50, 54)
	label_at(Vector2(15, 294), "Золото ×%d%s" % [chest.gold, " · забрано" if chest.get("gold_taken", false) else ""], 18, canvas.size.x - 30, Color("e6c187"))
	if not chest.get("item_taken", false) and not game.can_take_item(item, profile):
		label_at(Vector2(15, 328), "Рюкзак заполнен · можно заменить вещь", 16, canvas.size.x - 30, Color("ef927b"))
	label_at(Vector2(15, canvas.size.y - 78), game.message, 14, canvas.size.x - 30)
	var captions := ["Предмет забран" if chest.get("item_taken", false) else "Взять предмет", "Золото забрано" if chest.get("gold_taken", false) else "Взять золото", "Заменить"]
	for index in 3:
		if index == 2 and chest.get("item_taken", false):
			continue
		var button := mission_button(index)
		panel(button)
		label_at(button.position + Vector2(7, 29), captions[index], 14, button.size.x - 14)

func hud_text_size(text: String, preferred: int, width: float) -> int:
	var size := preferred
	while size > 1 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size

func hud_location_text() -> String:
	if game.base and not death_replay():
		return locale.text("Дом-пещера" if game.campaign_mode else "Убежище")
	if game.campaign_mode:
		return "%d/50 · %s" % [Campaign.local_floor(game.floor_no), locale.text(DUNGEON_BIOMES[render_theme])]
	var biome := locale.text(World.biome(game.route_kind, game.floor_no))
	return locale.text("Этаж %d · %s") % [game.floor_no, biome]

func draw_hud():
	var viewport := get_viewport_rect().size - Vector2(safe_insets.x + safe_insets.z, safe_insets.w)
	var portrait := is_portrait()
	draw_set_transform(Vector2(safe_insets.x, safe_insets.y))
	var brass := Color("ae926a")
	hud_frame(Rect2(10, 9, 56, 58), brass)
	hero_sprite(Vector2(16, 12), maxi(0, game.hero_class), 0, Vector2(44, 44))
	var rank_label := locale.text("Ур. %d") % game.level
	draw_string(font, Vector2(13, 57), rank_label, HORIZONTAL_ALIGNMENT_CENTER, 50, hud_text_size(rank_label, 13, 50), Color("f4e6c3"))

	var location_x := 12.0 if portrait else maxf(310, viewport.x - 455)
	var location_width := viewport.x - (24.0 if portrait else location_x + 132)
	var health_width := clampf(viewport.x - 206, 80, 320) if portrait else minf(218, location_x - 88)
	var max_health: int = game.max_hp()
	hud_meter(Rect2(76, 11, health_width, 25), game.hp, max_health, Color("a44956"))
	var health := "HP %d / %d" % [game.hp, max_health]
	var text_width := health_width - 16
	var health_size := hud_text_size(health, 19, text_width)
	var health_at := Vector2(84, 30)
	draw_string_outline(font, health_at, health, HORIZONTAL_ALIGNMENT_CENTER, text_width, health_size, 3, Color("1e1620"))
	draw_string(font, health_at, health, HORIZONTAL_ALIGNMENT_CENTER, text_width, health_size, Color("fff3dc"))

	var xp_color := Color("c49951") if clock >= level_notice_until else Color("f6db81")
	var xp_text := "Опыт %d / %d" % [game.xp, game.xp_goal()]
	if clock < level_notice_until:
		xp_text = "Новый уровень · %d" % game.level
	var mana_width := floorf((health_width - 6) * 0.47) if portrait else 158.0
	var xp_bounds := Rect2(82 + mana_width, 42, health_width - mana_width - 6, 20) if portrait else Rect2(76, 66, 158, 18)
	hud_meter(Rect2(76, 42, mana_width, 20), game.mana, game.max_mana(), Color("2a677c"))
	label_at(Vector2(84, 57), "Мана %d / %d" % [game.mana, game.max_mana()], 14, mana_width - 14)
	hud_meter(xp_bounds, game.xp, game.xp_goal(), xp_color)
	label_at(xp_bounds.position + Vector2(8, 15), xp_text, 13, xp_bounds.size.x - 14, Color("fff0a8") if clock < level_notice_until else Color("f4e6c3"))

	var location := hud_location_text()
	var title_size := hud_text_size(location, 20 if portrait else 19, location_width)
	draw_string(font, Vector2(location_x, 87 if portrait else 28), location, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, Color("f4e6c3"))

	var status: String
	if game.base:
		status = locale.text("%dз · %dд · %dк · %dр" if is_portrait() else "Зол. %d  Дер. %d  Кам. %d  Руда %d") % [game.gold, game.wood, game.stone, game.ore]
	elif game.ward_turns > 0 or game.weakened_turns > 0:
		status = "Оберег %d · ослабление %d" % [game.ward_turns, game.weakened_turns]
	else:
		status = locale.text("%dз · %dд · %dк" if is_portrait() else "Добыча · %d зол.  %d дер.  %d кам.") % [game.pending, game.pending_wood, game.pending_stone]
	if game.campaign_mode and not game.base:
		status = "Опыт вылазки: %d" % game.run_experience
		var keys := int(game.has_floor_key("vault")) + int(game.has_floor_key("chest"))
		if keys > 0:
			status = "Ключи %d · Опыт %d" % [keys, game.run_experience]
	label_at(Vector2(location_x, 106 if portrait else 53), status, 15, location_width)
	if not game.base and game.run_contract >= 0:
		var order := game.run_contract
		var objective := locale.text(Contracts.COUNTERS[order]) % [game.contract_progress, Contracts.GOALS[order]]
		if game.contract_progress >= Contracts.GOALS[order]:
			objective = locale.text("Заказ готов · вернитесь")
		label_at(Vector2(12, 126 if portrait else 86), objective, 16, viewport.x - 24, Color("e8bd76"))

	draw_set_transform(Vector2(safe_insets.x, 0))
	var notice: String = game.message
	if game.save_write_locked:
		notice = "Запись отключена. Прежнее сохранение защищено."
	elif game.last_save_error != OK:
		notice = "Ошибка записи сохранения"
	elif game.last_backup_error != OK:
		notice = "Игра сохранена. Ошибка резервной копии."
	elif game.base and not game.town_job.is_empty():
		notice = "Работа · осталось %d сек." % maxi(0, game.town_job.end - int(Time.get_unix_time_from_system()))
	elif game.base and game.campaign_mode and home_focus == HOME_GATE:
		notice = "Вылазка"
	elif game.base and game.campaign_mode and not home_service(home_focus).is_empty():
		notice = home_service(home_focus)[0]
	elif game.base and notice == "Добро пожаловать":
		notice = "Коснитесь лестницы, чтобы начать вылазку." if game.campaign_mode else "Коснитесь ворот, чтобы начать вылазку."
	elif not game.base and notice == "Вылазка началась":
		notice = "Добычу можно вынести через телепорт босса." if game.campaign_mode else "Коснитесь клетки, чтобы идти. Возврат — лестница или свиток."
	var tutorial_active := not (main_menu or choosing or inventory_open or ability_open or subclass_open or bestiary_open or build_mode or selected != NO_PLOT)
	if throw_item >= 0 and game.last_save_error == OK:
		notice = game.message
	if tutorial_active and throw_item < 0 and pending_ability < 0 and game.last_save_error == OK and game.last_backup_error == OK and not game.save_write_locked:
		var tip := tutorial_tip()
		if not tip.is_empty() and not Contracts.PAYOUTS.has(notice) and not (game.tall_grass.has(game.hero) or game.message.begins_with("Внезапный удар")):
			notice = tip
	var notice_size := 15 if game.base and game.campaign_mode else 17
	if is_portrait():
		draw_multiline_string(font, Vector2(12, viewport.y - 100), locale.text(notice), HORIZONTAL_ALIGNMENT_LEFT, viewport.x - 24, notice_size, 2, Color("f4e6c3"), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	else:
		label_at(Vector2(12, viewport.y - 82), notice, notice_size, viewport.x - 24)
	if game.base and (not game.construction_queue.is_empty() or not game.production_queue.is_empty()):
		label_at(Vector2(231, viewport.y - 31), "Стройки %d · заказы %d" % [game.construction_queue.size(), game.production_queue.size()], 16, viewport.x - 460)

	draw_set_transform(Vector2.ZERO)
	for key in HUD_KEYS:
		if not buttons[key].visible:
			continue
		var at: Vector2 = buttons[key].position
		hud_frame(Rect2(at, buttons[key].size), Color("718e94") if key == KEY_F else brass)
		if key == KEY_J:
			draw_rect(Rect2(at + Vector2(13, 14), Vector2(28, 26)), Color("d1b78a"), false, 2)
			draw_line(at + Vector2(27, 14), at + Vector2(27, 40), Color("d1b78a"), 2)
			for y in [21, 27, 33]:
				draw_line(at + Vector2(17, y), at + Vector2(23, y), Color("9faeaf"))
				draw_line(at + Vector2(31, y), at + Vector2(37, y), Color("9faeaf"))
		elif key == KEY_T:
			item_sprite(at + Vector2(11, 12), 2, Vector2(41, 41))
			draw_arc(at + Vector2(30, 34), 24, 0.65, 4.8, 14, Color("b49568"), 1.5)
			draw_line(at + Vector2(29, 10), at + Vector2(24, 17), Color("dab783"), 2)
		elif key == KEY_SPACE:
			var shield := at + Vector2(buttons[key].size.x / 2.0, 32)
			draw_colored_polygon(PackedVector2Array([shield + Vector2(-12, -11), shield + Vector2(12, -11), shield + Vector2(10, 7), shield + Vector2(0, 15), shield + Vector2(-10, 7)]), Color("ad8d65"))
			draw_colored_polygon(PackedVector2Array([shield + Vector2(-8, -7), shield + Vector2(8, -7), shield + Vector2(6, 5), shield + Vector2(0, 10), shield + Vector2(-6, 5)]), Color("3b3938"))
		elif key in QUICK_KEYS:
			draw_quick_slot(key, at)
		elif key == KEY_Q:
			var item: int = game.ground_pickup_item(game.hero)
			if item >= 0:
				item_sprite(at + Vector2(16, 1), item, Vector2(31, 31))
				label_at(at + Vector2(5, 44), "Взять", 14, buttons[key].size.x - 9, Color("f1d19b"))
		elif key == KEY_PERIOD or key == KEY_P:
			var center := at + Vector2(buttons[key].size.x / 2.0, 30)
			if key == KEY_PERIOD:
				draw_arc(center, 12, 0, TAU, 20, Color("d1b78a"), 2)
				draw_line(center, center + Vector2(0, -7), Color("d1b78a"), 2)
				draw_line(center, center + Vector2(6, 3), Color("d1b78a"), 2)
			else:
				draw_colored_polygon(PackedVector2Array([center + Vector2(-7, -10), center + Vector2(10, 0), center + Vector2(-7, 10)]), Color("b7d7b2"))
		elif key == KEY_F and game.base and game.campaign_mode:
			station_icon(at + Vector2(13, 5), 1, 34)
			label_at(at + Vector2(4, 53), "Станции", 12, buttons[key].size.x - 7)
		elif key == KEY_F:
			var center: Vector2 = at + buttons[key].size / 2.0
			draw_circle(center, 17, Color("253b49"))
			var rune := PackedVector2Array([center + Vector2(0, -15), center + Vector2(11, 0), center + Vector2(0, 15), center + Vector2(-11, 0), center + Vector2(0, -15)])
			draw_polyline(rune, Color("8dd4d5"), 2)
			draw_polyline(PackedVector2Array([center + Vector2(4, -8), center + Vector2(-4, 1), center + Vector2(3, 1), center + Vector2(-3, 9)]), Color("f5d995"), 2.5)
		else:
			world_sprite(at + buttons[key].size * 0.18, 8 + HUD_KEYS.find(key), 6, buttons[key].size * 0.64)
	if tutorial_active and game.tutorial_step == 2 and game.base:
		tutorial_focus(Rect2(buttons[KEY_I].position, HUD_BUTTON_SIZE))

func tutorial_tip() -> String:
	if game.campaign_mode:
		return ""
	if not game.base:
		return "Коснись клетки, чтобы идти. Враг — цель атаки." if game.tutorial_step < 6 else ""
	match game.tutorial_step:
		0: return "Коснись подсвеченной клетки, чтобы идти."
		1: return "Коснись Миры, чтобы открыть торговлю."
		2: return "Открой рюкзак в правом нижнем углу."
		3: return "Выбери предмет в рюкзаке."
		4: return "Коснись ворот и выбери маршрут вылазки."
	return ""

func shop_row(index: int) -> Rect2:
	if shop_page == 0:
		var action := maxi(0, index - 1)
		return Rect2(45 + (action % 2) * 213, 369 + floori(action / 2.0) * 40, 207, 36)
	return shop_grid_row(HOME_COMPANION_ACTIONS.find(index) if game.campaign_mode and shop_page == 3 else index - shop_world_start(shop_page))

func shop_actions(page: int) -> Array:
	if page == 3 and game.campaign_mode:
		return HOME_COMPANION_ACTIONS
	return range(1 if page == 0 else 0, [6, 9, 12, 12, 5 if game.campaign_mode else 8][page])

func shop_world_start(page: int) -> int:
	return 4 if page == 3 and game.campaign_mode else 0

func shop_grid_row(index: int) -> Rect2:
	return Rect2(45 + (index % 2) * 213, 213 + floori(index / 2.0) * 43, 207, 38)

func merchant_item_bounds(index: int) -> Rect2:
	return Rect2(45 + (index % 7) * 60, 231 + floori(index / 7.0) * 48, 54, 43)

func merchant_close_bounds() -> Rect2:
	return Rect2(430, 506, 36, 36)

func shop_tap(at: Vector2) -> void:
	if merchant_close_bounds().has_point(at) or not Rect2(28, 146, 456, 409).has_point(at):
		confirm_rebirth = false
		trade_drafts = [[], []]
		sale_basket.clear()
		trade_pages = [0, 0]
		ability_open = false
		refresh()
		return
	if game.campaign_mode:
		if shop_page >= 0 and HOME_BACK.has_point(at):
			shop_page = -1
			confirm_rebirth = false
			game.message = ""
			return
		if shop_page == -1:
			var cells := home_service_cells()
			for index in cells.size():
				if home_service_row(index).has_point(at):
					open_home_service(cells[index])
					break
			return
		if shop_page in [1, 4] and HOME_BENCH_SWITCH.has_point(at):
			shop_page = 4 if shop_page == 1 else 1
			game.message = ""
			return
		if shop_page == 2 and game.relic.is_empty():
			if HOME_RELIC_TO_BENCH.has_point(at):
				open_home_service(Vector2i(10, 6))
			return
		if shop_page == 6:
			if HOME_TRADE_SUPPLIES.has_point(at):
				shop_page = 0
				return
			for index in HOME_SUPPLY_NAMES.size():
				if home_supply_row(index).has_point(at):
					if not game.buy_material(index):
						game.message = game.material_block(0, 0, Economy.MATERIAL_PRICES[index])
					break
			return
		if shop_page == 0 and HOME_TRADE_SUPPLIES.has_point(at):
			shop_page = 6
			game.message = ""
			return
		if shop_page == 5:
			if HOME_REBIRTH_ACTION.has_point(at):
				if confirm_rebirth:
					game.reincarnate()
					confirm_rebirth = false
				elif game.level >= World.REBIRTH_LEVEL:
					confirm_rebirth = true
			return
	else:
		for page in range(5):
			if Rect2(45 + page * 85, 161, 82, 42).has_point(at):
				confirm_rebirth = false
				shop_page = page
				return
	if shop_page == 0 and game.campaign_mode:
		trade_grid_tap(at)
		return
	if shop_page == 0:
		if MERCHANT_PREV.has_point(at) or MERCHANT_NEXT.has_point(at):
			var last_page := (Balance.ITEM_NAMES.size() - 1) / MERCHANT_PAGE_SIZE
			merchant_page = clampi(merchant_page + (1 if MERCHANT_NEXT.has_point(at) else -1), 0, last_page)
			return
		for slot in MERCHANT_PAGE_SIZE:
			var item := merchant_page * MERCHANT_PAGE_SIZE + slot
			if item < Balance.ITEM_NAMES.size() and merchant_item_bounds(slot).has_point(at):
				shop_copy = (shop_copy + 1) % game.item_count(item) if shop_item == item and game.item_count(item) > 1 else 0
				shop_item = item
				game.message = game.trade_block(item, 1, shop_copy)
				return
	var actions := shop_actions(shop_page)
	for index in actions:
		if not shop_row(index).has_point(at):
			continue
		var changed := false
		game.message = ""
		match shop_page:
			0:
				if index in [1, 2, 3]:
					changed = game.trade(shop_item, index - 1, shop_copy)
					shop_copy = mini(shop_copy, maxi(0, game.item_count(shop_item) - 1))
				if index == 4:
					game.cycle_auto_tidy()
					return
				if index == 5:
					game.toggle_item_protection(shop_item)
					return
			1:
				if index < 4:
					changed = game.queue_artisan(ARTISAN_RECIPES[index])
				elif index == 4:
					changed = game.claim_potion()
				elif index in [5, 6, 7, 8]:
					changed = game.craft_insert((index - 5) % 2, index >= 7)
			2:
				if index < Forge.ACTIONS.size():
					changed = Forge.apply(game, index, shop_socket)
				elif index == 10:
					shop_socket = 1 - shop_socket
					return
				elif index == 11:
					game.toggle_relic()
					return
			3:
				if index < 4:
					changed = game.select_route(index)
				elif index < 7:
					changed = game.recruit_companion(index - 3)
				elif index == 7:
					game.toggle_companion()
					return
				elif index == 8:
					if confirm_rebirth:
						changed = game.reincarnate()
						confirm_rebirth = false
					elif game.level >= World.REBIRTH_LEVEL:
						confirm_rebirth = true
						return
				elif index == 9:
					if audio_muted:
						audio_muted = false
						audio_level = 1
					elif audio_level < 3:
						audio_level += 1
					else:
						audio_muted = true
					apply_sound_level()
					play_sound("loot")
					save_preferences()
					return
				elif index == 10:
					game.cycle_companion_mode()
					return
				elif index == 11:
					open_bestiary()
					return
			4:
				if index < 4:
					changed = game.queue_artisan(Economy.BENCH_RECIPES[index])
				elif index == 4:
					changed = game.claim_craft()
				elif index < 8:
					changed = game.buy_material(index - 5)
		if not changed and game.message.is_empty():
			game.message = shop_block(shop_page, index)
		return

func shop_block(page: int, index: int) -> String:
	match page:
		1:
			if index < 4:
				return game.artisan_block(ARTISAN_RECIPES[index])
			if index == 4:
				return "Рюкзак заполнен" if game.finished_potions > 0 else "Готовых зелий пока нет"
			if not game.studied or not game.plots.values().has(3):
				return "Для вставок нужны кузница и изученные рецепты"
			if index >= 7:
				return "Нужно ещё %d вставок I" % (2 - game.inserts[(index - 5) % 2][0])
			return game.material_block(0, 1, 3, 1)
		3:
			if index == 2: return "Победите хранителя Северной тропы"
			if index == 4: return "Нужно яйцо хранителя Северной тропы"
			if index == 5:
				if not game.fox_unlocked_by_progress() and 2 not in game.recruited:
					return "Сначала вернитесь через портал первого босса" if game.campaign_mode else "Победите хранителя Северной тропы"
				return game.material_block(3, 0, 8)
			if index == 6: return "Сначала изучите рецепты" if not game.studied else "Нужен свиток зачарования"
			if index == 8: return "Реинкарнация доступна с уровня 100"
		4:
			if index == 4: return "Готовых изделий нет или рюкзак заполнен"
			if index >= 5 and index < 8: return game.material_block(0, 0, Economy.MATERIAL_PRICES[index - 5])
	return "Действие сейчас недоступно"

func encounter_sprite(at: Vector2, index: int, size: float) -> void:
	var cycle := fposmod(clock + index * 0.78, 4.6)
	var gesture := clampf((cycle - 2.8) / 1.0, 0, 1)
	var acting := cycle >= 2.8 and cycle < 3.8
	var animated_at := at + Vector2(sin(clock * 2.1 + index) * size * 0.018, sin(clock * 3.5 + index * 1.3) * size * 0.022)
	var pose := walk_frame(gesture, index % 2) if acting else 0
	if index == 1:
		draw_courier(animated_at, size, 1, pose)
	else:
		draw_retro_cast(Rect2(animated_at, Vector2.ONE * size), [CARTOGRAPHER_CAST, 31, 32][index], pose)
	if index == 2:
		var lantern := animated_at + Vector2(size * 0.72, size * (0.59 - sin(gesture * PI) * 0.13))
		draw_circle(lantern, size * 0.14, Color(0.99, 0.63, 0.24, 0.12 + 0.04 * sin(clock * 7.0)))
		draw_rect(Rect2(lantern - Vector2(1, 2), Vector2(3, 4)), Color("ffd79a"))

func draw_courier(at: Vector2, size: float, facing: float, pose: int) -> void:
	draw_texture_rect_region(REN_ART, pose_bounds(Rect2(at, Vector2(size * facing, size)), pose), Rect2(posmod(pose_key(pose), 8) * ART_TILE, 0, ART_TILE, ART_TILE))

func encounter_option_bounds(index: int) -> Rect2:
	return Rect2(47, 332 + index * 57, 415, 49)

func encounter_tap(at: Vector2) -> void:
	if not Rect2(28, 146, 456, 409).has_point(at) or Rect2(414, 154, 52, 49).has_point(at):
		encounter_open = -1
		refresh()
		return
	for index in game.encounter_options(encounter_open):
		if encounter_option_bounds(index).has_point(at):
			var floor_before: int = game.floor_no
			var ringing: bool = index == 0 and game.features.get(game.hero) == "resonance_bell"
			if game.resolve_encounter(encounter_open, index):
				if ringing:
					bell_cell = game.hero
					bell_floor = floor_before
					bell_run = game.run_id
					bell_at = clock
					play_sound("bell")
				encounter_open = -1
				if game.floor_no != floor_before:
					route.clear()
					route_paused = false
					camera_panned = false
					sliding = false
					hero_display = Vector2(game.hero)
					enemy_motion.clear()
					enemy_gait.clear()
					effects.clear()
					play_sound("transition")
				else:
					play_combat()
				if game.base:
					reset_town_after_route()
			refresh()
			return

func draw_encounter() -> void:
	panel(Rect2(28, 146, 456, 409))
	var index := encounter_open
	var hunt := index == Hunts.ENCOUNTER
	var descent := index == FirstDescent.ENCOUNTER
	var dialogue: Array = game.first_descent_dialogue() if descent else (game.hunt_dialogue() if hunt else [Encounters.TEXT[index], Encounters.OPTIONS[index]])
	label_at(Vector2(47, 189), game.encounter_name(index, game.hero), 23, 360)
	panel(Rect2(414, 154, 52, 49))
	label_at(Vector2(430, 188), "×", 25)
	if hunt:
		draw_hunt_npc(Vector2(53, 212), 88)
		draw_wrapped(Vector2(156, 216), dialogue[0], 17, 303)
	elif descent:
		item_sprite(Vector2(56, 221), {2: 54, 5: 56, 8: 47, FirstDescent.SALT_FORK_FLOOR: FirstDescent.SALT_REWARD}[game.floor_no], Vector2(70, 70))
		draw_wrapped(Vector2(143, 211), dialogue[0], 16, 312)
	elif index == 3:
		draw_texture_rect(BELL_ART, Rect2(48, 212, 93, 93), false)
		draw_wrapped(Vector2(150, 215), dialogue[0], 17, 310)
	elif index < 3:
		encounter_sprite(Vector2(46, 205), index, 112)
		draw_wrapped(Vector2(161, 216), dialogue[0], 17, 303)
	else:
		draw_wrapped(Vector2(48, 242), dialogue[0], 18, 414)
	var reward_choice: bool = hunt and game.features.get(game.hero) == "hunt_done"
	for option in game.encounter_options(index):
		var bounds := encounter_option_bounds(option)
		panel(bounds)
		if reward_choice and option < 2:
			var item: int = game.hunt_rewards()[option]
			item_sprite(bounds.position + Vector2(9, 4), item, Vector2(40, 40))
			label_at(bounds.position + Vector2(56, 17), dialogue[1][option], 13, 345, Color("d8b289"))
			draw_wrapped(bounds.position + Vector2(56, 37), Balance.ITEM_NAMES[item], 17, 345)
		else:
			label_at(bounds.position + Vector2(13, 32), dialogue[1][option], 17, 388)
	label_at(Vector2(47, 534), game.message, 15, 412)

func draw_hunt_npc(at: Vector2, size: float) -> void:
	var pose := 1 + int(clock * 4) % 3 if fposmod(clock, 4.0) < 0.75 else 0
	draw_retro_cast(Rect2(at, Vector2.ONE * size), Hunts.order(game.floor_no)[5], pose, Color("f2d6ab"))

func open_bestiary() -> void:
	bestiary_open = true
	bestiary_entry = -1
	bestiary_page = 0
	attack_target = null
	refresh()

func bestiary_row(index: int) -> Rect2:
	return Rect2(47, 207 + index * 44, 418, 40)

func bestiary_key(index: int) -> String:
	return Bestiary.KEYS[index] if index < Bestiary.KEYS.size() else "species_%d" % (index - Bestiary.KEYS.size())

func bestiary_name(index: int) -> String:
	return Bestiary.ENTRIES[index][0] if index < Bestiary.KEYS.size() else Depths.name_of(index - Bestiary.KEYS.size())

func draw_retro_cast(bounds: Rect2, index: int, pose: int, tint := Color.WHITE) -> void:
	var tile := pose_key(pose) * 43 + index
	var source := Rect2((tile % 32) * ART_TILE, (tile / 32) * ART_TILE, ART_TILE, ART_TILE)
	draw_texture_rect_region(RETRO_CAST, pose_bounds(bounds, pose), source, tint)

func boss_sprite(bounds: Rect2, tint: Color, facing: int, frame: int) -> void:
	var index := Campaign.boss_index(game.floor_no)
	var sprite_bounds := Rect2(bounds.position, Vector2(bounds.size.x * facing, bounds.size.y))
	draw_texture_rect_region(CAMPAIGN_BOSS_ART, sprite_bounds, Rect2(frame * 64, index * 64, 64, 64), tint)

func draw_boss_hud() -> void:
	if game.base or not game.campaign_mode or not Campaign.is_boss(game.floor_no):
		return
	var bounds := world_rect()
	var width := minf(bounds.size.x - 24, 383)
	var frame := Rect2(bounds.get_center().x - width / 2, bounds.position.y + 9, width, 57)
	var left := frame.position + Vector2(12, 0)
	if boss_victory_floor == game.floor_no and boss_victory_run == game.run_id and clock >= boss_victory_at and clock < boss_victory_at + 4.0:
		panel(frame)
		label_at(left + Vector2(0, 22), "Победа над боссом", 19, width - 24, Color("f5d284"))
		label_at(left + Vector2(0, 44), boss_victory_name + " · телепорт открыт", 14, width - 24)
		return
	for cell in game.enemies:
		var boss: Dictionary = game.enemies[cell]
		if not boss.has("boss_profile") or not (render_visible(cell) or game.special_room.has_point(game.hero)):
			continue
		var enraged: bool = boss.hp * 2 <= boss.max_hp
		var text: String = Campaign.attack_name(game.floor_no, boss.get("boss_warning_profile", boss.boss_profile)) + " · уклонитесь" if boss.has("boss_warning") else ("Ярость" if enraged else "Босс")
		panel(frame)
		label_at(left + Vector2(0, 19), boss.boss_name, 17, width - 24)
		hud_meter(Rect2(left + Vector2(0, 25), Vector2(width - 24, 9)), boss.hp, boss.max_hp, Color("db6158") if enraged else Color("b45462"))
		label_at(left + Vector2(0, 50), text, 13, width - 105, Color(Campaign.BOSS_COLORS[boss.get("boss_warning_profile", boss.boss_profile)]))
		label_at(left + Vector2(width - 101, 50), "%d/%d" % [boss.hp, boss.max_hp], 13, 77)
		return

func enemy_art(kind: int, species: int, pose: int) -> Array:
	if species == Depths.RAT:
		return [CAVE_MOUSE, Rect2i(pose * ART_TILE, 0, ART_TILE, ART_TILE)]
	if species in range(Depths.BANDIT, Depths.BRIGAND + 1):
		return [BANDITS_ART, Rect2i((species - Depths.BANDIT) * ART_TILE, pose * ART_TILE, ART_TILE, ART_TILE)]
	if species in range(6):
		return [RETRO_ENEMIES, Rect2i(species * ART_TILE, pose * ART_TILE, ART_TILE, ART_TILE)]
	var index := species - 4 if species >= 6 else 36 + clampi(kind, 0, 3)
	var tile := pose * 43 + index
	return [RETRO_CAST, Rect2i((tile % 32) * ART_TILE, (tile / 32) * ART_TILE, ART_TILE, ART_TILE)]

func enemy_sprite(bounds: Rect2, kind: int, species := -1, tint := Color.WHITE, facing := 1, pose := 0) -> void:
	bounds.size.x *= facing
	var art := enemy_art(kind, species, pose_key(pose))
	draw_texture_rect_region(art[0], pose_bounds(bounds, pose), art[1], tint)

func bestiary_enemy(index: int) -> Vector2i:
	if index >= Bestiary.KEYS.size():
		var species := index - Bestiary.KEYS.size()
		return Vector2i(Depths.role(species), species)
	return Vector2i(mini(index, 3), -1)

func bestiary_sprite(point: Vector2, index: int, size: float) -> void:
	var enemy := bestiary_enemy(index)
	enemy_sprite(Rect2(point, Vector2.ONE * size), enemy.x, enemy.y)

func bestiary_tap(at: Vector2) -> void:
	if Rect2(298, 152, 108, 46).has_point(at):
		bestiary_open = false
		open_run_overlay("journal")
		return
	if Rect2(416, 151, 49, 48).has_point(at) or not Rect2(28, 146, 456, 409).has_point(at):
		bestiary_open = false
		refresh()
	elif bestiary_entry >= 0:
		if Rect2(47, 498, 155, 44).has_point(at):
			bestiary_entry = -1
	elif Rect2(47, 514, 77, 34).has_point(at):
		bestiary_page = maxi(0, bestiary_page - 1)
	elif Rect2(388, 514, 77, 34).has_point(at):
		bestiary_page = mini((Bestiary.KEYS.size() + Depths.species_count() - 1) / 7, bestiary_page + 1)
	else:
		for row in range(7):
			var index := bestiary_page * 7 + row
			if index < Bestiary.KEYS.size() + Depths.species_count() and bestiary_row(row).has_point(at) and game.bestiary.get(bestiary_key(index), 0) > 0:
				bestiary_entry = index
				break

func draw_bestiary() -> void:
	panel(Rect2(28, 146, 456, 409))
	label_at(Vector2(48, 188), "Бестиарий", 24)
	panel(Rect2(298, 152, 108, 46))
	label_at(Vector2(310, 181), "Журнал боя", 14, 92)
	if bestiary_entry < 0:
		for row in range(7):
			var index := bestiary_page * 7 + row
			if index >= Bestiary.KEYS.size() + Depths.species_count():
				break
			var bounds := bestiary_row(row)
			var total: int = game.bestiary.get(bestiary_key(index), 0)
			panel(bounds)
			if total > 0:
				bestiary_sprite(bounds.position + Vector2(7, 3), index, 34)
				label_at(bounds.position + Vector2(49, 26), bestiary_name(index), 17, 302)
				label_at(bounds.position + Vector2(360, 26), "×%d" % total, 16, 49)
			else:
				label_at(bounds.position + Vector2(14, 26), "Откроется после победы", 16, 380, Color("aab4bd"))
		panel(Rect2(47, 514, 77, 34))
		panel(Rect2(388, 514, 77, 34))
		label_at(Vector2(69, 538), "‹", 23)
		label_at(Vector2(409, 538), "›", 23)
		label_at(Vector2(229, 538), "%d / %d" % [bestiary_page + 1, (Bestiary.KEYS.size() + Depths.species_count() + 6) / 7], 16)
	else:
		bestiary_sprite(Vector2(48, 211), bestiary_entry, 86)
		draw_wrapped(Vector2(147, 223), bestiary_name(bestiary_entry), 22, 310)
		label_at(Vector2(147, 292), "Побед: %d" % game.bestiary[bestiary_key(bestiary_entry)], 16)
		if bestiary_entry < Bestiary.KEYS.size():
			var entry: Array = Bestiary.ENTRIES[bestiary_entry]
			draw_wrapped(Vector2(48, 318), entry[1], 18, 410)
			draw_wrapped(Vector2(48, 395), entry[2], 18, 410, Color("ead096"))
		elif bestiary_entry - Bestiary.KEYS.size() >= Depths.RAT:
			var species := bestiary_entry - Bestiary.KEYS.size()
			draw_wrapped(Vector2(48, 318), Depths.EARLY_NOTES[species - Depths.RAT], 18, 410)
		else:
			var species := bestiary_entry - Bestiary.KEYS.size()
			draw_wrapped(Vector2(48, 318), Depths.ZONES[species / 2], 18, 410)
			var tips := ["Подходит для внезапной атаки со спины.", "Дальнобойный заклинатель замечает вас через открытые проходы.", "Уходите с линии удара при замахе.", "Устойчив к стрелам и ножам. Попробуйте ближний бой.", "Забирает 1 ману при попадании.", "Спрячьтесь за углом, чтобы сбить преследование."]
			draw_wrapped(Vector2(48, 393), tips[Depths.behavior(species)], 17, 410, Color("ead096"))
		panel(Rect2(47, 498, 155, 44))
		label_at(Vector2(60, 527), "К списку", 17)
	panel(Rect2(416, 151, 49, 48))
	label_at(Vector2(433, 184), "×", 25)

func station_icon(at: Vector2, index: int, size: float) -> void:
	draw_texture_rect_region(HOME_STATION_ICONS, Rect2(at.round(), Vector2.ONE * size), Rect2(index * 24, 0, 24, 24))

func draw_home_directory() -> void:
	label_at(Vector2(45, 179), "Дом-пещера", 25, 405)
	label_at(Vector2(45, 202), "Выберите станцию", 15, 405, Color("d9b786"))
	var cells := home_service_cells()
	for index in cells.size():
		var entry := home_service(cells[index])
		var card := home_service_row(index)
		panel(card)
		station_icon(card.position + Vector2(6, 14), entry[3], 33)
		label_at(card.position + Vector2(44, 21), entry[0], 14, 158)
		draw_wrapped(card.position + Vector2(44, 40), entry[1], 12, 155, Color("d5bd98"))
	draw_shop_close()

func draw_station_header() -> void:
	var names := ["Торговец Мира", "Верстак · зелья и руны", "Кузница печати", "Спутники", "Верстак · снаряжение", "Алтарь возрождения", "Материалы Миры"]
	var icon := [0, 1, 2, 3, 1, 6, 0]
	station_icon(Vector2(44, 159), icon[shop_page], 30)
	label_at(Vector2(82, 181), names[shop_page], 20, 267)
	panel(HOME_BACK)
	label_at(HOME_BACK.position + Vector2(8, 23), "‹ Станции", 14, 90)

func draw_locked_seal_station() -> void:
	item_sprite(Vector2(54, 222), 116, Vector2(73, 73))
	label_at(Vector2(143, 239), "Печать хранителя", 21, 305)
	var hint := "Чертёж уже есть. Закажите печать на верстаке." if game.relic_blueprint else "Победите босса и вернитесь через его портал с чертежом. На верстаке из него можно изготовить печать."
	draw_wrapped(Vector2(145, 266), hint, 15, 304)
	panel(HOME_RELIC_TO_BENCH)
	label_at(HOME_RELIC_TO_BENCH.position + Vector2(12, 32), "Перейти к верстаку", 17, 374)
	draw_shop_close()

func draw_rebirth_station() -> void:
	draw_wrapped(Vector2(51, 238), "Реинкарнация сбрасывает уровень, характеристики, мастерство и таланты. Имущество остаётся, а герой получает постоянные +3 здоровья.", 17, 402)
	panel(HOME_REBIRTH_ACTION)
	var text := "Подтвердить реинкарнацию" if confirm_rebirth else ("Начать реинкарнацию" if game.level >= World.REBIRTH_LEVEL else "Нужен уровень %d" % World.REBIRTH_LEVEL)
	label_at(HOME_REBIRTH_ACTION.position + Vector2(11, 33), text, 17, 365)
	draw_fitted_note(Vector2(48, 505), game.message, 14, 370, 29)
	draw_shop_close()

func home_supply_row(index: int) -> Rect2:
	return Rect2(48, 263 + index * 64, 416, 55)

func draw_material_vendor() -> void:
	panel(HOME_TRADE_SUPPLIES)
	label_at(HOME_TRADE_SUPPLIES.position + Vector2(8, 18), "‹ Торговля", 12, 122)
	label_at(Vector2(49, 237), "Золото %d · доставка на склад" % game.gold, 17, 404)
	for index in HOME_SUPPLY_NAMES.size():
		var card := home_supply_row(index)
		panel(card)
		item_sprite(card.position + Vector2(8, 8), HOME_SUPPLY_ICONS[index], Vector2(37, 37))
		label_at(card.position + Vector2(56, 23), HOME_SUPPLY_NAMES[index], 16, 215)
		label_at(card.position + Vector2(56, 44), "В запасе %d" % [game.wood, game.stone, game.ore][index], 13, 215, Color("cdbca3"))
		label_at(card.position + Vector2(285, 34), "Купить · %d зол." % Economy.MATERIAL_PRICES[index], 14, 122, Color("ebc78a"))
	draw_fitted_note(Vector2(49, 507), game.message, 14, 368, 29)
	draw_shop_close()

func bench_card(index: int) -> Rect2:
	var width := 116 if is_portrait() else 112
	return Rect2(16 + (index % 4) * width, 105 + (index / 4) * 91, width - 7, 83)

func bench_result() -> Rect2:
	return Rect2(16, 297, 480, 268) if is_portrait() else Rect2(483, 62, 429, 269)

func bench_action() -> Rect2:
	var result := bench_result()
	return Rect2(result.position + Vector2(12, 208), Vector2(result.size.x - 24, 48))

func bench_queue() -> Rect2:
	return Rect2(16, 575, 480, 209) if is_portrait() else Rect2(16, 341, 896, 147)

func bench_tabs(index: int) -> Rect2:
	return Rect2(16 + index * 159, 55, 152, 40)

func bench_header(index: int) -> Rect2:
	var right := expanded_canvas().size.x
	return [Rect2(right - 264, 12, 105, 38), Rect2(right - 152, 12, 96, 38), Rect2(right - 48, 12, 32, 38)][index]

func bench_collect(index: int) -> Rect2:
	var area := bench_queue()
	return Rect2(area.position + Vector2(11 + index * area.size.x / 3, 99), Vector2(area.size.x / 3 - 15, 38))

func bench_recipe(tab: int, index: int) -> String:
	if tab == 1:
		return Economy.BENCH_RECIPES[index]
	return ARTISAN_RECIPES[index] if index < ARTISAN_RECIPES.size() else ""

func bench_ingredients(tab: int, index: int) -> Array:
	var recipe := bench_recipe(tab, index)
	var counts: Array = [game.wood, game.stone, game.gold, game.ore, game.planks, game.ingots, game.inserts[0][0], game.inserts[1][0]]
	var needs: Array
	if not recipe.is_empty():
		var cost: Vector3i = Economy.ORDERS[recipe].cost
		needs = [cost.x, cost.y, cost.z, int(recipe == "ingot"), 2 * int(recipe == "cloak"), 2 * int(recipe == "helmet"), 0, 0]
	elif index < 6:
		needs = [0, 1, 3, 1, 0, 0, 0, 0]
	else:
		needs = [0, 0, 0, 0, 0, 0, 2 * int(index == 6), 2 * int(index == 7)]
	var result := []
	for id in needs.size():
		if needs[id] > 0:
			result.append([id, counts[id], needs[id]])
	return result

func bench_block(tab: int, index: int) -> String:
	var recipe := bench_recipe(tab, index)
	if not recipe.is_empty():
		return game.artisan_block(recipe)
	if not game.studied or not game.plots.values().has(3):
		return "Нужны изученные рецепты и кузница"
	for ingredient in bench_ingredients(tab, index):
		if ingredient[1] < ingredient[2]:
			return "Не хватает материалов"
	return ""

func bench_tap(at: Vector2) -> void:
	if not expanded_canvas().has_point(at) or bench_header(2).has_point(at):
		ability_open = false
		refresh()
		return
	if bench_header(0).has_point(at) or bench_header(1).has_point(at):
		shop_page = -1 if bench_header(0).has_point(at) else 6
		game.message = ""
		refresh()
		return
	for tab in 2:
		if bench_tabs(tab).has_point(at):
			shop_page = 1 if tab == 0 else 4
			game.message = ""
			queue_redraw()
			return
	var tab := int(shop_page == 4)
	for index in BENCH_CARDS[tab].size():
		if bench_card(index).has_point(at):
			bench_selection[tab] = index
			game.message = ""
			queue_redraw()
			return
	if bench_action().has_point(at):
		var index: int = bench_selection[tab]
		var recipe := bench_recipe(tab, index)
		game.settle_town()
		var block := bench_block(tab, index)
		if not block.is_empty():
			game.message = block
		elif not recipe.is_empty():
			game.queue_artisan(recipe)
		else:
			game.craft_insert((index - 4) % 2, index >= 6)
	for index in 3:
		if bench_collect(index).has_point(at):
			game.settle_town()
			var item := [0, 9, 5][index] as int
			var ready: bool = game.finished_potions > 0 if index == 0 else item in game.craft_outputs
			if not ready:
				game.message = "Пока ничего не готово"
			elif not (game.claim_potion() if index == 0 else game.claim_craft(game.craft_outputs.find(item))):
				game.message = "Рюкзак заполнен"
			elif index == 0:
				game.message = "Лечебное зелье в рюкзаке"
	refresh()

func draw_bench() -> void:
	panel(expanded_canvas())
	label_at(Vector2(17, 38), "Верстак", 25, 201)
	for index in 3:
		var button := bench_header(index)
		panel(button)
		label_at(button.position + Vector2(8, 24), ["Станции", "Материалы", "×"][index], 14, button.size.x - 11)
	var tab := int(shop_page == 4)
	for index in 2:
		var button := bench_tabs(index)
		panel(button)
		if index == tab:
			draw_rect(button, Color("d9b786"), false, 2)
		label_at(button.position + Vector2(10, 25), ["Зелья и руны", "Снаряжение"][index], 16, 135)
	for index in BENCH_CARDS[tab].size():
		var card := bench_card(index)
		var entry: Array = BENCH_CARDS[tab][index]
		panel(card)
		item_sprite(card.position + Vector2((card.size.x - 42) / 2, 7), entry[1], Vector2(42, 42))
		draw_fitted_note(card.position + Vector2(7, 64), entry[0], 14, card.size.x - 13, 19)
		if index == bench_selection[tab]:
			draw_rect(card, Color("e4b976"), false, 2)
	if tab == 1:
		for slot in 2:
			var stock := Rect2(16 + slot * 219, 199, 210, 77)
			var material: Array = BENCH_MATERIALS[slot + 4]
			panel(stock)
			item_sprite(stock.position + Vector2(9, 15), material[1], Vector2(45, 45))
			label_at(stock.position + Vector2(63, 31), material[0], 16, 136)
			label_at(stock.position + Vector2(63, 55), "В запасе · %d" % [game.planks, game.ingots][slot], 14, 136, Color("dbb58c"))
	var index: int = bench_selection[tab]
	var item: Array = BENCH_CARDS[tab][index]
	var recipe := bench_recipe(tab, index)
	var area := bench_result()
	panel(area)
	item_sprite(area.position + Vector2(13, 10), item[1], Vector2(53, 53))
	label_at(area.position + Vector2(76, 33), item[0], 22, area.size.x - 88)
	var result_hint: String = {"research": "Открывает рецепты", "seal": "Готовая печать → кузница", "scroll": "Свиток → запас для чар", "cloak": "Обзор +1 · забрать внизу", "helmet": "Защита +1 · забрать внизу", "potion": "2 шт. · забрать внизу", "plank": "В запас досок", "ingot": "В запас слитков"}.get(recipe, "")
	if recipe.is_empty():
		var bonus := 1 + int(index >= 6)
		result_hint = "На печати: +%d %s · в запас" % [bonus, "урон" if index % 2 == 0 else "защита"]
	var duration := "%d сек." % game.artisan_duration(recipe) if not recipe.is_empty() else "Сразу"
	label_at(area.position + Vector2(76, 56), duration + " · " + result_hint, 15, area.size.x - 90, Color("dbb58c"))
	label_at(area.position + Vector2(13, 87), "Материалы · есть / нужно", 16, area.size.x - 27)
	var ingredients := bench_ingredients(tab, index)
	var width := (area.size.x - 24) / maxf(1, ingredients.size())
	for slot in ingredients.size():
		var ingredient: Array = ingredients[slot]
		var material: Array = BENCH_MATERIALS[ingredient[0]]
		var bounds := Rect2(area.position + Vector2(12 + slot * width, 94), Vector2(width - 5, 76))
		var enough: bool = ingredient[1] >= ingredient[2]
		panel(bounds)
		item_sprite(bounds.position + Vector2(6, 6), material[1], Vector2(28, 28))
		label_at(bounds.position + Vector2(6, 49), material[0], 14, bounds.size.x - 11)
		label_at(bounds.position + Vector2(6, 68), "%d / %d" % [ingredient[1], ingredient[2]], 15, bounds.size.x - 11, Color("a9d296") if enough else Color("ef927b"))
	var action := bench_action()
	var block := bench_block(tab, index)
	draw_fitted_note(area.position + Vector2(13, 191), block, 14, area.size.x - 24, 19)
	panel(action)
	if block.is_empty():
		draw_rect(action, Color("d9b786"), false, 2)
	label_at(action.position + Vector2(12, 30), "Изготовить" if recipe.is_empty() else "Добавить в очередь", 18, action.size.x - 24, Color("f6dcac") if block.is_empty() else Color("ac9f95"))
	draw_bench_queue()

func draw_bench_queue() -> void:
	var area := bench_queue()
	panel(area)
	label_at(area.position + Vector2(12, 25), "В работе · %d" % game.artisan_tasks.size(), 17, area.size.x - 20)
	if not game.artisan_tasks.is_empty():
		var task: Dictionary = game.artisan_tasks[0]
		var now := int(Time.get_unix_time_from_system())
		var remaining := maxi(0, int(task.end) - now)
		var progress := clampf(float(now - int(task.start)) / maxi(1, int(task.end) - int(task.start)), 0, 1)
		var bar := Rect2(area.position + Vector2(12, 56), Vector2(area.size.x - 24, 7))
		var label: String = {"research": "Рецепты", "potion": "Лечебное зелье", "seal": "Печать", "scroll": "Свиток чар", "plank": "Доска", "ingot": "Слиток", "cloak": "Плащ тени", "helmet": "Шлем дозора"}.get(task.kind, "")
		label_at(area.position + Vector2(12, 48), "%s · %d сек." % [label, remaining], 14, area.size.x - 22)
		draw_rect(bar, Color("4a3a2f"))
		bar.size.x *= progress
		draw_rect(bar, Color("cda36c"))
	var stock := "Запас · доски %d · слитки %d · свитки %d" % [game.planks, game.ingots, game.enchant_scrolls]
	label_at(area.position + Vector2(12, 79), stock, 13, area.size.x - 24, Color("dbb58c"))
	draw_fitted_note(area.position + Vector2(12, 94), game.message, 12, area.size.x - 24, 15)
	for index in 3:
		var button := bench_collect(index)
		var item := [0, 9, 5][index] as int
		var count: int = game.finished_potions if index == 0 else game.craft_outputs.count(item)
		panel(button)
		item_sprite(button.position + Vector2(7, 6), item, Vector2(27, 27))
		label_at(button.position + Vector2(39, 15), ["Зелья ×%d", "Плащи ×%d", "Шлемы ×%d"][index] % count, 13, button.size.x - 42, Color("edd4ae") if count > 0 else Color("a99b91"))
		label_at(button.position + Vector2(39, 30), "Забрать" if count > 0 else "Нет готовых", 12, button.size.x - 42, Color("e6c187") if count > 0 else Color("a99b91"))

func service_card(index: int, columns: int) -> Rect2:
	var width := (expanded_canvas().size.x - 26) / columns
	return Rect2(13 + (index % columns) * width, 192 + (index / columns) * 63, width - 7, 57)

func seal_socket_card(index: int) -> Rect2:
	return Rect2(13 + index * 149, 120, 142, 49)

func service_footer(index: int) -> Rect2:
	var canvas := expanded_canvas().size
	return Rect2(13 + index * 197, canvas.y - 62, 187, 45)

func service_card_tap(at: Vector2) -> void:
	if not expanded_canvas().has_point(at) or bench_header(2).has_point(at):
		ability_open = false
	elif bench_header(0).has_point(at):
		shop_page = -1
	elif shop_page == 2:
		if game.relic.is_empty():
			if service_card(0, 2).has_point(at):
				open_home_service(Vector2i(10, 6))
				bench_selection[0] = 2
		else:
			for socket in 2:
				if seal_socket_card(socket).has_point(at):
					shop_socket = socket
					game.message = ""
			for index in Forge.ACTIONS.size():
				if service_card(index, 2 if is_portrait() else 4).has_point(at):
					Forge.apply(game, index, shop_socket)
			if service_footer(0).has_point(at):
				game.toggle_relic()
	elif shop_page == 3:
		for index in 3:
			if companion_card(index).has_point(at):
				game.message = ""
				if not game.recruit_companion(index + 1):
					game.message = companion_need(index + 1)
		if service_footer(0).has_point(at):
			game.toggle_companion()
		if service_footer(1).has_point(at):
			game.cycle_companion_mode()
	refresh()

func companion_card(index: int) -> Rect2:
	var width := (expanded_canvas().size.x - 26) / 3
	return Rect2(13 + index * width, 93, width - 6, 233)

func companion_need(kind: int) -> String:
	if kind == game.companion:
		return "Выбран"
	if kind in game.recruited:
		return "Взять с собой"
	match kind:
		1: return "Нужно яйцо босса" if game.egg == 0 else "Приручить за яйцо"
		2: return "После первого босса" if not game.fox_unlocked_by_progress() else "3 дерева · 8 зол."
	return "Изучить рецепты" if not game.studied else "1 свиток чар"

func draw_service_cards() -> void:
	panel(expanded_canvas())
	label_at(Vector2(15, 36), "Кузница печати" if shop_page == 2 else "Спутники", 20, 230)
	for index in [0, 2]:
		var button := bench_header(index)
		panel(button)
		label_at(button.position + Vector2(8, 24), "Станции" if index == 0 else "×", 14)
	var notice := Vector2(14, expanded_canvas().size.y - 81)
	if shop_page == 3:
		for index in 3:
			var kind := index + 1
			var card := companion_card(index)
			panel(card)
			if game.companion == kind:
				draw_rect(card, Color("d9b786"), false, 2)
			var art_size := minf(94, card.size.x - 20)
			draw_retro_cast(Rect2(card.position + Vector2((card.size.x - art_size) / 2, 12), Vector2.ONE * art_size), 33 + index, int(clock * 5) % 4)
			draw_fitted_note(card.position + Vector2(8, 128), ["Скальный птенец", "Лис", "Светляк"][index], 18, card.size.x - 16, 32)
			draw_fitted_note(card.position + Vector2(8, 163), ["Прикрывает героя", "Помогает атаковать", "Поддерживает магию"][index], 14, card.size.x - 16, 31)
			draw_fitted_note(card.position + Vector2(8, 208), companion_need(kind), 14, card.size.x - 16, 23)
		for index in 2:
			var btn := service_footer(index)
			panel(btn)
			var mode: String = ["С героем" if game.companion_active and game.companion > 0 else "Дома", ["Атака", "Оборона", "Поддержка"][posmod(game.companion_mode(), 3)]][index]
			label_at(btn.position + Vector2(7, 28), mode, 16, 172)
	else:
		item_sprite(Vector2(15, 53), 116, Vector2(57, 57))
		label_at(Vector2(82, 73), "Печать хранителя", 22, 355)
		label_at(Vector2(82, 101), "Отдельный предмет · бонус действует с любым оружием", 14, expanded_canvas().size.x - 94)
		if game.relic.is_empty():
			draw_wrapped(Vector2(16, 138), "Изготовьте печать на верстаке." if game.relic_blueprint else "Чертёж выдаётся за победу над боссом и возвращение через его портал.", 16, expanded_canvas().size.x - 32)
			var go := service_card(0, 2)
			panel(go)
			label_at(go.position + Vector2(8, 35), "К верстаку", 17)
		else:
			for socket in 2:
				var bounds := seal_socket_card(socket)
				var gem: Array = game.relic.sockets[socket]
				panel(bounds)
				if socket == shop_socket:
					draw_rect(bounds, Color("d9b786"), false, 2)
				if not gem.is_empty():
					item_sprite(bounds.position + Vector2(8, 8), [121, 122, ICON_RUNE_II, ICON_GEM_II][gem[0] + 2 * gem[1]], Vector2(31, 31))
				label_at(bounds.position + Vector2(43 if not gem.is_empty() else 8, 31), "Гнездо %d" % (socket + 1), 15)
			draw_wrapped(Vector2(318, 136), "Ур. %d · Заточка +%d" % [game.relic.level, game.relic.temper], 13, expanded_canvas().size.x - 327)
			draw_wrapped(Vector2(318, 157), "+%d урон · +%d защита" % [game.relic_damage(), game.relic_guard()], 13, expanded_canvas().size.x - 327)
			var captions := ["Уровень", "Заточка", "Сила · общий урон", "Ловкость · стрелы", "Мудрость · посох", "Зачарование", "Вставить руну", "Вставить камень", "Извлечь вставку", "Бонус кольчуги II"]
			var icons := [116, 123, 2, 52, 56, 112, 121, 122, 122, 116]
			for index in Forge.ACTIONS.size():
				var bounds := service_card(index, 2 if is_portrait() else 4)
				panel(bounds)
				item_sprite(bounds.position + Vector2(5, 9), icons[index], Vector2(38, 38))
				label_at(bounds.position + Vector2(47, 22), captions[index], 15, bounds.size.x - 51)
				var price := relic_action_price(index)
				if index in [6, 7]:
					var inserted_rank: int = 2 if game.inserts[index - 6][1] > 0 else 1
					price = "%s · +%d %s" % ["II" if inserted_rank == 2 else "I", inserted_rank, "урон" if index == 6 else "защита"]
				label_at(bounds.position + Vector2(47, 44), price, 13, bounds.size.x - 51, Color("e6c187"))
			var toggle := service_footer(0)
			panel(toggle)
			label_at(toggle.position + Vector2(8, 28), "Снять печать" if game.relic.equipped else "Надеть печать", 16)
			var note_y := 533 if is_portrait() else 395
			draw_fitted_note(Vector2(15, note_y), "Руна I / II: +1 / +2 урона. Камень I / II: +1 / +2 защиты. На экипировке вставки дают 4% / 8% вампиризма или уклонения.", 14, expanded_canvas().size.x - 30, 43)
	draw_fitted_note(notice, game.message, 14, expanded_canvas().size.x - 30, 22)

func draw_shop() -> void:
	panel(Rect2(28, 146, 456, 409))
	if game.campaign_mode:
		if shop_page == -1:
			draw_home_directory()
			return
		draw_station_header()
		if shop_page == 2 and game.relic.is_empty():
			draw_locked_seal_station()
			return
		if shop_page == 5:
			draw_rebirth_station()
			return
		if shop_page == 6:
			draw_material_vendor()
			return
	else:
		var pages := ["Торговец", "Ремесло", "Печать", "Мир", "Посёлок"]
		for page in range(5):
			var bounds := Rect2(45 + page * 85, 161, 82, 42)
			panel(bounds)
			if shop_page == page:
				draw_rect(bounds, Color("dab287"), false, 2)
			label_at(bounds.position + Vector2(9, 28), pages[page], 14)
	var rows: Array = []
	var status := ""
	match shop_page:
		0:
			draw_merchant()
			if game.campaign_mode:
				panel(HOME_TRADE_SUPPLIES)
				label_at(HOME_TRADE_SUPPLIES.position + Vector2(8, 18), "Материалы ›", 12, 122)
			return
		1:
			rows = ["Открыть рецепты", "Сварить 2 зелья лечения", "Создать печать", "Свиток зачарования", "Забрать зелье ×%d" % game.finished_potions, "Руна I · урон +1", "Камень I · защита +1", "Руна II · урон +2", "Камень II · защита +2"]
			status = "В наличии  %d дер.  %d кам.  %d зол.  %d руды" % [game.wood, game.stone, game.gold, game.ore]
		2:
			rows = Forge.ACTIONS.duplicate()
			rows[0] = "Уровень · +1 урон"
			rows[1] = "Заточка · +1 урон"
			rows[5] = "Зачаровать · +1 урон"
			rows[6] = "Руна · урон +1/+2"
			rows[7] = "Камень · защита +1/+2"
			var socket_name := "пусто"
			if not game.relic.is_empty() and not game.relic.sockets[shop_socket].is_empty():
				var gem: Array = game.relic.sockets[shop_socket]
				socket_name = ("%s %s" % ["руна" if gem[0] == 0 else "камень", "II" if gem[1] else "I"])
			rows.append("Гнездо %d: %s →" % [shop_socket + 1, socket_name])
			rows.append("Снять / надеть печать")
			if game.relic.is_empty():
				status = "Создайте печать по чертежу хранителя"
			else:
				var item: Dictionary = game.relic
				status = "Ур. %d +%d · урон +%d · защита +%d · перековок %d" % [item.level, item.temper, game.relic_damage(), game.relic_guard(), item.reforges] if item.equipped else "Печать снята · экипируйте её внизу"
		3:
			rows = World.ROUTES.duplicate()
			if not game.frontier_cleared:
				rows[2] = "Острова · дозорный"
			rows.append_array(["Яйцо: скальный птенец", "Приручить лиса · 3д 8з", "Светляк · свиток", "Спутник: " + ("с героем" if game.companion_active and game.companion > 0 else "в убежище"), "Подтвердить сброс уровня" if confirm_rebirth else "Реинкарнация · ур. 100", "Звук: " + ("выкл." if audio_muted else ["тихо", "средне", "громко"][audio_level - 1]), ["Атака", "Оборона", "Поддержка"][game.companion_mode()] + " · ранг %d" % game.companion_rank(), "Бестиарий"])
			status = "Спутник: %s" % ["—", "птенец", "лис", "светляк"][game.companion]
			if not game.campaign_mode:
				status = "Маршрут: %s · %s" % [World.ROUTES[game.next_route], status]
		4:
			rows = ["Доска · 3 дерева", "Слиток · дерево, руда, 1з", "Плащ · 2 доски, 4з", "Шлем · 2 слитка, камень, 5з", "Забрать изделие ×%d" % game.craft_outputs.size(), "Купить дерево ×3 · 4з", "Купить камень ×3 · 5з", "Купить руду ×2 · 7з"]
			status = "Доски %d · слитки %d" % [game.planks, game.ingots]
	if game.campaign_mode and shop_page == 2:
		label_at(Vector2(45, 204), status, 13, 420, Color("e1b77a"))
		status = "Выберите гнездо перед установкой вставки"
	var actions := shop_actions(shop_page)
	for index in actions:
		var bounds := shop_row(index)
		panel(bounds)
		var highlighted: bool = shop_page == 2 and index < Forge.ACTIONS.size() and not Forge.block(game, index, shop_socket).is_empty()
		var icons := [
			[],
			[ICON_RECIPE_BOOK, 0, 116, 112, 0, 121, 122, ICON_RUNE_II, ICON_GEM_II],
			[2, 2, 11, 11, 104, 112, 121, 122, 122, 121, 122, 12],
			[112, 112, 112, 112, 12, 12, 12, 108, 112, 12, 108, 112],
			[ICON_PLANK, ICON_INGOT, 9, 5, 112, 117, 118, ICON_ORE],
		]
		var icon: int = icons[shop_page][index]
		item_sprite(bounds.position + Vector2(5, 6), icon, Vector2(25, 25))
		var text_x := 34
		if shop_page == 1 or (game.campaign_mode and shop_page in [2, 4]):
			var caption: String = rows[index]
			var price := artisan_price(index)
			if shop_page == 2:
				price = relic_action_price(index)
				if index in [2, 3, 4, 8, 9]:
					caption = caption.split(" · ")[0]
			elif shop_page == 4:
				price = craft_supply_price(index)
				if index != 4:
					caption = caption.split(" · ")[0]
			label_at(bounds.position + Vector2(text_x, 15), caption, 13, bounds.size.x - text_x - 5)
			label_at(bounds.position + Vector2(text_x, 31), price, 11, bounds.size.x - text_x - 5, Color("e1b77a") if not highlighted else Color("ad9f94"))
		elif game.campaign_mode and shop_page == 3:
			var titles := {4: "Скальный птенец", 5: "Лис", 6: "Светляк", 7: "Участие в вылазке", 10: "Режим спутника"}
			var hints := {
				4: "Нужно яйцо босса" if 1 not in game.recruited else "Выбрать птенца",
				5: ("3 дерева · 8 зол." if game.fox_unlocked_by_progress() else "После первого босса") if 2 not in game.recruited else "Выбрать лиса",
				6: "Рецепты и 1 свиток" if 3 not in game.recruited else "Выбрать светляка",
				7: "С героем" if game.companion_active and game.companion > 0 else "В убежище",
				10: rows[10],
			}
			label_at(bounds.position + Vector2(text_x, 15), titles[index], 13, bounds.size.x - text_x - 5)
			label_at(bounds.position + Vector2(text_x, 31), hints[index], 11, bounds.size.x - text_x - 5, Color("e1b77a"))
		else:
			label_at(bounds.position + Vector2(text_x, 26), rows[index], 15, bounds.size.x - text_x - 6, Color("a9adae") if highlighted else Color("f4e6c3"))
	if shop_page == 1 or (game.campaign_mode and shop_page == 4):
		var work := "Очередь пуста"
		if not game.artisan_tasks.is_empty():
			var task: Dictionary = game.artisan_tasks[0]
			work = "Заказов %d · до первого %d сек." % [game.artisan_tasks.size(), maxi(0, int(task.end) - int(Time.get_unix_time_from_system()))]
		label_at(Vector2(45, 459), work, 15, 289, Color("f1d491"))
		label_at(Vector2(45, 480), "Коснитесь рецепта для заказа.", 14, 289)
		if game.campaign_mode:
			panel(HOME_BENCH_SWITCH)
			label_at(HOME_BENCH_SWITCH.position + Vector2(7, 23), "Снаряжение ›" if shop_page == 1 else "‹ Зелья и руны", 12, 111)
	if game.campaign_mode and shop_page == 3:
		draw_fitted_note(Vector2(47, 365), "Выберите спутника, чтобы взять его в вылазку. Режим определяет, будет он атаковать, защищать или поддерживать.", 15, 415, 57)
	label_at(Vector2(45, 510), status, 14, 374)
	draw_fitted_note(Vector2(45, 530), game.message, 14, 365, 29)
	draw_shop_close()

func relic_action_price(index: int) -> String:
	match index:
		0:
			var cost: Vector2i = game.upgrade_level_cost(game.relic.get("level", 1), true)
			return "%d руды · %d зол." % [cost.y, cost.x]
		1: return "1 руда · %d зол." % game.forge_temper_cost(game.relic.temper)
		2, 3, 4: return "5 зол."
		5: return "1 свиток"
		6: return "1 руна"
		7: return "1 камень"
		8: return "4 зол."
		9: return "6 руды · 12 зол."
		10: return "Выбор гнезда"
	return "Меняет активность печати"

func craft_supply_price(index: int) -> String:
	if index < Economy.BENCH_RECIPES.size():
		return recipe_price(Economy.BENCH_RECIPES[index])
	if index == 4:
		return "Бесплатно · в рюкзак"
	return "%d зол." % Economy.MATERIAL_PRICES[index - 5]

func recipe_price(kind: String) -> String:
	var cost: Vector3i = Economy.ORDERS[kind].cost
	var parts := PackedStringArray()
	for material in [[cost.x, "дер."], [cost.y, "кам."], [cost.z, "зол."], [int(kind == "ingot"), "руды"], [2 * int(kind == "cloak"), "доски"], [2 * int(kind == "helmet"), "слитка"]]:
		if material[0] > 0:
			parts.append("%d %s" % material)
	return " · ".join(parts) + " · %dс" % game.artisan_duration(kind)

func artisan_price(index: int) -> String:
	if index < ARTISAN_RECIPES.size():
		return recipe_price(ARTISAN_RECIPES[index])
	if index == 4:
		return "Бесплатно · в рюкзак"
	if index < 7:
		return "1 кам. · 1 руда · 3 зол."
	return "2 руны I" if index == 7 else "2 камня I"

func draw_shop_close() -> void:
	var bounds := merchant_close_bounds()
	panel(bounds)
	label_at(bounds.position + Vector2(10, 25), "×", 23)

const TRADE_PAGE_SIZE := 16

func trade_region(side: int) -> Rect2:
	if is_portrait():
		return Rect2(14, 58, 484, 117) if side == 0 else Rect2(14, 542, 484, 243)
	return Rect2(14 if side == 0 else 656, 58, 258, 431)

func trade_slot(side: int, index: int) -> Rect2:
	var region := trade_region(side)
	var columns := 8 if is_portrait() else 4
	var step := 58 if is_portrait() else 61
	return Rect2(region.position + Vector2(10 + (index % columns) * step, 45 + (index / columns) * 62), Vector2(step - 5, 56))

func trade_deal(side: int) -> Rect2:
	if is_portrait():
		return Rect2(14 + side * 247, 215, 237, 247)
	return Rect2(284, 99, 360, 144) if side == 0 else Rect2(284, 251, 360, 169)

func trade_stage(side: int) -> Rect2:
	var deal := trade_deal(side)
	return Rect2(deal.position + Vector2(10, deal.size.y - 47), Vector2(deal.size.x - 20, 37))

func trade_entries(side: int) -> Array:
	var entries := []
	if side == 0:
		for item in game.shop_stock():
			entries.append([item, 0, 0])
	else:
		for entry in game.pack_entries():
			entries.append([entry[0], entry[1], entry[2]])
	return entries

func trade_page_size(side: int) -> int:
	return 8 if is_portrait() and side == 0 else TRADE_PAGE_SIZE

func trade_pager(side: int, forward: bool) -> Rect2:
	var region := trade_region(side)
	return Rect2(region.end.x - (48 if forward else 97), region.position.y + 7, 37, 29)

func trade_protect_bounds() -> Rect2:
	var deal := trade_deal(1)
	return Rect2(deal.position + Vector2(10, deal.size.y - 76), Vector2(deal.size.x - 20, 25))

func trade_header_button(index: int) -> Rect2:
	var right := expanded_canvas().size.x - 14
	return Rect2(right - [241, 150, 42][index], 12, [85, 101, 42][index], 34)

func trade_grid_tap(at: Vector2) -> void:
	if not expanded_canvas().has_point(at) or trade_header_button(2).has_point(at):
		ability_open = false
		trade_drafts = [[], []]
		sale_basket.clear()
		trade_pages = [0, 0]
		refresh()
		return
	if trade_header_button(0).has_point(at) or trade_header_button(1).has_point(at):
		shop_page = -1 if trade_header_button(0).has_point(at) else 6
		game.message = ""
		refresh()
		return
	for side in 2:
		var entries := trade_entries(side)
		var last_page := maxi(0, (entries.size() - 1) / trade_page_size(side))
		for forward in [false, true]:
			if last_page > 0 and trade_pager(side, forward).has_point(at):
				trade_pages[side] = clampi(trade_pages[side] + (1 if forward else -1), 0, last_page)
				queue_redraw()
				return
		var draft: Array = trade_drafts[side]
		if side == 1 and trade_protect_bounds().has_point(at) and not draft.is_empty():
			game.toggle_item_protection(draft[0])
			game.message = ""
			queue_redraw()
			return
		if trade_stage(side).has_point(at) and not draft.is_empty():
			if (game.trade(draft[0], 0, draft[1]) if side == 0 else game.sell_stacks(sale_basket)):
				trade_drafts[side] = []
				if side == 1:
					sale_basket.clear()
				for column in 2:
					trade_pages[column] = mini(trade_pages[column], maxi(0, (trade_entries(column).size() - 1) / trade_page_size(column)))
			refresh()
			return
		var slots := trade_page_size(side)
		for slot in slots:
			var index: int = trade_pages[side] * trade_page_size(side) + slot
			if index < entries.size() and trade_slot(side, slot).has_point(at):
				var entry: Array = entries[index]
				if side == 0:
					trade_drafts[side] = [] if draft == entry else entry
				else:
					if entry in sale_basket:
						sale_basket.erase(entry)
					else:
						sale_basket.append(entry)
					trade_drafts[side] = [] if sale_basket.is_empty() else sale_basket.back()
				game.message = ""
				queue_redraw()
				return

func trade_price(side: int, entry: Array) -> int:
	return game.buy_price(entry[0]) if side == 0 else game.sale_price(entry[0], entry[1])

func draw_trade_deal(side: int) -> void:
	var area := trade_deal(side)
	var draft: Array = trade_drafts[side]
	panel(area)
	label_at(area.position + Vector2(10, 21), "Покупка" if side == 0 else "Продажа", 15, area.size.x - 20, Color("e8c588"))
	var action := trade_stage(side)
	panel(action)
	if draft.is_empty():
		draw_wrapped(area.position + Vector2(10, 48), "Выберите товар Миры" if side == 0 else "Выберите вещь в рюкзаке", 16, area.size.x - 20, Color("cdb6a1"))
		label_at(action.position + Vector2(10, 24), "Купить" if side == 0 else "Продать", 16, action.size.x - 20, Color("a69791"))
		return
	var icon_size := 37 if is_portrait() else 31
	item_sprite(area.position + Vector2(9, 29), draft[0], Vector2(icon_size, icon_size))
	draw_wrapped(area.position + Vector2(53, 47), Balance.ITEM_NAMES[draft[0]], 15, area.size.x - 64)
	var block: String = game.trade_block(draft[0], side, draft[1]) if side == 0 else game.sale_batch_block(sale_basket)
	var total := 0
	var count := 0
	if side == 1:
		for line in sale_basket:
			for copy in game.stack_copies(line[0], line[1]):
				count += 1
				total += game.sale_price(line[0], copy)
		if block.is_empty():
			label_at(area.position + Vector2(10, 124 if is_portrait() else 88), "В сделке: %d шт." % count, 13, area.size.x - 24, Color("e8c588"))
	if is_portrait():
		var detail: String
		if Equipment.POTIONS.has(draft[0]):
			detail = Equipment.potion_detail(draft[0])
		elif draft[0] == Balance.Item.KNIFE:
			detail = "Метательное оружие"
		else:
			detail = Equipment.item_detail(draft[0])
		if not detail.is_empty():
			draw_wrapped(area.position + Vector2(10, 96), detail, 13, area.size.x - 20, Color("cdb6a1"))
	if not block.is_empty():
		draw_fitted_note(area.position + Vector2(10, (147 if is_portrait() else (85 if side == 0 else 73))), block, 12, area.size.x - 20, 29)
	if side == 1:
		var protect := trade_protect_bounds()
		panel(protect)
		label_at(protect.position + Vector2(8, 17), "Снять защиту" if game.protected_item(draft[0]) else "Защитить тип", 12, protect.size.x - 12)
	var caption := "Купить · %d зол." % trade_price(side, draft) if side == 0 else "Продать %d шт. · %d зол." % [count, total]
	if block.is_empty():
		draw_rect(action, Color("b4976d"), false, 1)
	label_at(action.position + Vector2(10, 24), caption, 16, action.size.x - 20, Color("ffd397") if block.is_empty() else Color("ad9f97"))

func draw_trade_grid() -> void:
	panel(expanded_canvas())
	label_at(Vector2(19, 34), "Мира · %d зол." % game.gold, 19, expanded_canvas().size.x - 265, Color("f0cea0"))
	for index in 3:
		var button := trade_header_button(index)
		panel(button)
		label_at(button.position + Vector2(7, 22), ["Станции", "Материалы", "×"][index], 13, button.size.x - 12)
	for side in 2:
		var region := trade_region(side)
		panel(region)
		label_at(region.position + Vector2(10, 27), "Товары Миры" if side == 0 else "Рюкзак · %d сл." % game.pack_slots().size(), 18, region.size.x - 112)
		var entries := trade_entries(side)
		if entries.size() > trade_page_size(side):
			for forward in [false, true]:
				var button := trade_pager(side, forward)
				panel(button)
				label_at(button.position + Vector2(7, 20), "›" if forward else "‹", 17)
		var slots := trade_page_size(side)
		for slot in slots:
			var bounds := trade_slot(side, slot)
			panel(bounds)
			var index: int = trade_pages[side] * trade_page_size(side) + slot
			if index >= entries.size():
				continue
			var entry: Array = entries[index]
			item_sprite(bounds.position + Vector2(10, 12), entry[0], Vector2(34, 34))
			label_at(bounds.position + Vector2(4, 12), "%dз" % trade_price(side, entry), 10, bounds.size.x - 8, Color("dfbb78"))
			if entry[2] > 1:
				label_at(bounds.position + Vector2(4, 50), "×%d" % entry[2], 11, bounds.size.x - 8)
			if (trade_drafts[side] == entry if side == 0 else entry in sale_basket):
				draw_rect(bounds, Color("ebc289"), false, 2)
	label_at(Vector2(16, 200) if is_portrait() else Vector2(285, 82), "Сделка", 20, 280)
	for side in 2:
		draw_trade_deal(side)
	if not game.message.is_empty():
		var at := Vector2(17, 492) if is_portrait() else Vector2(286, 432)
		draw_fitted_note(at, game.message, 14, 465 if is_portrait() else 350, 44)

func draw_merchant() -> void:
	if game.campaign_mode:
		draw_trade_grid()
		return
	draw_circle(Vector2(52, 218), 5, Color("ddb378"))
	label_at(Vector2(64, 223), "Мира · %d золота" % game.gold, 17, 271)
	panel(MERCHANT_PREV)
	panel(MERCHANT_NEXT)
	label_at(MERCHANT_PREV.position + Vector2(13, 17), "‹", 18)
	label_at(MERCHANT_NEXT.position + Vector2(13, 17), "›", 18)
	label_at(Vector2(399, 223), str(merchant_page + 1), 14)
	for slot in MERCHANT_PAGE_SIZE:
		var item := merchant_page * MERCHANT_PAGE_SIZE + slot
		if item >= Balance.ITEM_NAMES.size():
			break
		var bounds := merchant_item_bounds(slot)
		panel(bounds)
		if item == shop_item:
			draw_rect(bounds, Color("dab287"), false, 2)
		item_sprite(bounds.position + Vector2(9, 4), item, Vector2(34, 34), Color.WHITE if Economy.BUY.has(item) or game.item_count(item) > 0 else Color("80868a"))
		if game.item_count(item) > 0:
			label_at(bounds.position + Vector2(39, 38), str(game.item_count(item)), 12, 14)
	label_at(Vector2(47, 348), Balance.ITEM_NAMES[shop_item], 19, 415)
	label_at(Vector2(47, 365), "В рюкзаке ×%d · На складе ×%d · Вещь %d" % [game.item_count(shop_item), game.storage.get(shop_item, 0), shop_copy + 1], 14, 415)
	var captions := [
		"Купить · %d зол." % game.buy_price(shop_item) if Economy.BUY.has(shop_item) else "Нет в продаже",
		"Под защитой" if game.protected_item(shop_item) else "Продать · %d зол." % game.sale_price(shop_item, shop_copy),
		"Разобрать на руду",
		"Лишние ножи · " + ["хранить", "продать", "разобрать"][game.auto_tidy],
		"Снять защиту" if game.protected_item(shop_item) else "Защитить тип",
	]
	for index in range(1, 6):
		var bounds := shop_row(index)
		panel(bounds)
		if index < 3:
			var center := bounds.position + Vector2(15, 18)
			draw_circle(center, 8, Color("796342") if index == 1 else Color("39635b"))
			label_at(center + Vector2(-4, 4), "−" if index == 1 else "+", 13)
		label_at(bounds.position + Vector2(30 if index < 3 else 8, 24), captions[index - 1], 15, bounds.size.x - 38)
	draw_fitted_note(Vector2(47, 509), "Повторный тап выбирает другой экземпляр" if game.message.is_empty() else game.message, 14, 367, 34)
	draw_shop_close()

const ABILITY_NAMES := ["Сильный удар", "Искра", "Оберег", "Режим стрельбы", "Команда спутнику"]

func ability_bounds(index: int) -> Rect2:
	return Rect2(48, 190 + index * 59, 416, 53)

func select_ability(action: int) -> void:
	if action == 3:
		ability_notice = game.ability_block(action)
		if not ability_notice.is_empty():
			return
		game.cycle_ranged_style()
		ability_notice = ""
		return
	ability_notice = game.ability_block(action)
	if not ability_notice.is_empty():
		return
	if game.ability_needs_target(action):
		if not game.enemies.keys().any(func(target): return game.valid_ability_target(action, target)):
			ability_notice = "Нет подходящей цели в радиусе"
			return
		pending_ability = action
		game.message = "Коснись подсвеченного врага. Отмена — кнопка способностей."
	elif game.ability(action, game.hero):
		play_combat()
	else:
		return
	ability_open = false

func draw_abilities():
	panel(Rect2(28, 128, 456, 426))
	label_at(Vector2(48, 167), "Способности", 26)
	label_at(Vector2(432, 165), "×", 24)
	var mode := locale.text(["По классу", "Лук", "Посох"][game.ranged_style])
	var companion_modes := ["Удар по врагу до 4 клеток.", "Оберег на героя.", "Восстанавливает здоровье и ману."]
	var notes := [
		ClassTalents.TIPS[maxi(0, game.hero_class)],
		locale.text("Радиус: %d клеток · мана: %d") % [game.spark_range(), game.spark_cost()],
		"Оберег: −%d урона · ходов: %d · мана: %d" % [game.ward_block(), game.ward_duration(), Progression.WARD_COST],
		locale.text("Сейчас: %s. Тап меняет режим.") % mode,
		companion_modes[game.companion_mode()],
	]
	if game.campaign_mode and game.hero_class == 4:
		notes[0] = "Лечение до %d HP · 2 маны" % (4 + 3 * int(game.perks[3] > 0) + mini(15, game.level / 2))
	for action in ABILITY_NAMES.size():
		if (action == 3 and game.hero_class in [0, 3, 4, 5]) or (action == 1 and game.hero_class in [0, 3, 5]):
			continue
		var bounds := ability_bounds(action)
		var problem := game.ability_block(action)
		var ready := problem.is_empty()
		panel(bounds)
		var icon_at := bounds.position + Vector2(6, 7)
		item_sprite(icon_at, [2, 114, 3, 113, 12][action], Vector2(37, 37), Color.WHITE if ready else Color("818a92"))
		label_at(bounds.position + Vector2(48, 20), ClassTalents.NAMES[maxi(0, game.hero_class)] if action == 0 else ABILITY_NAMES[action], 17, 251)
		if not ready:
			label_at(bounds.position + Vector2(308, 20), "Недоступно", 12, 98, Color("b3b9bd"))
		label_at(bounds.position + Vector2(48, 41), notes[action], 14, 360, Color("e0c99b") if ready else Color("b3b9bd"))
	if not ability_notice.is_empty():
		draw_wrapped(Vector2(48, 512), ability_notice, 16, 416)
	else:
		draw_wrapped(Vector2(48, 512), "Нажми способность. Для атаки выбери подсвеченную цель.", 16, 416)

func slot_path(index: int) -> String:
	if index == 0:
		return primary_save_path
	return "%s-hero-%d.dat" % [primary_save_path.get_basename(), index + 1]

func slot_bounds(index: int) -> Rect2:
	return Rect2(60, 205 + index * 105, 392, 84)

func read_slot_cards() -> void:
	slot_cards.clear()
	for index in HERO_SLOTS:
		if index == active_slot and game.hero_class >= 0:
			slot_cards.append({"hero_class": game.hero_class, "level": game.level, "occupied": true})
			continue
		var path := slot_path(index)
		var exists := FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")
		var summary := SaveStore.read_snapshot(path) if exists else {}
		if summary.is_empty() and exists:
			summary = SaveStore.read_snapshot(path + ".bak")
		var hero_class := clampi(int(summary.get("hero_class", -1)), -1, Balance.CLASSES.size() - 1)
		slot_cards.append({"hero_class": hero_class, "level": summary.get("level", 1), "occupied": hero_class >= 0 or (exists and summary.is_empty())})

func has_saved_hero() -> bool:
	return slot_cards.any(func(card): return card.hero_class >= 0)

func open_slots(create: bool) -> void:
	read_slot_cards()
	new_game_slots = create
	managed_slot = -1
	confirm_slot_delete = false
	save_notice = ""
	slots_open = true
	if create:
		var free_slot := slot_cards.find_custom(func(card): return not card.occupied)
		if free_slot < 0:
			save_notice = "Выберите героя для замены или удаления"
		elif not slot_cards.any(func(card): return card.occupied):
			begin_class_picker(free_slot)
			slots_open = false

func open_slot(index: int) -> void:
	var card := slot_cards[index]
	if new_game_slots:
		if card.occupied:
			managed_slot = index
			confirm_slot_delete = false
			save_notice = ""
		else:
			begin_class_picker(index)
		return
	if card.hero_class < 0:
		save_notice = "В этом слоте нет доступного героя"
		return
	if index == active_slot:
		enter_menu_game()
		return
	var loaded := Model.new()
	configure_campaign(loaded)
	loaded.save_path = slot_path(index)
	loaded.rng.randomize()
	loaded.load_game()
	if loaded.save_write_locked or loaded.hero_class < 0:
		save_notice = loaded.message
	else:
		activate_hero(loaded, index)

func slot_management_tap(at: Vector2) -> void:
	if OVERLAY_BACK.has_point(at):
		if confirm_slot_delete:
			confirm_slot_delete = false
		else:
			managed_slot = -1
		return
	if not confirm_slot_delete and SLOT_REPLACE.has_point(at):
		begin_class_picker(managed_slot, true)
	elif SLOT_DELETE.has_point(at):
		if not confirm_slot_delete:
			confirm_slot_delete = true
			return
		if SaveStore.clear_slot(slot_path(managed_slot)) != OK:
			save_notice = "Не удалось удалить героя"
			return
		if managed_slot == active_slot:
			var empty := Model.new()
			configure_campaign(empty)
			empty.save_path = slot_path(active_slot)
			empty.rng.randomize()
			game = empty
		managed_slot = -1
		confirm_slot_delete = false
		read_slot_cards()
		save_notice = "Герой удалён"
		refresh()

func begin_class_picker(index: int, replace := false) -> void:
	replacing_hero = replace
	creating_slot = index
	choosing = true
	from_menu = true
	class_preview = 0
	class_page = 0
	refresh()

func cancel_class_picker() -> void:
	replacing_hero = false
	creating_slot = -1
	choosing = false
	main_menu = from_menu or game.hero_class < 0

func enter_menu_game() -> void:
	if game.hero_class < 0:
		if game.save_write_locked:
			save_notice = game.message
			return
		begin_class_picker(active_slot)
	else:
		main_menu = false
		slots_open = false
		refresh()

func create_hero() -> void:
	var index := active_slot if creating_slot < 0 else creating_slot
	var candidate := Model.new()
	configure_campaign(candidate)
	candidate.save_path = game.save_path if index == active_slot else slot_path(index)
	candidate.rng.randomize()
	if not replacing_hero:
		candidate.load_game()
	if candidate.save_write_locked or candidate.hero_class >= 0 or not leave_active_hero(index):
		main_menu = true
		cancel_class_picker()
		save_notice = "Не удалось создать героя"
		refresh()
		return
	if candidate.choose_class(class_preview) and candidate.last_save_error == OK:
		activate_hero(candidate, index, false)
	else:
		cancel_class_picker()
		save_notice = "Не удалось сохранить героя"
		refresh()

func leave_active_hero(index: int) -> bool:
	return index == active_slot or game.hero_class < 0 or game.save_write_locked or game.save_game() == OK

func activate_hero(loaded: Model, index: int, save_previous := true) -> void:
	if save_previous and not leave_active_hero(index):
		save_notice = "Не удалось сохранить текущего героя"
		return
	sliding = false
	attack_target = null
	bestiary_open = false
	encounter_open = -1
	game = loaded
	observed_level = -1
	level_notice_until = 0.0
	replacing_hero = false
	managed_slot = -1
	confirm_slot_delete = false
	gate_open = false
	ascend_pending = false
	active_slot = index
	game.settle_town()
	creating_slot = -1
	choosing = false
	slots_open = false
	main_menu = false
	inventory_open = false
	ability_open = false
	subclass_open = false
	inventory_page = InventoryPage.PACK
	gear_focus = 0
	town_scale = 1.0
	town_pan = Vector2.ZERO
	gear_selected = false
	attribute_tab = false
	storage_tab = false
	upgrade_tab = false
	quickbar_edit = false
	compare_open = false
	touches.clear()
	pinching = false
	pointer_down = false
	dragging = false
	pending_ability = -1
	throw_item = -1
	confirm_new_run = false
	confirm_rebirth = false
	build_mode = false
	selected = NO_PLOT
	route.clear()
	route_paused = false
	next_step = clock
	effects.clear()
	effects_until = 0.0
	impact_time = -1.0
	enemy_motion.clear()
	enemy_gait.clear()
	town_hero = TOWN_START
	hero_display = Vector2(town_hero if game.base else game.hero)
	camera_cell = Vector2.ZERO
	camera_panned = false
	hero_facing = 1
	dungeon_scale = 1.5
	save_notice = ""
	refresh()

func draw_slots() -> void:
	panel(Rect2(22, 99, 468, 511))
	panel(OVERLAY_BACK)
	label_at(Vector2(43, 138), "Назад", 16)
	if managed_slot >= 0:
		draw_slot_management()
		return
	label_at(Vector2(60, 182), "Слоты героев" if new_game_slots else "Выберите сохранение", 24, 390)
	for index in HERO_SLOTS:
		var card := slot_cards[index]
		var bounds := slot_bounds(index)
		panel(bounds)
		var class_index: int = card.hero_class
		if class_index >= 0 and class_index < Balance.CLASSES.size():
			hero_sprite(bounds.position + Vector2(12, 12), class_index, 0, Vector2(56, 56))
			label_at(bounds.position + Vector2(82, 36), Balance.CLASSES[class_index], 22)
			label_at(bounds.position + Vector2(82, 61), locale.text("Уровень %d%s") % [card.level, locale.text(" · текущий герой") if index == active_slot else ""], 16)
		else:
			label_at(bounds.position + Vector2(18, 37), "Герой %d" % (index + 1), 22)
			label_at(bounds.position + Vector2(18, 61), "Сохранение недоступно" if card.occupied else ("Создать персонажа" if new_game_slots else "Свободный слот"), 16)
	label_at(Vector2(60, 567), save_notice, 16, 392)

func draw_slot_management() -> void:
	var card := slot_cards[managed_slot]
	label_at(Vector2(56, 194), "Герой %d" % (managed_slot + 1), 25, 400)
	if card.hero_class >= 0:
		hero_sprite(Vector2(56, 213), card.hero_class, 0, Vector2(64, 64))
		label_at(Vector2(133, 245), Balance.CLASSES[card.hero_class], 22, 325)
		label_at(Vector2(133, 271), "Уровень %d" % card.level, 16, 325)
	draw_wrapped(Vector2(56, 302), "Прогресс этого героя будет потерян.", 17, 399, Color("efae9c"))
	if not confirm_slot_delete:
		panel(SLOT_REPLACE)
		label_at(SLOT_REPLACE.position + Vector2(14, 34), "Заменить новым героем", 18, 378)
	panel(SLOT_DELETE)
	label_at(SLOT_DELETE.position + Vector2(14, 34), "Подтвердить удаление" if confirm_slot_delete else "Удалить героя", 18, 378, Color("efae9c"))
	label_at(Vector2(56, 509), save_notice, 16, 399)

func open_subclass() -> void:
	if game.hero_class < 0:
		return
	route.clear()
	subclass_preview = game.specialization_id
	subclass_open = true

func subclass_bounds(index: int) -> Rect2:
	return Rect2(43, 199 + index * 72, 426, 64)

func subclass_tap(at: Vector2) -> void:
	if OVERLAY_BACK.has_point(at):
		subclass_open = false
		return
	if not game.specialization_id.is_empty():
		return
	var options: Array = Specializations.BY_CLASS[game.hero_class]
	for index in options.size():
		if subclass_bounds(index).has_point(at):
			subclass_preview = options[index].id
			return
	if SUBCLASS_CONFIRM.has_point(at) and game.choose_specialization(subclass_preview):
		subclass_open = false

func draw_subclasses() -> void:
	panel(Rect2(22, 99, 468, 511))
	panel(OVERLAY_BACK)
	label_at(Vector2(43, 138), "Назад", 16)
	label_at(Vector2(43, 181), locale.text("Подклассы · ") + locale.text(Balance.CLASSES[game.hero_class]), 23, 426)
	var options: Array = Specializations.BY_CLASS[game.hero_class]
	for index in options.size():
		var option: Dictionary = options[index]
		var bounds := subclass_bounds(index)
		panel(bounds)
		if option.id == subclass_preview:
			draw_rect(bounds, Color("d4b784"), false, 2)
		label_at(bounds.position + Vector2(10, 25), option.name, 20)
		draw_wrapped(bounds.position + Vector2(10, 46), option.info, 16, bounds.size.x - 20)
	var notice := "Выберите подкласс"
	if not game.specialization_id.is_empty():
		notice = "Подкласс выбран"
	elif game.level < Specializations.REQUIRED_LEVEL:
		notice = "Доступно с уровня %d" % Specializations.REQUIRED_LEVEL
	elif not game.base:
		notice = "Выбор доступен в убежище"
	elif not subclass_preview.is_empty():
		notice = "Подтвердить навсегда"
		panel(SUBCLASS_CONFIRM)
	label_at(SUBCLASS_CONFIRM.position + Vector2(12, 34), notice, 19)
	if game.last_save_error != OK:
		label_at(Vector2(55, 586), "Не удалось сохранить выбор", 16)

func save_preferences() -> void:
	var settings := ConfigFile.new()
	settings.load("user://settings.cfg")
	settings.set_value("audio", "muted", audio_muted)
	settings.set_value("audio", "level", audio_level)
	settings.set_value("display", "language", locale.language)
	settings.set_value("display", "fps", frame_limit)
	settings.save("user://settings.cfg")

func copy_diagnostics() -> void:
	var exits := preload("res://systems/android_exit_report.gd").collect()
	var report := preload("res://systems/session_trace.gd").combined_report(previous_crash_report, exits)
	DisplayServer.clipboard_set(report)
	diagnostic_copied = true

func settings_tap(at: Vector2) -> void:
	if DIAGNOSTIC_BUTTON.has_point(at):
		copy_diagnostics()
		return
	if OVERLAY_BACK.has_point(at):
		settings_open = false
		return
	for index in range(2):
		if SETTING_LANGUAGE[index].has_point(at):
			locale.language = ["ru", "en"][index]
			for i in HUD_KEYS.size():
				buttons[HUD_KEYS[i]].tooltip_text = locale.text(HUD_NAMES[i])
			save_preferences()
			return
		if SETTING_FPS[index].has_point(at):
			frame_limit = [60, 120][index]
			Engine.max_fps = frame_limit
			save_preferences()
			return

func draw_settings() -> void:
	panel(Rect2(22, 99, 468, 403))
	panel(OVERLAY_BACK)
	label_at(Vector2(43, 138), "Назад", 16)
	label_at(Vector2(116, 139), "Настройки", 25)
	label_at(Vector2(48, 209), "Язык", 21)
	label_at(Vector2(48, 324), "Частота кадров", 21)
	panel(DIAGNOSTIC_BUTTON)
	label_at(DIAGNOSTIC_BUTTON.position + Vector2(12, 27), "Скопировано" if diagnostic_copied else "Скопировать диагностику", 17, 385)
	for index in range(2):
		var button: Rect2 = SETTING_LANGUAGE[index]
		panel(button)
		if locale.language == ["ru", "en"][index]:
			draw_rect(button, Color("d4b784"), false, 2)
		label_at(button.position + Vector2(13, 34), ["Русский", "English"][index], 21)
		button = SETTING_FPS[index]
		panel(button)
		if frame_limit == [60, 120][index]:
			draw_rect(button, Color("d4b784"), false, 2)
		label_at(button.position + Vector2(13, 34), ["60 FPS", "120 FPS"][index], 21)
	draw_wrapped(Vector2(48, 430), "Доступность 120 кадров/с зависит от экрана и настроек устройства.", 16, 408)

func draw_main_menu():
	panel(Rect2(64, 148, 384, 466))
	soft_mask(Rect2(60, 140, 390, 208), true)
	world_sprite(Vector2(213, 167), 1, 6, Vector2(86, 98))
	draw_string(TITLE_FONT, Vector2(84, 305), "Shadows Hero", HORIZONTAL_ALIGNMENT_CENTER, 344, 35, Color("f4e5c2"))
	label_at(Vector2(116, 338), ProjectSettings.get_setting("application/config/version") + locale.text(" · Предрелизная сборка"), 17)
	panel(MENU_PLAY)
	label_at(Vector2(122, 405), "Продолжить", 24, 267, Color("f4e6c3") if has_saved_hero() else Color("9fa6ad"))
	panel(MENU_HERO)
	label_at(Vector2(122, 478), "Новая игра", 22)
	panel(MENU_SETTINGS)
	label_at(Vector2(122, 540), "Настройки", 22)
	panel(MENU_DIAGNOSTIC)
	var diag_text := "Диагностика скопирована" if diagnostic_copied else "Скопировать диагностику"
	label_at(MENU_DIAGNOSTIC.position + Vector2(26, 28), diag_text, 17, 268)
	if game.save_write_locked:
		label_at(Vector2(96, 358), "Сохранение защищено. Запись отключена.", 14, 330, Color("edb990"))
	elif not save_notice.is_empty():
		label_at(Vector2(98, 358), save_notice, 15, 320)

func class_bounds(index: int) -> Rect2:
	return Rect2(35 + (index % 3) * 150, 347 + (index / 3) * 84, 142, 76)

func class_tab_bounds(index: int) -> Rect2:
	return Rect2(35 + index * 150, 510, 142, 29)

func draw_classes():
	panel(Rect2(22, 99, 468, 511))
	panel(OVERLAY_BACK)
	label_at(Vector2(43, 138), "Назад", 16)
	var i := maxi(0, class_preview)
	label_at(Vector2(116, 138), Balance.CLASSES[i], 28)
	draw_class_info(i)
	for index in range(Balance.CLASSES.size()):
		var bounds := class_bounds(index)
		panel(bounds)
		if class_preview == index:
			draw_rect(bounds, Color("d4b784"), false, 2)
		hero_sprite(bounds.position + Vector2(49, 5), index, 0, Vector2(42, 42))
		label_at(bounds.position + Vector2(11, 64), Balance.CLASSES[index], 17)
	var tabs := ["Стиль игры", "Таланты", "Подклассы"]
	for page in tabs.size():
		var bounds := class_tab_bounds(page)
		panel(bounds)
		if class_page == page:
			draw_rect(bounds, Color("d4b784"), false, 2)
		label_at(bounds.position + Vector2(10, 22), tabs[page], 16)
	panel(Rect2(100, 549, 312, 47))
	label_at(Vector2(120, 579), "Заменить героя" if replacing_hero else "Создать героя", 22, 278)

const BODY_WRAP := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE

func wrapped_height(value: String, size: int, width: float) -> float:
	return font.get_multiline_string_size(locale.text(value), HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, BODY_WRAP).y

func draw_wrapped(point: Vector2, value: String, size: int, width: float, ink := Color("f4e6c3")) -> void:
	draw_multiline_string(font, point, locale.text(value), HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, ink, BODY_WRAP)

func draw_fitted_note(point: Vector2, value: String, size: int, width: float, height: float) -> void:
	while size > 12 and wrapped_height(value, size, width) > height:
		size -= 1
	draw_multiline_string(font, point, locale.text(value), HORIZONTAL_ALIGNMENT_LEFT, width, size, 2, Color("f4e6c3"), BODY_WRAP)

func class_detail_rows(index: int, page: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var accent := Color("e8cf9c")
	match page:
		0:
			rows.append({"at": Vector2(154, 173), "text": "Как играть", "size": 19, "width": 308, "color": accent})
			rows.append({"at": Vector2(154, 202), "text": Balance.CLASS_PLAYSTYLE[index], "size": 18, "width": 308, "color": Color("e9dec6")})
			rows.append({"at": Vector2(46, 302), "text": locale.text("Бонус: ") + locale.text(Balance.CLASS_BONUSES[index]), "size": 17, "width": 418, "color": accent})
			rows.append({"at": Vector2(46, 328), "text": locale.text("Снаряжение: ") + locale.text(Balance.CLASS_KITS[index].preview), "size": 16, "width": 418, "color": Color("e9dec6")})
		1:
			var lines := [
				"Новый уровень даёт 1 очко таланта.",
				"Сразу доступны Охотник, Живучесть и Защита.",
				"Приём I доступен с уровня 2, приём II — с уровня 4.",
				locale.text(ClassTalents.NAMES[index]) + " · " + locale.text(ClassTalents.TIPS[index]),
			]
			var y := 173.0
			for line in lines:
				rows.append({"at": Vector2(46, y), "text": line, "size": 17, "width": 418, "color": accent if line == lines.back() else Color("e9dec6")})
				y += wrapped_height(line, 17, 418) + 6
		2:
			rows.append({"at": Vector2(46, 170), "text": "Один выбор в убежище с %d-го уровня" % Specializations.REQUIRED_LEVEL, "size": 18, "width": 418, "color": accent})
			var y := 199.0
			for option in Specializations.BY_CLASS[index]:
				rows.append({"at": Vector2(46, y), "text": option.name, "size": 16, "width": 126, "color": accent})
				rows.append({"at": Vector2(177, y), "text": option.info, "size": 16, "width": 286, "color": Color("e9dec6")})
				y += maxf(wrapped_height(option.name, 16, 126), wrapped_height(option.info, 16, 286)) + 5
	return rows

func draw_class_info(index: int) -> void:
	if class_page == 0:
		soft_mask(Rect2(37, 157, 115, 145), true)
		hero_sprite(Vector2(39, 165), index, 0, Vector2(110, 110))
	for row in class_detail_rows(index, class_page):
		draw_wrapped(row.at, row.text, row.size, row.width, row.color)

func play_combat():
	sync_door_floor()
	sync_particle_floor()
	if class_potion_tick != game.potion_visual_tick:
		class_potion_tick = game.potion_visual_tick
		if game.potion_visual_tick > 0:
			class_potion_at = clock
			var palette: Array = Equipment.POTIONS.get(game.last_potion_visual, Equipment.POTIONS[0])
			particles.emit("drink", game.hero, clock, Color(palette[0]), Vector2.UP, Vector2(16, 17))
			play_sound("potion")
	if class_brace_tick != game.brace_visual_tick:
		class_brace_tick = game.brace_visual_tick
		if game.brace_visual_tick > 0:
			class_brace_at = clock
			particles.emit("guard", game.hero, clock, Color("b8e4ea"), Vector2(hero_facing, 0), Vector2(19, 16))
	if not game.combat.is_empty():
		var first: Dictionary = game.combat[0]
		if not first.hero_hit and first.from.x != first.to.x:
			hero_facing = 1 if first.to.x > first.from.x else -1
	elif game.message != previous_sound_notice and game.message.begins_with("Подобрано"):
		play_sound("loot")
	previous_sound_notice = game.message
	var previous_motion := enemy_motion
	enemy_motion = {}
	var delay := 0.0
	var impacts := {}
	var motion_bursts := 0
	var turn_end := clock
	var new_combat: bool = not game.combat.is_empty() and not is_same(last_logged_combat, game.combat[0])
	if new_combat:
		last_logged_combat = game.combat[0]
	for event in game.combat:
		if new_combat and (event.damage > 0 or event.get("dodged", false) or not combat_event_notice(event).is_empty()):
			game.combat_log.push_front(event.duplicate())
			if game.combat_log.size() > 48:
				game.combat_log.pop_back()
		if not event.hero_hit and not game.visible(event.from) and not (event.get("defeated", false) and not event.get("boss_name", "").is_empty()):
			continue
		var item: Dictionary = event.duplicate()
		var hazard: bool = event.get("hazard", false)
		item.start = clock + (maxf(0.0, delay - 0.04) if hazard else delay)
		item.flight = 0.0 if hazard else [0.0, 0.20, 0.28][clampi(event.style, 0, 2)]
		item.impact = item.start + (0.0 if hazard else (0.10 if event.style == 0 else item.flight))
		if new_combat:
			add_combat_particles(item)
		if event.has("potion") and game.potion_clouds.has(event.to):
			sync_cloud_vfx()
			if cloud_vfx.has(event.to) and cloud_vfx[event.to].item == event.potion:
				var previous: Dictionary = cloud_vfx[event.to]
				if is_equal_approx(previous.started, clock):
					previous.started = item.impact
		var boss_defeated: bool = item.get("defeated", false) and not item.get("boss_name", "").is_empty()
		if boss_defeated:
			boss_victory_name = item.boss_name
			boss_victory_at = item.impact
			boss_victory_floor = game.floor_no
			boss_victory_run = game.run_id
			turn_end = maxf(turn_end, item.impact + 0.78)
		if event.has("target_id"):
			impacts[event.target_id] = item.impact
		effects.append(item)
		var collapse: bool = item.get("fatal", false) or (item.get("defeated", false) and game.doors.keys().any(func(cell): return Vector2i(cell).distance_squared_to(item.to) <= 2))
		turn_end = maxf(turn_end, item.impact + (0.46 if collapse else (0.23 if item.get("defeated", false) else 0.13)))
		if not hazard:
			delay = item.impact - clock + 0.04
	for pos in game.enemies:
		var enemy: Dictionary = game.enemies[pos]
		var id = enemy.get("uid", enemy.id)
		if enemy_last.has(id) and enemy_last[id] != pos:
			var start := clock
			var duration := duration_for_step(Vector2(pos - enemy_last[id]))
			if impacts.has(id):
				start = float(impacts[id]) + 0.10
				turn_end = maxf(turn_end, start + duration)
			var origin := Vector2(enemy_last[id])
			if previous_motion.has(enemy_last[id]) and previous_motion[enemy_last[id]].size() > 3 and previous_motion[enemy_last[id]][3] == id:
				var prior: Array = previous_motion[enemy_last[id]]
				origin = Vector2(prior[0]).lerp(origin, enemy_motion_progress(prior))
			var foot: int = 1 - int(enemy_gait.get(id, 1))
			enemy_gait[id] = foot
			enemy_motion[pos] = [origin, start, duration, id, foot]
			if motion_bursts < 2 and pos.distance_squared_to(game.hero) <= 25 and game.visible(pos):
				var wet: bool = game.is_water(pos)
				particles.emit("water" if wet else "foot", pos, start + duration * 0.6,
					Color("76b6c0") if wet else Color("a39c88"), Vector2.ZERO, Vector2(16, 25))
				motion_bursts += 1
		elif previous_motion.has(pos) and previous_motion[pos].size() > 3 and previous_motion[pos][3] == id and enemy_motion_progress(previous_motion[pos]) < 1.0:
			enemy_motion[pos] = previous_motion[pos]
	delay_closing_doors(turn_end)
	effects_until = maxf(effects_until, turn_end)

func sync_door_floor() -> void:
	var key := [game.run_id, game.floor_no]
	if key != door_vfx_floor:
		door_vfx_floor = key
		previous_doors.clear()
		door_close_at.clear()

func delay_closing_doors(turn_end: float) -> void:
	for cell: Vector2i in game.doors:
		if game.doors[cell]:
			door_close_at.erase(cell)
		elif previous_doors.get(cell, false):
			var close_at := turn_end
			for event in effects:
				if event.get("defeated", false) and Vector2i(event.to).distance_squared_to(cell) <= 2:
					var collapse := 0.92 if not event.get("boss_name", "").is_empty() else 0.46
					close_at = maxf(close_at, float(event.impact) + collapse)
			door_close_at[cell] = close_at

func door_open_for_draw(cell: Vector2i) -> bool:
	return game.doors.get(cell, true) or clock < float(door_close_at.get(cell, 0))

func combat_pose(cell: Vector2i, is_hero: bool, enemy_id = null) -> int:
	for effect in effects:
		var elapsed: float = clock - effect.start
		if elapsed < 0:
			continue
		var since_hit: float = clock - effect.impact
		var same_target: bool = effect.get("target_id") == enemy_id if effect.has("target_id") else effect.to == cell
		if same_target and effect.hero_hit == is_hero and since_hit >= 0.0 and since_hit < 0.15:
			return 4
		if effect.from == cell and not effect.get("hazard", false) and effect.from != effect.to and effect.hero_hit != is_hero and elapsed < 0.13:
			return 3
	return 0

func retro_combat_frame(cell: Vector2i, is_hero: bool, enemy_id = null) -> int:
	for effect in effects:
		var after_impact: float = clock - effect.impact
		var target_matches: bool = effect.get("target_id") == enemy_id if effect.has("target_id") else effect.to == cell
		if effect.hero_hit == is_hero and target_matches and after_impact >= 0.0 and after_impact < 0.16:
			return motion_frame(after_impact / 0.16, 17, 4)
		var elapsed: float = clock - effect.start
		if effect.from == cell and not effect.get("hazard", false) and effect.from != effect.to and effect.hero_hit != is_hero and elapsed >= 0.0 and elapsed < 0.18:
			return motion_frame(elapsed / 0.18, 9, 8)
	return 0

func draw_enemy_deaths() -> void:
	for event in effects:
		if not event.get("defeated", false) or not render_visible(event.to):
			continue
		var since_hit: float = clock - event.impact
		var dissolve := smoothstep(0.10, 0.46, since_hit)
		var at := tile_position(event.to)
		var species: int = event.get("target_species", -1)
		if not event.get("boss_name", "").is_empty():
			var collapse := smoothstep(0.0, 0.92, since_hit)
			var boss_size := Vector2(63 + collapse * 9, 68 - collapse * 19)
			boss_sprite(Rect2(at + Vector2((32 - boss_size.x) / 2, 36 - boss_size.y), boss_size), Color(1, 0.85, 0.80, 1 - collapse), 1, 3)
			for i in 24:
				var scatter := Vector2.from_angle(i * TAU / 24.0) * (10 + 38 * collapse)
				draw_rect(Rect2(at + Vector2(16, 17) + scatter, Vector2.ONE * (2 + i % 2)), Color(0.98, 0.71, 0.37, 1 - collapse))
			continue
		var spores := species in [2, 3]
		var fall := smoothstep(0.0, 0.12, since_hit)
		var size := Vector2(32.0 + dissolve * 4, 32.0 - fall * 4.0)
		var facing := -1 if event.get("target_facing", 1) < 0 else 1
		var recoil := sin(fall * PI) * 6.0 * facing
		var bounds := Rect2(at + Vector2(recoil - 2 * dissolve, 32 - size.y), size)
		if fall < 1.0:
			enemy_sprite(bounds, event.target_kind, species, Color(1, 1 - fall * 0.18, 1 - fall * 0.24, 1.0 - fall), facing)
		if fall > 0.0:
			enemy_sprite(bounds, event.target_kind, species, Color(1, 1, 1, fall * (1.0 - dissolve)), facing, 21)
		if since_hit >= 0.0 and dissolve < 1.0:
			var count := 20 if spores else 13
			var dust := Color("cfca80") if spores else Color("da885b")
			for index in range(count):
				var mote := Vector2.from_angle(float(index) * TAU / count) * (4 + (12 + index % 4) * dissolve)
				var lift := Vector2.UP * sin(dissolve * PI) * (14 if spores else 9)
				draw_rect(Rect2(at + Vector2(16, 22) + mote + lift, Vector2.ONE * (1 + index % 2)), Color(dust, 1.0 - dissolve))

func death_replay() -> bool:
	return game.base and game.message.begins_with("Гибель") and clock < effects_until

func sync_particle_floor() -> void:
	var key := [game.run_id, game.floor_no, game.base]
	if key != particle_floor:
		particles.bursts.clear()
		particle_floor = key
		next_status_particles = clock

func update_status_particles() -> void:
	if game.base or clock < next_status_particles:
		return
	next_status_particles = clock + 0.22
	for effect in ["fire", "poison", "frost"]:
		if game.hero_status.get(effect, 0) > 0:
			var ink := Color({"fire": "de8351", "poison": "91b75c", "frost": "87cce7"}[effect])
			particles.emit("status", game.hero, clock, ink, Vector2.UP, Vector2(16, 23))
			break

func add_combat_particles(event: Dictionary) -> void:
	var direction := Vector2(event.to - event.from).normalized()
	var color := Color("bd9be9") if event.style == 2 else Color("e3cb96")
	if event.has("potion"):
		color = Color(Equipment.POTIONS[event.potion][0])
	if event.from != event.to and game.visible(event.from):
		particles.emit("magic" if event.style == 2 else "launch", event.from, event.start, color, direction)
	if not (event.hero_hit or game.visible(event.to)):
		return
	if event.get("plate", false):
		particles.emit("impact", event.to, event.impact, Color("dcb286"), Vector2.UP)
	if event.has("potion"):
		particles.emit("splash", event.to, event.impact, color)
	elif event.get("dodged", false):
		particles.emit("dodge", event.to, event.impact, Color("c2d8e2"), -direction)
	else:
		if event.damage > 0:
			var impact := Color("d98476") if event.hero_hit else color
			particles.emit("critical" if event.get("critical", false) else "impact", event.to, event.impact, impact, direction)
		if event.get("armor_blocked", 0) > 0 or event.get("guard_blocked", 0) > 0:
			particles.emit("guard", event.to, event.impact, Color("bce0ed"), -direction)
		var proc := str(event.get("proc", ""))
		if "Заморозка" in proc or "Раскол" in proc:
			particles.emit("magic", event.to, event.impact, Color("91d8f6"))
		elif "Вампиризм" in proc:
			particles.emit("drink", event.from, event.impact, Color("db8fa1"), Vector2.UP)
		elif "Оглушение" in proc:
			particles.emit("guard", event.to, event.impact, Color("f4d378"))

func draw_particles() -> void:
	var view := world_rect().grow(-5)
	var scale := town_scale if game.base else dungeon_scale
	for burst in particles.bursts:
		var age := clock - float(burst.time)
		if age < 0.0:
			continue
		if not game.base and not render_visible(burst.cell) and burst.cell != game.hero:
			continue
		var profile: Array = Particles.PROFILES[burst.kind]
		var phase := age / float(profile[1])
		if phase >= 1.0:
			continue
		var offset: Vector2 = burst.offset
		var anchor := town_view() * (Vector2(OLD_TOWN_ORIGIN) + Vector2(burst.cell) * TILE + offset) if game.base else map_origin() + (tile_position(burst.cell) + offset - map_origin()) * scale
		if not view.grow(40).has_point(anchor):
			continue
		for index in int(profile[0]):
			var ray := Particles.speck(burst.seed, index, burst.direction)
			var position := anchor + (ray * (4.0 + float(profile[2]) * age) + Vector2(0, float(profile[3]) * age * age)) * scale
			if not view.has_point(position):
				continue
			var opacity := pow(1.0 - phase, 1.6) * (0.7 if index % 3 == 0 else 0.91)
			var foreground := Color(burst.color, opacity)
			if profile[4] and index % 3 == 0 and view.has_point(position - ray * 7.0):
				draw_line(position - ray * 7.0, position, foreground, 1.3)
			else:
				var radius := 1.2 + (index % 2) * 0.8 * (1.0 - phase)
				draw_rect(Rect2(position - Vector2.ONE * radius / 2.0, Vector2.ONE * radius), foreground)

func draw_combat():
	for event in effects:
		var elapsed: float = clock - event.start
		if elapsed < 0:
			continue
		var color := Color("f27b75") if event.hero_hit else (Color("ffe17d") if event.get("surprise", false) else Color("f5cf93"))
		var target := map_origin() + (tile_position(event.to) + Vector2(16, 15) - map_origin()) * dungeon_scale
		if elapsed < event.flight and (not game.base or death_replay()):
			var origin := map_origin() + (tile_position(event.from) + Vector2(16, 15) - map_origin()) * dungeon_scale
			var progress := elapsed / float(event.flight)
			var point := origin.lerp(target, progress)
			if world_rect().grow(-12).has_point(point):
				var axis := (target - origin).normalized()
				if axis.is_zero_approx():
					axis = Vector2.RIGHT
				if render_visible(event.from):
					var trail := Color("bba0e6") if event.style == 2 else Color("d9d4ad")
					if event.has("potion"):
						trail = Color(Equipment.POTIONS[event.potion][0])
					for index in range(1, 5):
						var back := clampf(progress - index * 0.044, 0.0, 1.0)
						var mote := origin.lerp(target, back) + axis.orthogonal() * sin(elapsed * 24.0 + index * 1.8) * index
						if back > 0.0 and world_rect().has_point(mote):
							draw_rect(Rect2(mote, Vector2.ONE * (2.8 - index * 0.35)), Color(trail, 0.66 - index * 0.10))
				if event.has("potion"):
					item_sprite(point - Vector2(8, 8), event.potion, Vector2(16, 16))
				else:
					draw_projectile(point, axis, progress, event.style, event.get("thrown", false), event.get("source_item", -1))
		if event.style == 0 and not event.get("hazard", false) and event.from != event.to and elapsed < 0.18 and world_rect().grow(-16).has_point(target):
			var origin := tile_position(event.from) + Vector2(16, 15)
			var direction := (tile_position(event.to) + Vector2(16, 15) - origin).normalized()
			var sweep := smoothstep(0.045, 0.18, elapsed)
			var alpha := sin(sweep * PI)
			if alpha > 0.01:
				var weapon: int = -1 if event.hero_hit else game.hands[0]
				var center := target - direction * 8
				if weapon in [13, 15]:
					var tip := center + direction * (5.0 + 14.0 * sweep)
					for offset in [-1, 0, 1]:
						var parallel: Vector2 = direction.orthogonal() * offset * 3.0
						draw_line(tip - direction * 13 + parallel, tip + parallel, Color(0.74, 0.91, 1.0, alpha * (1.0 if offset == 0 else 0.38)), 2.0 if offset == 0 else 1.0)
				else:
					var broad := weapon in [4, 14, 34]
					var angle := direction.angle()
					var reach := 21.0 if broad else 14.0
					var turn_sign := 1.0 if broad or posmod(event.to.x + event.to.y, 2) == 0 else -1.0
					var lead := angle + turn_sign * (-1.1 + sweep * 2.2)
					draw_arc(center, reach, lead - 0.42, lead + 0.42, 12, Color(1.0, 0.84, 0.57, alpha), 3.0 if broad else 2.0)
					draw_arc(center, reach - 3.0, lead - 0.3, lead + 0.3, 10, Color(1.0, 0.56, 0.29, alpha * 0.55), 1.0)
		if not world_rect().has_point(target):
			continue
		var hit: float = clock - event.impact
		if hit >= 0 and hit < 0.46:
			if event.hero_hit and event.damage > 0 and hit < 0.15:
				draw_rect(world_rect(), Color(0.92, 0.14, 0.25, 0.23 * (1.0 - hit / 0.15)))
			if event.damage > 0 and (not game.base or death_replay()):
				draw_circle(target, 7 + hit * 20, Color(color, 0.27 * (1.0 - hit / 0.46)))
				draw_string(font, target + Vector2(-12, -14 - hit * 44), "−%d" % event.damage, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, color)


			var notice := combat_event_notice(event)
			if not notice.is_empty():
				var width := font.get_string_size(notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
				var left := clampf(target.x - width / 2, world_rect().position.x, world_rect().end.x - width)
				draw_string(font, Vector2(left, target.y - 32 - hit * 22), notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("9ce1dc"))

func draw_projectile(point: Vector2, axis: Vector2, progress: float, style: int, thrown: bool, source_item := -1) -> void:
	var side := axis.orthogonal()
	if thrown:
		var spin := axis.rotated(progress * TAU * 1.5)
		draw_line(point - spin * 5.0, point + spin * 5.0, Color("c6d1d9"), 3)
		draw_line(point - spin * 6.0, point - spin * 2.0, Color("905b3e"), 3)
	elif source_item in [54, 55]:
		var bolt_tail := point - axis * 12.0
		draw_line(bolt_tail, point, Color("764931"), 3)
		draw_colored_polygon(PackedVector2Array([point + axis * 3, point - axis * 5 + side * 3, point - axis * 5 - side * 3]), Color("d9e5ed"))
		draw_line(bolt_tail - axis * 8, bolt_tail, Color("e2e6cb74"), 1)
	elif style == 1:
		var tail := point - axis * 17.0
		var shoulder := point - axis * 5.0
		draw_line(tail, shoulder, Color("bf8850"), 2)
		draw_line(tail - axis * 8, tail, Color("e2cba45f"), 1)
		draw_colored_polygon(PackedVector2Array([point, shoulder + side * 3, shoulder - side * 3]), Color("e9edf2"))
		draw_line(tail + side * 3, tail + axis * 5, Color("f2e1c2"), 2)
		draw_line(tail - side * 3, tail + axis * 5, Color("d8bd98"), 2)
	else:
		for index in range(7, 0, -1):
			var curl := sin(progress * TAU * 2.0 - index * 0.84)
			var spark := point - axis * (index * 3.5) + side * curl * (2.0 + index * 0.6)
			draw_circle(spark, 3.2 - index * 0.25, Color(0.68, 0.44, 1.0, 1.0 - index * 0.12))
		draw_circle(point, 10, Color("9259f533"))
		draw_circle(point, 6, Color("a979ff"))
		draw_circle(point + side * 1.5, 3.5, Color("e9dcff"))
		draw_circle(point + side * 2, 1.5, Color("ffffff"))

func town_tile(at: Vector2, index: int, tint := Color.WHITE) -> void:
	draw_texture_rect_region(TOWN_ART, Rect2(at, Vector2.ONE * TILE), Rect2((index % 8) * ART_TILE, floori(index / 8.0) * ART_TILE, ART_TILE, ART_TILE), tint)

func road_at(cell: Vector2i) -> bool:
	return (cell.x == 7 and cell.y >= 0 and cell.y <= 13) or (cell.y in [7, 12] and cell.x >= 0 and cell.x < MAP_SIZE.x)

func draw_cave_home() -> void:
	draw_set_transform_matrix(town_view())
	for y in range(HOME_ROOM.position.y, HOME_ROOM.end.y):
		for x in range(HOME_ROOM.position.x, HOME_ROOM.end.x):
			var cell := Vector2i(x, y)
			var at := Vector2(OLD_TOWN_ORIGIN + cell * TILE)
			retro_room_tile(at, posmod(x * 3 + y, 8), int(cell != HOME_GATE and not HOME_ROOM.grow(-1).has_point(cell)))
	var rug := Vector2(OLD_TOWN_ORIGIN + Vector2i(6, 8) * TILE) + Vector2(6, 5)
	draw_rect(Rect2(rug, Vector2(52, 39)), Color("56403c"))
	draw_rect(Rect2(rug + Vector2(2, 2), Vector2(48, 35)), Color("986644"), false, 2)
	draw_rect(Rect2(rug + Vector2(6, 5), Vector2(40, 29)), Color("753f3b"))
	draw_colored_polygon(PackedVector2Array([rug + Vector2(20, 19), rug + Vector2(26, 13), rug + Vector2(32, 19), rug + Vector2(26, 25)]), Color("bd8756"))
	var props := [Vector2i(4, 6), Vector2i(10, 6), Vector2i(10, 9), Vector2i(4, 9), HOME_GATE, HOME_BED]
	for index in props.size():
		var at := Vector2(OLD_TOWN_ORIGIN + props[index] * TILE)
		if props[index] == HOME_GATE:
			draw_rect(Rect2(at + Vector2(1, 3), Vector2(30, 27)), Color("171d24"))
			for jamb in [0, 29]:
				draw_rect(Rect2(at + Vector2(jamb, 3), Vector2(3, 29)), Color("626b68"))
		else:
			soft_mask(Rect2(at + Vector2(-2, 21), Vector2(36, 13)))
		draw_texture_rect_region(HOME_ART, Rect2(at, Vector2.ONE * TILE), Rect2(index * ART_TILE, 0, ART_TILE, ART_TILE))
	for cell in home_service_cells():
		var at := Vector2(OLD_TOWN_ORIGIN + cell * TILE)
		var entry := home_service(cell)
		match int(entry[2]):
			0:
				pixel_sprite(at, 2, fposmod(clock, 5.0) < 0.6)
			3:
				soft_mask(Rect2(at + Vector2(-1, 18), Vector2(34, 13)))
				draw_rect(Rect2(at + Vector2(5, 15), Vector2(22, 12)), Color("6c4a3b"))
				draw_rect(Rect2(at + Vector2(8, 13), Vector2(16, 8)), Color("ad8058"))
				draw_retro_cast(Rect2(at + Vector2(7, -1), Vector2(19, 19)), 34, int(clock * 3.0) % 3)
			5:
				draw_texture_rect_region(HOME_ART, Rect2(at, Vector2.ONE * TILE), Rect2(3 * ART_TILE, 0, ART_TILE, ART_TILE))
		draw_rect(Rect2(at + Vector2(22, -4), Vector2(14, 14)), Color("242129"))
		draw_rect(Rect2(at + Vector2(22, -4), Vector2(14, 14)), Color("b18c64"), false)
		station_icon(at + Vector2(23, -3), entry[3], 12)
	torch(Vector2(OLD_TOWN_ORIGIN + Vector2i(5, 4) * TILE), 0.0)
	torch(Vector2(OLD_TOWN_ORIGIN + Vector2i(9, 4) * TILE), 2.0)
	pixel_sprite(Vector2(OLD_TOWN_ORIGIN) + hero_display * TILE, 4, sliding, 0, Color.WHITE, 1, town_view())
	draw_set_transform(Vector2.ZERO)

func draw_town():
	if game.campaign_mode:
		draw_cave_home()
		return
	var camera := town_view()
	draw_set_transform_matrix(camera)
	var inverse := camera.affine_inverse()
	var visible_bounds := get_viewport_rect()
	var first := ((inverse * visible_bounds.position - Vector2(OLD_TOWN_ORIGIN)) / TILE).floor()
	var last := ((inverse * visible_bounds.end - Vector2(OLD_TOWN_ORIGIN)) / TILE).ceil()
	for y in range(int(first.y), int(last.y)):
		for x in range(int(first.x), int(last.x)):
			var cell := Vector2i(x, y)
			var at := Vector2(OLD_TOWN_ORIGIN + cell * TILE)
			var pattern := posmod(x * 13 + y * 23 + x * y * 3, 17)
			var outskirts := x < 0 or x >= MAP_SIZE.x or y < 0 or y >= MAP_SIZE.y
			var shade := Color("7b937e") if outskirts else Color.WHITE
			draw_material(at, cell, 5 if road_at(cell) else 6, shade)
			if road_at(cell):
				if cell.x == 7 and cell.y >= 2 and cell.y <= 5:
					draw_material(at, cell, 1, Color("c1af9e"))
			elif (x <= 0 or x >= MAP_SIZE.x - 1 or y <= 0 or y >= MAP_SIZE.y - 1) and pattern > (6 if outskirts else 4):
				soft_mask(Rect2(at + Vector2(-2, 17), Vector2(38, 17)))
				world_sprite(at - Vector2(0, 6), 6, 6, Vector2(33, 38), shade)
			elif pattern < 2:
				world_sprite(at + Vector2(3, 4), 5, 6, Vector2(20, 20), shade)
	if build_mode:
		for y in range(3, 12):
			for x in range(2, 13):
				var cell := Vector2i(x, y)
				if game.can_build_at(cell) and cell.distance_to(town_hero) >= 2:
					draw_rect(Rect2(Vector2(OLD_TOWN_ORIGIN + cell * TILE) - Vector2(8, 0), Vector2(48, 32)), Color("dabf8265"), false, 1.5)
		if selected != NO_PLOT and not game.plots.has(selected):
			var preview := building_bounds(selected)
			draw_building_sprite(build_choice, preview)
			draw_rect(preview, Color("e8bd76"), false, 2)
	for order in game.construction_queue:
		var bounds := building_bounds(order.cell)
		draw_rect(bounds, Color("bfa57480"), false, 2)
		label_at(bounds.position + Vector2(5, 46), "Стройка", 15)
	for pos in game.plots:
		var bounds := building_bounds(pos)
		var kind: int = game.plots[pos]
		soft_mask(Rect2(bounds.position + Vector2(0, 60), Vector2(90, 25)))
		draw_building_sprite(kind, bounds)
		if kind < 2:
			resource_sprite(bounds.position + Vector2(27, 43), kind + 1, Vector2(30, 30))
		if game.building_level(kind) == 2:
			draw_rect(Rect2(bounds.position + Vector2(57, 9), Vector2(22, 17)), Color("373125"))
			label_at(bounds.position + Vector2(61, 22), "II", 14)
		if pos == selected:
			draw_rect(bounds, Color("d4b784"), false, 2)
	world_sprite(Vector2(224, 155), 1, 6, Vector2(64, 76))
	torch(Vector2(204, 197), 0.0)
	torch(Vector2(280, 197), 2.0)
	tile(Vector2(321, 281), 11, 132)
	tile(Vector2(389, 275), 0, 170)
	world_sprite(Vector2(62, 400), 7, 6)
	tile(Vector2(117, 305), 3, 170)
	pixel_sprite(Vector2(224, 329), 0)
	for cell in game.plots:
		var role: int = game.plots[cell]
		if role in [0, 1, 4]:
			draw_worker(building_bounds(cell).position + Vector2(51, 53), role)
	pixel_sprite(Vector2(OLD_TOWN_ORIGIN) + hero_display * TILE, 4, sliding, 0, Color.WHITE, 1, town_view())
	var mira := merchant_position()
	pixel_sprite(mira, 2, true)
	npc_marker(mira + Vector2(12, -14), "Мира", true)
	if game.courier_home:
		encounter_sprite(Vector2(295, 289), 1, 38)
		npc_marker(Vector2(314, 285), "Рен", false)
	if not (main_menu or choosing or inventory_open or ability_open or subclass_open or bestiary_open or build_mode):
		match game.tutorial_step:
			0: tutorial_focus(Rect2(Vector2(OLD_TOWN_ORIGIN + (TOWN_START + Vector2i.RIGHT) * TILE), Vector2(32, 32)))
			1: tutorial_focus(merchant_hit())
			4: tutorial_focus(Rect2(224, 155, 64, 76))
	if selected != NO_PLOT:
		draw_set_transform(town_offset())
		draw_building_panel()
	draw_set_transform(Vector2.ZERO)

func npc_marker(center: Vector2, name: String, merchant: bool) -> void:
	var bounds := Rect2(center - Vector2(11, 10), Vector2(65, 19))
	panel(bounds)
	if merchant:
		draw_circle(center, 5, Color("ddb378"))
		draw_circle(center, 2, Color("7c5734"))
	else:
		for x in [-5, 0, 5]:
			draw_circle(center + Vector2(x, 0), 1.5, Color("b7d6cb"))
	label_at(center + Vector2(10, 5), name, 13, 42)

func merchant_position() -> Vector2:
	return MERCHANT_BOUNDS.position + Vector2(7 + sin(clock * 0.48) * 29, 5 + sin(clock * 0.96) * 6)

func merchant_hit() -> Rect2:
	return Rect2(merchant_position() - Vector2(5, 20), Vector2(55, 58))

func draw_worker(at: Vector2, role: int) -> void:
	pixel_sprite(at, 1 if role == 0 else 3)
	var hand := at + Vector2(22, 18)
	var swing := sin(clock * 7.0) * 0.8
	var tip := hand + Vector2(10, -10).rotated(swing)
	var edge := (tip - hand).normalized().orthogonal()
	draw_line(hand, tip, Color("99714d"), 2)
	if role == 1:
		draw_polyline(PackedVector2Array([tip - edge * 6 + Vector2.DOWN * 2, tip, tip + edge * 6 + Vector2.DOWN * 2]), Color("b1b5b1"), 2)
	else:
		draw_line(tip - edge * 2, tip + edge * 5, Color("b1b5b1"), 4)

func build_card(kind: int) -> Rect2:
	return Rect2(37 + (kind % 2) * 223, 108 + floori(kind / 2.0) * 63, 214, 57)

func draw_building_sprite(kind: int, bounds: Rect2) -> void:
	if kind == 5:
		draw_texture_rect(WAREHOUSE_ART, bounds, false)
	else:
		draw_texture_rect_region(WORLD_ART, bounds, Rect2(kind * 144, 384, 144, 144))

func draw_building_panel():
	if not game.plots.has(selected):
		panel(BUILD_PANEL)
		label_at(Vector2(38, 96), "Что построить?", 23)
		for kind in Balance.BUILD_NAMES.size():
			var card := build_card(kind)
			panel(card)
			if build_choice == kind:
				draw_rect(card, Color("d4b784"), false, 2)
			draw_building_sprite(kind, Rect2(card.position + Vector2(5, 1), Vector2(52, 52)))
			label_at(card.position + Vector2(62, 23), Balance.BUILD_NAMES[kind], 17, 146)
			var price := "%d дер. · %d кам." % [Balance.BUILD_WOOD[kind], Balance.BUILD_STONE[kind]]
			if game.plots.values().has(kind):
				price = "Уже построено"
			elif game.construction_queue.any(func(order): return order.kind == kind):
				price = "В очереди"
			elif game.successful_returns < Settlement.FIRST_BUILD_RETURNS[kind]:
				price = "Вылазки %d/%d" % [game.successful_returns, Settlement.FIRST_BUILD_RETURNS[kind]]
			label_at(card.position + Vector2(62, 46), price, 15, 146)
		draw_wrapped(Vector2(39, 321), BUILD_INFO[build_choice], 17, 430)
		label_at(Vector2(39, 375), "Стройка: %d сек." % Balance.BUILD_SECONDS[build_choice], 16, 299)
		label_at(Vector2(39, 395), "%d дер. · %d кам." % [game.wood, game.stone], 14, 299)
		panel(BUILD_CONFIRM)
		label_at(BUILD_CONFIRM.position + Vector2(10, 29), "Построить", 16, 108)
		return
	var kind: int = game.plots[selected]
	panel(BUILT_PANEL)
	label_at(Vector2(38, 96), Balance.BUILD_NAMES[kind] + (" II" if game.building_level(kind) == 2 else " I"), 23)
	draw_wrapped(Vector2(38, 118), BUILD_INFO[kind], 15, 247)
	var action: String = {3: "Выбрать предмет", 4: "Открыть ремесло"}.get(kind, BUILD_ACTION[kind])
	panel(Rect2(295, 121, 179, 41))
	label_at(Vector2(304, 148), action, 16, 160)
	draw_fitted_note(Vector2(39, 178), game.building_bonus_text(kind, building_branch), 14, 430, 28)
	if game.building_level(kind) == 1:
		var cost: Array = Settlement.UPGRADE_COSTS[kind]
		var reason: String = game.building_upgrade_block(kind)
		label_at(Vector2(39, 208), "%d дер. · %d кам. · %d зол." % [cost[0], cost[1], cost[2]], 15, 245)
		label_at(Vector2(39, 232), reason if not reason.is_empty() else "Доступно улучшение", 14, 247)
		panel(BUILD_UPGRADE)
		label_at(Vector2(305, 222), "До уровня II", 15, 155)
		if Settlement.SPECIALIZATIONS.has(kind):
			panel(BUILD_BRANCH)
			label_at(Vector2(50, 273), "Сменить специализацию · %d/2" % (building_branch + 1), 15, 397)

func torch(at: Vector2, phase: float):
	var beat := sin(clock * 9.0 + phase)
	soft_mask(Rect2(at - Vector2(28, 32), Vector2(86, 86) + Vector2.ONE * beat * 3), true)
	tile(at + Vector2(0, roundf(beat)), 3, 132)
	draw_rect(Rect2(at + Vector2(16, 5 - fposmod(clock * 13.0 + phase, 8.0)), Vector2(2, 2)), Color("fed58a"))

func draw_material(at: Vector2, cell: Vector2i, material: int, tint := Color.WHITE) -> void:
	var base := Vector2((material % 4) * 96, (material / 4) * 96)
	var sample := base + Vector2(posmod(cell.x, 2), posmod(cell.y, 2)) * 48
	draw_texture_rect_region(MATERIAL_ART, Rect2(at.round(), Vector2.ONE * TILE), Rect2(sample, Vector2.ONE * 48), tint)

func crypt_sprite(at: Vector2, column: int, row: int, mirror := false) -> void:
	var size := Vector2(-TILE, TILE) if mirror else Vector2.ONE * TILE
	draw_texture_rect_region(CRYPT_ART, Rect2(at.round(), size), Rect2(column * ART_TILE, row * ART_TILE, ART_TILE, ART_TILE))

func draw_grass(at: Vector2, cell: Vector2i, foreground: bool) -> void:
	var source := Rect2(posmod(cell.x - cell.y, 3) * ART_TILE, int(foreground) * ART_TILE, ART_TILE, ART_TILE)
	draw_texture_rect_region(GRASS_ART, Rect2(at.round(), Vector2.ONE * TILE), source)

func draw_enemy_facing(at: Vector2, facing: Vector2i, alerted: bool, investigating := false) -> void:
	var center := at + Vector2(16, 16)
	var direction := Vector2(facing).normalized()
	var point := center + direction * 14.0
	var flank := direction.orthogonal() * 3.0
	var tail := point - direction * 5.0
	var color := Color("e9c781") if investigating else (Color("ed8068") if alerted else Color("b4c6a0"))
	draw_colored_polygon(PackedVector2Array([point, tail + flank, tail - flank]), color)

func pixel_a_tile(at: Vector2, col: int, row: int) -> void:
	draw_texture_rect_region(PIXEL_A, Rect2(at.round(), Vector2.ONE * TILE), Rect2(col * ART_TILE, row * ART_TILE, ART_TILE, ART_TILE))

func retro_room_tile(at: Vector2, col: int, row: int) -> void:
	draw_texture_rect_region(RETRO_ROOMS, Rect2(at.round(), Vector2.ONE * TILE), Rect2(col * ART_TILE, row * ART_TILE, ART_TILE, ART_TILE))

func draw_class_feedback(at: Vector2, pose: int) -> void:
	pose = pose_key(pose)
	var grip := at + Vector2(16 + hero_facing * 9, 14)
	match game.hero_class:
		0:
			var block_age := clock - class_brace_at
			if block_age >= 0.0 and block_age < 0.35:
				draw_arc(at + Vector2(16, 14), 15, -1.05 + (PI if hero_facing < 0 else 0.0), 1.05 + (PI if hero_facing < 0 else 0.0), 9, Color(0.90, 0.82, 0.66, 1.0 - block_age / 0.35), 2.0)
		2:
			if pose >= 9 and pose <= 16:
				soft_mask(Rect2(grip - Vector2(12, 15), Vector2(24, 24)), true)
				for i in range(3):
					var ember := grip + Vector2(hero_facing * (i * 3), -posmod(pose + i * 3, 10))
					draw_rect(Rect2(ember.round(), Vector2(2, 2)), Color("f9b46a"))
		3:
			if pose >= 11 and pose <= 15:
				var reach := float(pose - 10) * 2.1
				draw_line(grip, grip + Vector2(reach * hero_facing, -reach * 0.34), Color("e5edff"), 1.0)
		4:
			var age := (clock - class_potion_at) / 0.6
			if age >= 0.0 and age < 1.0:
				for i in range(5):
					var bubble := at + Vector2(16, 22 - age * 23) + Vector2.from_angle(float(i) * TAU / 5.0 + age * 2.0) * (4 + age * 8)
					draw_rect(Rect2(bubble.round(), Vector2(2, 2)), Color(0.47, 0.93, 0.73, 1.0 - age))
		5:
			if game.ward_turns > 0:
				for i in range(4):
					var spark := at + Vector2(16, 18) + Vector2.from_angle(clock * 2.1 + float(i) * TAU / 4.0) * 14.0
					draw_rect(Rect2(spark.round(), Vector2(2, 2)), Color("bce993"))

func draw_lock_marker(center: Vector2) -> void:
	draw_arc(center - Vector2(0, 3), 3, PI, TAU, 8, Color("e8c279"), 1.5)
	draw_rect(Rect2(center - Vector2(4, 3), Vector2(8, 7)), Color("704b32"))
	draw_rect(Rect2(center - Vector2(4, 3), Vector2(8, 7)), Color("e8c279"), false, 1)
	draw_rect(Rect2(center - Vector2(1, 0), Vector2(2, 2)), Color("ecc877"))

func draw_water(at: Vector2, cell: Vector2i, seed_value: int, lantern_cave := false) -> void:
	var is_stream: bool = game.features[cell] == "water_stream"
	var center := at + Vector2.ONE * 16
	var radius := 11.0 if is_stream else 15.0
	var joins: Array[Vector2i] = []
	for side in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		if game.is_water(cell + side) and game.seen.has(cell + side):
			joins.append(side)
	var full_corners: Array[Vector2] = []
	if not is_stream:
		for horizontal in [Vector2i.LEFT, Vector2i.RIGHT]:
			for vertical in [Vector2i.UP, Vector2i.DOWN]:
				var corner: Vector2i = horizontal + vertical
				if horizontal in joins and vertical in joins and game.is_water(cell + corner) and game.seen.has(cell + corner):
					full_corners.append(Vector2(corner))
	var shades := [Color("152a36"), Color("48787b"), Color("255357"), Color("2c6269")]
	if lantern_cave:
		shades = [Color("25353c"), Color("4a676b"), Color("28454e"), Color("315661")]
	for layer in shades.size():
		var width := radius - layer * 1.8
		draw_circle(center, width, shades[layer])
		for corner in full_corners:
			var outer := center + corner * 16
			draw_rect(Rect2(center.min(outer), Vector2.ONE * 16), shades[layer])
		for side in joins:
			var arm := Vector2(side)
			var cross := arm.orthogonal().abs() * width
			var tip := center + arm * 16
			draw_rect(Rect2(center.min(tip) - cross, (tip - center).abs() + 2 * cross), shades[layer])
	for ripple in 3:
		var drift := fposmod(clock * (8 if is_stream else 3) + seed_value + ripple * 7, 19.0)
		var line := center + Vector2(drift - 9, (ripple - 1) * 5)
		var shimmer := 0.18 + sin(drift / 19.0 * PI) * 0.35
		draw_line(line, line + Vector2(4 + ripple, 0), Color(0.62, 0.87, 0.85, shimmer), 1)

func draw_lantern_cave_tile(at: Vector2, index: int) -> void:
	var source := Rect2(index % 4 * ART_TILE, (index / 4) * ART_TILE, ART_TILE, ART_TILE)
	draw_texture_rect_region(LANTERN_CAVE_ART, Rect2(at, Vector2.ONE * TILE), source)

func draw_cave_lantern(at: Vector2, phase: float) -> void:
	var flicker := sin(clock * 5.0 + phase) * 0.045
	var center := at + Vector2(16, 20)
	draw_texture_rect(SOFT_LIGHT, Rect2(center - Vector2(52, 48), Vector2(104, 96)), false, Color(0.91, 0.59, 0.29, 0.34 + flicker))
	draw_texture_rect(SOFT_LIGHT, Rect2(center - Vector2.ONE * 18, Vector2.ONE * 36), false, Color(1.0, 0.72, 0.38, 0.40 + flicker))
	draw_lantern_cave_tile(at, 17)

func draw_dungeon_biome(at: Vector2, theme: int, variant: int, wall := false) -> void:
	var source := Rect2(variant * ART_TILE, (theme * 2 + int(wall)) * ART_TILE, ART_TILE, ART_TILE)
	draw_texture_rect_region(DUNGEON_BIOME_ART, Rect2(at, Vector2.ONE * TILE), source)

var decor_signature := []
var decor_cells := {}

func update_decor() -> void:
	var signature := [game.run_id, game.floor_no, game.tiles.hash(), game.exit_pos, game.stairs]
	if decor_signature != signature:
		decor_signature = signature
		decor_cells = DungeonDecor.plan(game.tiles, game.run_id, game.floor_no, game.exit_pos, game.stairs)

func draw_dungeon_prop(at: Vector2, cell: Vector2i, theme: int, lantern_cave := false) -> void:
	if not decor_cells.has(cell) or game.features.has(cell) or game.doors.has(cell) or game.chests.has(cell) or game.trap_visible(cell) or game.ground.has(cell) or game.loot.has(cell):
		return
	if game.campaign_mode and Campaign.is_boss(game.floor_no) and game.special_room.has_point(cell):
		return
	var variant: int = decor_cells[cell]
	if lantern_cave:
		draw_lantern_cave_tile(at, 18 + variant % 2)
	elif variant < 2:
		var index := theme * 2 + variant
		var source := Rect2(index % 8 * ART_TILE, (index / 8) * ART_TILE, ART_TILE, ART_TILE)
		draw_texture_rect_region(DUNGEON_PROPS, Rect2(at, Vector2.ONE * TILE), source)
	else:
		var zone := Campaign.region(game.floor_no)
		var source := Rect2((variant - 2) * ART_TILE, zone * ART_TILE, ART_TILE, ART_TILE)
		draw_texture_rect_region(DUNGEON_DETAILS, Rect2(at, Vector2.ONE * TILE), source)

func sync_cloud_vfx() -> void:
	var viewing_town: bool = game.base and not death_replay()
	var floor_key := [game.run_id, game.floor_no, viewing_town]
	if floor_key != cloud_floor:
		cloud_vfx.clear()
		cloud_coverage_dirty = true
		cloud_floor = floor_key
	if viewing_town:
		return
	for center in game.potion_clouds:
		var state: Dictionary = game.potion_clouds[center]
		var spores: bool = state.get("spores", false)
		if not cloud_vfx.has(center) or cloud_vfx[center].item != state.item or cloud_vfx[center].spores != spores or cloud_vfx[center].fading >= 0:
			cloud_coverage_dirty = true
			cloud_vfx[center] = {"item": state.item, "spores": spores, "started": clock, "fading": -1.0}
	for center in cloud_vfx:
		if not game.potion_clouds.has(center) and cloud_vfx[center].fading < 0:
			cloud_vfx[center].fading = clock

func cloud_opacity(started: float, fading: float, now: float, delay := 0.0) -> float:
	var grow := smoothstep(0.0, CLOUD_GROW_TIME, now - started - delay)
	var fade := 1.0 if fading < 0 else 1.0 - smoothstep(0.0, CLOUD_FADE_TIME, now - fading)
	return grow * fade

func draw_potion_mist(at: Vector2, cell: Vector2i, terrain_hash: int) -> void:
	for center: Vector2i in cloud_coverage[cell]:
		var state: Dictionary = cloud_vfx[center]
		var range_steps := center.distance_squared_to(cell)
		var presence := cloud_opacity(state.started, state.fading, clock, sqrt(range_steps) * 0.08)
		if presence <= 0:
			continue
		var color := Color(Equipment.POTIONS[state.item][0])
		var heat: bool = state.item == 51
		var strength := 0.48 if state.spores else 0.58
		var age: float = clock - state.started
		for mote in 5:
			var phase := age * (2.2 if heat else 1.5) + mote * 1.7 + terrain_hash * 0.1
			var drift := Vector2(7 + posmod(terrain_hash + mote * 13, 19), 8 + posmod(terrain_hash + mote * 7, 15))
			drift += Vector2(sin(phase) * 3, -fposmod(phase, TAU) * 1.25) if heat else Vector2(sin(phase) * 3, cos(phase) * 3)
			var radius := lerpf(3.0, 9.0, presence) + mote % 3
			draw_texture_rect(SOFT_LIGHT, Rect2(at + drift - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, Color(color, presence * strength))

func draw_dungeon():
	prepare_dungeon_render()
	var lantern_cave: bool = game.campaign_mode and game.floor_no == 1
	draw_set_transform(map_origin() * (1.0 - dungeon_scale), 0, Vector2.ONE * dungeon_scale)
	draw_rect(Rect2(map_origin(), view_cells() * TILE), DungeonLighting.SHADE)
	var mossy_caves: bool = game.route_kind == World.Route.CAVERNS
	var mushroom_gallery: bool = mossy_caves and game.floor_no in range(4, 7)
	var has_zone_tint: bool = game.route_kind == World.Route.CAVERNS and game.floor_no > 3
	var zone_tint := Color(Color(Depths.PALETTES[Depths.zone(game.floor_no)]), 0.17)
	if game.campaign_mode and Campaign.region(game.floor_no) > 0:
		zone_tint = Color("6baba057") if Campaign.region(game.floor_no) == 1 else Color("815f9f55")
	var first := Vector2i(camera_cell.floor()).max(Vector2i.ZERO)
	var last := Vector2i((camera_cell + view_cells()).ceil()).min(Vector2i(Model.W, Model.H))
	var biome: int = (game.floor_no - 1) % 3
	if game.route_kind == World.Route.ISLANDS or game.route_kind == World.Route.ABYSS:
		biome = 3
	var themed_floor := -1
	if game.route_kind == World.Route.FRONTIER and game.floor_no == 1:
		themed_floor = 6
	elif game.route_kind == World.Route.ISLANDS:
		themed_floor = 11
	elif game.route_kind == World.Route.ABYSS:
		themed_floor = 13
	var theme := render_theme
	var floor_theme := theme
	if floor_theme < 0:
		floor_theme = 3 if mushroom_gallery else (0 if mossy_caves else {6: 10, 11: 7, 13: 9}.get(themed_floor, biome))
	var lamps: Array[Vector2i] = []
	for y in range(first.y, last.y):
		for x in range(first.x, last.x):
			var pos := Vector2i(x, y)
			if not game.seen.has(pos):
				continue
			var at := tile_position(pos)
			var terrain_hash := x * 17 + y * 31 + x * y * 5
			var variant := posmod(hash(Vector3i(x, y, game.floor_no)), 12)
			var material_variant := 0 if variant < 5 else 1 + variant % 3
			if not game.tiles.has(pos):
				if not lantern_cave and theme >= 0 and (game.tiles.has(pos + Vector2i.UP) or game.tiles.has(pos + Vector2i.LEFT) or game.tiles.has(pos + Vector2i.RIGHT)):
					draw_dungeon_biome(at, theme, material_variant, true)
				if lantern_cave:
					if DungeonDecor.CARDINAL.any(func(side): return game.tiles.has(pos + side)):
						draw_lantern_cave_tile(at, 8 + material_variant)
					if game.tiles.has(pos + Vector2i.DOWN) and render_visible(pos):
						if pos == game.exit_pos + Vector2i.UP or posmod(terrain_hash, 17) == 1:
							lamps.append(pos)
					continue
				if game.tiles.has(pos + Vector2i.DOWN):
					if theme >= 0:
						draw_dungeon_biome(at, theme, material_variant, true)
					elif mushroom_gallery:
						retro_room_tile(at, posmod(terrain_hash, 8), 3)
					elif mossy_caves:
						pixel_a_tile(at, posmod(terrain_hash, 8), 1)
					else:
						draw_texture_rect_region(MATERIAL_ART, Rect2(at + Vector2(0, 6), Vector2(32, 26)), Rect2(posmod(x, 2) * 48, 96, 48, 63), Color("b8a58e"))
					if posmod(terrain_hash, 11) < 2 and render_visible(pos):
						lamps.append(pos)
					elif posmod(terrain_hash, 5) == 1:
						world_sprite(at, 3, 6)
				if theme < 0 and game.tiles.has(pos + Vector2i.UP):
					crypt_sprite(at, 8, biome)
				if theme < 0 and game.tiles.has(pos + Vector2i.RIGHT):
					crypt_sprite(at, 5, biome)
				if theme < 0 and game.tiles.has(pos + Vector2i.LEFT):
					crypt_sprite(at, 5, biome, true)
				continue
			var floor_variant := variant + 1 if variant < 3 else 0
			if lantern_cave:
				var damp: bool = game.special_room.has_point(pos) or game.is_water(pos)
				draw_lantern_cave_tile(at, floor_variant + (4 if damp else 0))
			else:
				draw_dungeon_biome(at, floor_theme, floor_variant)
			if game.tall_grass.has(pos):
				draw_grass(at, pos, false)
				draw_grass(at, pos, true)
			else:
				draw_dungeon_prop(at, pos, floor_theme, lantern_cave)
			for edge in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
				if not game.tiles.has(pos + edge):
					soft_mask(Rect2(at + Vector2(edge) * 15 - Vector2(9, 9), Vector2(50, 50)))
			if game.doors.has(pos):
				var across := game.door_axis(pos) == 1
				var left_post := Vector2(13, 0) if across else Vector2(0, 13)
				var right_post := Vector2(13, 28) if across else Vector2(28, 13)
				draw_rect(Rect2(at + left_post, Vector2(5, 4)), Color("a2a19e"))
				draw_rect(Rect2(at + right_post, Vector2(5, 4)), Color("a2a19e"))
				if lantern_cave and not door_open_for_draw(pos):
					draw_lantern_cave_tile(at, 15 if across else 16)
				elif not door_open_for_draw(pos) and mossy_caves:
					pixel_a_tile(at, 0 if across else 1, 2)
				elif not door_open_for_draw(pos):
					draw_rect(Rect2(at + (Vector2(13, 3) if across else Vector2(3, 13)), Vector2(5, 26) if across else Vector2(26, 5)), Color("b1815c"))
					draw_rect(Rect2(at + Vector2(15, 15), Vector2(3, 3)), Color("f6ca83"))
			if pos == game.exit_pos or pos == game.stairs:
				if lantern_cave:
					draw_lantern_cave_tile(at, 13 if pos == game.exit_pos else 14)
				else:
					world_sprite(at, 0 if pos == game.exit_pos else 1, 6)
			if has_zone_tint and theme < 0:
				draw_rect(Rect2(at, Vector2.ONE * TILE), zone_tint)
			if game.campaign_mode and Campaign.is_boss(game.floor_no) and game.special_room.has_point(pos):
				var accent := Color("c5a97f55")
				if pos.x == game.special_room.position.x or pos.x == game.special_room.end.x - 1:
					draw_line(at + Vector2(16, 0), at + Vector2(16, TILE), accent, 2)
				if pos.y == game.special_room.position.y or pos.y == game.special_room.end.y - 1:
					draw_line(at + Vector2(0, 16), at + Vector2(TILE, 16), accent, 2)
			elif theme < 0 and game.special_room.has_point(pos):
				draw_rect(Rect2(at, Vector2(32, 32)), Color("386c7840") if game.floor_no == 2 else Color("c19c6026"))
			if game.features.get(pos) == Campaign.HAZARD:
				var chapter := Campaign.chapter(game.floor_no)
				if not chapter.is_empty():
					var rune := at + Vector2(16, 16)
					var tint := Color(chapter[2])
					draw_texture_rect(SOFT_LIGHT, Rect2(rune - Vector2.ONE * 16, Vector2.ONE * 32), false, Color(tint, 0.6 + 0.12 * sin(clock * 4 + pos.y)))
					draw_polyline(PackedVector2Array([rune + Vector2(-9, 0), rune + Vector2(0, -7), rune + Vector2(9, 0), rune + Vector2(0, 7), rune + Vector2(-9, 0)]), tint, 1.5)
			if game.trap_visible(pos):
				var plate := Rect2(at + Vector2(8, 9), Vector2(16, 14))
				draw_rect(plate, Color("36353a"))
				draw_rect(plate, Color("ce926a") if game.traps[pos] else Color("696468"), false, 1)
				for point in [Vector2(11, 12), Vector2(20, 12), Vector2(11, 18), Vector2(20, 18)]:
					draw_rect(Rect2(at + point, Vector2(2, 2)), Color("938686"))
			if game.is_water(pos):
				draw_water(at, pos, terrain_hash, lantern_cave)
			if cloud_coverage.has(pos):
				draw_potion_mist(at, pos, terrain_hash)
			if game.locked_door(pos):
				draw_lock_marker(at + Vector2(16, 16))
			if game.chests.has(pos) and not game.chests[pos].opened:
				if lantern_cave:
					draw_lantern_cave_tile(at, 12)
				else:
					world_sprite(at, 2, 6)
				if game.chests[pos].get("keyed", false) and not game.chests[pos].get("unlocked", false):
					draw_lock_marker(at + Vector2(16, 17))
				elif game.chests[pos].get("sealed", false):
					draw_rect(Rect2(at + Vector2(14, 13), Vector2(6, 7)), Color("e6c171"))
			match game.features.get(pos, ""):
				"vault_key", "chest_key":
					var key_color := Color("e8c279") if game.features[pos] == "vault_key" else Color("becbda")
					draw_arc(at + Vector2(10, 13), 4, 0, TAU, 10, key_color, 2)
					draw_line(at + Vector2(13, 16), at + Vector2(24, 23), key_color, 2)
					draw_line(at + Vector2(21, 21), at + Vector2(23, 18), key_color, 2)
				"fork": world_sprite(at, 1, 6, Vector2(32, 32), Color("e7b478"))
				"altar":
					soft_mask(Rect2(at - Vector2(9, 7), Vector2(50, 46)), true)
					draw_texture_rect_region(HOME_ART, Rect2(at + Vector2(1, -3), Vector2(30, 33)), Rect2(3 * ART_TILE, 0, ART_TILE, ART_TILE))
					var flame := at + Vector2(16, 8 + sin(clock * 4.0) * 2.0)
					draw_rect(Rect2(flame, Vector2(2, 3)), Color("c5edaa"))
				"zone_portal", "boss_portal":
					var center := at + Vector2(16, 15)
					var locked: bool = game.features[pos] == "boss_portal" and game.enemies.values().any(func(enemy): return enemy.kind == 3)
					draw_circle(center, 11, Color("392c44") if locked else Color("34625790"))
					draw_arc(center, 10, 0, TAU, 24, Color("8c657c") if locked else Color("a6eed0"), 2)
					if locked:
						draw_line(center - Vector2(5, 5), center + Vector2(5, 5), Color("d18a9b"), 2)
						draw_line(center - Vector2(5, -5), center + Vector2(5, -5), Color("d18a9b"), 2)
					else:
						draw_arc(center, 6, clock * 1.9, clock * 1.9 + PI * 1.4, 14, Color("d1eb9e"), 1.5)
					draw_rect(Rect2(at + Vector2(7, 25), Vector2(18, 4)), Color("5f827a"))
				"portal":
					draw_arc(at + Vector2(16, 15), 10, 0, TAU, 20, Color("75bfc4"), 3)
				"cartographer", "frightened_courier", "lamp_keeper":
					var person := Encounters.index_of(game.live_feature(pos))
					if person >= 0:
						encounter_sprite(at + Vector2(-7, -15), person, 46)
						draw_circle(at + Vector2(16, 1), 3, Color("e9d4a2"))
				"resonance_bell", "bell_rung":
					var rung: bool = game.features[pos] == "bell_rung"
					var elapsed := clock - bell_at
					var ringing: bool = rung and pos == bell_cell and bell_floor == game.floor_no and bell_run == game.run_id and elapsed < 1.25
					var shake := sin(elapsed * 27) * (1.0 - elapsed / 1.25) * 2.0 if ringing else 0.0
					draw_texture_rect(BELL_ART, Rect2(at + Vector2(-2 + shake, -4), Vector2(36, 36)), false, Color("aaa195") if rung and not ringing else Color.WHITE)
					if ringing:
						for pulse in 2:
							var phase := clampf((elapsed - pulse * 0.17) / 1.0, 0.0, 1.0)
							if phase > 0 and phase < 1:
								draw_arc(at + Vector2(16, 14), 8 + phase * 40, 0, TAU, 36, Color(0.96, 0.79, 0.48, (1.0 - phase) * 0.72), 1.4)
				"descent_cache", "descent_fork", "descent_spores", FirstDescent.SALT_FORK:
					var event_icon: int = {2: 54, 5: 56, 8: 47, FirstDescent.SALT_FORK_FLOOR: FirstDescent.SALT_REWARD}[game.floor_no]
					draw_rect(Rect2(at + Vector2(5, 5), Vector2(22, 22)), Color("30253a"))
					draw_rect(Rect2(at + Vector2(5, 5), Vector2(22, 22)), Color("e4b579"), false, 2)
					item_sprite(at + Vector2(4, 4), event_icon, Vector2(24, 24))
				"descent_spores_active", "descent_spores_mark":
					var warning := Rect2(at + Vector2.ONE * 2, Vector2.ONE * (TILE - 4))
					draw_rect(warning, Color(0.68, 0.84, 0.32, 0.28 + 0.10 * sin(clock * 9)))
					draw_rect(warning, Color("c5de82"), false, 2)
				"hunt_offer", "hunt_active", "hunt_done", "hunt_paid":
					draw_hunt_npc(at + Vector2(-7, -13), 44)
					var state: String = game.features[pos]
					if state != "hunt_paid":
						label_at(at + Vector2(13, -5), "✓" if state == "hunt_done" else ("!" if state == "hunt_offer" else "·"), 13, 14, Color("f1ca74"))
				"spent": draw_rect(Rect2(at + Vector2(12, 17), Vector2(8, 4)), Color("57505b"))
			if game.loot.has(pos):
				var drop = game.loot[pos]
				resource_sprite(at + Vector2(4, 4), 0 if drop is int else drop.kind, Vector2(24, 24))
			if game.ground.has(pos) and not game.ground[pos].is_empty():
				var item: int = game.ground_pickup_item(pos)
				item_sprite(at + Vector2(4, 5), item, Vector2(24, 24))
	if lantern_cave and render_visible(game.exit_pos) and game.tiles.has(game.exit_pos + Vector2i.UP):
		draw_cave_lantern(tile_position(game.exit_pos) + Vector2(-14, -23), 0)
	for pos in lamps:
		var at := tile_position(pos)
		if lantern_cave:
			draw_cave_lantern(at + Vector2(0, 5), pos.x + pos.y)
			continue
		soft_mask(Rect2(at - Vector2(46, 31), Vector2(124, 124)), true)
		if mossy_caves:
			var glow := 38.0 + sin(clock * 8.0 + pos.x + pos.y) * 2.0
			soft_mask(Rect2(at + Vector2(16, 21) - Vector2.ONE * glow / 2.0, Vector2.ONE * glow), true)
			pixel_a_tile(at + Vector2(0, 5), 2, 2)
		else:
			torch(at + Vector2(0, 7), pos.x + pos.y)
	draw_texture_rect(dungeon_lighting.texture, Rect2(tile_position(Vector2i(-1, -1)), Vector2(Model.W + 2, Model.H + 2) * TILE), false)
	draw_enemy_deaths()
	for boss in game.enemies.values():
		if not boss.has("boss_warning"):
			continue
		var danger := Color(Campaign.BOSS_COLORS[boss.get("boss_warning_profile", boss.boss_profile)])
		for cell in boss.boss_warning:
			if render_visible(cell):
				var marker := Rect2(tile_position(cell) + Vector2.ONE * 2, Vector2.ONE * (TILE - 4))
				draw_rect(marker, Color(danger, 0.24 + 0.07 * sin(clock * 10)))
				draw_rect(marker, Color(danger, 0.86), false, 1.5)
	for pos in game.enemies:
		var at := tile_position(pos)
		var sprite_at := at
		var lit: bool = render_visible(pos)
		if enemy_motion.has(pos):
			var trace: Array = enemy_motion[pos]
			var progress := enemy_motion_progress(trace)
			sprite_at = at + (Vector2(trace[0]) - Vector2(pos)) * TILE * (1.0 - progress)
			lit = lit or (progress < 1.0 and render_visible(Vector2i(Vector2(trace[0]).round())))
		if not lit or game.enemies[pos].get("invisible", 0) > 0:
			continue
		var arena_boss: Dictionary = game.enemies[pos]
		if arena_boss.has("boss_profile"):
			var id = arena_boss.get("uid", arena_boss.id)
			var pose := combat_pose(pos, false, id)
			var frame := 2 if arena_boss.has("boss_warning") or pose == 3 else 1 if int(clock * 3.8) % 3 == 0 else 0
			var tint := Color("ffaf99") if pose == 4 else Color.WHITE
			var facing: Vector2i = arena_boss.facing
			soft_mask(Rect2(sprite_at + Vector2(-13, 24), Vector2(58, 14)))
			boss_sprite(Rect2(sprite_at + Vector2(-16, -32), Vector2(64, 68)), tint, -1 if facing.x < 0 else 1, frame)
			continue
		var kind: int = game.enemies[pos].kind
		var enemy_id = game.enemies[pos].get("uid", game.enemies[pos].id)
		var facing := STEALTH.facing(game.enemies[pos], pos, game.hero)
		var species: int = game.enemies[pos].get("boss_art", game.enemies[pos].get("species", -1))
		var pose := combat_pose(pos, false, enemy_id)
		var motion_phase := enemy_motion_progress(enemy_motion[pos]) if enemy_motion.has(pos) else 1.0
		var recoil := Vector2.ZERO
		for effect in effects:
			if effect.get("target_id") != enemy_id or effect.hero_hit:
				continue
			var reaction := (clock - float(effect.impact)) / 0.16
			if reaction > 0.0 and reaction < 1.0:
				recoil -= Vector2(facing) * sin(reaction * PI) * 2.5
		var size := Vector2.ONE * TILE
		var body_offset := Vector2(0, -0.8 * sin(motion_phase * PI))
		var tint := Color("ffc1ad") if pose == 4 else Color.WHITE
		soft_mask(Rect2(sprite_at + Vector2(0, 24), Vector2(32, 10)))
		var enemy_frame := retro_combat_frame(pos, false, enemy_id)
		if enemy_frame == 0 and motion_phase < 1.0:
			enemy_frame = stride_frame(motion_phase, 0 if enemy_motion[pos].size() < 5 else enemy_motion[pos][4])
		enemy_sprite(Rect2(sprite_at + body_offset + recoil, size), kind, species, tint, -1 if facing.x < 0 else 1, enemy_frame)
		draw_enemy_facing(sprite_at, facing, game.enemies[pos].get("alert", false), game.enemies[pos].get("unseen_turns", 0) > 0 or game.enemies[pos].get("heard_noise", false) or game.enemies[pos].has("bell_target"))
		if arena_boss.get("fungal_support", false):
			var glow := sprite_at + Vector2(16, 3)
			draw_texture_rect(SOFT_LIGHT, Rect2(glow - Vector2.ONE * 9, Vector2.ONE * 18), false, Color(0.65, 0.90, 0.31, 0.7 + 0.22 * sin(clock * 5.0)))
			draw_colored_polygon(PackedVector2Array([glow + Vector2(0, -4), glow + Vector2(3, 0), glow + Vector2(0, 4), glow + Vector2(-3, 0)]), Color("c4e582"))
		if game.enemies[pos].get("marked", false):
			var mark := sprite_at + Vector2(26, 26)
			draw_colored_polygon(PackedVector2Array([mark + Vector2(0, -3), mark + Vector2(3, 0), mark + Vector2(0, 3), mark + Vector2(-3, 0)]), Color("a6cf88"))
		if game.enemies[pos].get("elite", false):
			draw_circle(sprite_at + Vector2(26, 6), 3, Color("efbb70"))
		if game.enemies[pos].has("shot_target"):
			var aim := map_origin() + (hero_display - camera_cell) * TILE + Vector2(16, 16)
			draw_line(sprite_at + Vector2(16, 15), aim, Color("da806c99"), 1.3)
			for offset in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var corner: Vector2 = aim + offset * 11
				draw_line(corner, corner - Vector2(offset.x * 5, 0), Color("f0a17b"), 1.8)
				draw_line(corner, corner - Vector2(0, offset.y * 5), Color("f0a17b"), 1.8)
		if game.enemies[pos].get("windup", false) and game.enemies[pos].get("boss_style", -1) == 2:
			draw_arc(sprite_at + Vector2(16, 16), TILE * 3.25, 0, TAU, 48, Color("df725b"), 1.25)
		elif game.enemies[pos].get("windup", false):
			draw_rect(Rect2(at + Vector2(3, 3), Vector2(26, 26)), Color("df725b"), false, 2)
		if (attack_target != null and attack_target == enemy_id) or (pending_ability >= 0 and game.valid_ability_target(pending_ability, pos)) or (throw_item == Balance.Item.KNIFE and game.can_throw_at(pos)):
			var marker := sprite_at + Vector2(16, -3)
			draw_polyline(PackedVector2Array([marker + Vector2(-4, -3), marker, marker + Vector2(4, -3)]), Color("e8cc89"), 2.0)
		if game.enemies[pos].get("hunt_target", false):
			label_at(sprite_at + Vector2(-17, -15), Hunts.order(game.floor_no, species)[1], 11, 110, Color("f1d491"))
		if game.enemies[pos].has("boss_name"):
			label_at(sprite_at + Vector2(-20, -15), game.enemies[pos].boss_name, 11, 100)
		var enemy: Dictionary = game.enemies[pos]
		var boss_bar: bool = kind == 3 or enemy.get("elite", false)
		var bar := Rect2(sprite_at + (Vector2(-3, -10) if boss_bar else Vector2(3, -5)), Vector2(38, 5) if boss_bar else Vector2(26, 4))
		hud_meter(bar, enemy.hp, enemy.get("max_hp", enemy.hp), Color("dd7566") if boss_bar else Color("b85961"))
	var hero_render := Vector2(game.hero) if death_replay() else hero_display
	var hero_at := map_origin() + (hero_render - Vector2(camera_cell)) * TILE
	if impact_color == Color("ffd69c") and clock - impact_time < 0.12:
		hero_at += Vector2(impact_at - game.hero).normalized() * sin(clampf((clock - impact_time) / 0.12, 0, 1) * PI) * 4.0
	var hit_flash := clock - impact_time < 0.15
	var hero_pose := retro_combat_frame(game.hero, true)
	if hero_pose == 0 and hit_flash and impact_color == Color("ffd69c"):
		hero_pose = 12
	var tint := Color(1, 1, 1, clampf((effects_until - clock) / 0.36, 0, 1)) if death_replay() else Color.WHITE
	if game.companion_active and game.companion > 0:
		var buddy := hero_at + Vector2(-4, 14 + sin(clock * 8.0) * 2)
		draw_retro_cast(Rect2(buddy - Vector2(4, 5), Vector2(18, 18)), 32 + game.companion, int(clock * 18) % WALK_FRAMES + 1)
	var cover_cell := Vector2i(hero_render.round())
	var in_cover: bool = not game.base and game.tall_grass.has(cover_cell)
	if game.hero_status.get("invisible", 0) > 0:
		tint.a *= 0.32
	if in_cover and game.hero_class == 1:
		tint *= Color("434767e6")
	elif in_cover:
		tint.a *= 0.55
	if not game.base and game.courier_following:
		var trailing := game.courier_previous != game.courier_cell and sliding
		var phase := clampf((clock - step_started) / step_duration, 0.0, 1.0) if trailing else 1.0
		var ren := Vector2(game.courier_previous).lerp(Vector2(game.courier_cell), phase)
		var ren_at := map_origin() + (ren - camera_cell) * TILE
		var facing := -1.0 if game.courier_cell.x < game.courier_previous.x else 1.0
		if ren.distance_to(hero_render) > 0.05:
			draw_courier(ren_at + Vector2(1, -2 + sin(clock * 4) * 0.4), 36, facing, stride_frame(phase, 1 - step_foot) if trailing else 0)
	pixel_sprite(hero_at, 4, sliding, hero_pose, tint, 1, Transform2D(0.0, Vector2.ONE * dungeon_scale, 0.0, map_origin() * (1.0 - dungeon_scale)))
	if not game.base:
		draw_class_feedback(hero_at, hero_pose)
	if in_cover:
		draw_grass(tile_position(cover_cell), cover_cell, true)
	if not game.base and game.tutorial_step == 5 and not (main_menu or inventory_open or ability_open or subclass_open or bestiary_open):
		for direction in DIRECTIONS:
			var nearby: Vector2i = game.hero + direction
			if game.legal(game.hero, nearby) and render_visible(nearby) and not game.enemies.has(nearby):
				var target := tile_position(nearby)
				if world_rect().grow(-20).has_point(map_origin() + (target - map_origin()) * dungeon_scale):
					tutorial_focus(Rect2(target, Vector2(32, 32)))
					break
	var elapsed := clock - impact_time
	if elapsed < 0.28 and render_visible(impact_at):
		var hit := tile_position(impact_at) + Vector2(16, 16)
		for i in range(7):
			var offset := Vector2.from_angle(i * TAU / 7) * (5 + elapsed * 65)
			draw_rect(Rect2((hit + offset).round(), Vector2(3, 3)), impact_color)
	draw_set_transform(Vector2.ZERO)