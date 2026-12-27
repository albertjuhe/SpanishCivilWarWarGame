extends RefCounted

const Lang = preload("res://lang.gd")

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1),
]
const STACK_LIMIT := 3
const RETREAT_STEPS := 2
const AIRLIFT_LAST_TURN := 2
const AIRLIFT_CAPACITY := 2
const AIRLIFT_ORIGINS := ["CEU"]
const AIRLIFT_DESTINATIONS := ["SEV", "CAD"]
const NAVAL_CAPACITY := 2
const PORT_LANDING_MOVE := 5
const AMPHIBIOUS_SHIFT := -1
const ROAD_TURN := 4
const ROAD_BONUS := 2
const STRATEGIC_MOVE := 7
const STRATEGIC_OWN_TERRITORY := 10
const FORT_COST := 3
const FORT_LIMIT := 2
const BILBAO_TURN := 6
const BILBAO_PENALTY := 3
const NORTH_TURN := 8
const NORTH_BONUS := 2
const NORTH_CITIES := ["BIL", "SAN", "GIJ"]
const CATALONIA_TURN := 16
const CATALONIA_PROVINCES := ["BARCELONA", "TARRAGONA", "LLEIDA", "GIRONA"]
const PROVINCE_EDGES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1)]
const TERRAIN_CODES := {"~": "SEA", ".": "PLAIN", "^": "MOUNTAIN", "a": "PLAIN", "A": "MOUNTAIN", "#": "NEUTRAL"}
const ODDS := [Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1), Vector2i(2, 1),
	Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1)]
const DIE_FACES := [2, 3, 3, 4, 4, 5]
const DIE_MIN := 2
const DIE_MAX := 5
const BOMBARD_RANGE := 2
const BOMBARD_HITS := [2, 4, 5]
const BOMBARD_SHIPS := ["BATTLESHIP", "CRUISER"]
const NAVAL_MOVEMENT := {"BATTLESHIP": 3, "CRUISER": 4, "DESTROYER": 4, "SUBMARINE": 4, "TRANSPORT": 3}
const AIR_ROLES := ["FIGHTER", "FIGHTER_BOMBER", "BOMBER", "TRANSPORT"]
const AIR_SURFACE_DEFAULT := 1
const TORPEDO_HIT := 2
const TORPEDO_MISS := 3
const TORPEDO_RETREAT := 4
const TORPEDO_CAUGHT := 5
const CRT := [
	["AR", "AE", "AE", "AE"],
	["NE", "AR", "AE", "AE"],
	["DR", "EX", "AR", "AR"],
	["DE", "DR", "NE", "AR"],
	["DE", "DE", "EX", "NE"],
	["DE", "DE", "DR", "EX"],
	["DE", "DE", "DR", "DR"],
	["DE", "DE", "DE", "DR"],
]

var tiles: Dictionary[Vector2i, String] = {}
var africa: Dictionary[Vector2i, bool] = {}
var rivers: Dictionary[Vector4i, bool] = {}
var cities: Dictionary[Vector2i, Dictionary] = {}
var city_cells: Dictionary[String, Vector2i] = {}
var zones: Dictionary[String, Vector2i] = {}
var control: Dictionary[Vector2i, String] = {}
var turn_start_control: Dictionary[Vector2i, String] = {}
var points: Dictionary[String, int] = {}
var last_income: Dictionary[String, int] = {}
var last_reinforcement_turn: Dictionary[String, int] = {}
var turn := 0
var airlift_used := 0
var units: Array[Dictionary] = []
var occupants: Dictionary[Vector2i, Array] = {}
var supply_network: Dictionary[String, Dictionary] = {}
var provinces: Dictionary[String, Dictionary] = {}
var province_of: Dictionary[Vector2i, String] = {}
var province_cells: Dictionary[String, Array] = {}
var territory: Dictionary[Vector2i, String] = {}
var last_paths: Dictionary[Vector2i, Vector2i] = {}
var last_best: Dictionary[Vector2i, Vector3i] = {}
var last_came_from: Dictionary[Vector3i, Vector3i] = {}
var roads: Dictionary[Vector4i, bool] = {}
var bridges: Dictionary[Vector4i, bool] = {}
var portugal: Dictionary[Vector2i, bool] = {}
var blown_bridges: Dictionary[Vector4i, bool] = {}
var portugal_at_war := false
var voyage_factor := 0
var fortifications: Dictionary[Vector2i, String] = {}
var forts_built: Dictionary[String, int] = {}
var flags: Dictionary[String, int] = {}
var event_log: Array[String] = []
var active_faction := ""
var manual_faction := ""
var pending_advance: Dictionary = {}
var air_report := ""
var last_column := 0
var move_log: Array[Dictionary] = []
var last_arrivals: Array[int] = []
var overrun_aircraft: Array[String] = []
var advance_blocked := false
var random := RandomNumberGenerator.new()
var recorder = null
var dimensions: Vector2i


func load_scenario(map: Dictionary, scenario: Dictionary, province_data: Array = [], road_data: Array = []) -> void:
	for collection in [tiles, africa, rivers, cities, city_cells, zones, control, turn_start_control,
			points, last_income, last_reinforcement_turn, occupants, supply_network, provinces, province_of,
			province_cells, territory, last_paths, last_best, last_came_from, roads, fortifications, forts_built, flags,
			pending_advance, bridges, portugal, blown_bridges]:
		collection.clear()
	units.clear()
	event_log.clear()
	move_log.clear()
	last_arrivals.clear()
	overrun_aircraft.clear()
	turn = 0
	airlift_used = 0
	active_faction = ""
	portugal_at_war = bool(scenario.get("portugal_at_war", false))
	voyage_factor = int(scenario.get("travesia_naval", 0))
	air_report = ""
	var rows: Array = map.rows
	dimensions = Vector2i(map.columns, rows.size())
	for row in rows.size():
		var line: String = rows[row]
		for column in line.length():
			var code := line[column]
			if code == " ":
				continue
			var cell := Vector2i(column - floori(row / 2.0), row)
			tiles[cell] = TERRAIN_CODES[code]
			if code in ["a", "A"]:
				africa[cell] = true
			if code == "#" and row >= 8 and row <= 27 and cell.x + row / 2.0 < 12.0:
				portugal[cell] = true
	for edge in map.rivers:
		rivers[river_key(Vector2i(edge[0], edge[1]), Vector2i(edge[2], edge[3]))] = true
	for city in map.cities:
		var cell := Vector2i(city.position[0], city.position[1])
		cities[cell] = city
		city_cells[city.id] = cell
		control[cell] = city.controller
	for zone in map.sea_zones:
		zones[zone] = Vector2i(map.sea_zones[zone][0], map.sea_zones[zone][1])
	assign_provinces(province_data)
	for link in road_data:
		var path := land_path(city_cells[link.from], city_cells[link.to])
		for step in range(1, path.size()):
			roads[river_key(path[step - 1], path[step])] = true
	if scenario.has("bridges"):
		for edge in scenario.bridges:
			bridges[river_key(Vector2i(edge[0], edge[1]), Vector2i(edge[2], edge[3]))] = true
	else:
		for key in rivers:
			if roads.has(key):
				bridges[key] = true
	for edge in scenario.get("extra_bridges", []):
		bridges[river_key(Vector2i(edge[0], edge[1]), Vector2i(edge[2], edge[3]))] = true
	for edge in scenario.get("destroyed_bridges", []):
		var broken := river_key(Vector2i(edge[0], edge[1]), Vector2i(edge[2], edge[3]))
		bridges.erase(broken)
		blown_bridges[broken] = true
	if scenario.has("cities"):
		for cell in cities.keys():
			if cities[cell].id not in scenario.cities:
				city_cells.erase(cities[cell].id)
				cities.erase(cell)
				control.erase(cell)
	for faction in scenario.get("territory", {}):
		for cell in scenario.territory[faction]:
			territory[Vector2i(int(cell[0]), int(cell[1]))] = faction
	for city_id in scenario.get("control", {}):
		control[city_cells[city_id]] = scenario.control[city_id]
		territory[city_cells[city_id]] = scenario.control[city_id]
	for city_id in scenario.get("fortifications", {}):
		fortifications[city_cells[city_id]] = scenario.fortifications[city_id]
	for entry in scenario.units:
		var index := add_unit(entry)
		deploy(index, location(entry.position))
	for entry in scenario.reserve:
		add_unit(entry)
	for faction in scenario.recruit_pool:
		for type in scenario.recruit_pool[faction]:
			for number in int(scenario.recruit_pool[faction][type]):
				add_unit({
					"id": "%s_POOL_%s_%d" % [faction, type, number + 1],
					"name": "Columna" if type == "ARMY" else "Guarnición",
					"faction": faction, "type": type, "combat_strength": 2,
					"movement_allowance": 4 if type == "ARMY" else 3, "pool": true,
				})


func add_unit(entry: Dictionary) -> int:
	var unit: Dictionary = entry.duplicate()
	unit.category = entry.get("category", "LAND")
	unit.sub = entry.get("sub", "REGULAR")
	unit.source_name = entry.get("name", entry.id)
	unit.name = Lang.unit_name(unit.source_name)
	if unit.category == "AIR" and not unit.has("air_role"):
		unit.air_role = air_role(unit)
	if not unit.has("air_surface"):
		unit.air_surface = default_air_surface(unit)
	if unit.category == "NAVAL":
		if not unit.has("class"):
			unit["class"] = _class_from_unit(unit)
		if int(unit.get("movement_allowance", 0)) <= 0:
			unit.movement_allowance = NAVAL_MOVEMENT.get(unit["class"], 4)
	unit.alive = false
	unit.attacked = false
	unit.supplied = true
	unit.damaged = false
	unit.supported = false
	unit.embarked_on = -1
	unit.cargo = []
	unit.remaining_movement = 0
	units.append(unit)
	return units.size() - 1


func default_air_surface(unit: Dictionary) -> int:
	var category: String = unit.get("category", "LAND")
	if category == "AIR":
		match air_role(unit):
			"TRANSPORT":
				return 0
			"BOMBER":
				return 4
			"FIGHTER_BOMBER":
				return 3
		return 2
	if category == "NAVAL":
		match unit.get("class", ""):
			"BATTLESHIP":
				return 4
			"CRUISER":
				return 3
			"TRANSPORT":
				return 1
		return 2
	if unit.get("type", "") == "ENGINEER":
		return 0
	if unit.get("type", "") == "ANTIAIR":
		return 4
	if unit.get("armored", false) or unit.get("type", "") == "ARMORED":
		return 2
	return 1


func air_surface_value(index: int) -> int:
	return int(units[index].get("air_surface", 0))


static func air_role(unit: Dictionary) -> String:
	var role: String = unit.get("air_role", "")
	if role in AIR_ROLES:
		return role
	if unit.get("class", "") == "TRANSPORT":
		return "TRANSPORT"
	return "BOMBER" if unit.get("bomber", false) else "FIGHTER"


func air_duel_value(index: int) -> int:
	var value := effective_strength(index)
	match air_role(units[index]):
		"FIGHTER":
			return value + 1
		"BOMBER":
			return maxi(1, value - 1)
	return value


func air_duel_strength(indices: Array) -> int:
	var total := 0
	for index in indices:
		total += air_duel_value(index)
	return total


func naval_battle_strength(indices: Array, opponents: Array) -> int:
	var total := strength(indices)
	if opponents.any(func(index): return naval_class(index) == "SUBMARINE") \
			and indices.any(func(index): return naval_class(index) == "DESTROYER"):
		total += indices.filter(func(index): return naval_class(index) == "DESTROYER").size()
	return total


func assign_provinces(province_data: Array) -> void:
	var city_province: Dictionary[String, String] = {}
	for entry in province_data:
		provinces[entry.id] = entry
		province_cells[entry.id] = []
		for city_id in entry.cities:
			city_province[city_id] = entry.id
	var queue: Array[Vector2i] = []
	for cell in cities:
		if city_province.has(cities[cell].id):
			province_of[cell] = city_province[cities[cell].id]
			queue.append(cell)
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		for direction in DIRECTIONS:
			var neighbor := current + direction
			if province_of.has(neighbor) or tiles.get(neighbor, "SEA") in ["SEA", "NEUTRAL"] \
					or africa.has(neighbor) != africa.has(current):
				continue
			province_of[neighbor] = province_of[current]
			queue.append(neighbor)
	for cell in province_of:
		province_cells[province_of[cell]].append(cell)
		territory[cell] = provinces[province_of[cell]].controller
	for cell in cities:
		territory[cell] = cities[cell].controller


func province_controller(province_id: String) -> String:
	return control.get(city_cells.get(provinces[province_id].capital, Vector2i(-999, -999)), "")


func province_count(faction: String) -> int:
	var total := 0
	for province_id in provinces:
		if province_controller(province_id) == faction:
			total += 1
	return total


func end_turn(faction: String) -> void:
	var contested: Dictionary[String, bool] = {}
	for cell in occupants:
		if enemy_at(cell, faction) and province_of.has(cell):
			contested[province_of[cell]] = true
	var held := held_supply_network(faction)
	for province_id in provinces:
		if contested.has(province_id) or province_controller(province_id) != faction:
			continue
		if not held.has(city_cells.get(provinces[province_id].capital, Vector2i(-999, -999))):
			continue
		for cell in province_cells[province_id]:
			claim(cell, faction)
	for cell in territory.keys():
		if territory[cell] == faction or cities.has(cell) or enemy_at(cell, faction) or in_enemy_zoc(cell, faction):
			continue
		for direction in DIRECTIONS + [Vector2i.ZERO]:
			if not land_stack(cell + direction).is_empty() and units[land_stack(cell + direction)[0]].faction == faction:
				territory[cell] = faction
				break
	for unit in units:
		if unit.faction == faction and unit.alive:
			unit.damaged = false
	check_events()


func held_supply_network(faction: String) -> Dictionary:
	var network: Dictionary = {}
	var frontier: Array[Vector2i] = []
	for cell in cities:
		if turn_start_control.get(cell, "") == faction and is_supply_source(cell, faction):
			network[cell] = true
			frontier.append(cell)
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_back()
		for direction in DIRECTIONS:
			var neighbor := current + direction
			if not network.has(neighbor) and supply_traversable(current, neighbor, faction):
				network[neighbor] = true
				frontier.append(neighbor)
	return network


func hostile_city(cell: Vector2i, faction: String) -> bool:
	return cities.has(cell) and control.get(cell, "") != faction


func controls(city_id: String, faction: String) -> bool:
	return city_cells.has(city_id) and control.get(city_cells[city_id], "") == faction


func check_events() -> void:
	if not flags.has("bilbao") and controls("BIL", "NATIONALIST"):
		flags.bilbao = turn
		event_log.append(tr("Cae Bilbao: la República pierde %d PP por turno de forma permanente%s.") % [BILBAO_PENALTY,
			"" if turn >= BILBAO_TURN else tr(" desde el turno %d") % BILBAO_TURN])
	if not flags.has("north") and NORTH_CITIES.all(func(city_id): return controls(city_id, "NATIONALIST")):
		flags.north = turn
		event_log.append(tr("Cae el Frente Norte: el bando Nacional gana +%d PP por turno de industria pesada%s.") % [NORTH_BONUS,
			"" if turn >= NORTH_TURN else tr(" desde el turno %d") % NORTH_TURN])
	if not flags.has("breakthrough") and reached_mediterranean():
		flags.breakthrough = turn
		event_log.append(tr("Ruptura al Mediterráneo: los Nacionales cortan el territorio republicano entre Barcelona y Valencia. Cataluña queda separada por tierra del Centro-Sur y depende de sus puertos."))
	if not flags.has("catalonia") and turn >= CATALONIA_TURN and controls("BCN", "NATIONALIST"):
		flags.catalonia = turn
		var fallen := 0
		for index in units.size():
			var unit: Dictionary = units[index]
			if unit.alive and unit.faction == "REPUBLICAN" and unit.embarked_on < 0 \
					and province_of.get(unit.position, "") in CATALONIA_PROVINCES:
				eliminate(index)
				fallen += 1
		event_log.append(tr("Cae Barcelona: se eliminan las %d fichas republicanas que quedaban en Cataluña.") % fallen)


func reached_mediterranean() -> bool:
	if not controls("BCN", "REPUBLICAN") or not controls("VLC", "REPUBLICAN"):
		return false
	var goal: Vector2i = city_cells["VLC"]
	var seen: Dictionary[Vector2i, bool] = {city_cells["BCN"]: true}
	var queue: Array[Vector2i] = [city_cells["BCN"]]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		if cell == goal:
			return false
		for direction in DIRECTIONS:
			var neighbor := cell + direction
			if not seen.has(neighbor) and territory.get(neighbor, "") == "REPUBLICAN":
				seen[neighbor] = true
				queue.append(neighbor)
	return true


func production_modifier(faction: String) -> int:
	if faction == "REPUBLICAN" and flags.has("bilbao") and turn >= BILBAO_TURN:
		return -BILBAO_PENALTY
	if faction == "NATIONALIST" and turn >= NORTH_TURN and NORTH_CITIES.all(func(city_id): return controls(city_id, faction)):
		return NORTH_BONUS
	return 0


func take_events() -> Array[String]:
	var events := event_log.duplicate()
	event_log.clear()
	return events


func claim(cell: Vector2i, faction: String) -> void:
	territory[cell] = faction
	if fortifications.get(cell, faction) != faction:
		fortifications.erase(cell)
	if not cities.has(cell) or control.get(cell, "") == faction:
		return
	control[cell] = faction
	for index in occupants.get(cell, []).duplicate():
		if units[index].faction != faction:
			eliminate(index)


func location(name: Variant) -> Vector2i:
	if name is Array:
		return Vector2i(int(name[0]), int(name[1]))
	return city_cells[name] if city_cells.has(name) else zones[name]


static func river_key(first: Vector2i, second: Vector2i) -> Vector4i:
	if first.x > second.x or (first.x == second.x and first.y > second.y):
		var swap := first
		first = second
		second = swap
	return Vector4i(first.x, first.y, second.x, second.y)


func has_river(first: Vector2i, second: Vector2i) -> bool:
	return rivers.has(river_key(first, second))


func has_bridge(first: Vector2i, second: Vector2i) -> bool:
	return bridges.has(river_key(first, second))


func can_cross(first: Vector2i, second: Vector2i) -> bool:
	return not has_river(first, second) or has_bridge(first, second)


func bridge_cells(key: Vector4i) -> Array[Vector2i]:
	return [Vector2i(key.x, key.y), Vector2i(key.z, key.w)]


func has_road(first: Vector2i, second: Vector2i) -> bool:
	return roads.has(river_key(first, second))


func roads_open() -> bool:
	return turn >= ROAD_TURN


func land_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var costs: Dictionary[Vector2i, int] = {start: 0}
	var came_from: Dictionary[Vector2i, Vector2i] = {}
	var buckets: Array = [[start]]
	var level := 0
	while level < buckets.size():
		for cell in buckets[level]:
			if costs[cell] != level:
				continue
			if cell == goal:
				var path: Array[Vector2i] = [goal]
				while came_from.has(path[0]):
					path.push_front(came_from[path[0]])
				return path
			for direction in DIRECTIONS:
				var neighbor: Vector2i = cell + direction
				var terrain: String = tiles.get(neighbor, "SEA")
				if terrain in ["SEA", "NEUTRAL"] or africa.has(neighbor) != africa.has(cell):
					continue
				var cost := level + (3 if terrain == "MOUNTAIN" else 1)
				if cost < costs.get(neighbor, 1 << 30):
					costs[neighbor] = cost
					came_from[neighbor] = cell
					while buckets.size() <= cost:
						buckets.append([])
					buckets[cost].append(neighbor)
		level += 1
	return []


func is_land(index: int) -> bool:
	return units[index].category == "LAND"


func is_naval(index: int) -> bool:
	return units[index].category == "NAVAL"


func land_stack(cell: Vector2i) -> Array:
	return occupants.get(cell, []).filter(is_land)


func naval_stack(cell: Vector2i) -> Array:
	return occupants.get(cell, []).filter(is_naval)


func enemy_fleet_at(cell: Vector2i, faction: String) -> bool:
	for index in naval_stack(cell):
		if units[index].faction != faction:
			return true
	return false


func in_naval_zoc(cell: Vector2i, faction: String) -> bool:
	for direction in DIRECTIONS:
		if enemy_fleet_at(cell + direction, faction):
			return true
	return false


func has_sea_neighbor(cell: Vector2i) -> bool:
	for direction in DIRECTIONS:
		if tiles.get(cell + direction, "") == "SEA":
			return true
	return false


func is_harbor(cell: Vector2i, faction: String) -> bool:
	return cities.has(cell) and cities[cell].port and control.get(cell, "") == faction and has_sea_neighbor(cell)


func is_neutral(index: int) -> bool:
	return units[index].get("portuguese", false) and not portugal_at_war


func can_enter_neutral(index: int, cell: Vector2i) -> bool:
	if not portugal.has(cell):
		return false
	var unit: Dictionary = units[index]
	return unit.get("portuguese", false) or unit.faction == "REPUBLICAN" or portugal_at_war


func enter_war_with_portugal() -> void:
	if portugal_at_war:
		return
	portugal_at_war = true
	flags.portugal = turn
	event_log.append(tr("La República invade Portugal: el ejército portugués entra en guerra del lado nacional."))


func enemy_at(cell: Vector2i, faction: String) -> bool:
	for index in land_stack(cell):
		if units[index].faction != faction:
			return true
	return false


func enemy_air_at(cell: Vector2i, faction: String) -> bool:
	for index in occupants.get(cell, []):
		if units[index].alive and units[index].faction != faction and is_air(index) and not is_neutral(index):
			return true
	return false


func in_enemy_zoc(cell: Vector2i, faction: String) -> bool:
	for direction in DIRECTIONS:
		if not can_cross(cell, cell + direction):
			continue
		for index in land_stack(cell + direction):
			if units[index].faction != faction and not is_neutral(index):
				return true
	return false


func passable(index: int, origin: Vector2i, destination: Vector2i) -> bool:
	var terrain: String = tiles.get(destination, "SEA")
	if terrain == "SEA" or africa.has(origin) != africa.has(destination) or not can_cross(origin, destination):
		return false
	if terrain == "NEUTRAL" and not can_enter_neutral(index, destination):
		return false
	if is_neutral(index) and not portugal.has(destination):
		return false
	return not (terrain == "MOUNTAIN" and units[index].type == "GARRISON")


func reachable(index: int) -> Dictionary[Vector2i, int]:
	var unit: Dictionary = units[index]
	last_best.clear()
	last_came_from.clear()
	if not unit.alive or not is_land(index) or unit.remaining_movement <= 0 or unit.embarked_on >= 0:
		return {}
	if in_enemy_zoc(unit.position, unit.faction):
		return {}
	var budget: int = unit.remaining_movement
	var bonus := budget + ROAD_BONUS if roads_open() and budget == int(unit.movement_allowance) else budget
	return search(index, budget, bonus, "ROAD", true)


func can_march(index: int) -> bool:
	var unit: Dictionary = units[index]
	return unit.alive and is_land(index) and unit.type == "ARMY" and unit.embarked_on < 0 and not unit.attacked \
		and unit.remaining_movement == int(unit.movement_allowance) and not in_enemy_zoc(unit.position, unit.faction)


func strategic_reachable(index: int) -> Dictionary[Vector2i, int]:
	last_best.clear()
	last_came_from.clear()
	if not can_march(index):
		return {}
	var bonus := STRATEGIC_OWN_TERRITORY if roads_open() else STRATEGIC_MOVE
	return search(index, STRATEGIC_MOVE, bonus, "TERRITORY", false)


func search(index: int, base_budget: int, bonus_budget: int, bonus_rule: String, enter_zoc: bool) -> Dictionary[Vector2i, int]:
	var unit: Dictionary = units[index]
	var faction: String = unit.faction
	var origin: Vector2i = unit.position
	var start := Vector3i(origin.x, origin.y, 1 if bonus_budget > base_budget else 0)
	var costs: Dictionary[Vector3i, int] = {start: 0}
	var frontier: Array[Vector3i] = [start]
	while not frontier.is_empty():
		var current: Vector3i = frontier[0]
		for state in frontier:
			if costs[state] < costs[current]:
				current = state
		frontier.erase(current)
		var cell := Vector2i(current.x, current.y)
		var cost: int = costs[current]
		var stops := cell != origin and (in_enemy_zoc(cell, faction) or hostile_city(cell, faction))
		if cell != origin and land_stack(cell).size() < STACK_LIMIT \
				and (not last_best.has(cell) or cost < costs[last_best[cell]]):
			last_best[cell] = current
		if stops:
			continue
		for direction in DIRECTIONS:
			var neighbor := cell + direction
			if not passable(index, cell, neighbor) or enemy_at(neighbor, faction) \
					or (not enter_zoc and (in_enemy_zoc(neighbor, faction) or hostile_city(neighbor, faction))):
				continue
			var on_road := roads_open() and has_road(cell, neighbor)
			var next_cost := cost + (1 if on_road or tiles[neighbor] != "MOUNTAIN" else 2)
			var layer := 0
			if current.z == 1 and ((bonus_rule == "ROAD" and on_road) \
					or (bonus_rule == "TERRITORY" and territory.get(neighbor, "") == faction)):
				layer = 1
			if next_cost > (bonus_budget if layer == 1 else base_budget):
				continue
			var state := Vector3i(neighbor.x, neighbor.y, layer)
			if next_cost < costs.get(state, 1 << 30):
				costs[state] = next_cost
				last_came_from[state] = current
				if not frontier.has(state):
					frontier.append(state)
	var destinations: Dictionary[Vector2i, int] = {}
	for cell in last_best:
		destinations[cell] = costs[last_best[cell]]
	return destinations


func paint_path(destination: Vector2i, faction: String) -> void:
	var state: Vector3i = last_best.get(destination, Vector3i.ZERO)
	while last_came_from.has(state):
		state = last_came_from[state]
		if last_came_from.has(state):
			territory[Vector2i(state.x, state.y)] = faction


func route_to(destination: Vector2i) -> Array[Vector2i]:
	var route: Array[Vector2i] = []
	var state: Vector3i = last_best.get(destination, Vector3i.ZERO)
	route.append(Vector2i(state.x, state.y))
	while last_came_from.has(state):
		state = last_came_from[state]
		route.push_front(Vector2i(state.x, state.y))
	return route


func record(kind: String, actor: int, origin: Vector2i, target: Vector2i, faction := "") -> Dictionary:
	if recorder == null:
		return {}
	return recorder.begin(kind, actor, origin, target, faction)


func record_end(step: Dictionary, effect: Dictionary) -> void:
	if recorder != null:
		recorder.end(step, effect)


func log_move(index: int, route: Array[Vector2i]) -> void:
	if route.size() >= 2:
		move_log.append({"unit": index, "route": route})


func move(index: int, destination: Vector2i) -> bool:
	overrun_aircraft.clear()
	var destinations := reachable(index)
	if not destinations.has(destination):
		return false
	var step := record("MOVER", index, units[index].position, destination)
	log_move(index, route_to(destination))
	paint_path(destination, units[index].faction)
	var captures := hostile_city(destination, units[index].faction)
	relocate(index, destination)
	if captures or in_enemy_zoc(destination, units[index].faction):
		units[index].remaining_movement = 0
	else:
		units[index].remaining_movement = maxi(0, units[index].remaining_movement - destinations[destination])
	record_end(step, {"coste": destinations[destination], "zoc": 1 if units[index].remaining_movement == 0 else 0})
	return true


func strategic_move(index: int, destination: Vector2i) -> bool:
	overrun_aircraft.clear()
	var destinations := strategic_reachable(index)
	if not destinations.has(destination):
		return false
	record("MARCHA", index, units[index].position, destination)
	log_move(index, route_to(destination))
	paint_path(destination, units[index].faction)
	relocate(index, destination)
	units[index].remaining_movement = 0
	units[index].attacked = true
	return true


func build_fort(faction: String, cell: Vector2i) -> bool:
	var stack := land_stack(cell)
	if turn < 2 or fortifications.has(cell) or forts_built.get(faction, 0) >= FORT_LIMIT \
			or points.get(faction, 0) < FORT_COST or stack.is_empty() or units[stack[0]].faction != faction:
		return false
	record("FORTIFICAR", -1, cell, cell, faction)
	points[faction] -= FORT_COST
	fortifications[cell] = faction
	forts_built[faction] = forts_built.get(faction, 0) + 1
	return true


func relocate(index: int, destination: Vector2i) -> void:
	var unit: Dictionary = units[index]
	var origin: Vector2i = unit.position
	if occupants.has(origin):
		occupants[origin].erase(index)
		if occupants[origin].is_empty():
			occupants.erase(origin)
	enter(index, destination)


func enter(index: int, destination: Vector2i) -> void:
	var unit: Dictionary = units[index]
	var stack: Array = occupants.get_or_add(destination, [])
	stack.append(index)
	unit.position = destination
	for cargo in unit.cargo:
		units[cargo].position = destination
	if not is_land(index):
		return
	if portugal.has(destination) and unit.faction == "REPUBLICAN":
		enter_war_with_portugal()
	for other in stack.duplicate():
		if units[other].faction != unit.faction:
			if is_air(other):
				overrun_aircraft.append(str(units[other].name))
			eliminate(other)
	if province_of.has(destination):
		territory[destination] = unit.faction
	if fortifications.get(destination, unit.faction) != unit.faction:
		fortifications.erase(destination)
	if cities.has(destination):
		control[destination] = unit.faction


func reset_movement(faction: String) -> void:
	airlift_used = 0
	active_faction = faction
	for unit in units:
		if unit.faction == faction and unit.alive:
			unit.remaining_movement = int(unit.movement_allowance)
			unit.attacked = false
			unit.supported = false
			unit.rebased = false


func is_air(index: int) -> bool:
	return units[index].category == "AIR"


func mission_key() -> String:
	return "%d-%s" % [turn, active_faction]


func is_air_base(cell: Vector2i, faction: String) -> bool:
	return cities.has(cell) and control.get(cell, "") == faction and not enemy_at(cell, faction) \
		and not enemy_air_at(cell, faction) \
		and (cities[cell].airfield or int(cities[cell].production) >= 2)


func air_bases(index: int) -> Dictionary[Vector2i, int]:
	var destinations: Dictionary[Vector2i, int] = {}
	var unit: Dictionary = units[index]
	if not unit.alive or not is_air(index) or unit.get("rebased", false) or unit.get("mission", "") == mission_key():
		return destinations
	var transfer := air_transfer_range(index)
	for cell in cities:
		if cell != unit.position and is_air_base(cell, unit.faction) and distance(cell, unit.position) <= transfer:
			destinations[cell] = 0
	return destinations


func air_transfer_range(index: int) -> int:
	return int(units[index].get("range", 6)) * 3 / 2


func rebase(index: int, cell: Vector2i) -> bool:
	overrun_aircraft.clear()
	if not air_bases(index).has(cell):
		return false
	record("CAMBIO_BASE", index, units[index].position, cell)
	relocate(index, cell)
	units[index].rebased = true
	return true


func air_in_range(target: Vector2i, faction: String) -> Array:
	var planes: Array = []
	for index in units.size():
		var unit: Dictionary = units[index]
		if unit.alive and unit.faction == faction and is_air(index) and unit.get("mission", "") != mission_key() \
				and not is_air_transport(index) and distance(unit.position, target) <= int(unit.get("range", 6)):
			planes.append(index)
	return planes


func air_support(target: Vector2i, attacker: String, defender: String, commit: bool) -> Vector2i:
	var attacking := air_in_range(target, attacker).filter(func(index): return not units[index].get("reserve", false))
	var defending := air_in_range(target, defender)
	if not commit:
		return Vector2i(strength(attacking), strength(defending))
	for index in attacking + defending:
		units[index].mission = mission_key()
	air_report = ""
	if attacking.is_empty() and defending.is_empty():
		return Vector2i.ZERO
	if not attacking.is_empty() and not defending.is_empty():
		var result := crt_result(odds_column(air_duel_strength(attacking), air_duel_strength(defending)), roll_die(random))
		match result:
			"AE":
				pay_exchange(attacking, 1)
				attacking.clear()
			"AR":
				attacking.clear()
			"EX":
				pay_exchange(attacking, 1)
				pay_exchange(defending, 1)
			"DR":
				defending.clear()
			"DE":
				pay_exchange(defending, 1)
				defending.clear()
		attacking = attacking.filter(func(index): return units[index].alive)
		defending = defending.filter(func(index): return units[index].alive)
		air_report = tr("duelo aéreo %s, ") % result
	var support := Vector2i(strength(attacking), strength(defending))
	air_report += tr("aviación +%d / +%d") % [support.x, support.y]
	return support


func begin_naval(faction: String) -> void:
	for unit in units:
		if unit.faction == faction and unit.alive and unit.category == "NAVAL":
			unit.remaining_movement = int(unit.movement_allowance)
			unit.turn_start = unit.position
			unit.voyage = false


func naval_reachable(index: int) -> Dictionary[Vector2i, int]:
	var unit: Dictionary = units[index]
	var destinations: Dictionary[Vector2i, int] = {}
	last_paths.clear()
	if not unit.alive or not is_naval(index) or unit.remaining_movement <= 0:
		return destinations
	var origin: Vector2i = unit.position
	var distances: Dictionary[Vector2i, int] = {origin: 0}
	var queue: Array[Vector2i] = [origin]
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		if current != origin:
			var stops := in_naval_zoc(current, unit.faction) or tiles[current] != "SEA"
			destinations[current] = unit.remaining_movement if stops else distances[current]
			if stops:
				continue
		for direction in DIRECTIONS:
			var neighbor := current + direction
			if distances.has(neighbor) or distances[current] + 1 > unit.remaining_movement \
					or enemy_fleet_at(neighbor, unit.faction):
				continue
			if tiles.get(neighbor, "") != "SEA" and not is_harbor(neighbor, unit.faction):
				continue
			distances[neighbor] = distances[current] + 1
			last_paths[neighbor] = current
			queue.append(neighbor)
	return destinations


func move_fleet(index: int, destination: Vector2i, dice := 0) -> String:
	overrun_aircraft.clear()
	var destinations := naval_reachable(index)
	if not destinations.has(destination):
		return ""
	var origin: Vector2i = units[index].position
	var step := record("NAVEGAR", index, origin, destination)
	var route: Array[Vector2i] = [destination]
	while last_paths.has(route[0]) and route[0] != origin:
		route.push_front(last_paths[route[0]])
	log_move(index, route)
	relocate(index, destination)
	units[index].remaining_movement -= destinations[destination]
	if not units[index].cargo.is_empty() and in_naval_zoc(destination, units[index].faction):
		var intercept_dice := dice if dice >= DIE_MIN else roll_die(random)
		var outcome := intercept(index, origin, intercept_dice)
		record_end(step, {"resultado": outcome, "dado": intercept_dice})
		return outcome
	return "MOVED"


func can_voyage(index: int) -> bool:
	var unit: Dictionary = units[index]
	return voyage_factor > 1 and unit.alive and is_naval(index) and not unit.attacked \
		and unit.remaining_movement == int(unit.movement_allowance) and not in_naval_zoc(unit.position, unit.faction)


func voyage_reachable(index: int) -> Dictionary[Vector2i, int]:
	var destinations: Dictionary[Vector2i, int] = {}
	last_paths.clear()
	if not can_voyage(index):
		return destinations
	var unit: Dictionary = units[index]
	var budget: int = int(unit.movement_allowance) * voyage_factor
	var origin: Vector2i = unit.position
	var distances: Dictionary[Vector2i, int] = {origin: 0}
	var queue: Array[Vector2i] = [origin]
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		if current != origin:
			destinations[current] = distances[current]
			if tiles[current] != "SEA":
				continue
		for direction in DIRECTIONS:
			var neighbor := current + direction
			if distances.has(neighbor) or distances[current] + 1 > budget or enemy_fleet_at(neighbor, unit.faction) \
					or in_naval_zoc(neighbor, unit.faction):
				continue
			if tiles.get(neighbor, "") != "SEA" and not is_harbor(neighbor, unit.faction):
				continue
			distances[neighbor] = distances[current] + 1
			last_paths[neighbor] = current
			queue.append(neighbor)
	return destinations


func voyage(index: int, destination: Vector2i) -> bool:
	overrun_aircraft.clear()
	var destinations := voyage_reachable(index)
	if not destinations.has(destination):
		return false
	var origin: Vector2i = units[index].position
	record("TRAVESIA", index, origin, destination)
	var route: Array[Vector2i] = [destination]
	while last_paths.has(route[0]) and route[0] != origin:
		route.push_front(last_paths[route[0]])
	log_move(index, route)
	relocate(index, destination)
	units[index].remaining_movement = 0
	units[index].attacked = true
	units[index].voyage = true
	return true


func intercept(index: int, origin: Vector2i, dice: int) -> String:
	var faction: String = units[index].faction
	var destination: Vector2i = units[index].position
	var interceptors: Array = []
	for direction in DIRECTIONS:
		for other in naval_stack(destination + direction):
			if units[other].faction != faction:
				interceptors.append(other)
	var result := crt_result(odds_column(strength(interceptors), strength([index])), dice)
	match result:
		"AE":
			pay_exchange(interceptors, 1)
		"EX":
			var loss := strength([index])
			eliminate(index)
			pay_exchange(interceptors, loss)
		"DR":
			relocate(index, origin)
			units[index].remaining_movement = 0
		"DE":
			eliminate(index)
	return "INTERCEPT_" + result


func embark_fleet(land: int) -> int:
	var unit: Dictionary = units[land]
	if not unit.alive or not is_land(land) or unit.embarked_on >= 0 or unit.attacked \
			or unit.remaining_movement != int(unit.movement_allowance) or not is_harbor(unit.position, unit.faction):
		return -1
	for fleet in naval_stack(unit.position):
		var ship: Dictionary = units[fleet]
		if ship.faction == unit.faction and can_carry(fleet) and ship.cargo.size() < NAVAL_CAPACITY \
				and ship.get("turn_start", Vector2i(-999, -999)) == ship.position and ship.remaining_movement > 0:
			return fleet
	return -1


func naval_class(index: int) -> String:
	return _class_from_unit(units[index])


func _class_from_unit(unit: Dictionary) -> String:
	if unit.has("class"):
		return unit["class"]
	var source: String = unit.get("source_name", unit.name)
	if source.begins_with("Transporte"):
		return "TRANSPORT"
	if source.begins_with("Acorazado"):
		return "BATTLESHIP"
	if source.begins_with("Crucero"):
		return "CRUISER"
	if source.begins_with("Submarino"):
		return "SUBMARINE"
	return "DESTROYER"


func can_carry(fleet: int) -> bool:
	return is_naval(fleet) and naval_class(fleet) == "TRANSPORT"


func embark(land: int, fleet: int) -> bool:
	if embark_fleet(land) != fleet:
		return false
	record("EMBARCAR", land, units[land].position, units[fleet].position)
	var cell: Vector2i = units[land].position
	occupants[cell].erase(land)
	units[land].embarked_on = fleet
	units[land].remaining_movement = 0
	units[fleet].cargo.append(land)
	return true


func landing_cells(fleet: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var ship: Dictionary = units[fleet]
	if not ship.alive or ship.cargo.is_empty():
		return cells
	if ship.get("voyage", false) and not is_harbor(ship.position, ship.faction):
		return cells
	var options: Array = [Vector2i.ZERO] if tiles.get(ship.position, "SEA") != "SEA" else DIRECTIONS
	for direction in options:
		var cell: Vector2i = ship.position + direction
		if tiles.get(cell, "SEA") in ["SEA", "NEUTRAL"]:
			continue
		for cargo in ship.cargo:
			if can_end_at(cargo, cell):
				cells.append(cell)
				break
	return cells


func disembark(fleet: int, cell: Vector2i) -> String:
	overrun_aircraft.clear()
	if cell not in landing_cells(fleet):
		return ""
	record("DESEMBARCAR", fleet, units[fleet].position, cell)
	for cargo in units[fleet].cargo.duplicate():
		if can_end_at(cargo, cell):
			var harbor := is_harbor(cell, units[cargo].faction)
			unload(cargo, cell)
			units[cargo].remaining_movement = mini(int(units[cargo].movement_allowance), PORT_LANDING_MOVE) if harbor else 0
			units[cargo].attacked = harbor
			return units[cargo].name
	return ""


func unload(cargo: int, cell: Vector2i) -> void:
	var fleet: int = units[cargo].embarked_on
	units[fleet].cargo.erase(cargo)
	units[cargo].embarked_on = -1
	enter(cargo, cell)


func send_to_port(index: int) -> void:
	var faction: String = units[index].faction
	var best := Vector2i(-999, -999)
	for cell in cities:
		if is_harbor(cell, faction) and not enemy_at(cell, faction) \
				and (best.x == -999 or distance(cell, units[index].position) < distance(best, units[index].position)):
			best = cell
	if best.x == -999:
		eliminate(index)
	else:
		relocate(index, best)
		units[index].remaining_movement = 0


func naval_attack(origin: Vector2i, target: Vector2i, faction: String, dice: int) -> String:
	overrun_aircraft.clear()
	if distance(origin, target) != 1 or not enemy_fleet_at(target, faction):
		return ""
	var defenders := naval_stack(target).filter(func(index): return units[index].faction != faction)
	var attackers := naval_stack(origin).filter(func(index): return units[index].faction == faction \
		and not units[index].attacked and can_engage_naval(index, defenders))
	defenders = defenders.filter(func(index): return attackers.any(func(attacker): return naval_pair_allowed(attacker, index)))
	if attackers.is_empty():
		return ""
	if torpedo_only(attackers, defenders):
		return resolve_torpedo(attackers, defenders, origin, target, dice)
	var attack_value := naval_battle_strength(attackers, defenders)
	var defense := naval_battle_strength(defenders, attackers)
	var step := record("COMBATE_NAVAL", attackers[0], origin, target)
	var air := air_support(target, faction, units[defenders[0]].faction, true)
	last_column = odds_column(attack_value + air.x, defense + air.y)
	var result := crt_result(last_column, dice)
	record_end(step, {"resultado": result, "dado": dice, "columna": last_column, "ataque": attack_value + air.x,
		"defensa": defense + air.y})
	for index in attackers:
		units[index].attacked = true
	match result:
		"AE":
			for index in attackers:
				eliminate(index)
		"AR":
			for index in attackers:
				send_to_port(index)
		"DR":
			for index in defenders:
				send_to_port(index)
		"DE", "EX":
			for index in defenders:
				eliminate(index)
			if result == "EX":
				pay_exchange(attackers, defense)
	return result


func torpedo_only(attackers: Array, defenders: Array) -> bool:
	return attackers.all(func(index): return naval_class(index) == "SUBMARINE") \
		and defenders.all(func(index): return naval_class(index) in ["CRUISER", "BATTLESHIP"])


func is_torpedo_attack(origin: Vector2i, target: Vector2i, faction: String) -> bool:
	var defenders := naval_stack(target).filter(func(index): return units[index].faction != faction)
	var attackers := naval_stack(origin).filter(func(index): return units[index].faction == faction \
		and not units[index].attacked and can_engage_naval(index, defenders))
	defenders = defenders.filter(func(index): return attackers.any(func(attacker): return naval_pair_allowed(attacker, index)))
	return not attackers.is_empty() and torpedo_only(attackers, defenders)


func torpedo_result(dice: int) -> String:
	match dice:
		TORPEDO_HIT:
			return "DE"
		TORPEDO_MISS:
			return "NE"
		TORPEDO_RETREAT:
			return "AR"
		TORPEDO_CAUGHT:
			return "AE"
	return "NE"


func resolve_torpedo(attackers: Array, defenders: Array, origin: Vector2i, target: Vector2i, dice: int) -> String:
	var result := torpedo_result(dice)
	last_column = -2
	var step := record("COMBATE_NAVAL", attackers[0], origin, target)
	record_end(step, {"resultado": result, "dado": dice, "torpedo": 1,
		"ataque": strength(attackers), "defensa": strength(defenders)})
	for index in attackers:
		units[index].attacked = true
	match result:
		"DE":
			for index in defenders:
				eliminate(index)
		"AR":
			for index in attackers:
				send_to_port(index)
		"AE":
			for index in attackers:
				eliminate(index)
	return result


func can_engage_naval(attacker: int, defenders: Array) -> bool:
	return defenders.any(func(index): return naval_pair_allowed(attacker, index))


func naval_pair_allowed(attacker: int, defender: int) -> bool:
	var attacker_class := naval_class(attacker)
	var defender_class := naval_class(defender)
	if defender_class == "SUBMARINE":
		return attacker_class == "DESTROYER"
	if attacker_class == "SUBMARINE":
		return defender_class in ["TRANSPORT", "CRUISER", "BATTLESHIP"]
	return true


func assault(fleet: int, target: Vector2i, dice: int) -> String:
	overrun_aircraft.clear()
	var ship: Dictionary = units[fleet]
	if not ship.alive or ship.get("voyage", false) or distance(ship.position, target) != 1 or not enemy_at(target, ship.faction):
		return ""
	var attackers: Array = ship.cargo.filter(func(index): return not units[index].attacked)
	if attackers.is_empty():
		return ""
	var step := record("DESEMBARCO_ANFIBIO", fleet, ship.position, target)
	var values := battle_values(attackers, target, ship.faction)
	var result := resolve_battle(attackers, ship.position, target, ship.faction, dice, AMPHIBIOUS_SHIFT, true)
	record_end(step, {"resultado": result, "dado": dice, "columna": last_column, "ataque": values.x, "defensa": values.y})
	return result


func attack_targets(index: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var unit: Dictionary = units[index]
	if not unit.alive or unit.embarked_on >= 0 or unit.get("type", "") == "ANTIAIR":
		return cells
	for direction in DIRECTIONS:
		var cell: Vector2i = unit.position + direction
		if is_land(index) and not fighters(unit.position).is_empty() and enemy_at(cell, unit.faction):
			cells.append(cell)
		elif is_naval(index) and not unit.attacked and enemy_fleet_at(cell, unit.faction):
			var valid := naval_stack(cell).filter(func(other): return naval_pair_allowed(index, other))
			if not valid.is_empty():
				cells.append(cell)
		elif is_naval(index) and enemy_at(cell, unit.faction) \
				and unit.cargo.any(func(cargo): return not units[cargo].attacked):
			cells.append(cell)
	return cells


func supporting_fleets(target: Vector2i, faction: String, attacking: bool) -> Array:
	var fleets: Array = []
	for direction in DIRECTIONS + [Vector2i.ZERO]:
		var cell: Vector2i = target + direction
		if direction != Vector2i.ZERO and tiles.get(cell, "") != "SEA":
			continue
		for index in naval_stack(cell):
			if naval_class(index) == "SUBMARINE":
				continue
			if units[index].faction == faction and not (attacking and units[index].supported):
				fleets.append(index)
	return fleets


static func distance(first: Vector2i, second: Vector2i) -> int:
	var delta := first - second
	return maxi(maxi(absi(delta.x), absi(delta.y)), absi(delta.x + delta.y))


func fighters(cell: Vector2i) -> Array:
	return land_stack(cell).filter(func(index): return not units[index].attacked and not is_neutral(index) \
		and units[index].get("type", "") != "ANTIAIR")


func strength(indices: Array) -> int:
	var total := 0
	for index in indices:
		total += effective_strength(index)
	return total


func effective_strength(index: int) -> int:
	var value := int(units[index].combat_strength)
	if is_land(index) and not units[index].get("supplied", true):
		return maxi(1, value / 2)
	if units[index].get("damaged", false):
		return maxi(1, value / 2)
	return value


func is_supply_source(cell: Vector2i, faction: String) -> bool:
	if not cities.has(cell) or control.get(cell, "") != faction or enemy_at(cell, faction):
		return false
	return int(cities[cell].production) >= 2 or (cities[cell].port and not blockaded(cell, faction))


func blockaded(cell: Vector2i, faction: String) -> bool:
	var enemy := false
	for direction in DIRECTIONS + [Vector2i.ZERO]:
		for index in naval_stack(cell + direction):
			if units[index].faction == faction:
				return false
			enemy = true
	return enemy


func supply_traversable(origin: Vector2i, cell: Vector2i, faction: String) -> bool:
	var terrain: String = tiles.get(cell, "SEA")
	if terrain in ["SEA", "NEUTRAL"] or africa.has(origin) != africa.has(cell) or enemy_at(cell, faction):
		return false
	for index in land_stack(cell):
		if units[index].faction == faction:
			return true
	return territory.get(cell, "") == faction and not in_enemy_zoc(cell, faction)


func update_supply(faction: String) -> int:
	var network: Dictionary = {}
	var frontier: Array[Vector2i] = []
	for cell in cities:
		if is_supply_source(cell, faction):
			network[cell] = true
			frontier.append(cell)
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_back()
		for direction in DIRECTIONS:
			var neighbor := current + direction
			if not network.has(neighbor) and supply_traversable(current, neighbor, faction):
				network[neighbor] = true
				frontier.append(neighbor)
	supply_network[faction] = network
	var isolated := 0
	for index in units.size():
		var unit: Dictionary = units[index]
		if unit.faction != faction or not unit.alive or not is_land(index):
			continue
		unit.supplied = unit.embarked_on >= 0 or network.has(unit.position) \
			or (portugal.has(unit.position) and unit.get("portuguese", false))
		if not unit.supplied:
			isolated += 1
	return isolated


func is_supplied_cell(cell: Vector2i, faction: String) -> bool:
	return not supply_network.has(faction) or supply_network[faction].has(cell)


func isolated_count(faction: String) -> int:
	var total := 0
	for index in units.size():
		if units[index].alive and units[index].faction == faction and is_land(index) and not units[index].supplied:
			total += 1
	return total


func defender_isolated(target: Vector2i) -> bool:
	var defenders := land_stack(target)
	if defenders.is_empty():
		return false
	for index in defenders:
		if units[index].get("supplied", true):
			return false
	return true


func odds_column(attack: int, defense: int) -> int:
	if defense <= 0 or attack > defense * 6:
		return ODDS.size()
	if attack * 3 < defense:
		return -1
	var column := 0
	for index in ODDS.size():
		var ratio: Vector2i = ODDS[index]
		if attack * ratio.y >= defense * ratio.x:
			column = index
	return column


func crt_result(column: int, dice: int) -> String:
	if column < 0:
		return "AE"
	if column >= ODDS.size():
		return "DE"
	var row: Array = CRT[column]
	return row[clampi(dice - DIE_MIN, 0, row.size() - 1)]


static func roll_die(rng: RandomNumberGenerator) -> int:
	return DIE_FACES[rng.randi_range(0, DIE_FACES.size() - 1)]


func combat_column(attack: int, defense: int, origin: Vector2i, target: Vector2i, shift := 0) -> int:
	var column := odds_column(attack, defense)
	if column < 0 or column >= ODDS.size():
		return column
	if tiles[target] == "MOUNTAIN" or cities.has(target):
		column -= 1
	var defenders := land_stack(target)
	if not defenders.is_empty() and fortifications.get(target, "") == units[defenders[0]].faction:
		column -= 1
	if has_river(origin, target):
		column -= 1
	if defender_isolated(target):
		column += 1
	return clampi(column + shift, 0, ODDS.size() - 1)


func column_modifiers(origin: Vector2i, target: Vector2i, shift := 0) -> Array:
	var modifiers: Array = []
	if tiles[target] == "MOUNTAIN":
		modifiers.append(tr("montaña -1"))
	elif cities.has(target):
		modifiers.append(tr("ciudad -1"))
	var defenders := land_stack(target)
	if not defenders.is_empty() and fortifications.get(target, "") == units[defenders[0]].faction:
		modifiers.append(tr("fortificación -1"))
	if has_river(origin, target):
		modifiers.append(tr("río -1"))
	if shift < 0:
		modifiers.append(tr("anfibio %d") % shift)
	if defender_isolated(target):
		modifiers.append(tr("sin suministro +1"))
	return modifiers


func can_defender_lose(column: int) -> bool:
	if column < 0:
		return false
	if column >= ODDS.size():
		return true
	return CRT[column].any(func(result): return result in ["DR", "DE", "EX"])


func battle_column(attackers: Array, origin: Vector2i, target: Vector2i, faction: String, shift := 0,
		air := Vector2i(-1, -1)) -> int:
	var defenders := land_stack(target)
	if defenders.is_empty():
		return ODDS.size()
	var values := battle_values(attackers, target, faction, air)
	return combat_column(values.x, values.y, origin, target, shift)


func battle_values(attackers: Array, target: Vector2i, faction: String, air := Vector2i(-1, -1)) -> Vector2i:
	var defenders := land_stack(target)
	if defenders.is_empty():
		return Vector2i(strength(attackers), 0)
	var defender_faction: String = units[defenders[0]].faction
	if air.x < 0:
		air = air_support(target, faction, defender_faction, false)
	return Vector2i(strength(attackers) + strength(supporting_fleets(target, faction, true)) + air.x,
		strength(defenders) + strength(supporting_fleets(target, defender_faction, false)) + air.y)


func attack(origin: Vector2i, target: Vector2i, faction: String, dice: int) -> String:
	overrun_aircraft.clear()
	if distance(origin, target) != 1 or not enemy_at(target, faction):
		return ""
	var attackers := fighters(origin)
	if attackers.is_empty() or units[attackers[0]].faction != faction:
		return ""
	var step := record("ATACAR", attackers[0], origin, target)
	var values := battle_values(attackers, target, faction)
	var result := resolve_battle(attackers, origin, target, faction, dice)
	record_end(step, {"resultado": result, "dado": dice, "columna": last_column, "ataque": values.x, "defensa": values.y,
		"avance_bloqueado": 1 if advance_blocked else 0})
	return result


func resolve_battle(attackers: Array, origin: Vector2i, target: Vector2i, faction: String, dice: int,
		shift := 0, amphibious := false) -> String:
	var defenders := land_stack(target)
	if faction == "REPUBLICAN" and defenders.any(func(index): return units[index].get("portuguese", false)):
		enter_war_with_portugal()
	var defense := strength(defenders)
	var air := air_support(target, faction, units[defenders[0]].faction, true)
	last_column = battle_column(attackers, origin, target, faction, shift, air)
	var result := crt_result(last_column, dice)
	for index in supporting_fleets(target, faction, true):
		units[index].supported = true
	for index in attackers:
		units[index].attacked = true
	match result:
		"AE":
			for index in attackers:
				eliminate(index)
		"AR":
			for index in attackers:
				if amphibious:
					eliminate(index)
				else:
					retreat(index, target)
		"DR":
			for index in defenders:
				retreat(index, origin)
		"DE", "EX":
			for index in defenders:
				eliminate(index)
			if result == "EX":
				pay_exchange(attackers, defense)
	pending_advance.clear()
	advance_blocked = false
	if result in ["DR", "DE", "EX"] and land_stack(target).is_empty():
		var candidates: Array = []
		for index in attackers:
			if not units[index].alive or not can_end_at(index, target):
				continue
			if not amphibious and not can_cross(units[index].position, target):
				advance_blocked = true
				continue
			if amphibious:
				unload(index, target)
				units[index].remaining_movement = 0
			else:
				candidates.append(index)
		if not candidates.is_empty():
			if faction == manual_faction:
				pending_advance = {"target": target, "units": candidates}
			else:
				relocate(candidates[0], target)
	return result


func advance(index: int) -> bool:
	overrun_aircraft.clear()
	if pending_advance.is_empty() or index not in pending_advance.units or not units[index].alive:
		return false
	var target: Vector2i = pending_advance.target
	record("AVANZAR", index, units[index].position, target)
	pending_advance.clear()
	if not can_end_at(index, target) or not can_cross(units[index].position, target):
		return false
	relocate(index, target)
	return true


func pay_exchange(attackers: Array, loss: int) -> void:
	var ordered := attackers.duplicate()
	ordered.sort_custom(func(first, second): return effective_strength(first) < effective_strength(second))
	for index in ordered:
		if effective_strength(index) >= loss:
			eliminate(index)
			return
	var paid := 0
	for index in ordered:
		if paid >= loss:
			return
		paid += effective_strength(index)
		eliminate(index)


func can_end_at(index: int, cell: Vector2i) -> bool:
	var terrain: String = tiles.get(cell, "SEA")
	if terrain == "SEA" or (terrain == "MOUNTAIN" and units[index].type == "GARRISON"):
		return false
	if terrain == "NEUTRAL" and not can_enter_neutral(index, cell):
		return false
	var stack := land_stack(cell)
	stack.erase(index)
	return not enemy_at(cell, units[index].faction) and stack.size() < STACK_LIMIT


func retreat(index: int, threat: Vector2i) -> void:
	for step in RETREAT_STEPS:
		var origin: Vector2i = units[index].position
		var moved := false
		for direction in DIRECTIONS:
			var destination := origin + direction
			if distance(destination, threat) > distance(origin, threat) and passable(index, origin, destination) \
					and can_end_at(index, destination) and not in_enemy_zoc(destination, units[index].faction) \
					and (portugal_at_war or not portugal.has(destination) or units[index].get("portuguese", false)):
				relocate(index, destination)
				moved = true
				break
		if not moved:
			eliminate(index)
			return


func eliminate(index: int) -> void:
	var unit: Dictionary = units[index]
	var cell: Vector2i = unit.position
	if occupants.has(cell):
		occupants[cell].erase(index)
		if occupants[cell].is_empty():
			occupants.erase(cell)
	if unit.embarked_on >= 0:
		units[unit.embarked_on].cargo.erase(index)
		unit.embarked_on = -1
	for cargo in unit.cargo.duplicate():
		eliminate(cargo)
	unit.cargo.clear()
	unit.alive = false
	unit.eliminated_turn = turn


func city_count(faction: String) -> int:
	return control.values().count(faction)


func victory_points(faction: String) -> int:
	var total := 0
	for cell in control:
		if control[cell] == faction:
			total += int(cities[cell].production)
	return total


func land_count(faction: String) -> int:
	var total := 0
	for index in units.size():
		if units[index].alive and units[index].faction == faction and is_land(index) and not is_neutral(index):
			total += 1
	return total


func begin_reinforcements(faction: String, round_number: int) -> Array[String]:
	var deployed: Array[String] = []
	if last_reinforcement_turn.get(faction, 0) >= round_number:
		return deployed
	last_reinforcement_turn[faction] = round_number
	last_arrivals.clear()
	if turn != round_number:
		turn = round_number
		turn_start_control = control.duplicate()
	update_supply(faction)
	check_events()
	var income := 0
	for cell in turn_start_control:
		if turn_start_control[cell] == faction and is_supplied_cell(cell, faction):
			income += int(cities[cell].production)
	last_income[faction] = maxi(0, income + production_modifier(faction))
	points[faction] = points.get(faction, 0) + last_income[faction]
	for index in units.size():
		var unit: Dictionary = units[index]
		if unit.faction != faction:
			continue
		if unit.has("withdraw_turn") and round_number >= int(unit.withdraw_turn) and not unit.get("withdrawn", false):
			if unit.alive:
				eliminate(index)
			unit.withdrawn = true
		if unit.alive or unit.get("withdrawn", false) or not unit.has("entry_turn") \
				or unit.get("entered", false) or int(unit.entry_turn) > round_number:
			continue
		if unit.has("requires_any") and int(unit.entry_turn) == round_number:
			var allowed := false
			for city_id in unit.requires_any:
				allowed = allowed or turn_start_control.get(city_cells[city_id], "") == faction
			if not allowed:
				unit.withdrawn = true
				continue
		var options: Array[Vector2i] = []
		for city_id in unit.get("spawn", []):
			if can_deploy(index, city_cells[city_id]):
				options.append(city_cells[city_id])
		if options.is_empty():
			for cell in cities:
				if can_deploy(index, cell):
					options.append(cell)
		if not options.is_empty():
			deploy(index, options[0])
			unit.entered = true
			deployed.append(unit.name)
			last_arrivals.append(index)
	return deployed


func can_deploy(index: int, cell: Vector2i) -> bool:
	var unit: Dictionary = units[index]
	if not cities.has(cell) or turn_start_control.get(cell, "") != unit.faction \
			or control.get(cell, "") != unit.faction or in_enemy_zoc(cell, unit.faction):
		return false
	if unit.category == "NAVAL":
		return is_harbor(cell, unit.faction)
	if unit.category == "AIR":
		return is_air_base(cell, unit.faction)
	return can_end_at(index, cell)


func unit_cost(index: int) -> int:
	var unit: Dictionary = units[index]
	if unit.category != "LAND":
		return 4
	if unit.type == "GARRISON":
		return 2
	return 5 if unit.combat_strength >= 4 else 3


func recruit(faction: String, cell: Vector2i, kind: String) -> String:
	return ""


func deploy(index: int, cell: Vector2i) -> void:
	var unit: Dictionary = units[index]
	unit.position = cell
	unit.alive = true
	unit.attacked = false
	unit.supplied = true
	unit.damaged = false
	unit.embarked_on = -1
	unit.cargo = []
	unit.remaining_movement = int(unit.movement_allowance)
	var stack: Array = occupants.get_or_add(cell, [])
	stack.append(index)


func can_airlift(index: int) -> bool:
	return can_airlift_unit(units[index])


func can_airlift_unit(unit: Dictionary) -> bool:
	var origin: Dictionary = cities.get(unit.get("position", Vector2i(-999, -999)), {})
	return turn <= AIRLIFT_LAST_TURN and unit.alive and unit.faction == "NATIONALIST" and unit.category == "LAND" and unit.embarked_on < 0 \
		and unit.type == "ARMY" and airlift_used < AIRLIFT_CAPACITY and origin.get("id", "") in AIRLIFT_ORIGINS \
		and unit.remaining_movement == int(unit.movement_allowance)


func airlift(index: int, destination: Vector2i, dice: int) -> String:
	overrun_aircraft.clear()
	if not can_airlift(index) or not cities.has(destination) \
			or cities[destination].id not in AIRLIFT_DESTINATIONS or not can_end_at(index, destination):
		return ""
	var step := record("PUENTE_AEREO", index, units[index].position, destination)
	record_end(step, {"dado": dice})
	airlift_used += 1
	var intercepted := false
	for other in units:
		if other.alive and other.faction != "NATIONALIST" and other.category == "AIR" \
				and distance(other.position, destination) <= int(other.get("range", 6)):
			intercepted = true
	if intercepted and dice == DIE_MAX:
		eliminate(index)
		return "DESTROYED"
	if intercepted and dice == DIE_MIN:
		units[index].remaining_movement = 0
		return "ABORTED"
	log_move(index, [units[index].position, destination])
	relocate(index, destination)
	return "LANDED"


func is_engineer(index: int) -> bool:
	return is_land(index) and units[index].type == "ENGINEER"


func engineer_targets(index: int) -> Dictionary[Vector2i, String]:
	var targets: Dictionary[Vector2i, String] = {}
	var unit: Dictionary = units[index]
	if not unit.alive or not is_engineer(index) or unit.embarked_on >= 0 or unit.attacked or unit.get("engineered", "") == mission_key():
		return targets
	for direction in DIRECTIONS:
		var other: Vector2i = unit.position + direction
		if not has_river(unit.position, other):
			continue
		if has_bridge(unit.position, other):
			targets[other] = "BLOW"
		elif tiles.get(other, "SEA") in ["PLAIN", "MOUNTAIN"] and not enemy_at(other, unit.faction):
			targets[other] = "BUILD"
	return targets


func use_engineer(index: int, cell: Vector2i) -> String:
	var action: String = engineer_targets(index).get(cell, "")
	if action.is_empty():
		return ""
	var step := record("PUENTE", index, units[index].position, cell)
	record_end(step, {"resultado": "VOLAR" if action == "BLOW" else "TENDER"})
	var unit: Dictionary = units[index]
	var key := river_key(unit.position, cell)
	if action == "BLOW":
		bridges.erase(key)
		blown_bridges[key] = true
	else:
		bridges[key] = true
		blown_bridges.erase(key)
	unit.engineered = mission_key()
	unit.remaining_movement = 0
	unit.attacked = true
	return action


func can_bombard(index: int) -> bool:
	var unit: Dictionary = units[index]
	if not unit.alive or unit.embarked_on >= 0:
		return false
	if is_air(index):
		return not is_air_transport(index) and unit.get("mission", "") != mission_key() and not unit.get("reserve", false)
	if unit.attacked:
		return false
	if is_naval(index):
		return naval_class(index) in BOMBARD_SHIPS
	return unit.type in ["ARTILLERY", "ANTIAIR"]


func bombard_range(index: int) -> int:
	return int(units[index].get("range", 6)) if is_air(index) else BOMBARD_RANGE


func bombard_targets(index: int) -> Dictionary[Vector2i, String]:
	var targets: Dictionary[Vector2i, String] = {}
	if not can_bombard(index):
		return targets
	var unit: Dictionary = units[index]
	var reach := bombard_range(index)
	var antiair: bool = unit.get("type", "") == "ANTIAIR"
	var role: String = air_role(unit) if is_air(index) else ""
	for cell in occupants:
		if distance(cell, unit.position) > reach or cell == unit.position:
			continue
		for other in occupants[cell]:
			if units[other].faction == unit.faction or is_neutral(other):
				continue
			if is_air(index):
				if is_air(other) and units[other].get("mission", "") != mission_key():
					if role == "BOMBER":
						continue
					targets[cell] = "AIR"
					break
				if not is_air(other) and units[other].embarked_on < 0 \
						and not (is_land(other) and tiles.get(cell, "") == "MOUNTAIN"):
					targets[cell] = "UNIT"
					break
			elif antiair:
				if is_air(other) and units[other].get("mission", "") != mission_key():
					targets[cell] = "AIR"
					break
			elif not is_air(other) and units[other].embarked_on < 0 \
					and (not is_naval(other) or naval_class(other) != "SUBMARINE"):
				targets[cell] = "UNIT"
				break
	for key in bridges:
		for cell in bridge_cells(key):
			if not targets.has(cell) and distance(cell, unit.position) <= reach \
					and ((is_air(index) and role in ["BOMBER", "FIGHTER_BOMBER"]) \
						or (is_naval(index) and naval_class(index) in BOMBARD_SHIPS) \
						or (is_land(index) and unit.get("type", "") == "ARTILLERY")):
				targets[cell] = "BRIDGE"
	return targets


func bombard(index: int, cell: Vector2i, dice: int) -> String:
	overrun_aircraft.clear()
	if not bombard_targets(index).has(cell):
		return ""
	var step := record("BOMBARDEAR", index, units[index].position, cell)
	var outcome := resolve_bombard(index, cell, dice)
	record_end(step, {"resultado": outcome.get_slice(":", 0), "dado": dice})
	return outcome


func resolve_bombard(index: int, cell: Vector2i, dice: int) -> String:
	var kind: String = bombard_targets(index).get(cell, "")
	if kind.is_empty():
		return ""
	var unit: Dictionary = units[index]
	if is_air(index):
		unit.mission = mission_key()
	else:
		unit.attacked = true
		unit.supported = true
	if kind == "AIR":
		if is_air(index):
			return resolve_air_duel(index, cell, dice)
		return resolve_antiair_fire(index, cell, dice)
	var hits: Array = BOMBARD_HITS
	if is_air(index) and air_role(unit) == "FIGHTER" and kind == "UNIT":
		hits = [4, 5]
	if dice not in hits:
		return "MISS"
	if kind == "BRIDGE":
		var closest := Vector4i.ZERO
		var best := 99
		for key in bridges:
			if cell in bridge_cells(key):
				var gap: int = mini(distance(unit.position, Vector2i(key.x, key.y)), distance(unit.position, Vector2i(key.z, key.w)))
				if gap < best:
					best = gap
					closest = key
		bridges.erase(closest)
		blown_bridges[closest] = true
		return "BRIDGE"
	var victims: Array = occupants[cell].filter(func(other): return units[other].faction != unit.faction \
		and not is_air(other) and units[other].embarked_on < 0)
	if victims.is_empty():
		return "MISS"
	victims.sort_custom(func(first, second): return effective_strength(first) < effective_strength(second))
	if is_air(index):
		var defense := 0
		for victim in victims:
			defense = maxi(defense, air_surface_value(victim))
		if defense > 0 and roll_die(random) + air_surface_value(index) <= defense + 2:
			var lost: String = unit.name
			eliminate(index)
			return "SHOT_DOWN:" + lost
	var hurt: int = victims[0]
	var name: String = units[hurt].name
	if units[hurt].get("damaged", false) or not units[hurt].get("supplied", true):
		eliminate(hurt)
		return "HIT:" + name
	units[hurt].damaged = true
	return "DAMAGED:" + name


func resolve_antiair_fire(index: int, cell: Vector2i, dice: int) -> String:
	if dice not in BOMBARD_HITS:
		return "MISS"
	var planes: Array = occupants[cell].filter(func(other): return units[other].alive \
		and units[other].faction != units[index].faction and is_air(other) \
		and not is_neutral(other) and units[other].get("mission", "") != mission_key())
	if planes.is_empty():
		return "MISS"
	planes.sort_custom(func(first, second): return effective_strength(first) < effective_strength(second))
	var name: String = units[planes[0]].name
	eliminate(planes[0])
	return "HIT:" + name


func resolve_air_duel(index: int, cell: Vector2i, dice: int) -> String:
	var attackers: Array = [index]
	var defenders: Array = occupants[cell].filter(func(other): return units[other].alive and units[other].faction != units[index].faction and is_air(other) and not is_neutral(other))
	if defenders.is_empty():
		return "MISS"
	var result := crt_result(odds_column(air_duel_strength(attackers), air_duel_strength(defenders)), dice)
	match result:
		"AE":
			eliminate(index)
		"AR":
			pass
		"EX":
			eliminate(index)
			pay_exchange(defenders, 1)
		"DR":
			pass
		"DE":
			pay_exchange(defenders, 1)
	return "DUEL_" + result


func is_air_transport(index: int) -> bool:
	return is_air(index) and units[index].get("class", "") == "TRANSPORT"


func air_transport_for(index: int) -> int:
	var unit: Dictionary = units[index]
	if not unit.alive or not is_land(index) or unit.type not in ["ARMY", "GARRISON"] or unit.get("armored", false) \
			or unit.embarked_on >= 0 or unit.attacked or unit.remaining_movement != int(unit.movement_allowance) \
			or not is_air_base(unit.position, unit.faction):
		return -1
	for other in occupants.get(unit.position, []):
		if units[other].faction == unit.faction and is_air_transport(other) and not units[other].get("rebased", false) \
				and units[other].get("mission", "") != mission_key():
			return other
	return -1


func air_transport_cells(index: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var transport := air_transport_for(index)
	if transport < 0:
		return cells
	for cell in cities:
		if cell != units[index].position and is_air_base(cell, units[index].faction) \
				and distance(cell, units[index].position) <= int(units[transport].get("range", 8)) and can_end_at(index, cell):
			cells.append(cell)
	return cells


func air_transport(index: int, cell: Vector2i) -> bool:
	overrun_aircraft.clear()
	if cell not in air_transport_cells(index):
		return false
	record("TRANSPORTE_AEREO", index, units[index].position, cell)
	var transport := air_transport_for(index)
	relocate(index, cell)
	relocate(transport, cell)
	units[index].remaining_movement = 0
	units[transport].rebased = true
	return true


func save_state() -> Dictionary:
	var state: Dictionary = {}
	for property in get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.name not in ["random", "recorder"]:
			state[property.name] = get(property.name)
	return state


func load_state(state: Dictionary) -> void:
	for name in state:
		var current: Variant = get(name)
		if current is Dictionary:
			current.clear()
			current.merge(state[name])
		elif current is Array:
			current.assign(state[name])
		else:
			set(name, state[name])
	for unit in units:
		if unit.get("category", "") != "NAVAL" or int(unit.get("movement_allowance", 0)) > 0:
			continue
		var naval_kind: String = unit.get("class", "")
		if naval_kind.is_empty():
			naval_kind = _class_from_unit(unit)
			unit["class"] = naval_kind
		unit.movement_allowance = NAVAL_MOVEMENT.get(naval_kind, 4)
		if int(unit.get("remaining_movement", 0)) <= 0:
			unit.remaining_movement = int(unit.movement_allowance)
