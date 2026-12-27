extends RefCounted

const Rules = preload("res://movement.gd")

const LAST_ROUND := 4
const HUELVA_STAND := Vector2i(-7, 26)
const CONVOY_STAND := Vector2i(-6, 32)
const CRUISER_STAND := Vector2i(-4, 32)
const CONVOY_FINAL := Vector2i(-4, 30)
const CRUISER_FINAL := Vector2i(-3, 30)
const JAEN_STAND := Vector2i(1, 24)
const BUILD_ORIGIN := Vector2i(-6, 27)
const BUILD_TARGET := Vector2i(-6, 28)
const BLOW_ORIGIN := Vector2i(-5, 27)
const BOMBARD_TARGET := Vector2i(-4, 26)
const BRIDGE_COLUMN := "TUT_BRIDGE_COL"

var board
var steps: Array[Dictionary] = []
var index := 0
var entry_count := 0
var pressed := false
var strategic_cells: Array[Vector2i] = []


func _init(owner) -> void:
	board = owner
	_build()


func unit(id: String) -> int:
	for other in board.rules.units.size():
		if board.rules.units[other].get("id", "") == id:
			return other
	return -1


func at(id: String) -> Vector2i:
	return board.rules.units[unit(id)].position


func alive(id: String) -> bool:
	return unit(id) >= 0 and board.rules.units[unit(id)].alive


func city(id: String) -> Vector2i:
	return board.rules.city_cells[id]


func owns(id: String) -> bool:
	return board.rules.control.get(city(id), "") == "NATIONALIST"


func objectives_done() -> bool:
	return owns("MAL") and owns("JAE")


func display_name() -> String:
	return tr("Campaña")


func scenario_path() -> String:
	return "res://data/scenario_tutorial.json"


func scenario() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(scenario_path()))


func is_challenge() -> bool:
	return false


func side() -> String:
	return "NATIONALIST"


func start_round() -> int:
	return 1


func progress_text(round_number: int) -> String:
	return tr("Tutorial de %s · paso %d de %d · turno %d") % [display_name(), mini(index + 1, steps.size() - 1), steps.size() - 1, round_number]


func forced_roll() -> int:
	return int(current().get("roll", 0))


func step_text() -> String:
	var text: Variant = current().get("text", "")
	return text.call() if text is Callable else tr(text)


func city_name(id: String) -> String:
	return board.rules.cities[city(id)].name


func income_text(faction: String) -> String:
	var parts := PackedStringArray()
	for cell in board.rules.turn_start_control:
		if board.rules.turn_start_control[cell] == faction and board.rules.is_supplied_cell(cell, faction):
			parts.append("%s %d" % [board.rules.cities[cell].name, int(board.rules.cities[cell].production)])
	return " + ".join(parts) if not parts.is_empty() else tr("ninguna ciudad")


func ending(success: bool) -> Array[String]:
	if success:
		return [tr("¡Tutorial completado!"), tr("Has conquistado [b]Málaga[/b] y [b]Jaén[/b]. Ya sabes mover, atacar, usar la aviación y la flota, " +
			"desembarcar, manejar los puentes y fortificar con PP.\n\nEn la partida completa hay 17 turnos, toda España y un rival que piensa. " +
			"Si nadie logra la victoria total, gana quien sume más [b]puntos de victoria[/b]: la producción de sus ciudades (Madrid y Barcelona valen 4). ¡Suerte!")]
	var missing := PackedStringArray()
	for pair in [["MAL", "Málaga"], ["JAE", "Jaén"]]:
		if not owns(pair[0]):
			missing.append(pair[1])
	return [tr("Fin del tutorial"), (tr("Se acabaron los 4 turnos sin tomar [b]%s[/b]. No pasa nada: lo importante es que ya conoces todas las acciones.\n\n") \
		% tr(" y ").join(missing)) + tr("Puedes repetir el tutorial desde el menú, probar los de economía y combate o empezar una partida completa.")]


func current() -> Dictionary:
	return steps[index] if index < steps.size() else {}


func is_last() -> bool:
	return index >= steps.size() - 1


func update() -> bool:
	var changed := false
	while index < steps.size() - 1 and _complete(steps[index]):
		index += 1
		_enter()
		changed = true
	return changed


func press_next() -> void:
	pressed = true


func start() -> void:
	index = 0
	_enter()


func _enter() -> void:
	pressed = false
	var step := current()
	entry_count = board.tutorial_events.get(step.get("event", ""), 0)
	if step.has("select") and board.selected >= 0 and not step.select.any(func(id): return unit(id) == board.selected):
		board._select(-1)
	if step.has("enter"):
		step.enter.call()


func _complete(step: Dictionary) -> bool:
	if step.has("skip") and step.skip.call():
		return true
	if step.has("event") and board.tutorial_events.get(step.event, 0) <= entry_count:
		return false
	if step.has("done") and not step.done.call():
		return false
	if step.get("next", false) and not pressed:
		return false
	return true


func selectable_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for id in current().get("select", []):
		if alive(id):
			cells.append(at(id))
	return cells


func action_cells() -> Array[Vector2i]:
	var step := current()
	var cells: Array[Vector2i] = []
	if step.has("cells"):
		cells.assign(step.cells.call())
	return cells


func highlight() -> Array[Vector2i]:
	var cells := action_cells()
	for cell in selectable_cells():
		if cell not in cells:
			cells.append(cell)
	if current().has("mark"):
		for cell in current().mark.call():
			if cell not in cells:
				cells.append(cell)
	return cells


func focus() -> Array[Vector2i]:
	var step := current()
	if step.has("focus"):
		var cells: Array[Vector2i] = []
		cells.assign(step.focus.call())
		return cells
	return highlight()


func is_free() -> bool:
	return current().get("free", false)


func allows_end_turn() -> bool:
	return current().get("end_turn", false) or is_free()


func click_hint(cell: Vector2i) -> String:
	if is_free():
		return ""
	var step := current()
	if cell in selectable_cells():
		return ""
	if cell in action_cells():
		var required: String = step.get("unit", "")
		if required.is_empty() or board.selected == unit(required):
			return ""
		return tr("Primero selecciona %s (toca su casilla, varias veces si hay una pila).") % board.rules.units[unit(required)].name
	if step.get("next", false):
		return tr("Lee el panel del tutorial y pulsa «Siguiente».")
	return tr("En este paso toca solo las casillas marcadas con el anillo blanco.")


func ai_focus() -> Array[Vector2i]:
	return []


func uses_ai() -> bool:
	return false


func ai_level() -> int:
	return 1


func cpu_actions(round_number: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if not alive("TUT_R_JAE"):
		return actions
	match round_number:
		1:
			actions.append({"move": "TUT_R_JAE", "to": JAEN_STAND})
		2:
			actions.append({"attack": "TUT_R_JAE", "target": city("CDB")})
		_:
			actions.append({"move": "TUT_R_JAE", "to": city("JAE")})
	return actions


func spawn_bridge_units() -> void:
	for entry in [["TUT_BRIDGE_COL", city("SEV")], ["TUT_ENG1", BUILD_ORIGIN], ["TUT_ENG2", BLOW_ORIGIN], ["TUT_ART", city("SEV")]]:
		var index: int = unit(entry[0])
		if index >= 0 and not board.rules.units[index].alive:
			board.rules.deploy(index, entry[1])
	board.queue_redraw()


func special_cells_for(mode: String, cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if board.special_mode == mode:
		cells.append(cell)
	return cells


func strategic_target() -> Array[Vector2i]:
	return strategic_cells


func _find_strategic_target() -> void:
	strategic_cells.clear()
	if not alive("TUT_AFR1"):
		return
	var cells: Array[Vector2i] = []
	var best := Vector2i(-999, -999)
	var options: Dictionary = board.rules.strategic_reachable(unit("TUT_AFR1"))
	var normal: Dictionary = board.rules.reachable(unit("TUT_AFR1"))
	for cell in options:
		if board.rules.cities.has(cell) or board.rules.in_enemy_zoc(cell, "NATIONALIST") or normal.has(cell):
			continue
		var distance: int = Rules.distance(cell, city("CDB"))
		if distance >= 1 and (best.x == -999 or distance < Rules.distance(best, city("CDB"))):
			best = cell
	if best.x != -999:
		cells.append(best)
	strategic_cells = cells


func _step(title: String, text: Variant, options := {}) -> void:
	var step := options.duplicate()
	step.title = title
	step.text = text
	steps.append(step)


func _build() -> void:
	_step("Bienvenido al tutorial",
		"Vas a jugar con el bando [b]Nacional[/b] una campaña corta en Andalucía, en el verano de 1936.\n\n" +
		"[b]Objetivo:[/b] conquistar [b]Málaga[/b] y [b]Jaén[/b] antes de que termine el turno 4.\n\n" +
		"Por el camino moverás tropas, combatirás, usarás la aviación, la flota y el puente aéreo, tenderás, volarás y bombardearás puentes, " +
		"y fortificarás con PP. " +
		"El rival solo actuará cuando el tutorial lo indique.",
		{"next": true, "focus": func(): return [city("SEV"), city("MAL"), city("JAE"), city("CEU")],
			"mark": func(): return [city("MAL"), city("JAE")]})
	_step("El tablero",
		"Cada hexágono es una casilla. El borde de las fichas indica el bando: [color=#f0c419]amarillo[/color] Nacional (tú) y " +
		"[color=#d8485f]rojo[/color] República. El punto de cada ciudad muestra quién la controla.\n\n" +
		"Las líneas azules son ríos; las tablas marrones sobre ellos, puentes; y las líneas marrones, carreteras (se abren en el turno 4).\n\n" +
		"Amplía con la rueda, con [b]+/−[/b] o pellizcando, y arrastra el mapa para moverte.",
		{"next": true, "focus": func(): return [city("SEV"), city("MAL"), city("CDB")]})
	_step("Las fichas",
		"Esta es la [b]Columna de Sevilla[/b]. El cuadro con aspa es infantería.\n\n" +
		"[b]4-4[/b]: el primer número es la [b]fuerza[/b] de combate y el segundo, los [b]puntos de movimiento[/b] (PM).\n\n" +
		"El botón [b]Fichas[/b] de arriba explica todos los símbolos.",
		{"next": true, "mark": func(): return [at("TUT_SEV")]})
	_step("Las fases del turno",
		"Cada turno tiene tres fases: [b]Refuerzos[/b] (llegan tropas y se fortifica), [b]Movimiento[/b] y [b]Combate[/b]. " +
		"En el primer turno todavía no se puede gastar PP.\n\n[b]Haz esto:[/b] pulsa [b]Ir a movimiento[/b], abajo a la derecha.",
		{"end_turn": true, "done": func(): return board.phase == "MOVE", "focus": func(): return [at("TUT_SEV"), city("HUV")]})
	_step("Mover una ficha",
		"Toca la [b]Columna de Sevilla[/b]. Las casillas verdes son las que alcanza con sus 4 PM: cada casilla cuesta 1 PM y la montaña, 2.\n\n" +
		"[b]Haz esto:[/b] muévela a la casilla marcada junto a Huelva.",
		{"select": ["TUT_SEV"], "unit": "TUT_SEV", "cells": func(): return [HUELVA_STAND],
			"done": func(): return at("TUT_SEV") == HUELVA_STAND})
	_step("Zona de control",
		"Las 6 casillas que rodean a una unidad enemiga son su [b]zona de control[/b] (ZOC). Al entrar en ella una ficha se detiene: " +
		"por eso algunas casillas salían en naranja. Un río sin puente corta la ZOC: el enemigo de la otra orilla no te detiene.\n\nTu columna está ahora pegada a las [b]Milicias de Huelva[/b] y podrá atacarlas en la fase de combate.",
		{"next": true, "mark": func(): return [city("HUV")]})
	_step("Puente aéreo",
		"En los turnos 1 y 2 los Nacionales pueden llevar en avión hasta 2 ejércitos de Ceuta a Sevilla o Cádiz.\n\n" +
		"[b]Haz esto:[/b] toca Ceuta para seleccionar el [b]Ejército de África I[/b]. En una pila, cada toque elige la ficha siguiente. " +
		"Después toca [b]Sevilla[/b], marcada en morado.",
		{"select": ["TUT_AFR1"], "unit": "TUT_AFR1", "cells": func(): return [city("SEV")], "event": "airlift",
			"focus": func(): return [city("CEU"), city("SEV")]})
	_step("Aviación: cambiar de base",
		"La [b]Escuadrilla de Tablada[/b] está en Cádiz. Al seleccionarla verás su [b]alcance[/b] (6 casillas, con borde discontinuo): " +
		"apoya sola los combates que haya dentro de esa zona. En la fase de Combate también puede bombardear directamente a un enemigo " +
		"dentro de su alcance (dado 2/4/5), con riesgo de ser derribada según el factor aire-superficie de las rallitas.\n\n" +
		"En la fase de Movimiento puede cambiar de base una vez por turno " +
		"a una ciudad propia con aeródromo o de 2 PP o más, dentro de su radio de traslado " +
		"(una vez y media su alcance).\n\n[b]Haz esto:[/b] tócala y llévala a [b]Sevilla[/b].",
		{"select": ["TUT_AIR"], "unit": "TUT_AIR", "cells": func(): return [city("SEV")],
			"done": func(): return at("TUT_AIR") == city("SEV")})
	_step("Embarcar",
		"La [b]Flotilla del Estrecho[/b] está en Ceuta y puede llevar 2 ejércitos. Para embarcar, la ficha tiene que estar en el puerto " +
		"con el barco y no haberse movido.\n\n[b]Haz esto:[/b] toca Ceuta hasta seleccionar el [b]Ejército de África II[/b] y pulsa " +
		"[b]Embarcar[/b], abajo. Repite con el [b]África III[/b].",
		{"select": ["TUT_AFR2", "TUT_AFR3"], "focus": func(): return [city("CEU")],
			"done": func(): return board.rules.units[unit("TUT_FLEET")].cargo.size() >= 2})
	_step("Navegar",
		"Cada barco tiene un [b]factor de movimiento[/b]: el segundo número de su ficha. La [b]Flotilla del Estrecho[/b] " +
		"es [b]1-3[/b], así que navega hasta 3 casillas por turno.\n\nLas casillas azules son las alcanzables. " +
		"Un barco se detiene al llegar junto a una flota enemiga y, si lleva tropas, puede ser interceptado.\n\n" +
		"En la campaña, un barco que empieza lejos de flotas enemigas también puede hacer una [b]travesía[/b] de hasta 4 veces su " +
		"factor (casillas amarillas), sin pasar junto al enemigo. Ese turno no combate y solo desembarca en un puerto propio.\n\n" +
		"Este turno acércate a la casilla marcada; el próximo llegarás frente a [b]Málaga[/b].\n\n" +
		"[b]Haz esto:[/b] selecciona la flotilla en Ceuta y llévala a la casilla marcada.",
		{"select": ["TUT_FLEET"], "unit": "TUT_FLEET", "cells": func(): return [CONVOY_STAND],
			"done": func(): return at("TUT_FLEET") == CONVOY_STAND, "focus": func(): return [city("CEU"), city("MAL")]})
	_step("Flota de guerra",
		"El [b]Crucero Almirante Cervera[/b] es [b]3-4[/b]: navega hasta 4 casillas por turno. Está en Algeciras y frente a Málaga " +
		"esperan los [b]Destructores republicanos[/b]. En la casilla marcada tienes ya al destructor de escolta [b]Huesca[/b] (2-4).\n\n" +
		"Los barcos apilados en la misma casilla combinan su fuerza: 3 + 2 = 5 contra 2.\n\n" +
		"[b]Haz esto:[/b] lleva el crucero a la casilla marcada para atacar juntos en la fase de combate.",
		{"select": ["TUT_CRUISER"], "unit": "TUT_CRUISER", "cells": func(): return [CRUISER_STAND],
			"done": func(): return at("TUT_CRUISER") == CRUISER_STAND, "mark": func(): return [at("TUT_R_FLEET")]})
	_step("A la fase de combate",
		"Ya has movido todo lo necesario.\n\n[b]Haz esto:[/b] pulsa [b]Ir a combate[/b].",
		{"end_turn": true, "done": func(): return board.phase == "COMBAT", "focus": func(): return [at("TUT_SEV"), city("MAL")]})
	_step("Atacar",
		"Toca la [b]Columna de Sevilla[/b]: los enemigos que puede atacar se marcan en rojo, con una etiqueta que muestra la " +
		"[b]proporción[/b] (tu fuerza contra la suya, ya ajustada por el terreno) y el [b]apoyo aéreo[/b]. Tu escuadrilla está " +
		"en alcance y suma +2.\n\nLa ciudad, la montaña, el río y la fortificación bajan la proporción una columna.\n\n" +
		"[b]Haz esto:[/b] ataca [b]Huelva[/b].",
		{"select": ["TUT_SEV"], "unit": "TUT_SEV", "cells": func(): return [city("HUV")], "event": "attack"})
	_step("El dado y la tabla",
		"Se tira el [b]dado NAC[/b] (caras 2, 3, 3, 4, 4 y 5: no hay ni 1 ni 6) y se cruza con la columna de la proporción.\n\n" +
		"[b]DE[/b]: el defensor es eliminado · [b]DR[/b]: retrocede 2 casillas · [b]EX[/b]: intercambio · [b]NE[/b]: sin efecto · " +
		"[b]AR[/b]/[b]AE[/b]: el atacante retrocede o es eliminado.\n\nCon una proporción tan buena como esta, siempre ganas.",
		{"next": true, "focus": func(): return [city("HUV")]})
	_step("Avanzar tras el combate",
		"El hexágono ha quedado libre y se marca en verde. Si avanzas, ocupas la ciudad y pasa a ser tuya.\n\n" +
		"[b]Haz esto:[/b] toca [b]Huelva[/b] para avanzar.",
		{"skip": func(): return board.rules.pending_advance.is_empty(), "cells": func(): return [city("HUV")],
			"done": func(): return board.rules.pending_advance.is_empty()})
	_step("Combate naval",
		"Los barcos luchan entre sí con la misma tabla. Con DR o AR, el que pierde vuelve a su puerto más cercano. " +
		"El crucero y su escolta suman 5 contra 2: columna [b]2:1[/b]. El dado está preparado: saldrá un [b]2[/b] (DE), " +
		"así que los destructores republicanos serán eliminados y el mar quedará libre.\n\n" +
		"[b]Haz esto:[/b] toca la pila del crucero y ataca a los [b]Destructores republicanos[/b].",
		{"select": ["TUT_CRUISER", "TUT_ESCORT"], "cells": func(): return [at("TUT_R_FLEET")], "event": "naval_attack", "roll": 2,
			"skip": func(): return not alive("TUT_R_FLEET") or not alive("TUT_CRUISER") \
				or Rules.distance(at("TUT_CRUISER"), at("TUT_R_FLEET")) != 1})
	_step("Reserva aérea",
		"En la fase de combate puedes seleccionar un avión y pulsar [b]Reservar avión[/b]: no apoyará tus ataques, " +
		"pero se guarda para defenderte cuando te ataquen. Es útil cuando esperas un contraataque.",
		{"next": true, "mark": func(): return [at("TUT_AIR")]})
	_step("Terminar el turno",
		"[b]Haz esto:[/b] pulsa [b]Terminar turno[/b]. Después juega el rival: sus movimientos se animan y las flechas " +
		"se quedan dibujadas hasta tu fase de movimiento.",
		{"end_turn": true, "done": func(): return board.phase == "CPU" or board.round_number >= 2})
	_step("Turno del rival",
		"La [b]Columna de Jaén[/b] republicana se ha acercado a Córdoba. Te atacará en su próximo turno.\n\n" +
		"Empieza tu segundo turno. Has cobrado [b]puntos de producción[/b] (PP) por tus ciudades abastecidas: los ves arriba.",
		{"next": true, "done": func(): return board.phase == "REINFORCE" and board.round_number == 2,
			"mark": func(): return [at("TUT_R_JAE"), city("CDB")] if alive("TUT_R_JAE") else [city("CDB")]})
	_step("Fortificar",
		"Desde el turno 2 los PP sirven solo para [b]fortificar[/b]: cuesta 3 PP y baja una columna a quien ataque esa casilla. " +
		"Necesita una ficha propia en la casilla y hay un máximo de 2 por bando.\n\n" +
		"Ya está elegida [b]Fortificación · 3 PP[/b] en el desplegable.\n\n[b]Haz esto:[/b] toca [b]Córdoba[/b], donde está tu guarnición.",
		{"cells": func(): return [city("CDB")], "event": "fort", "enter": func(): board.choose_recruit(0)})
	_step("A la fase de movimiento",
		"[b]Haz esto:[/b] pulsa [b]Ir a movimiento[/b].",
		{"end_turn": true, "done": func(): return board.phase == "MOVE"})
	_step("Navegar hasta Málaga",
		"La flotilla lleva dos ejércitos a bordo y vuelve a tener sus 3 PM: desde la casilla donde está alcanza la marcada frente a [b]Málaga[/b].\n\n" +
		"[b]Haz esto:[/b] selecciona la flotilla y llévala a la casilla marcada.",
		{"select": ["TUT_FLEET"], "unit": "TUT_FLEET", "cells": func(): return [CONVOY_FINAL],
			"done": func(): return at("TUT_FLEET") == CONVOY_FINAL,
			"skip": func(): return not alive("TUT_FLEET") or board.rules.units[unit("TUT_FLEET")].cargo.is_empty()})
	_step("Crucero a Málaga",
		"El [b]Crucero Almirante Cervera[/b] también vuelve a tener sus 4 PM. Si lo acercas a Málaga, sus 3 puntos de fuerza " +
		"se sumarán como [b]bombardeo costero[/b] al desembarco.\n\n" +
		"[b]Haz esto:[/b] selecciona el crucero y llévalo a la casilla marcada junto a Málaga.",
		{"select": ["TUT_CRUISER"], "unit": "TUT_CRUISER", "cells": func(): return [CRUISER_FINAL],
			"done": func(): return at("TUT_CRUISER") == CRUISER_FINAL, "mark": func(): return [city("MAL")],
			"skip": func(): return not alive("TUT_CRUISER")})
	_step("Marcha estratégica",
		"Un ejército que empieza lejos del enemigo puede hacer [b]marcha estratégica[/b]: hasta 7 casillas (las amarillas), " +
		"pero esa ficha no podrá atacar este turno ni entrar en ciudades enemigas.\n\n[b]Haz esto:[/b] selecciona el [b]Ejército de África I[/b] en Sevilla " +
		"y llévalo a la casilla marcada junto a Córdoba.",
		{"select": ["TUT_AFR1"], "unit": "TUT_AFR1", "cells": func(): return strategic_target(), "event": "strategic",
			"skip": func(): return strategic_cells.is_empty(), "enter": func(): _find_strategic_target(),
			"focus": func(): return [at("TUT_AFR1"), city("CDB")]})
	_step("Ríos y puentes",
		"Mira Sevilla: el [b]Guadalquivir[/b] (línea azul) la rodea por el sur y el este, y lo cruzan dos [b]puentes[/b] (las tablas marrones).\n\n" +
		"Un río [b]solo se cruza por un puente[/b]: al mover, al retroceder y al avanzar tras un combate. Se puede atacar a través de " +
		"cualquier río (−1 columna), pero sin puente el vencedor no puede avanzar.\n\n" +
		"Han llegado tres fichas para practicar: dos de [b]ingenieros[/b] (pictograma de puente) y una de [b]artillería[/b] (tres puntos).",
		{"next": true, "enter": func(): spawn_bridge_units(),
			"mark": func(): return [city("SEV"), BUILD_ORIGIN, BLOW_ORIGIN, BOMBARD_TARGET],
			"focus": func(): return [city("SEV"), BUILD_ORIGIN, BUILD_TARGET, BOMBARD_TARGET]})
	_step("Un río sin puente",
		"Los [b]Ingenieros de Sevilla[/b] están a la orilla del río, al suroeste de la ciudad. Enfrente no hay puente: " +
		"si los seleccionas verás que la casilla del otro lado no sale en verde, aunque esté al lado.\n\n" +
		"[b]Haz esto:[/b] toca a los ingenieros.",
		{"select": ["TUT_ENG1"], "unit": "TUT_ENG1", "done": func(): return board.selected == unit("TUT_ENG1"),
			"skip": func(): return not alive("TUT_ENG1"), "mark": func(): return [BUILD_TARGET],
			"focus": func(): return [BUILD_ORIGIN, BUILD_TARGET]})
	_step("Tender un puente",
		"Los ingenieros pueden [b]tender un puente[/b] hacia una casilla vecina al otro lado del río, o [b]volar[/b] uno que ya exista. " +
		"Gastan así todo su turno: ni se mueven ni atacan.\n\n" +
		"[b]Haz esto:[/b] con los ingenieros seleccionados, pulsa [b]Puentes[/b] (abajo) y toca la casilla naranja marcada al otro lado del río.",
		{"select": ["TUT_ENG1"], "unit": "TUT_ENG1", "cells": func(): return special_cells_for("ENGINEER", BUILD_TARGET),
			"mark": func(): return [BUILD_TARGET], "event": "engineer", "skip": func(): return not alive("TUT_ENG1"),
			"focus": func(): return [BUILD_ORIGIN, BUILD_TARGET]})
	_step("Cruzar el puente nuevo",
		"El puente nuevo ya está dibujado y sirve desde este mismo momento, para ti y para el enemigo.\n\n" +
		"[b]Haz esto:[/b] selecciona en Sevilla la [b]Columna de Refuerzo[/b] y llévala a la otra orilla por el puente nuevo.",
		{"select": [BRIDGE_COLUMN], "unit": BRIDGE_COLUMN, "cells": func(): return [BUILD_TARGET],
			"done": func(): return at(BRIDGE_COLUMN) == BUILD_TARGET, "skip": func(): return not alive(BRIDGE_COLUMN),
			"focus": func(): return [city("SEV"), BUILD_ORIGIN, BUILD_TARGET]})
	_step("Volar un puente",
		"Volar un puente cierra el paso: es la mejor defensa detrás de un río. Un puente volado se marca con una [b]cruz roja[/b] " +
		"y otros ingenieros pueden volver a tenderlo.\n\n" +
		"[b]Haz esto:[/b] selecciona los [b]Zapadores de la Legión[/b], al sur de Sevilla, pulsa [b]Puentes[/b] y toca Sevilla para volar " +
		"el puente que las une. Ya tienes el puente nuevo para cruzar.",
		{"select": ["TUT_ENG2"], "unit": "TUT_ENG2", "cells": func(): return special_cells_for("ENGINEER", city("SEV")),
			"mark": func(): return [city("SEV"), BLOW_ORIGIN], "event": "engineer", "skip": func(): return not alive("TUT_ENG2"),
			"focus": func(): return [city("SEV"), BLOW_ORIGIN]})
	_step("Ir a combate",
		"[b]Haz esto:[/b] pulsa [b]Ir a combate[/b].",
		{"end_turn": true, "done": func(): return board.phase == "COMBAT", "focus": func(): return [city("SEV"), city("CDB")]})
	_step("Desembarco anfibio",
		"La flotilla lleva dos ejércitos frente a Málaga. Un barco con tropas puede atacar la costa de al lado: es un " +
		"[b]desembarco anfibio[/b] (−1 columna). Los barcos junto a la casilla atacada suman su fuerza: es el [b]bombardeo costero[/b]. " +
		"Tu escuadrilla de Sevilla está en alcance y también apoya.\n\n" +
		"[b]Haz esto:[/b] toca la flotilla y ataca [b]Málaga[/b].",
		{"select": ["TUT_FLEET"], "unit": "TUT_FLEET", "cells": func(): return [city("MAL")], "event": "assault",
			"skip": func(): return not alive("TUT_FLEET") or board.rules.units[unit("TUT_FLEET")].cargo.is_empty() \
				or Rules.distance(at("TUT_FLEET"), city("MAL")) != 1})
	_step("Bombardear un puente",
		"Si el enemigo controla la otra orilla, no puedes mandar ingenieros. La [b]artillería[/b] (y también acorazados, cruceros y " +
		"bombarderos) destruye puentes a distancia: en la fase de combate dispara a 2 casillas o menos y acierta con [b]2, 4 o 5[/b].\n\n" +
		"[b]Haz esto:[/b] selecciona la [b]Artillería de Sevilla[/b], pulsa [b]Bombardear[/b] y toca la casilla marcada al este, " +
		"al otro lado del puente. El dado está preparado: saldrá un 2.",
		{"select": ["TUT_ART"], "unit": "TUT_ART", "cells": func(): return special_cells_for("BOMBARD", BOMBARD_TARGET),
			"mark": func(): return [BOMBARD_TARGET], "event": "bombard", "roll": 2, "skip": func(): return not alive("TUT_ART"),
			"focus": func(): return [city("SEV"), BOMBARD_TARGET]})
	_step("Puentes: resumen",
		"Ya sabes todo sobre los puentes:\n\n" +
		"· Los ríos solo se cruzan por puentes (mover, retroceder y avanzar).\n" +
		"· Atacar a través de un río baja una columna; sin puente, el vencedor no avanza.\n" +
		"· Los ingenieros tienden o vuelan un puente por turno en la fase de movimiento.\n" +
		"· La artillería, los buques grandes y los bombarderos los destruyen a distancia en la fase de combate.\n\n" +
		"El tutorial de [b]combate[/b] tiene una lección que compara un ataque con puente y otro sin él.",
		{"next": true, "focus": func(): return [city("SEV"), BUILD_TARGET, BOMBARD_TARGET]})
	_step("Esperar el ataque",
		"Esta vez no hace falta atacar: deja que la República choque contra tu fortificación.\n\n" +
		"[b]Haz esto:[/b] pulsa [b]Terminar turno[/b].",
		{"end_turn": true, "done": func(): return board.phase == "CPU" or board.round_number >= 3,
			"focus": func(): return [city("CDB")]})
	_step("La defensa",
		"La Columna de Jaén ha atacado Córdoba. La ciudad (−1 columna), la fortificación (−1) y tu escuadrilla defendiendo (+2) " +
		"han dejado su ataque en la peor columna. Mira el resultado en la etiqueta del ataque.\n\n" +
		"Además han llegado [b]Milicias de Jaén[/b] (1-3) para defender la ciudad.\n\n" +
		"Tus aviones defienden en cada combate dentro de su alcance, salvo que ya hayan actuado en su turno.",
		{"next": true, "done": func(): return board.phase == "REINFORCE" and board.round_number == 3,
			"focus": func(): return [city("CDB"), city("JAE")]})
	_step("Suministro",
		"Tus unidades necesitan una ruta por tierra propia, sin enemigos ni zonas de control, hasta una ciudad de 2 PP o un puerto propio. " +
		"Si quedan aisladas llevan una esquina naranja [b]½[/b]: combaten con la mitad de fuerza y sus ciudades no producen.\n\n" +
		"Cortar los caminos del enemigo es tan útil como atacarlo.",
		{"next": true})
	_step("Ahora juegas tú",
		"Ya conoces todo lo esencial. [b]Objetivo:[/b] conquista [b]Jaén[/b] (y Málaga, si no cayó) antes de que termine el turno 4.\n\n" +
		"Pistas: lleva el [b]África I[/b] junto a Jaén. Jaén es una ciudad (−1 columna) y tu escuadrilla no llega tan lejos, así que " +
		"el África I solo atacaría a 3:1, con riesgo. Si llevas también la [b]Guarnición de Córdoba[/b] a la misma casilla, " +
		"las fichas apiladas atacan juntas (hasta 3) y la proporción sube a 5:1: ganas seguro. La etiqueta del objetivo te lo confirma. " +
		"Tras ganar, avanza para ocupar la ciudad.\n\n" +
		"Cuidado con el río al norte de Jaén: ataca desde el oeste o el sur, sin río por medio, o aunque ganes no podrás entrar.\n\n" +
		"En el turno 4 se abren las carreteras: +2 PM siguiendo la vía.",
		{"free": true, "done": func(): return (objectives_done() and board.phase != "CPU") or board.round_number > LAST_ROUND,
			"mark": func(): return [city("JAE")] if owns("MAL") else [city("JAE"), city("MAL")],
			"focus": func(): return [city("CDB"), city("JAE")]})
	_step("Fin del tutorial", "", {"free": true, "final": true, "done": func(): return false,
		"enter": func(): board.finish_tutorial(objectives_done())})
