extends RefCounted

const Stealth = preload("res://systems/stealth.gd")
const Campaign = preload("res://systems/campaign.gd")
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
		var cloud_hit: Dictionary = game.apply_clouds_at(p)
		var chilled: bool = e.get("frost", 0) > 0
		var attack_modifier := 3 * int(e.get("might", 0) > 0) - 2 * int(e.get("dull", 0) > 0) + fungal_support_bonus(game, p, e)
		var burn: bool = e.get("fire", 0) > 0
		var hazard_damage: int = game.status_damage(e) + int(cloud_hit.get("damage", 0))
		if hazard_damage > 0:
			var cause: String = cloud_hit.get("proc", "Горение" if burn else "Яд")
			game.damage_dungeon_enemy(p, hazard_damage, p, 0, cause, true)
			if not game.enemies.has(p):
				continue
		if chilled:
			e.chill_skip = not e.get("chill_skip", false)
			if e.chill_skip:
				continue
		else:
			e.erase("chill_skip")
		if e.get("frozen_turns", 0) > 0:
			e.frozen_turns -= 1
			e.erase("shot_target")
			e.erase("windup")
			e.erase("boss_warning")
			e.erase("staggered")
			continue
		if e.erase("staggered"):
			e.erase("shot_target")
			e.erase("boss_warning")
			continue
		var dist: float = game.hero.distance_to(p)
		# Only the target of a surprise hit spends this response turning around.
		if not game.combat.is_empty() and (game.combat[0].get("surprise", false) or game.combat[0].get("interrupts", false)) and game.combat[0].target_id == ids[p]:
			e.erase("shot_target")
			e.erase("boss_warning")
			continue
		if e.has("bell_target") and follow_bell(game, p, e):
			continue
		var detected := Stealth.detects(game, p, e)
		if detected:
			Stealth.remember(e, game.hero)
			e.facing = (game.hero - p).sign()
		elif not e.get("alert", false):
			e.erase("shot_target")
			if e.kind != 3 and not e.get("reliquary_guard", false) and not e.get("room_sentry", false):
				patrol(game, p, e)
			continue
		else:
			e.unseen_turns = int(e.get("unseen_turns", 0)) + 1
			if e.unseen_turns > Stealth.MAX_UNSEEN_TURNS:
				Stealth.abandon(e)
				e.erase("shot_target")
				continue
		if e.has("boss_profile") and resolve_boss_attack(game, p, e, detected, attack_modifier):
			if game.hp <= 0:
				return false
			continue
		var shot_range := Balance.CASTER_RANGE + int(e.get("behavior", -1) == 1)
		if e.has("shot_target"):
			var aimed_cell: Vector2i = e.shot_target
			e.erase("shot_target")
			if detected and dist <= shot_range:
				var power: int = e.damage + attack_modifier + int(e.get("experience", 0) / 6) + int(e.erase("focus"))
				if aimed_cell != game.hero:
					power = maxi(1, power * 3 / 4)
				var shot := incoming(game, power)
				game.train(5)
				game.hp -= shot
				if shot > 0:
					game.weakened_turns = maxi(0, 3 - int(game.attributes[2]))
				record_incoming(game, {"from": p, "to": game.hero, "damage": shot, "style": 2, "hero_hit": true})
				if game.hp <= 0:
					return false
			continue
		if e.get("windup", false):
			e.windup = false
			if dist <= (3.25 if e.get("boss_style", 0) == 2 else 2.3) and detected:
				var slam := incoming(game, e.damage + attack_modifier + 3 + int(e.get("experience", 0) / 6))
				record_incoming(game, {"from": p, "to": game.hero, "damage": slam, "style": 0, "hero_hit": true})
				game.train(5)
				game.hp -= slam
				if game.hp <= 0:
					return false
			continue
		if ((e.kind == 3 and not e.has("boss_profile")) or e.get("behavior", -1) == 2 or (e.get("hunt_target", false) and e.get("behavior", -1) == 3)) and not e.get("storm", false) and detected and dist <= (2.5 if e.get("boss_style", 0) == 2 else 1.5):
			e.windup = true
			game.message = "Босс готовит круговой удар · отойдите" if e.get("boss_style", 0) == 2 else "Враг замахивается · отойдите"
			continue
		var caster: bool = e.kind == 1 or (e.get("storm", false) and not e.has("boss_profile"))
		var ranged: bool = caster and dist <= shot_range and detected
		var retreat: Vector2i = p + (p - Vector2i(game.hero)).sign()
		if ranged and dist <= 2 and not e.get("just_retreated", false) and game.enemy_can_step(p, retreat) and not game.enemies.has(retreat) and game.doors.get(retreat, true):
			game.enemies.erase(p)
			game.enemies[retreat] = e
			e.just_retreated = true
			game.trigger_enemy_plate(retreat)
		elif ranged and e.get("aimed_shot", false):
			e.erase("just_retreated")
			e.shot_target = game.hero
			game.message = "Стрелок взял цель · уйдите из поля зрения"
		elif ranged or (detected and not caster and dist <= 1.5 and game.legal(p, game.hero)):
			e.erase("just_retreated")
			var bonus := 0
			if e.get("hunt_target", false) and e.get("behavior", -1) == 5 and e.erase("hunt_momentum"):
				bonus = 2 + int(game.floor_no) / 20
			var damage := incoming(game, e.damage + attack_modifier + bonus + int(e.get("experience", 0) / 6) + int(e.erase("focus")))
			game.train(5)
			if caster and damage > 0:
				game.weakened_turns = maxi(0, 3 - int(game.attributes[2]))
			record_incoming(game, {"from": p, "to": game.hero, "damage": damage, "style": 2 if caster else 0, "hero_hit": true})
			game.hp -= damage
			if damage > 0 and e.get("behavior", -1) == 4 and game.mana > 0:
				game.mana -= 1
		else:
			var destination: Vector2i = e.get("last_seen", p)
			if not detected and (e.has("search_turn") or p == destination):
				search_near_last_position(game, p, e, destination)
			else:
				var q := chase_step(p, destination, game.enemies, func(from, to):
					return game.enemy_can_step(from, to) and game.enemy_arena_allows(to, e))
				if q != p and q != game.hero:
					move_investigating(game, p, q, e)
				elif not detected:
					search_near_last_position(game, p, e, destination)
		if game.hp <= 0:
			return false
	return true

static func follow_bell(game, pos: Vector2i, enemy: Dictionary) -> bool:
	var target: Vector2i = enemy.bell_target
	enemy.bell_turns -= 1
	if enemy.bell_turns <= 0 or pos == target or (pos.distance_squared_to(game.hero) <= 2 and game.clear_sight(pos, game.hero)):
		enemy.erase("bell_target")
		enemy.erase("bell_turns")
		return false
	var next := chase_step(pos, target, game.enemies, func(from, to):
		return game.enemy_can_step(from, to) and game.enemy_arena_allows(to, enemy))
	if next != pos and next != game.hero:
		move_investigating(game, pos, next, enemy)
	return true

static func fungal_support_bonus(game, pos: Vector2i, enemy: Dictionary) -> int:
	if not enemy.get("room_sentry", false) or enemy.get("species", -1) != 2:
		return 0
	for ally: Vector2i in game.enemies:
		var support: Dictionary = game.enemies[ally]
		if support.get("fungal_support", false) and support.get("frozen_turns", 0) == 0 and not support.get("staggered", false) and pos.distance_squared_to(ally) <= 25 and game.clear_sight(pos, ally):
			return 2
	return 0

static func resolve_boss_attack(game, pos: Vector2i, enemy: Dictionary, detected: bool, attack_modifier: int) -> bool:
	var profile: int = enemy.boss_profile
	var enraged: bool = enemy.hp * 2 <= enemy.max_hp
	if enemy.has("boss_warning"):
		var marked: Array = enemy.boss_warning
		profile = enemy.get("boss_warning_profile", profile)
		enemy.erase("boss_warning")
		if game.floor_no == 10 and enemy.has("boss_spore_center"):
			game.release_spores(enemy.boss_spore_center)
		enemy.erase("boss_spore_center")
		enemy.boss_recovery = 1 if enraged else 2
		if game.hero in marked and game.clear_sight(pos, game.hero):
			var power: int = enemy.damage + attack_modifier + 4 + int(enraged) * 3 + game.floor_no / 25
			var damage := incoming(game, power)
			game.hp -= damage
			if damage > 0 and game.floor_no > 10:
				game.apply_chapter_hazard()
			game.train(5)
			record_incoming(game, {"from": pos, "to": game.hero, "damage": damage, "style": 2 if profile in [0, 1, 4] else 0,
				"hero_hit": true, "proc": Campaign.attack_name(game.floor_no, profile)})
		return true
	if enemy.get("boss_recovery", 0) > 0:
		enemy.boss_recovery -= 1
		return false
	if not detected or pos.distance_squared_to(game.hero) > 49:
		return false
	if enraged and game.floor_no > 10:
		var chapter := Campaign.chapter(game.floor_no)
		var alternate: int = (profile + 1 + chapter[3] % 4) % Campaign.BOSS_ATTACKS.size()
		var alternate_cells := Campaign.boss_attack_cells(game, pos, game.hero, alternate)
		if game.hero in alternate_cells:
			profile = alternate
	var marked := Campaign.boss_attack_cells(game, pos, game.hero, profile)
	if game.hero not in marked:
		return false
	enemy.boss_warning = marked
	enemy.boss_warning_profile = profile
	if game.floor_no == 10 and profile == 0:
		enemy.boss_spore_center = game.hero
	game.message = Campaign.attack_name(game.floor_no, profile) + " · уйдите с отмеченных клеток"
	if enemy.has("boss_spore_center"):
		game.message += ". Останется облако."
	return true

static func search_near_last_position(game, cell: Vector2i, enemy: Dictionary, anchor: Vector2i) -> void:
	var searched: int = enemy.get("search_turn", 0)
	if searched >= Stealth.MAX_SEARCH_TURNS:
		Stealth.abandon(enemy)
		return
	enemy.search_turn = searched + 1
	var facing: Vector2i = enemy.get("facing", Vector2i.DOWN)
	var turn_direction := Vector2i(-facing.y, facing.x)
	if (enemy.id + searched) % 2 == 0:
		turn_direction = -turn_direction
	enemy.facing = turn_direction
	# Look to the side first, then probe nearby cells. Never use the hero position
	# as a destination once sight is lost.
	if searched == 0:
		return
	for direction in [turn_direction, -turn_direction, -facing, facing]:
		var next: Vector2i = cell + direction
		if next.distance_squared_to(anchor) > 4 or next == game.hero or game.enemies.has(next):
			continue
		if game.enemy_can_step(cell, next):
			move_investigating(game, cell, next, enemy)
			return

static func move_investigating(game, from: Vector2i, to: Vector2i, enemy: Dictionary) -> void:
	enemy.facing = (to - from).sign()
	if game.doors.has(to) and not game.doors[to]:
		game.doors[to] = true
	else:
		game.enemies.erase(from)
		game.enemies[to] = enemy
		game.trigger_enemy_plate(to)
		if enemy.get("hunt_target", false) and enemy.get("behavior", -1) == 5:
			enemy.hunt_momentum = true

static func patrol(game, pos: Vector2i, enemy: Dictionary) -> void:
	var phase: int = enemy.get("patrol_phase", enemy.id)
	enemy.patrol_phase = phase + 1
	if phase % 3 == 0:
		return
	var heading: Vector2i = enemy.get("facing", Vector2i.DOWN)
	var turn_side := -1 if (phase / 3 + enemy.id) % 2 == 0 else 1
	var side := Vector2i(-heading.y, heading.x) * turn_side
	var options := [heading, side, -side, -heading]
	if phase % 7 == 0:
		options = [side, heading, -side, -heading]
	for offset in options:
		var destination: Vector2i = pos + offset
		if destination == game.hero or game.enemies.has(destination) or not game.enemy_can_step(pos, destination):
			continue
		enemy.facing = offset
		if not game.doors.get(destination, true):
			game.doors[destination] = true
		else:
			game.enemies.erase(pos)
			game.enemies[destination] = enemy
			game.trigger_enemy_plate(destination)
		return

static func record_incoming(game, event: Dictionary) -> void:
	event.merge(game.incoming_detail)
	var attacker: Dictionary = game.enemies.get(event.from, {})
	event.source_species = attacker.get("species", -1)
	event.source_name = attacker.get("boss_name", "")
	event.fatal = game.hp <= 0
	game.combat.append(event)

static func incoming(game, power: int) -> int:
	game.incoming_detail = {}
	if game.roll_equipment_effect("dodge"):
		game.incoming_detail = {"dodged": true}
		return 0
	var block := (int(game.ward_block()) if game.ward_turns > 0 else 0) + (int(game.brace_block()) if game.bracing else 0)
	if game.campaign_mode:
		game.incoming_detail = Balance.campaign_impact(power, game.floor_no, game.passive_armor(), block, game.trained_guard())
		return game.incoming_detail.damage
	var armor: int = game.relic_guard() + game.accessory_defense() + int(game.companion_active and game.companion == 1) + game.trained_guard()
	var damage: int = Balance.incoming_damage(power, game.worn[1], game.hero_class, game.perks[2], armor + block)
	return maxi(damage, maxi(1, (game.floor_no - 2) / 3 + power / 5 - block) if game.floor_no >= 6 else 1)
