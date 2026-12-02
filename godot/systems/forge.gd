extends RefCounted

const PREFIXES := ["Сила", "Ловкость", "Мудрость"]
const ACTIONS := ["Уровень · 3 руды + 4 зол.", "Заточка · растущая цена", "Перековать: Сила · 5 зол.", "Перековать: Ловкость · 5 зол.", "Перековать: Мудрость · 5 зол.", "Зачаровать · 1 свиток", "Вставить руну", "Вставить камень", "Извлечь · 4 зол.", "Комплект II · 12 зол. + 6 руды"]

static func create(rng: RandomNumberGenerator) -> Dictionary:
	return {"id": "keeper_seal", "level": 1, "temper": 0, "affix": rng.randi_range(0, 2), "roll": rng.randi_range(1, 3), "reforges": 2, "enchant": false, "sockets": [[], []], "tier": 1, "equipped": true}

static func block(game, action: int, socket: int) -> String:
	var item: Dictionary = game.relic
	if not game.base or item.is_empty():
		return "Создайте печать в мастерской по чертежу хранителя"
	if not game.plots.values().has(3):
		return "Постройте кузницу для улучшения печати"
	match action:
		0:
			if game.campaign_mode and item.level >= game.upgrade_level_limit():
				return "Следующий уровень печати откроется после дальнейших боссов"
			var cost: Vector2i = game.upgrade_level_cost(item.level, true)
			return game.material_block(0, 0, cost.x, cost.y)
		1:
			return "Сначала повысьте уровень печати" if item.temper >= item.level else game.material_block(0, 0, game.forge_temper_cost(item.temper), 1)
		2, 3, 4:
			if item.affix == action - 2: return "На печати уже это свойство"
			if item.reforges <= 0: return "Перековки закончились"
			return game.material_block(0, 0, 5)
		5:
			if item.enchant: return "Печать уже зачарована"
			if game.enchant_scrolls <= 0: return "Создайте свиток зачарования в мастерской"
		6, 7:
			if not item.sockets[socket].is_empty(): return "Выберите свободное гнездо"
			if game.inserts[action - 6][0] + game.inserts[action - 6][1] <= 0: return "Создайте подходящую вставку в ремесле"
		8:
			if item.sockets[socket].is_empty(): return "В выбранном гнезде нет вставки"
			return game.material_block(0, 0, 4)
		9:
			if item.tier >= 2: return "Уже открыт комплект II"
			if not game.relic_blueprint: return "Нужен чертёж хранителя"
			return game.material_block(0, 0, 12, 6)
	return ""

static func apply(game, action: int, socket: int) -> bool:
	var item: Dictionary = game.relic
	game.message = block(game, action, socket)
	if not game.message.is_empty():
		return false
	match action:
		0:
			var cost: Vector2i = game.upgrade_level_cost(item.level, true)
			if not game.pay_materials(0, 0, cost.x, cost.y): return false
			item.level += 1
		1:
			if item.temper >= item.level or not game.pay_materials(0, 0, game.forge_temper_cost(item.temper), 1): return false
			item.temper += 1
		2, 3, 4:
			if item.reforges <= 0 or item.affix == action - 2 or not game.pay_materials(0, 0, 5): return false
			item.reforges -= 1
			item.affix = action - 2
			item.roll = game.rng.randi_range(item.roll, 3)
		5:
			if game.enchant_scrolls <= 0 or item.enchant: return false
			game.enchant_scrolls -= 1
			item.enchant = true
		6, 7:
			var type := action - 6
			if socket not in [0, 1] or not item.sockets[socket].is_empty(): return false
			var rank := 1 if game.inserts[type][1] > 0 else 0
			if game.inserts[type][rank] <= 0: return false
			game.inserts[type][rank] -= 1
			item.sockets[socket] = [type, rank]
		8:
			if socket not in [0, 1] or item.sockets[socket].is_empty() or not game.pay_materials(0, 0, 4): return false
			var gem: Array = item.sockets[socket]
			var chance: int = mini(95, 80 - 20 * gem[1] + 5 * game.forge_mastery)
			var recovered: bool = game.rng.randi_range(1, 100) <= chance
			if recovered:
				game.inserts[gem[0]][gem[1]] += 1
			item.sockets[socket] = []
			game.message = "Вставка сохранена" if recovered else "Вставка разрушилась"
		9:
			if item.tier >= 2 or not game.relic_blueprint or not game.pay_materials(0, 0, 12, 6): return false
			item.tier = 2
		_: return false
	game.forge_mastery += 1
	if action != 8:
		game.message = "Печать хранителя улучшена"
	game.save_game()
	return true
