extends RefCounted

const AFFIXES := ["Сила", "Защита", "Мудрость"]
const ACTIONS := ["Уровень", "Заточка", "Перековка", "Зачарование", "Руна · вампиризм", "Камень · уклонение", "Извлечь"]

static func create(rng: RandomNumberGenerator, uid := "") -> Dictionary:
	return {"uid": Crypto.new().generate_random_bytes(12).hex_encode() if uid.is_empty() else uid, "affix": rng.randi_range(0, 2), "rank": rng.randi_range(1, 2), "level": 1, "temper": 0, "reforges": 2, "enchanted": false, "gem": []}

static func block(game, item: Dictionary, action: int, kind_id := -1) -> String:
	if not game.plots.values().has(3):
		return "Постройте кузницу"
	if action == 0:
		var level := int(item.get("level", 1))
		if game.campaign_mode and level >= game.upgrade_level_limit():
			return "Следующий уровень вещи откроется после дальнейших боссов"
		var cost: Vector2i = game.upgrade_level_cost(level)
		return game.material_block(0, 0, cost.x, cost.y)
	if item.is_empty():
		return "Сначала повысьте уровень вещи"
	match action:
		1: return "Лимит заточки равен уровню вещи" if item.temper >= item.level else game.material_block(0, 0, game.forge_temper_cost(item.temper, kind_id), 1)
		2: return "Перековки закончились" if item.reforges <= 0 else game.material_block(0, 0, 5)
		3:
			if item.enchanted: return "Вещь уже зачарована"
			if game.enchant_scrolls <= 0: return "Изготовьте свиток в мастерской"
		4, 5:
			if not item.gem.is_empty(): return "Сначала извлеките текущую вставку"
			if game.inserts[action - 4][0] + game.inserts[action - 4][1] <= 0: return "Изготовьте вставку в ремесле"
		6:
			if item.gem.is_empty(): return "В этой вещи нет вставки"
			return game.material_block(0, 0, 4)
	return ""

static func apply(game, item: Dictionary, action: int, kind_id := -1) -> bool:
	if not game.base or not block(game, item, action, kind_id).is_empty() or item.is_empty():
		return false
	match action:
		0:
			var cost: Vector2i = game.upgrade_level_cost(item.level)
			if not game.pay_materials(0, 0, cost.x, cost.y): return false
			item.level += 1
		1:
			if item.temper >= item.level or not game.pay_materials(0, 0, game.forge_temper_cost(item.temper, kind_id), 1): return false
			item.temper += 1
		2:
			if item.reforges <= 0 or not game.pay_materials(0, 0, 5): return false
			item.affix = (item.affix + 1) % AFFIXES.size()
			item.rank = game.rng.randi_range(item.rank, 3)
			item.reforges -= 1
		3:
			if item.enchanted or game.enchant_scrolls <= 0: return false
			game.enchant_scrolls -= 1
			item.enchanted = true
		4, 5:
			if not item.gem.is_empty(): return false
			var kind := action - 4
			var rank: int = int(game.inserts[kind][1] > 0)
			if game.inserts[kind][rank] <= 0: return false
			game.inserts[kind][rank] -= 1
			item.gem = [kind, rank]
		6:
			if item.gem.is_empty() or not game.pay_materials(0, 0, 4): return false
			var recovered: bool = game.rng.randi_range(1, 100) <= mini(95, 80 - 20 * item.gem[1] + 5 * game.forge_mastery)
			if recovered:
				game.inserts[item.gem[0]][item.gem[1]] += 1
			item.gem = []
			game.message = "Вставка сохранена" if recovered else "Вставка разрушилась"
		_: return false
	if action != 6:
		game.message = "Предмет улучшен"
	game.forge_mastery += 1
	game.mana = mini(game.mana, game.max_mana())
	game.save_game()
	return true
