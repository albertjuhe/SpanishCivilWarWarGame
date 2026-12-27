extends RefCounted

const Rules = preload("res://movement.gd")
const Lang = preload("res://lang.gd")
const VERSION := 2
const RADIUS := 5
const SLOTS := 5
const TERRAIN_IDS := {"PLAIN": 0, "MOUNTAIN": 1, "SEA": 2, "NEUTRAL": 3, "PORTUGAL": 4, "OFF_BOARD": 5}
const TERRAIN_NAMES := ["Llanura", "Montaña", "Mar", "Neutral bloqueado", "Portugal", "Fuera del mapa"]
const COUNTER_NAMES := ["Ejército", "Blindado", "Guarnición", "Ingenieros", "Artillería", "Caza", "Bombardero",
	"Transporte aéreo", "Acorazado", "Crucero", "Destructor", "Transporte naval", "Portugués", "Vacío",
	"Caza-bombardero", "Submarino"]
const EMPTY_COUNTER := 13
const UNIT_VOCABULARY_PATH := "res://data/vocabulario_unidades.json"
const UNIT_SOURCES := ["res://data/scenario_1936.json", "res://data/scenario_tutorial.json",
	"res://data/scenario_tutorial_combat.json", "res://data/scenario_tutorial_economy.json", "res://data/challenges.json"]
const HEX_FLAGS := ["ciudad", "puerto", "aerodromo", "fortificacion", "rio", "puente", "carretera"]
const COUNTER_STATE := ["suministro", "ha_atacado", "reserva", "herida"]
const CAMPAIGN_VERSION := 3
const ACTION_PHASES := {"MOVER": "MOVIMIENTO", "MARCHA": "MOVIMIENTO", "NAVEGAR": "MOVIMIENTO", "TRAVESIA": "MOVIMIENTO", "EMBARCAR": "MOVIMIENTO",
	"DESEMBARCAR": "MOVIMIENTO", "PUENTE": "MOVIMIENTO", "PUENTE_AEREO": "MOVIMIENTO", "TRANSPORTE_AEREO": "MOVIMIENTO",
	"CAMBIO_BASE": "MOVIMIENTO", "ATACAR": "COMBATE", "COMBATE_NAVAL": "COMBATE", "DESEMBARCO_ANFIBIO": "COMBATE",
	"BOMBARDEAR": "COMBATE", "AVANZAR": "COMBATE", "RECLUTAR": "REFUERZOS", "FORTIFICAR": "REFUERZOS"}

var rules
var board
var center := Vector2i.ZERO
var cells: Array[Vector2i] = []
var cell_index: Dictionary[Vector2i, int] = {}
var steps: Array[Dictionary] = []
var header: Dictionary = {}
var finished := false
var directory := ""
var full_map := false


static func enabled() -> bool:
	if OS.get_environment("ESTRATEGIA_DATASET") != "":
		return OS.get_environment("ESTRATEGIA_DATASET") != "0"
	var config := ConfigFile.new()
	config.load(Lang.SETTINGS)
	return bool(config.get_value("ajustes", "dataset", false))


static func save_enabled(value: bool) -> void:
	var config := ConfigFile.new()
	config.load(Lang.SETTINGS)
	config.set_value("ajustes", "dataset", value)
	config.save(Lang.SETTINGS)


static func output_directory() -> String:
	var custom := OS.get_environment("ESTRATEGIA_DATASET_DIR")
	if custom != "":
		return custom
	if OS.has_feature("template"):
		return ProjectSettings.globalize_path("user://dataset")
	return ProjectSettings.globalize_path("res://dataset")


func _init(game_rules, game_board, focus: Vector2i, details: Dictionary, campaign := false) -> void:
	rules = game_rules
	board = game_board
	center = focus
	full_map = campaign
	if full_map:
		var all_cells: Array = rules.tiles.keys()
		all_cells.sort_custom(func(first: Vector2i, second: Vector2i):
			return first.y < second.y if first.y != second.y else first.x < second.x)
		cells.assign(all_cells)
		center = Vector2i.ZERO
	else:
		for dq in range(-RADIUS, RADIUS + 1):
			for dr in range(maxi(-RADIUS, -dq - RADIUS), mini(RADIUS, -dq + RADIUS) + 1):
				var cell := center + Vector2i(dq, dr)
				cells.append(cell)
	for cell in cells:
		cell_index[cell] = cell_index.size()
	directory = output_directory()
	header = details.duplicate()
	header.merge({"tipo": "cabecera", "version": CAMPAIGN_VERSION if full_map else VERSION,
		"modo": "campana" if full_map else "reto",
		"radio": 0 if full_map else RADIUS, "hexagonos": cells.size(), "fichas_por_hex": SLOTS,
		"centro": [center.x, center.y], "celdas_qr": cells.map(func(cell): return [cell.x, cell.y]),
		"direcciones": Rules.DIRECTIONS.map(func(direction): return [direction.x, direction.y]),
		"vocabulario_terreno": TERRAIN_NAMES, "vocabulario_ficha": COUNTER_NAMES, "vocabulario_unidades": unit_vocabulary(rules),
		"flags_hex": HEX_FLAGS,
		"estado_ficha": COUNTER_STATE, "fecha": Time.get_datetime_string_from_system(), "estatico": _static_state()})
	if full_map:
		header["normalizacion_coords"] = "minmax"
		header["formato"] = "compacto"
		header["codificacion"] = {
			"rle": "pares [valor, repeticiones]",
			"lista_hex": "índices de casilla con el bit a 1",
			"flags_estaticos": "en estatico.flags_hex; por paso solo fortificacion (bit 3) y puente (bit 5)",
		}


static func unit_vocabulary(game_rules) -> Dictionary:
	var vocabulary := {}
	var next_id := 1
	if FileAccess.file_exists(UNIT_VOCABULARY_PATH):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(UNIT_VOCABULARY_PATH))
		if saved != null and saved.has("unidades"):
			for key in saved.unidades:
				var number := int(saved.unidades[key])
				vocabulary[str(key)] = number
				next_id = maxi(next_id, number + 1)
	var names := {}
	for key in vocabulary:
		names[key] = true
	for path in UNIT_SOURCES:
		if not FileAccess.file_exists(path):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data == null:
			continue
		var lists: Array = []
		if data.has("units"):
			lists.append(data.units)
		if data.has("reserve"):
			lists.append(data.reserve)
		if data.has("challenges"):
			for challenge in data.challenges:
				lists.append(challenge.get("units", []))
				lists.append(challenge.get("reserve", []))
		for list in lists:
			for entry in list:
				var name: String = str(entry.get("name", ""))
				if not name.is_empty():
					names[name] = true
	if game_rules != null:
		for entry in game_rules.units:
			var name: String = str(entry.get("source_name", entry.get("name", "")))
			if not name.is_empty():
				names[name] = true
	var ordered: Array = names.keys()
	ordered.sort()
	for name in ordered:
		if not vocabulary.has(name):
			vocabulary[name] = next_id
			next_id += 1
	return vocabulary


func begin(kind: String, actor: int, origin: Vector2i, target: Vector2i, faction := "") -> Dictionary:
	if finished:
		return {}
	if faction == "":
		faction = rules.units[actor].faction if actor >= 0 else rules.active_faction
	var saved_best = rules.last_best.duplicate()
	var saved_came_from = rules.last_came_from.duplicate()
	var saved_paths = rules.last_paths.duplicate()
	var phase: String = ACTION_PHASES.get(kind, "MOVIMIENTO")
	var step := {
		"tipo": "paso",
		"paso": steps.size(),
		"faccion": faction,
		"bando": 1 if faction == "NATIONALIST" else -1,
		"jugador": "humano" if faction == rules.manual_faction else "ia",
		"lado": "reto" if faction == board.player else "rival",
		"fase": phase,
		"global": _global(faction),
		"estado": _state(faction),
		"legales": _legal(faction, phase),
		"jugada": {"tipo": kind, "unidad": actor, "ficha": _counter_id(actor) if actor >= 0 else EMPTY_COUNTER,
			"origen": cell_index.get(origin, -1), "destino": cell_index.get(target, -1),
			"origen_qr": [origin.x, origin.y], "destino_qr": [target.x, target.y]},
		"efecto": {},
		"resultado": null,
	}
	rules.last_best = saved_best
	rules.last_came_from = saved_came_from
	rules.last_paths = saved_paths
	steps.append(step)
	return step


func end(step: Dictionary, effect: Dictionary) -> void:
	if step.is_empty():
		return
	step.efecto = effect


func finish(winner: String, last_round: int) -> String:
	if finished:
		return ""
	finished = true
	if steps.is_empty():
		return ""
	for step in steps:
		step.resultado = null if winner == "" else (1 if step.faccion == winner else 0)
	header["ganador"] = winner
	header["terminada"] = winner != ""
	var rounds := {}
	for step in steps:
		rounds[int(step.get("global", {}).get("ronda", 0))] = true
	header["rondas_jugadas"] = rounds.size() if not rounds.is_empty() else maxi(1, last_round - int(header.get("ronda_inicial", 1)) + 1)
	header["pasos"] = steps.size()
	DirAccess.make_dir_recursive_absolute(directory)
	if not FileAccess.file_exists(directory.path_join(".gdignore")):
		FileAccess.open(directory.path_join(".gdignore"), FileAccess.WRITE).close()
	var name := "%s_%s_%d.jsonl" % [header.get("reto", "R00"), Time.get_datetime_string_from_system().replace(":", "-"),
		int(header.get("semilla", randi() % 100000))]
	var path := directory.path_join(name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo escribir el dataset en %s" % directory)
		return ""
	file.store_line(JSON.stringify(header))
	for step in steps:
		file.store_line(JSON.stringify(step))
	file.close()
	return path


func _global(faction: String) -> Dictionary:
	var enemy := "REPUBLICAN" if faction == "NATIONALIST" else "NATIONALIST"
	var tutorial = board.tutorial
	var last_round: int = tutorial.end_round() if tutorial != null else board.calendar.size()
	return {
		"ronda": board.round_number,
		"rondas_restantes": maxi(0, last_round - board.round_number),
		"pp_propios": int(rules.points.get(faction, 0)),
		"pp_enemigos": int(rules.points.get(enemy, 0)),
		"ciudades_propias": rules.city_count(faction),
		"ciudades_enemigas": rules.city_count(enemy),
		"carreteras_abiertas": 1 if rules.roads_open() else 0,
		"portugal_en_guerra": 1 if rules.portugal_at_war else 0,
	}


func _static_state() -> Dictionary:
	var state := {"id_terreno": [], "coords_qr": [], "rios_borde": [], "carreteras_borde": [], "produccion_hex": []}
	if full_map:
		state["flags_hex"] = []
	var min_x := 0
	var max_x := 0
	var min_y := 0
	var max_y := 0
	if full_map:
		min_x = cells[0].x
		max_x = cells[0].x
		min_y = cells[0].y
		max_y = cells[0].y
		for cell in cells:
			min_x = mini(min_x, cell.x)
			max_x = maxi(max_x, cell.x)
			min_y = mini(min_y, cell.y)
			max_y = maxi(max_y, cell.y)
	for cell in cells:
		state.id_terreno.append(_terrain_id(cell))
		if full_map:
			var span_x := maxf(1.0, float(max_x - min_x))
			var span_y := maxf(1.0, float(max_y - min_y))
			state.coords_qr.append([snappedf(2.0 * float(cell.x - min_x) / span_x - 1.0, 0.001),
				snappedf(2.0 * float(cell.y - min_y) / span_y - 1.0, 0.001)])
		else:
			var offset := cell - center
			state.coords_qr.append([snappedf(float(offset.x) / RADIUS, 0.001), snappedf(float(offset.y) / RADIUS, 0.001)])
		var rivers := []
		var roads := []
		for direction in Rules.DIRECTIONS:
			rivers.append(1 if rules.has_river(cell, cell + direction) else 0)
			roads.append(1 if rules.has_road(cell, cell + direction) else 0)
		state.rios_borde.append(rivers)
		state.carreteras_borde.append(roads)
		state.produccion_hex.append(int(rules.cities.get(cell, {}).get("production", 0)))
		if full_map:
			var city: Dictionary = rules.cities.get(cell, {})
			state.flags_hex.append([1 if not city.is_empty() else 0, 1 if city.get("port", false) else 0,
				1 if city.get("airfield", false) else 0, 0,
				1 if _has_edge(rivers) else 0, 0, 1 if _has_edge(roads) else 0])
	return state


func _has_edge(edges: Array) -> bool:
	for edge in edges:
		if edge:
			return true
	return false


func _rle(values: Array) -> Array:
	var runs := []
	if values.is_empty():
		return runs
	var current = values[0]
	var count := 1
	for index in range(1, values.size()):
		if values[index] == current:
			count += 1
		else:
			runs.append([current, count])
			current = values[index]
			count = 1
	runs.append([current, count])
	return runs


func _state(faction: String) -> Dictionary:
	if full_map:
		return _state_compact(faction)
	var state := {"bando_hex": [], "flags_hex": [], "meta_hex": [], "zoc_enemiga": [], "suministro_hex": [], "puentes": [], "fichas": []}
	var goal_cells: Array = board.tutorial.marks() if board.tutorial != null else []
	var network: Dictionary = rules.supply_network.get(faction, {})
	for hex in cells.size():
		var cell := cells[hex]
		var stack := _stack(cell)
		for slot in mini(SLOTS, stack.size()):
			var index: int = stack[slot]
			var unit: Dictionary = rules.units[index]
			state.fichas.append({"hex": hex, "hueco": slot, "id": _counter_id(index), "fuerza": rules.effective_strength(index),
				"movimiento": int(unit.get("remaining_movement", 0)), "bando": 1 if unit.faction == faction else -1, "unidad": index,
				"suministro": 1 if unit.get("supplied", true) else 0, "ha_atacado": 1 if unit.get("attacked", false) else 0,
				"reserva": 1 if unit.get("reserve", false) else 0, "herida": 1 if unit.get("damaged", false) else 0})
		state.bando_hex.append(_hex_side(cell, stack, faction))
		var river := false
		var bridge := false
		var road := false
		for direction in Rules.DIRECTIONS.size():
			var neighbor: Vector2i = cell + Rules.DIRECTIONS[direction]
			river = river or rules.has_river(cell, neighbor)
			road = road or rules.has_road(cell, neighbor)
			if rules.has_bridge(cell, neighbor):
				bridge = true
				state.puentes.append([hex, direction])
		var city: Dictionary = rules.cities.get(cell, {})
		state.flags_hex.append([1 if not city.is_empty() else 0, 1 if city.get("port", false) else 0,
			1 if city.get("airfield", false) else 0, 1 if rules.fortifications.has(cell) else 0,
			1 if river else 0, 1 if bridge else 0, 1 if road else 0])
		state.meta_hex.append(1 if cell in goal_cells else 0)
		state.zoc_enemiga.append(1 if rules.tiles.has(cell) and rules.in_enemy_zoc(cell, faction) else 0)
		state.suministro_hex.append(1 if network.has(cell) else 0)
	return state


func _state_compact(faction: String) -> Dictionary:
	var bando: Array = []
	var zoc: Array = []
	var suministro: Array = []
	var meta: Array = []
	var forts: Array = []
	var puentes: Array = []
	var fichas: Array = []
	var goal_cells: Array = board.tutorial.marks() if board.tutorial != null else []
	var network: Dictionary = rules.supply_network.get(faction, {})
	for hex in cells.size():
		var cell := cells[hex]
		var stack := _stack(cell)
		for slot in mini(SLOTS, stack.size()):
			var index: int = stack[slot]
			var unit: Dictionary = rules.units[index]
			fichas.append({"hex": hex, "hueco": slot, "id": _counter_id(index), "fuerza": rules.effective_strength(index),
				"movimiento": int(unit.get("remaining_movement", 0)), "bando": 1 if unit.faction == faction else -1, "unidad": index,
				"suministro": 1 if unit.get("supplied", true) else 0, "ha_atacado": 1 if unit.get("attacked", false) else 0,
				"reserva": 1 if unit.get("reserve", false) else 0, "herida": 1 if unit.get("damaged", false) else 0})
		bando.append(_hex_side(cell, stack, faction))
		zoc.append(1 if rules.tiles.has(cell) and rules.in_enemy_zoc(cell, faction) else 0)
		suministro.append(1 if network.has(cell) else 0)
		meta.append(1 if cell in goal_cells else 0)
		if rules.fortifications.has(cell):
			forts.append(hex)
		for direction in Rules.DIRECTIONS.size():
			if rules.has_bridge(cell, cell + Rules.DIRECTIONS[direction]):
				puentes.append([hex, direction])
	return {
		"bando_hex": _rle(bando),
		"suministro_hex": _rle(suministro),
		"zoc_enemiga": _rle(zoc),
		"meta_hex": _rle(meta),
		"fortificaciones": forts,
		"puentes": puentes,
		"fichas": fichas,
	}


func _legal(faction: String, phase: String) -> Array:
	var options := []
	for index in rules.units.size():
		var unit: Dictionary = rules.units[index]
		if not unit.alive or unit.faction != faction or int(unit.get("embarked_on", -1)) >= 0:
			continue
		var entry := {"unidad": index, "ficha": _counter_id(index), "origen": cell_index.get(unit.position, -1)}
		if phase == "MOVIMIENTO":
			if rules.is_land(index):
				entry["mover"] = _indices(rules.reachable(index).keys())
				entry["marcha"] = _indices(rules.strategic_reachable(index).keys())
			elif rules.is_naval(index):
				entry["navegar"] = _indices(rules.naval_reachable(index).keys())
				entry["travesia"] = _indices(rules.voyage_reachable(index).keys())
			elif rules.is_air(index):
				entry["cambio_base"] = _indices(rules.air_bases(index).keys())
			if rules.is_engineer(index):
				entry["puente"] = _indices(rules.engineer_targets(index).keys())
		elif phase == "COMBATE":
			if rules.is_land(index) or rules.is_naval(index):
				entry["atacar"] = _indices(rules.attack_targets(index))
			if rules.can_bombard(index):
				entry["bombardear"] = _indices(rules.bombard_targets(index).keys())
		var useful := false
		for key in entry:
			if key not in ["unidad", "ficha", "origen"] and not entry[key].is_empty():
				useful = true
		if useful:
			options.append(entry)
	return options


func _indices(targets: Array) -> Array:
	var result := []
	for cell in targets:
		if cell_index.has(cell):
			result.append(cell_index[cell])
	result.sort()
	return result


func _stack(cell: Vector2i) -> Array:
	var stack: Array = []
	for index in rules.occupants.get(cell, []):
		if rules.units[index].alive and int(rules.units[index].get("embarked_on", -1)) < 0:
			stack.append(index)
	stack.sort_custom(func(first, second):
		var first_layer := _layer(first)
		var second_layer := _layer(second)
		if first_layer != second_layer:
			return first_layer < second_layer
		return rules.effective_strength(first) > rules.effective_strength(second))
	return stack


func _layer(index: int) -> int:
	if rules.is_land(index):
		return 0
	return 1 if rules.is_naval(index) else 2


func _terrain_id(cell: Vector2i) -> int:
	if not rules.tiles.has(cell):
		return TERRAIN_IDS.OFF_BOARD
	if rules.portugal.has(cell):
		return TERRAIN_IDS.PORTUGAL
	return TERRAIN_IDS.get(rules.tiles[cell], TERRAIN_IDS.OFF_BOARD)


func _hex_side(cell: Vector2i, stack: Array, faction: String) -> int:
	var owner := ""
	for index in stack:
		if rules.is_neutral(index):
			return 0
		owner = rules.units[index].faction
		break
	if owner == "":
		owner = rules.control.get(cell, rules.territory.get(cell, ""))
	if owner == "":
		return 0
	return 1 if owner == faction else -1


func _counter_id(index: int) -> int:
	var unit: Dictionary = rules.units[index]
	if unit.get("portuguese", false):
		return 12
	if rules.is_air(index):
		if rules.is_air_transport(index):
			return 7
		match Rules.air_role(unit):
			"BOMBER":
				return 6
			"FIGHTER_BOMBER":
				return 14
		return 5
	if rules.is_naval(index):
		match rules.naval_class(index):
			"BATTLESHIP":
				return 8
			"CRUISER":
				return 9
			"SUBMARINE":
				return 15
			"TRANSPORT":
				return 11
		return 10
	match unit.type:
		"GARRISON":
			return 2
		"ENGINEER":
			return 3
		"ARTILLERY":
			return 4
	var source: String = unit.get("source_name", unit.name)
	if unit.get("armored", false) or source.begins_with("Blindad") or source.begins_with("Brigada Blindada"):
		return 1
	return 0
