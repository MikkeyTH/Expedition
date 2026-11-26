extends RefCounted

const PERK_NAMES := ["Удар", "Живучесть", "Защита", "Точность", "Лекарь", "Доспех", "Трофеи", "Закалка", "Дозор"]
const PERK_INFO := ["+1 урон", "+5 HP", "−1 входящий урон", "+1 дальний урон", "+6 от зелья", "−1 входящий урон", "+2 золота за победу", "+6 HP", "+1 дальность"]
const BUILD_NAMES := ["Лесопилка", "Рудник", "Дом", "Кузница", "Мастерская", "Склад"]
const BUILD_WOOD := [0, 3, 4, 6, 5, 3]
const BUILD_SECONDS := [12, 20, 25, 30, 30, 18]
const BUILD_STONE := [0, 0, 2, 4, 5, 2]
# Numeric codes are serialized in ground stacks. Keep existing values stable.
enum Item { POTION = 0, KNIFE = 1, BLADE = 2, MAIL = 3, GREATSWORD = 4 }
const Equipment = preload("res://systems/equipment.gd")
const ITEM_NAMES := ["Лечебное зелье", "Метательный нож", "Клинок рубежа", "Кольчуга", "Двуручник хранителя"] + Equipment.NAMES
const ITEM_DETAILS := ["Восстанавливает до 14 HP.", "При броске наносит 6 урона цели.", "Оружейная накладка · +2 урона.", "Броня · −1 входящего урона.", "Две руки · +4 урона."] + Equipment.DETAILS
const PACK_CAPACITY := 16
const STACK_LIMIT := 5
const ITEM_RARITY := ["Обычное", "Обычное", "Необычное", "Необычное", "Редкое", "Обычное", "Обычное", "Обычное", "Обычное", "Необычное", "Необычное", "Необычное", "Редкое"]
const ITEM_POWER := {Item.BLADE: 2, Item.GREATSWORD: 4}
const CLASSES := ["Страж", "Следопыт", "Маг", "Дуэлянт", "Алхимик", "Хранитель"]
const ATTACK_RANGE := [1, 5, 5, 1, 1, 1]
const CLASS_BONUSES := ["+6 к максимальному здоровью", "Лук: 5 клеток, +1 к урону стрелой", "Посох: дальность 5 клеток", "+2 урона в ближнем бою", "+2 зелья в новой вылазке", "−1 входящего урона"]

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

static func max_hp(level: int, vitality: int, endurance: int, hero_class: int) -> int:
	return START_HP + (level - 1) * 5 + vitality * 5 + (6 if hero_class == 0 else 0) + endurance * 6

static func xp_goal(level: int) -> int:
	return 8 * level + 1

static func attack_damage(power: int, ranged: bool, hero_class: int, ranged_rank: int) -> int:
	if ranged:
		return power - 1 + (1 if hero_class == 1 else 0) + ranged_rank
	return power + (2 if hero_class == 3 else 0)

static func incoming_damage(power: int, mail: bool, hero_class: int, defense: int, armor: int) -> int:
	return maxi(1, power - int(mail) - defense - int(hero_class == 5) - armor)
