extends RefCounted

const CLEAR_VISION_PERK := 7
const PERK_NAMES := ["Охотник", "Живучесть", "Защита", "Дальний прицел", "Лекарь", "Долгий оберег", "Трофеи", "Ясное видение", "Дальний разряд"]
const PERK_INFO := ["+1 урон по элите и боссам за ранг", "+5 к максимуму здоровья за ранг", "−1 урон от атак врагов за ранг", "+2 урона луком и посохом с 4 клеток", "+6 здоровья от лечебного зелья", "+2 хода при наложении Оберега", "+2 золота за победу", "Видны ловушки · −3 урона от плит", "+1 клетка дальности Искры"]
const BUILD_NAMES := ["Лесопилка", "Рудник", "Дом", "Кузница", "Мастерская", "Склад"]
const BUILD_WOOD := [0, 3, 4, 6, 5, 3]
const BUILD_SECONDS := [12, 20, 25, 30, 30, 18]
const BUILD_STONE := [0, 0, 2, 4, 5, 2]
# Numeric codes are serialized in ground stacks. Keep existing values stable.
enum Item { POTION = 0, KNIFE = 1, BLADE = 2, MAIL = 3, GREATSWORD = 4 }
const Equipment = preload("res://systems/equipment.gd")
static var ITEM_NAMES: Array = ["Лечебное зелье", "Метательный нож", "Клинок рубежа", "Кольчуга", "Двуручник хранителя"] + Equipment.names()
const ITEM_DETAILS := ["Восстанавливает до 14 HP.", "При броске наносит 6 урона цели.", "Оружейная накладка · +2 урона.", "Броня · −1 входящего урона.", "Тяжёлый меч · +4 урона."] + Equipment.DETAILS
const PACK_CAPACITY := 16
const STACK_LIMIT := 15
const ITEM_RARITY := ["Обычное", "Обычное", "Необычное", "Необычное", "Редкое", "Обычное", "Обычное", "Обычное", "Обычное", "Необычное", "Необычное", "Необычное", "Редкое"]
const ITEM_POWER := {Item.BLADE: 2, Item.GREATSWORD: 4, 13: 2, 14: 3, 15: 1, 16: 5, 33: 3, 34: 4, 52: 2, 53: 4, 54: 3, 55: 6, 56: 3, 57: 5}

static func rarity(item: int) -> String:
	if item < ITEM_RARITY.size():
		return ITEM_RARITY[item]
	return "Редкое" if item in Equipment.BOSS_LOOT or item in Equipment.DEEP_LOOT else "Необычное"
const CLASSES := ["Страж", "Следопыт", "Маг", "Дуэлянт", "Алхимик", "Хранитель"]
const ATTACK_RANGE := [1, 5, 5, 1, 1, 1]
# Class indices are saved. Starting equipment is granted only on the first choice.
const CLASS_KITS := [
	{"hp": 6, "item": Item.MAIL, "armor": true, "preview": "Кольчуга · защита +1"},
	{"ranged": 1, "item": 6, "slot": 1, "preview": "Лук · 5 клеток, перчатки · урон +1"},
	{"mana": 4, "item": 10, "slot": 5, "preview": "Посох · 5 клеток, ожерелье · мана +2"},
	{"melee": 2, "item": Item.BLADE, "hand": true, "preview": "Клинок рубежа · урон +2"},
	{"heal": 4, "potions": 4, "item": 8, "slot": 3, "preview": "Сапоги · здоровье +2, 4 зелья"},
	{"guard": 1, "item": 7, "slot": 2, "preview": "Поножи дозора · защита +1"},
]
const CLASS_BONUSES := [
	"Здоровье +6", "Дальний урон +1", "Мана +4, заклинание «Искра»",
	"Урон в ближнем бою +2", "Зелья лечат на 4 HP больше", "Защита +1",
]

const CLASS_PLAYSTYLE := [
	"Выдерживает больше ударов. В узком проходе легче сражаться с одним врагом за раз.",
	"Стреляй по врагам, пока они далеко. Используй коридоры, чтобы встречать их по одному.",
	"Бьёт посохом издалека и тратит ману на Искру. Оставляй запас маны для опасных противников.",
	"Силен в ближнем бою. Выманивай врагов по одному в узкие проходы.",
	"Дольше держится за счёт зелий. Лечись заранее и оставляй зелье на обратный путь.",
	"Держит оборону. Его защита снижает урон от каждого обычного удара.",
]
const CLASS_TALENT_TIPS := [
	"Для Стража: начни с Живучести или Защиты.",
	"Для Следопыта: Охотник открывает Дальний прицел.",
	"Для Мага: Живучесть даёт запас на ошибку.",
	"Для Дуэлянта: Охотник усиливает удары по элите и боссам.",
	"Для Алхимика: Живучесть открывает Лекаря.",
	"Для Хранителя: Защита открывает Долгий оберег.",
]

static func class_bonus(hero_class: int, stat: String) -> int:
	if hero_class < 0 or hero_class >= CLASS_KITS.size():
		return 0
	return int(CLASS_KITS[hero_class].get(stat, 0))

const START_HP := 30
const START_WEAPON := 5
const POTION_HEAL := 14
const KNIFE_DAMAGE := 6
const MAX_DEPTH := 3
const CHEST_GOLD := [8, 14, 24]
const CHEST_ITEMS := [Item.POTION, Item.MAIL, Item.GREATSWORD]
const TRAP_DAMAGE := [3, 5, 7]
const CASTER_RANGE := 5
const TIMBER_INTERVAL := 55
const QUARRY_INTERVAL := 60
const UPGRADE_COST := Vector3i(0, 1, 10)
const JOBS := {
	"workshop": {"cost": Vector3i(5, 5, 0), "seconds": 30},
	"quarry": {"cost": Vector3i(8, 0, 5), "seconds": 45},
	"sword": {"cost": Vector3i(2, 3, 5), "seconds": 25},
}

static func enemy_stats(kind: int, level: int, depth: int) -> Vector2i:
	if kind == 3:
		return Vector2i(25 + level * 2, 5 + (level >> 2))
	return Vector2i(4 + kind + level + depth * 2, 1 + depth + (level >> 2))

static func attack_power(weapon: int, level: int, rank: int, has_blade: bool) -> int:
	return weapon + int((level - 1) / 3.0) + rank + (2 if has_blade else 0)

static func max_hp(level: int, vitality: int, hero_class: int) -> int:
	return START_HP + (level - 1) * 5 + vitality * 5 + class_bonus(hero_class, "hp")

static func xp_goal(level: int) -> int:
	return 11 * level + 1 + maxi(0, level - 5) * 2

static func attack_damage(power: int, ranged: bool, hero_class: int, ranged_rank: int) -> int:
	if ranged:
		return power - 1 + class_bonus(hero_class, "ranged") + ranged_rank
	return power + class_bonus(hero_class, "melee")

static func incoming_damage(power: int, mail: bool, hero_class: int, defense: int, armor: int) -> int:
	return maxi(1, power - int(mail) - defense - class_bonus(hero_class, "guard") - armor)

# Gear absorbs up to 55%. Talent guarding has its own budget, and timed blocks apply last.
static func campaign_incoming_damage(power: int, floor_no: int, armor: int, block: int, training := 0) -> int:
	return campaign_impact(power, floor_no, armor, block, training).damage

static func campaign_impact(power: int, floor_no: int, armor: int, block: int, training: int) -> Dictionary:
	var force := power + (2 if floor_no < 6 else 3)
	var absorbed := mini(maxi(0, armor), force * 55 / 100)
	var trained := mini(maxi(0, training), maxi(1, force * 22 / 100))
	var pressure := maxi(2, ceili(force * 0.35))
	var armored := maxi(force - absorbed, pressure)
	var guarded := maxi(force - absorbed - trained, pressure)
	var damage := maxi(1, guarded - block)
	return {"damage": damage, "force": maxi(force, pressure), "armor_blocked": maxi(0, force - armored), "guard_blocked": armored - damage}

static func campaign_max_hp(level: int, vitality: int, hero_class: int) -> int:
	var ranks := maxi(0, level - 1)
	var growth := mini(14, ranks) * 4 + clampi(ranks - 14, 0, 35) * 3 + maxi(0, ranks - 49) * 2
	return START_HP + growth + mini(vitality, 5) * 5 + maxi(0, vitality - 5) * 3 + class_bonus(hero_class, "hp")

static func campaign_leech_limit(max_health: int) -> int:
	return maxi(4, max_health * 8 / 100)

# Campaign enemies scale with depth so gaining levels still makes a floor easier.
const Depths = preload("res://systems/depths.gd")

const BOSS_PATTERN_REVISION := 3
const CAMPAIGN_BALANCE_REVISION := 5
const CAMPAIGN_PROC_CAPS := {"dodge": 32, "leech": 38, "stun": 22, "freeze": 20}

static func campaign_enemy_stats(kind: int, floor_no: int, elite: bool, vault_guard: bool, species := -1) -> Vector2i:
	if kind == 3:
		return Vector2i(64 + 4 * floor_no + floor_no / 5, 6 + floor_no / 6 + floor_no / 24 + int(floor_no >= 20))
	if species == Depths.RAT:
		return Vector2i(mini(20, 18 + floor_no), 2)
	# Ranged enemies rely on their reach. Heavy melee enemies take longer to wear down.
	var health: int = 20 + floor_no * 6 / 5 + floor_no / 10 + [2, 0, 6][kind]
	var damage := 2 + floor_no / 7 + int(kind != 1) + floor_no / 24 + int(floor_no >= 4)
	if floor_no <= 4 and species == Depths.BANDIT:
		health += 2
	if kind == 2 and floor_no >= 20:
		damage += 1
	if elite:
		health += 5 + health / 4
		damage += 1
	if vault_guard:
		health += 3
	return Vector2i(health, damage)

static func campaign_attack_growth(level: int) -> int:
	var ranks := maxi(0, level - 1)
	return mini(12, ranks) * 3 / 4 + maxi(0, ranks - 12) / 2

static func campaign_spell_power(base_power: int, level: int, weapon_power: int) -> int:
	return base_power + campaign_attack_growth(level) + maxi(0, weapon_power - START_WEAPON) / 3

static func campaign_defeat_xp(floor_no: int, boss: bool, elite: bool) -> int:
	return (16 + floor_no / 6) if boss else (2 + floor_no / 25 + int(elite))

static func campaign_defeat_gold(floor_no: int, boss: bool) -> int:
	return (24 + floor_no / 5) if boss else (2 + mini(6, floor_no / 12))
