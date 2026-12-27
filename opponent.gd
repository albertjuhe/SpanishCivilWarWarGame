extends RefCounted

const Rules = preload("res://movement.gd")
var faction := "NATIONALIST"
var focus: Array[Vector2i] = []
var exploration := 0.0
var attack_column := 3


func plan_airlift(rules: Rules) -> Array:
	var orders: Array = []
	var planned: Dictionary[Vector2i, int] = {}
	for index in rules.units.size():
		if orders.size() >= Rules.AIRLIFT_CAPACITY - rules.airlift_used or not rules.can_airlift(index):
			continue
		for city_id in Rules.AIRLIFT_DESTINATIONS:
			var cell: Vector2i = rules.city_cells[city_id]
			if rules.can_end_at(index, cell) and rules.land_stack(cell).size() + planned.get(cell, 0) < Rules.STACK_LIMIT:
				orders.append([index, cell])
				planned[cell] = planned.get(cell, 0) + 1
				break
	return orders


func plan_air_transport(rules: Rules) -> Array:
	var orders: Array = []
	var used: Array[int] = []
	for index in rules.units.size():
		var unit: Dictionary = rules.units[index]
		if not unit.alive or unit.faction != faction or unit.type != "ARMY":
			continue
		var transport := rules.air_transport_for(index)
		if transport < 0 or transport in used:
			continue
		var origin_distance := front_distance(rules, unit.position)
		var best := Vector2i(-999, -999)
		var best_distance := origin_distance - 1
		for cell in rules.air_transport_cells(index):
			var gap := front_distance(rules, cell)
			if gap < best_distance and gap >= 1:
				best_distance = gap
				best = cell
		if best.x != -999:
			orders.append([index, best])
			used.append(transport)
	return orders


func recruit(rules: Rules) -> Array[String]:
	var recruited: Array[String] = []
	for cell in rules.cities:
		if int(rules.cities[cell].production) >= 2 and rules.control.get(cell, "") == faction \
				and front_distance(rules, cell) <= 2 and rules.build_fort(faction, cell):
			recruited.append(tr("fortificación en ") + rules.cities[cell].name)
	return recruited


func front_distance(rules: Rules, cell: Vector2i) -> int:
	var closest := 99
	if not focus.is_empty():
		var hostile := focus.filter(func(other): return rules.control.get(other, "") != faction)
		for other in (hostile if not hostile.is_empty() else focus):
			closest = mini(closest, Rules.distance(other, cell))
		return closest
	for other in rules.cities:
		if rules.control.get(other, "") != faction:
			closest = mini(closest, Rules.distance(other, cell))
	return closest


func choose_move(rules: Rules, index: int, level: int, random: RandomNumberGenerator) -> Vector2i:
	var unit: Dictionary = rules.units[index]
	var origin: Vector2i = unit.position
	if rules.is_neutral(index):
		return origin
	var options := rules.reachable(index)
	if not rules.portugal_at_war and not unit.get("portuguese", false):
		for cell in options.keys():
			if rules.portugal.has(cell):
				options.erase(cell)
	if options.is_empty():
		return origin
	if level == 0 or (exploration > 0.0 and random.randf() < exploration):
		var cells := options.keys()
		cells.append(origin)
		return cells[random.randi_range(0, cells.size() - 1)]
	if unit.type == "GARRISON" and rules.cities.has(origin):
		return origin
	if rules.africa.has(origin) and unit.type == "ARMY":
		var ceuta: Vector2i = rules.city_cells.get("CEU", Vector2i(-9, 34))
		var closest := origin
		for target in options:
			if Rules.distance(target, ceuta) < Rules.distance(closest, ceuta):
				closest = target
		return closest
	var best := origin
	var engineer := rules.is_engineer(index) and level >= 1
	var best_score := position_score(rules, origin, level, index) + (6.0 * build_gain(rules, origin) if engineer else 0.0)
	for target in options:
		var score := position_score(rules, target, level, index) + (6.0 * build_gain(rules, target) if engineer else 0.0)
		if score > best_score:
			best_score = score
			best = target
	if unit.type == "ARMY" and front_distance(rules, origin) >= 4:
		for target in rules.strategic_reachable(index):
			if rules.portugal.has(target) and not rules.portugal_at_war and not unit.get("portuguese", false):
				continue
			var score := position_score(rules, target, level, index)
			if score > best_score:
				best_score = score
				best = target
	return best


func position_score(rules: Rules, cell: Vector2i, level: int, index: int) -> float:
	var score := -3.0 * front_distance(rules, cell)
	if rules.cities.has(cell) and rules.control.get(cell, "") != faction:
		score += 6.0
	if level == 2:
		var stack := rules.land_stack(cell)
		var allies := rules.strength(stack)
		if index not in stack:
			allies += rules.strength([index])
		var enemy := 0
		for direction in Rules.DIRECTIONS:
			if rules.enemy_at(cell + direction, faction):
				enemy = maxi(enemy, rules.strength(rules.land_stack(cell + direction)))
		score += minf(allies, 10.0) * 0.6 - enemy * 0.4
	if level >= 1:
		var hostile := 0
		var friendly := 0
		for direction in Rules.DIRECTIONS:
			var neighbor: Vector2i = cell + direction
			if rules.enemy_at(neighbor, faction) or rules.in_enemy_zoc(neighbor, faction):
				hostile += 1
			elif rules.territory.get(neighbor, "") == faction:
				friendly += 1
		if hostile >= 4 and friendly <= 1:
			score -= 5.0
	if level == 2:
		for direction in Rules.DIRECTIONS:
			for other in rules.land_stack(cell + direction):
				if rules.units[other].faction != faction and not rules.units[other].get("supplied", true):
					score += 2.5
	return score


func choose_attack(rules: Rules, level: int, random: RandomNumberGenerator) -> Array:
	var options: Array = []
	var best: Array = []
	var best_score := -1.0
	for origin in rules.occupants.keys():
		var attackers := rules.fighters(origin)
		if attackers.is_empty() or rules.units[attackers[0]].faction != faction:
			continue
		for direction in Rules.DIRECTIONS:
			var target: Vector2i = origin + direction
			if not rules.enemy_at(target, faction) or rules.land_stack(target).all(func(other): return rules.is_neutral(other)):
				continue
			var column := rules.battle_column(attackers, origin, target, faction)
			options.append([origin, target])
			if level == 1 and column >= 2:
				return [origin, target]
			var score := float(column) + (0.9 if rules.cities.has(target) else 0.0)
			var needed := attack_column if target in focus else 3
			if column >= needed and score > best_score:
				best_score = score
				best = [origin, target]
	if level == 0 and not options.is_empty() and random.randf() < 0.5:
		return options[random.randi_range(0, options.size() - 1)]
	return best if level == 2 else []


func fleets(rules: Rules) -> Array[int]:
	var result: Array[int] = []
	for index in rules.units.size():
		if rules.units[index].alive and rules.units[index].faction == faction and rules.is_naval(index):
			result.append(index)
	return result


func waiting_in_africa(rules: Rules) -> Array[int]:
	var result: Array[int] = []
	for index in rules.units.size():
		var unit: Dictionary = rules.units[index]
		if unit.alive and unit.faction == faction and rules.is_land(index) and unit.type == "ARMY" \
				and unit.embarked_on < 0 and rules.africa.has(unit.position):
			result.append(index)
	return result


func iberian_harbors(rules: Rules) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in rules.cities:
		if rules.is_harbor(cell, faction) and not rules.africa.has(cell) and rules.cities[cell].id not in ["TEN", "LPA"] \
				and rules.land_stack(cell).size() < Rules.STACK_LIMIT:
			result.append(cell)
	return result


func steer(rules: Rules, fleet: int, goals: Array, avoid_zoc: bool) -> Vector2i:
	var origin: Vector2i = rules.units[fleet].position
	var options := rules.naval_reachable(fleet)
	var best := origin
	var best_score := INF
	for goal in goals:
		best_score = minf(best_score, Rules.distance(origin, goal))
	for cell in options:
		var score := INF
		for goal in goals:
			score = minf(score, Rules.distance(cell, goal))
		if avoid_zoc and score > 0 and rules.in_naval_zoc(cell, faction):
			score += 3.0
		if score < best_score:
			best_score = score
			best = cell
	return best


func sail(rules: Rules, fleet: int, goals: Array, avoid_zoc: bool, dice: int) -> String:
	var ship: Dictionary = rules.units[fleet]
	var destination := steer(rules, fleet, goals, avoid_zoc)
	var nearest := INF
	for goal in goals:
		nearest = minf(nearest, Rules.distance(destination, goal))
	if nearest > 1 and rules.can_voyage(fleet):
		var best := destination
		var best_score := nearest - 2.0
		for cell in rules.voyage_reachable(fleet):
			var score := INF
			for goal in goals:
				score = minf(score, Rules.distance(cell, goal))
			if score < best_score:
				best_score = score
				best = cell
		if best != destination and rules.voyage(fleet, best):
			return "VOYAGE"
	if destination == ship.position:
		return ""
	return rules.move_fleet(fleet, destination, dice)


func naval_turn(rules: Rules, level: int, random: RandomNumberGenerator) -> Array[String]:
	var log: Array[String] = []
	var africa_armies := waiting_in_africa(rules)
	var ferries: Array[int] = []
	var ceuta: Vector2i = rules.city_cells.get("CEU", Vector2i(-9, 34))
	var available := fleets(rules)
	available.sort_custom(func(first, second): return Rules.distance(rules.units[first].position, ceuta) < Rules.distance(rules.units[second].position, ceuta))
	for fleet in available:
		if not rules.can_carry(fleet):
			continue
		if rules.units[fleet].get("landing", false):
			continue
		if ferries.size() * Rules.NAVAL_CAPACITY < africa_armies.size() or not rules.units[fleet].cargo.is_empty():
			ferries.append(fleet)
	for fleet in available:
		var ship: Dictionary = rules.units[fleet]
		if not ship.alive:
			continue
		if level >= 1 and rules.can_carry(fleet) and fleet not in ferries:
			log.append_array(landing_turn(rules, fleet, level))
			continue
		if fleet in ferries:
			for army in rules.land_stack(ship.position):
				if army in africa_armies and rules.embark(army, fleet):
					log.append(tr("%s embarca en %s") % [rules.units[army].name, ship.name])
			if not ship.cargo.is_empty():
				var harbors := iberian_harbors(rules)
				var outcome := sail(rules, fleet, harbors, level >= 1, Rules.roll_die(random))
				if outcome.begins_with("INTERCEPT"):
					log.append(tr("%s interceptado: %s") % [ship.name, outcome.trim_prefix("INTERCEPT_")])
				while ship.alive and not ship.cargo.is_empty() and ship.position in harbors:
					var name := rules.disembark(fleet, ship.position)
					if name.is_empty():
						break
					log.append(tr("%s desembarca en %s") % [name, rules.cities[ship.position].name])
			elif not africa_armies.is_empty():
				var pickups: Array = []
				for army in africa_armies:
					if rules.is_harbor(rules.units[army].position, faction):
						pickups.append(rules.units[army].position)
				if pickups.is_empty():
					pickups.append(ceuta)
				if ship.position not in pickups:
					sail(rules, fleet, pickups, level >= 1, 1)
			continue
		if level == 0:
			var options := rules.naval_reachable(fleet).keys()
			if not options.is_empty() and random.randf() < 0.5:
				rules.move_fleet(fleet, options[random.randi_range(0, options.size() - 1)], 1)
			continue
		var targets: Array = []
		for index in rules.units.size():
			var enemy: Dictionary = rules.units[index]
			if not enemy.alive or enemy.faction == faction or not rules.is_naval(index):
				continue
			var defenders: Array = rules.naval_stack(enemy.position).filter(func(other): return rules.naval_pair_allowed(fleet, other))
			if defenders.is_empty():
				continue
			if rules.odds_column(rules.naval_battle_strength([fleet], defenders),
					rules.naval_battle_strength(defenders, [fleet])) >= level + 1:
				targets.append(enemy.position)
		if not targets.is_empty():
			sail(rules, fleet, targets, false, 1)
		elif not hostile_coast(rules).is_empty():
			sail(rules, fleet, hostile_coast(rules), false, 1)
	return log


func hostile_coast(rules: Rules) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in focus:
		if rules.control.get(cell, "") != faction and rules.has_sea_neighbor(cell):
			cells.append(cell)
	return cells


func landing_turn(rules: Rules, fleet: int, level: int) -> Array[String]:
	var log: Array[String] = []
	var ship: Dictionary = rules.units[fleet]
	var goals := hostile_coast(rules)
	if ship.cargo.is_empty():
		ship.landing = false
		if goals.is_empty() or not rules.is_harbor(ship.position, faction):
			return log
		var closest := 99
		for goal in goals:
			closest = mini(closest, Rules.distance(goal, ship.position))
		if closest < 4:
			return log
		var armies := rules.land_stack(ship.position).filter(func(index): return rules.units[index].type == "ARMY")
		armies.sort_custom(func(first, second): return rules.strength([first]) > rules.strength([second]))
		for army in armies:
			if rules.embark(army, fleet):
				log.append(tr("%s embarca en %s") % [rules.units[army].name, ship.name])
		if ship.cargo.is_empty():
			return log
		ship.landing = true
	if goals.is_empty():
		goals = iberian_harbors(rules)
	var outcome := sail(rules, fleet, goals, true, Rules.roll_die(rules.random))
	if outcome.begins_with("INTERCEPT"):
		log.append(tr("%s interceptado: %s") % [ship.name, outcome.trim_prefix("INTERCEPT_")])
	if not ship.alive or ship.cargo.is_empty():
		return log
	for goal in goals:
		if Rules.distance(goal, ship.position) != 1 or not rules.enemy_at(goal, faction):
			continue
		if rules.battle_column(ship.cargo, ship.position, goal, faction, Rules.AMPHIBIOUS_SHIFT) >= level + 1:
			return log
	var beaches := rules.landing_cells(fleet)
	beaches.sort_custom(func(first, second): return front_distance(rules, first) < front_distance(rules, second))
	for beach in beaches:
		if rules.enemy_at(beach, faction) or front_distance(rules, beach) > 1:
			continue
		while not ship.cargo.is_empty():
			var name := rules.disembark(fleet, beach)
			if name.is_empty():
				break
			log.append(tr("%s desembarca junto a %s") % [name, rules.cities[goals[0]].name if rules.cities.has(goals[0]) else ""])
		if ship.cargo.is_empty():
			break
	return log


func choose_naval_attack(rules: Rules, level: int, random: RandomNumberGenerator) -> Array:
	for fleet in fleets(rules):
		var origin: Vector2i = rules.units[fleet].position
		var attackers := rules.naval_stack(origin).filter(func(index): return not rules.units[index].attacked)
		if attackers.is_empty():
			continue
		for direction in Rules.DIRECTIONS:
			var target: Vector2i = origin + direction
			if not rules.enemy_fleet_at(target, faction):
				continue
			var defenders: Array = rules.naval_stack(target).filter(func(index): return rules.units[index].faction != faction \
				and attackers.any(func(attacker): return rules.naval_pair_allowed(attacker, index)))
			if defenders.is_empty():
				continue
			var torpedo := rules.torpedo_only(attackers, defenders)
			var column := rules.odds_column(rules.naval_battle_strength(attackers, defenders),
				rules.naval_battle_strength(defenders, attackers))
			if torpedo:
				if (level == 0 and random.randf() < 0.5) or (level >= 1 and random.randf() < 0.5 + 0.15 * level):
					return [origin, target]
			elif (level == 0 and random.randf() < 0.5) or (level >= 1 and column >= level + 1):
				return [origin, target]
	return []


func rebase_air(rules: Rules, level: int) -> void:
	if level == 0:
		return
	for index in rules.units.size():
		var unit: Dictionary = rules.units[index]
		if not unit.alive or unit.faction != faction or not rules.is_air(index):
			continue
		var best: Vector2i = unit.position
		var best_score := front_distance(rules, best)
		for cell in rules.air_bases(index):
			var score := front_distance(rules, cell)
			if score >= 2 and (best_score < 2 or score < best_score):
				best = cell
				best_score = score
		if best != unit.position:
			rules.rebase(index, best)


func choose_assault(rules: Rules, level: int) -> Array:
	if level == 0:
		return []
	for fleet in fleets(rules):
		var ship: Dictionary = rules.units[fleet]
		var cargo: Array = ship.cargo.filter(func(index): return not rules.units[index].attacked)
		if cargo.is_empty():
			continue
		for direction in Rules.DIRECTIONS:
			var target: Vector2i = ship.position + direction
			if rules.enemy_at(target, faction) \
					and rules.battle_column(cargo, ship.position, target, faction, Rules.AMPHIBIOUS_SHIFT) >= level + 1:
				return [fleet, target]
	return []


func engineer_orders(rules: Rules) -> Array:
	var orders: Array = []
	for index in rules.units.size():
		var unit: Dictionary = rules.units[index]
		if not unit.alive or unit.faction != faction or not rules.is_engineer(index):
			continue
		var targets := rules.engineer_targets(index)
		for cell in targets:
			if targets[cell] != "BLOW":
				continue
			var threatened := false
			for other in rules.occupants:
				if Rules.distance(other, cell) <= 2 and rules.enemy_at(other, faction) \
						and not rules.land_stack(other).all(func(enemy): return rules.is_neutral(enemy)):
					threatened = true
			if threatened and not wants_to_cross(rules, unit.position, cell) and own_strength_near(rules, cell) < 4:
				orders.append([index, cell])
				break
		if not orders.is_empty() and orders[-1][0] == index:
			continue
		var build := best_bridge(rules, index, targets)
		if build.x != -999:
			orders.append([index, build])
	return orders


func best_bridge(rules: Rules, index: int, targets: Dictionary) -> Vector2i:
	var origin: Vector2i = rules.units[index].position
	var best := Vector2i(-999, -999)
	var best_gain := 0
	for cell in targets:
		if targets[cell] != "BUILD" or rules.portugal.has(cell):
			continue
		var gain := front_distance(rules, origin) - front_distance(rules, cell)
		if gain <= best_gain:
			continue
		var crossing := false
		for direction in Rules.DIRECTIONS:
			var neighbor: Vector2i = cell + direction
			var far: Vector2i = neighbor + (cell - origin)
			if Rules.distance(neighbor, origin) <= 1 and rules.has_river(neighbor, far) and rules.has_bridge(neighbor, far) \
					and not rules.enemy_at(far, faction):
				crossing = true
		if crossing:
			continue
		var own := 0
		var hostile := 0
		for other in rules.occupants:
			for member in rules.land_stack(other):
				var unit: Dictionary = rules.units[member]
				if unit.faction == faction and Rules.distance(other, origin) <= 2 and not rules.is_engineer(member):
					own += rules.strength([member])
				elif unit.faction != faction and Rules.distance(other, cell) <= 2 and not rules.is_neutral(member):
					hostile += rules.strength([member])
		if own >= 4 and own * 2 >= hostile * 3:
			best_gain = gain
			best = cell
	return best


func wants_to_cross(rules: Rules, origin: Vector2i, cell: Vector2i) -> bool:
	if front_distance(rules, cell) >= front_distance(rules, origin):
		return false
	return own_strength_near(rules, origin) >= 4


func own_strength_near(rules: Rules, center: Vector2i) -> int:
	var own := 0
	for other in rules.occupants:
		if Rules.distance(other, center) > 1:
			continue
		for member in rules.land_stack(other):
			if rules.units[member].faction == faction and not rules.is_engineer(member):
				own += rules.strength([member])
	return own


func build_gain(rules: Rules, cell: Vector2i) -> int:
	var best := 0
	for direction in Rules.DIRECTIONS:
		var other: Vector2i = cell + direction
		if not rules.has_river(cell, other) or rules.has_bridge(cell, other) or rules.portugal.has(other):
			continue
		if rules.tiles.get(other, "SEA") not in ["PLAIN", "MOUNTAIN"] or rules.enemy_at(other, faction):
			continue
		best = maxi(best, front_distance(rules, cell) - front_distance(rules, other))
	return best


func choose_bombard(rules: Rules) -> Array:
	for index in rules.units.size():
		var unit: Dictionary = rules.units[index]
		if unit.faction != faction or rules.is_air(index) or not rules.can_bombard(index):
			continue
		var targets := rules.bombard_targets(index)
		for cell in targets:
			if targets[cell] in ["UNIT", "AIR"]:
				return [index, cell]
	for index in rules.units.size():
		var unit: Dictionary = rules.units[index]
		if unit.faction != faction or not rules.is_air(index) or not rules.can_bombard(index):
			continue
		var targets := rules.bombard_targets(index)
		for cell in targets:
			if targets[cell] == "AIR":
				return [index, cell]
			if targets[cell] == "UNIT":
				return [index, cell]
			if targets[cell] == "BRIDGE" and hostile_strength_near(rules, cell) > own_strength_near(rules, cell) + 1:
				return [index, cell]
	return []


func hostile_strength_near(rules: Rules, center: Vector2i) -> int:
	var hostile := 0
	for other in rules.occupants:
		if Rules.distance(other, center) > 2:
			continue
		for member in rules.land_stack(other):
			if rules.units[member].faction != faction and not rules.is_neutral(member):
				hostile += rules.strength([member])
	return hostile
