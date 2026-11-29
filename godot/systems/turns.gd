extends RefCounted

const Balance = preload("res://systems/balance.gd")
const CHASE_DIRS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

static func chase_step(start: Vector2i, hero: Vector2i, enemies: Dictionary, legal: Callable) -> Vector2i:
	var frontier: Array[Vector2i] = [start]
	var parent := {start: start}
	var index := 0
	var best := start
	while index < frontier.size():
		var at := frontier[index]
		index += 1
		if at.distance_squared_to(hero) < best.distance_squared_to(hero):
			best = at
		if at == hero:
			break
		for direction in CHASE_DIRS:
			var next: Vector2i = at + direction
			if parent.has(next) or not legal.call(at, next) or (next != hero and enemies.has(next)):
				continue
			parent[next] = at
			frontier.append(next)
	while parent[best] != start:
		best = parent[best]
	return best

static func resolve(game) -> bool:
	var order: Array = game.enemies.keys()
	order.sort_custom(func(a, b): return game.enemies[a].id < game.enemies[b].id)
	var ids := {}
	for pos in order:
		ids[pos] = game.enemies[pos].get("uid", game.enemies[pos].id)
	for p in order:
		if not game.enemies.has(p) or game.enemies[p].get("uid", game.enemies[p].id) != ids[p]:
			continue
		var e: Dictionary = game.enemies[p]
		var dist: float = game.hero.distance_to(p)
		var detected: bool = game.visible(p)
		if detected:
			e.alert = true
		if e.get("windup", false):
			e.windup = false
			if dist <= 2.3 and detected:
				var slam := Balance.incoming_damage(e.damage + 3, game.worn[1], game.hero_class, game.perks[2], game.accessory_defense() + (2 if game.ward_turns > 0 else 0))
				game.combat.append({"from": p, "to": game.hero, "damage": slam, "style": 0, "hero_hit": true})
				game.train(5)
				game.hp -= slam
				if game.hp <= 0:
					return false
			continue
		if e.kind == 3 and not e.get("storm", false) and detected and dist <= 1.5:
			e.windup = true
			game.message = "Хранитель замахивается · отойдите"
			continue
		var caster: bool = e.kind == 1 or e.get("storm", false)
		var ranged: bool = caster and dist <= Balance.CASTER_RANGE and detected
		var retreat: Vector2i = p + (p - Vector2i(game.hero)).sign()
		if ranged and dist <= 2 and game.legal(p, retreat) and not game.enemies.has(retreat) and game.doors.get(retreat, true):
			game.enemies.erase(p)
			game.enemies[retreat] = e
		elif ranged or (not caster and dist <= 1.5 and game.legal(p, game.hero)):
			var damage := Balance.incoming_damage(e.damage, game.worn[1], game.hero_class, game.perks[2], game.relic_guard() + game.accessory_defense() + int(game.companion_active and game.companion == 1) + (2 if game.ward_turns > 0 else 0))
			game.train(5)
			if caster:
				game.weakened_turns = maxi(0, 3 - int(game.attributes[2]))
			game.combat.append({"from": p, "to": game.hero, "damage": damage, "style": 2 if caster else 0, "hero_hit": true})
			game.hp -= damage
		elif e.get("alert", false):
			var q := chase_step(p, game.hero, game.enemies, game.legal)
			if q != p and q != game.hero:
				if game.doors.has(q) and not game.doors[q]:
					game.doors[q] = true
				else:
					game.enemies.erase(p)
					game.enemies[q] = e
		if game.hp <= 0:
			return false
	return true
