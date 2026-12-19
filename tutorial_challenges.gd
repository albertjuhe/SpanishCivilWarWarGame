extends "res://tutorial.gd"

const CHALLENGES := "res://data/challenges.json"
const PROGRESS := "user://progreso.cfg"
const SOUTH := ["SEV", "CAD", "ALG", "CDB", "GRA", "CEU", "MEL", "HUV", "JAE", "MAL", "ALM"]

var number := 0
var data: Dictionary = {}
var show_hint := false


func _init(owner, challenge := 0) -> void:
	var all := load_all()
	number = clampi(challenge, 0, all.size() - 1)
	data = all[number]
	super(owner)


static func load_all() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(CHALLENGES)).challenges


static func solved_count() -> int:
	var config := ConfigFile.new()
	config.load(PROGRESS)
	return int(config.get_value("retos", "superados", 0))


static func save_solved(count: int) -> void:
	var config := ConfigFile.new()
	config.load(PROGRESS)
	config.set_value("retos", "superados", maxi(count, int(config.get_value("retos", "superados", 0))))
	config.save(PROGRESS)


func total() -> int:
	return load_all().size()


func has_next() -> bool:
	return number + 1 < total()


func is_challenge() -> bool:
	return true


func display_name() -> String:
	return tr("retos")


func side() -> String:
	return data.get("side", "NATIONALIST")


func enemy() -> String:
	return "REPUBLICAN" if side() == "NATIONALIST" else "NATIONALIST"


func start_round() -> int:
	return int(data.get("start_round", 1))


func end_round() -> int:
	return start_round() + int(data.get("rounds", 1))


func scenario() -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	result.units = data.get("units", [])
	result.reserve = data.get("reserve", [])
	result.recruit_pool = data.get("recruit_pool", {})
	result.fortifications = data.get("fortifications", {})
	result.cities = data.get("cities", SOUTH)
	return result


func owns(id: String) -> bool:
	return board.rules.control.get(city(id), "") == side()


func uses_ai() -> bool:
	return data.get("ai", false)


func ai_focus() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for goal in data.goals:
		if goal.has("city"):
			cells.append(city(goal.city))
	return cells


func ai_level() -> int:
	return int(data.get("level", 1))


func progress_text(round_number: int) -> String:
	var turns := end_round() - start_round()
	return tr("Reto %d de %d · turno %d de %d") % [number + 1, total(), clampi(round_number - start_round() + 1, 1, turns), turns]


func place(value: Variant) -> Vector2i:
	return board.rules.location(value)


func goal_done(goal: Dictionary) -> bool:
	match goal.type:
		"own":
			return owns(goal.city)
		"at":
			return alive(goal.unit) and at(goal.unit) == place(goal.cell)
		"occupy":
			return board.rules.land_stack(place(goal.cell)).any(func(index): return board.rules.units[index].faction == side())
		"eliminate":
			return goal.units.all(func(id): return not alive(id))
		"isolate":
			return alive(goal.unit) and not board.rules.units[unit(goal.unit)].get("supplied", true)
		"income":
			return board.round_number > start_round() and board.rules.last_income.get(side(), 0) >= int(goal.value)
		"hold":
			return board.round_number >= end_round() and owns(goal.city)
	return false


func goal_label(goal: Dictionary) -> String:
	if goal.has("label"):
		return tr(goal.label)
	match goal.type:
		"own":
			var owner: String = data.get("control", {}).get(goal.city, board.rules.cities[city(goal.city)].controller)
			return tr("Conquista [b]%s[/b]") % city_name(goal.city) if owner != side() else tr("Conserva [b]%s[/b]") % city_name(goal.city)
		"at":
			return tr("Lleva [b]%s[/b] a la casilla marcada") % board.rules.units[unit(goal.unit)].name
		"occupy":
			return tr("Ocupa la casilla marcada con cualquier ficha de tierra")
		"eliminate":
			return tr("Elimina %s") % ", ".join(goal.units.map(func(id): return "[b]%s[/b]" % board.rules.units[unit(id)].name))
		"isolate":
			return tr("Deja sin suministro a [b]%s[/b] (se comprueba al empezar el turno enemigo)") % board.rules.units[unit(goal.unit)].name
		"income":
			return tr("Cobra [b]%d PP[/b] o más al empezar el turno siguiente") % int(goal.value)
		"hold":
			var holder: String = data.get("control", {}).get(goal.city, board.rules.cities[city(goal.city)].controller)
			if holder != side():
				return tr("Conquista [b]%s[/b] y consérvala hasta el final") % city_name(goal.city)
			return tr("Conserva [b]%s[/b] tras el turno enemigo") % city_name(goal.city)
	return ""


func goal_cells(goal: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	match goal.type:
		"own", "hold":
			cells.append(city(goal.city))
		"at", "occupy":
			cells.append(place(goal.cell))
		"eliminate":
			for id in goal.units:
				if alive(id):
					cells.append(at(id))
		"isolate":
			if alive(goal.unit):
				cells.append(at(goal.unit))
	return cells


func won() -> bool:
	return data.goals.all(func(goal): return goal_done(goal))


func finished() -> bool:
	if board.phase == "CPU" or board.dice_rolling or board.moving_unit >= 0:
		return false
	return won() or board.round_number >= end_round()


func objectives_done() -> bool:
	return won()


func marks() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for goal in data.goals:
		cells.append_array(goal_cells(goal))
	for cell in data.get("marks", []):
		cells.append(place(cell))
	return cells


func view() -> Array[Vector2i]:
	var cells := marks()
	for other in board.rules.units:
		if other.alive and other.faction == side() and other.get("embarked_on", -1) < 0:
			cells.append(other.position)
	return cells


func cpu_actions(round_number: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	for entry in data.get("cpu", {}).get(str(round_number), []):
		var action: Dictionary = entry.duplicate()
		if action.has("to"):
			action.to = place(action.to)
		if action.has("target"):
			action.target = place(action.target)
		actions.append(action)
	return actions


func challenge_text() -> String:
	var lines := PackedStringArray()
	for goal in data.goals:
		lines.append(("✔ " if goal_done(goal) else "▢ ") + goal_label(goal))
	var turns := end_round() - start_round()
	var text: String = tr(data.text) + "\n\n" + "\n".join(lines) + "\n\n[color=#bfb59a]%s[/color]" \
		% (tr("Tienes 1 turno.") if turns == 1 else tr("Tienes %d turnos.") % turns)
	if show_hint:
		text += "\n\n[color=#f0c419]%s[/color] " % tr("Pista:") + tr(data.hint)
	return text


func ending(success: bool) -> Array[String]:
	if success:
		save_solved(number + 1)
		var next := tr("Pulsa [b]Siguiente reto[/b] para continuar.") if has_next() \
			else tr("¡Has superado los %d retos! Ya estás listo para la campaña completa.") % total()
		return [tr("¡Reto superado!"), tr("[b]%s[/b] conseguido.") % tr(data.title) + "\n\n%s\n\n%s" % [tr(data.get("lesson", "")), next]]
	return [tr("Reto no superado"), tr("Se acabaron los turnos.\n\n[color=#f0c419]Pista:[/color] %s\n\nPulsa [b]Reintentar[/b] para volver a intentarlo.") % tr(data.hint)]


func _build() -> void:
	_step("", func(): return challenge_text(),
		{"free": true, "done": func(): return finished(), "mark": func(): return marks(), "focus": func(): return view(),
			"enter": func(): _prepare()})
	_step("Fin del reto", "", {"free": true, "final": true, "done": func(): return false,
		"enter": func(): board.finish_tutorial(won())})
	steps[0].title = tr("Reto %d · %s") % [number + 1, tr(data.title)]


func _prepare() -> void:
	if data.has("points"):
		board.rules.points[side()] = int(data.points)
	if data.has("enemy_points"):
		board.rules.points[enemy()] = int(data.enemy_points)
	if not data.get("enemy_forts", true):
		board.rules.forts_built[enemy()] = board.rules.FORT_LIMIT
	board.rules.update_supply(enemy())
