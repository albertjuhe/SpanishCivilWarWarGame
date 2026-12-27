extends "res://tutorial.gd"

const START_INCOME := 8
const REPUBLIC_START_INCOME := 5
const WEST_CUT := Vector2i(2, 24)
const EAST_CUT := Vector2i(4, 24)
const ANTEQUERA_STAND := Vector2i(-5, 28)


func display_name() -> String:
	return tr("economía")


func scenario_path() -> String:
	return "res://data/scenario_tutorial_economy.json"


func points(faction := "NATIONALIST") -> int:
	return board.rules.points.get(faction, 0)


func income(faction := "NATIONALIST") -> int:
	return board.rules.last_income.get(faction, 0)


func objectives_done() -> bool:
	return owns("HUV") and owns("JAE") and income() > START_INCOME


func cpu_actions(round_number: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if round_number == 1 and alive("ECO_R_MAL") and alive("ECO_ANT"):
		actions.append({"attack": "ECO_R_MAL", "target": at("ECO_ANT"), "roll": 2})
	return actions


func own_cities() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in board.rules.cities:
		if board.rules.control.get(cell, "") == "NATIONALIST":
			cells.append(cell)
	return cells


func ending(success: bool) -> Array[String]:
	var summary := tr("Empezaste cobrando [b]%d PP[/b] por turno y ahora cobras [b]%d[/b]; la República ha pasado de %d a [b]%d[/b].") \
		% [START_INCOME, income(), REPUBLIC_START_INCOME, income("REPUBLICAN")]
	var lessons := "\n\n" + tr("Recuerda: cobras por las ciudades que tenías al empezar el turno y que están abastecidas, los PP se acumulan, " + \
		"y cortar el suministro enemigo le quita producción y fuerza. Desde el menú puedes probar el tutorial de combate o jugar la campaña.")
	if success:
		return [tr("¡Tutorial de economía completado!"), summary + lessons]
	return [tr("Fin del tutorial de economía"), summary + lessons]


func _build() -> void:
	_step("Tutorial de economía",
		"Los [b]puntos de producción[/b] (PP) son el dinero de la guerra: con ellos fortificas posiciones.\n\n" +
		"En este tutorial solo cuentan las ciudades de Andalucía y el Estrecho. Juegas con el bando [b]Nacional[/b].\n\n" +
		"[b]Objetivo:[/b] en 2 turnos, cobrar más PP que ahora y dejar a la República con menos.",
		{"next": true, "focus": func(): return [city("HUV"), city("SEV"), city("JAE"), city("MAL")]})
	_step("El marcador de PP",
		func(): return tr("Arriba, en la barra de estado, ves [b]PP %d[/b]. Al empezar cada turno cobras la producción de tus ciudades:\n\n" +
			"[b]%s = %d PP[/b]\n\nEl número de cada ciudad es su producción: Sevilla 3, Cádiz 2, Algeciras 0…") \
			% [points(), income_text("NATIONALIST"), income()],
		{"next": true, "mark": func(): return own_cities(), "focus": func(): return own_cities()})
	_step("Consulta una ciudad",
		"Tocar cualquier ciudad muestra su producción y su dueño en la barra inferior.\n\n" +
		"[b]Haz esto:[/b] toca [b]Huelva[/b], la ciudad republicana marcada.",
		{"cells": func(): return [city("HUV")], "done": func(): return board.message.begins_with(city_name("HUV")),
			"focus": func(): return [city("HUV"), city("SEV")]})
	_step("Quién cobra",
		"Huelva da [b]1 PP[/b] y está vacía. Para cobrar una ciudad se necesitan dos cosas:\n\n" +
		"1. Tenerla [b]al empezar el turno[/b].\n2. Que esté [b]abastecida[/b]: unida por territorio propio, sin enemigos ni zonas de control, " +
		"a una ciudad de 2 PP o más o a un puerto propio.\n\nEn el turno 1 aún no se gasta nada: los PP se guardan y se acumulan.",
		{"next": true, "mark": func(): return [city("HUV")]})
	_step("A la fase de movimiento",
		"[b]Haz esto:[/b] pulsa [b]Ir a movimiento[/b].",
		{"end_turn": true, "done": func(): return board.phase == "MOVE"})
	_step("Conquistar producción",
		"Una ciudad enemiga vacía se toma solo con entrar, pero la ficha se detiene en ella: no se puede tomar de paso ni con marcha estratégica.\n\n[b]Haz esto:[/b] selecciona la [b]Columna de Sevilla[/b] " +
		"y llévala a [b]Huelva[/b].",
		{"select": ["ECO_SEV"], "unit": "ECO_SEV", "cells": func(): return [city("HUV")],
			"done": func(): return at("ECO_SEV") == city("HUV"), "focus": func(): return [city("SEV"), city("HUV")]})
	_step("Una ciudad recién tomada",
		"Huelva ya es tuya, pero [b]este turno no la cobra nadie[/b]: tú no la tenías al empezar el turno y la República ya no la tiene abastecida.\n\n" +
		"Desde el turno que viene te dará 1 PP. Tampoco puedes fortificar en una ciudad el mismo turno en que se toma.",
		{"next": true, "mark": func(): return [city("HUV")]})
	_step("Cortar el suministro (1)",
		"[b]Jaén[/b] es republicana. Su guarnición se abastece por los caminos que la unen al resto de la República. " +
		"Las casillas en la zona de control de tus fichas no sirven de camino al enemigo.\n\n" +
		"[b]Haz esto:[/b] lleva la [b]Columna de Córdoba[/b] a la casilla marcada al oeste de Jaén.",
		{"select": ["ECO_CDB"], "unit": "ECO_CDB", "cells": func(): return [WEST_CUT],
			"done": func(): return at("ECO_CDB") == WEST_CUT, "focus": func(): return [city("CDB"), city("JAE"), city("GRA")]})
	_step("Cortar el suministro (2)",
		"Falta cerrar el lado este.\n\n[b]Haz esto:[/b] lleva la [b]Columna de Granada[/b] a la casilla marcada al este de Jaén. " +
		"Pasa por la montaña, que cuesta 2 PM.",
		{"select": ["ECO_GRA"], "unit": "ECO_GRA", "cells": func(): return [EAST_CUT],
			"done": func(): return at("ECO_GRA") == EAST_CUT, "focus": func(): return [city("GRA"), city("JAE")]})
	_step("Cerco cerrado",
		"Todas las salidas de Jaén están ahora en tu zona de control. Cuando la República calcule su suministro, " +
		"[b]Jaén no le producirá nada[/b] y sus milicias quedarán [b]aisladas[/b]: combatirán a mitad de fuerza (esquina naranja ½).\n\n" +
		"Ojo: a ti te pasa lo mismo si el enemigo rodea tus ciudades.",
		{"next": true, "mark": func(): return [city("JAE")]})
	_step("Terminar el turno",
		"Este turno no hace falta atacar.\n\n[b]Haz esto:[/b] pulsa [b]Ir a combate[/b] y después [b]Terminar turno[/b].",
		{"end_turn": true, "done": func(): return board.phase == "REINFORCE" and board.round_number == 2,
			"focus": func(): return [city("JAE"), ANTEQUERA_STAND]})
	_step("Lo que ha cobrado cada uno",
		func(): return tr("La República ha cobrado solo [b]%d PP[/b] (antes %d): ha perdido Huelva y Jaén está aislada.\n\n" +
			"Tú has cobrado [b]%d PP[/b]: %s. Como no gastaste nada, tienes [b]%d PP[/b]: los puntos se acumulan.\n\n" +
			"Además, la Columna de Málaga ha destruido tus [b]Milicias de Antequera[/b].") \
			% [income("REPUBLICAN"), REPUBLIC_START_INCOME, income(), income_text("NATIONALIST"), points()],
		{"next": true, "mark": func(): return [city("HUV"), city("JAE")]})
	_step("Fortificar",
		"El único gasto de PP es la [b]fortificación[/b]: cuesta 3 PP, necesita una ficha propia en la casilla y baja una columna a quien la ataque. " +
		"Cada bando puede construir 2 como máximo.\n\nYa está elegida [b]Fortificación · 3 PP[/b].\n\n" +
		"[b]Haz esto:[/b] toca [b]Córdoba[/b], donde está tu guarnición.",
		{"cells": func(): return [city("CDB")], "event": "fort", "enter": func(): board.choose_recruit(0)})
	_step("Ahorrar también es estrategia",
		func(): return tr("Te quedan [b]%d PP[/b]. Lo que no gastes pasa al turno siguiente: puedes ahorrar para levantar otra " +
			"fortificación más adelante. Las tropas nuevas llegan solo por el calendario de refuerzos.") % points(),
		{"next": true})
	_step("A la fase de movimiento",
		"Ahora vas a cobrar Jaén.\n\n[b]Haz esto:[/b] pulsa [b]Ir a movimiento[/b] y después [b]Ir a combate[/b].",
		{"end_turn": true, "done": func(): return board.phase == "COMBAT", "focus": func(): return [city("JAE")]})
	_step("Atacar la ciudad aislada",
		"Las [b]Milicias de Jaén[/b] están aisladas: su fuerza baja de 2 a 1 y el ataque sube [b]una columna[/b]. " +
		"Tu escuadrilla de Córdoba suma +2.\n\n4 + 2 contra 1 es 6:1; la ciudad lo baja a 5:1 y el aislamiento lo sube a [b]6:1[/b]. " +
		"Mira la etiqueta del objetivo.\n\n[b]Haz esto:[/b] selecciona la [b]Columna de Córdoba[/b] y ataca [b]Jaén[/b].",
		{"select": ["ECO_CDB"], "unit": "ECO_CDB", "cells": func(): return [city("JAE")], "event": "attack",
			"skip": func(): return not alive("ECO_R_JAE") or not alive("ECO_CDB")})
	_step("Ocupar Jaén",
		"Jaén ha quedado libre.\n\n[b]Haz esto:[/b] toca [b]Jaén[/b] para ocuparla: la cobrarás desde el próximo turno.",
		{"skip": func(): return board.rules.pending_advance.is_empty(), "cells": func(): return [city("JAE")],
			"done": func(): return board.rules.pending_advance.is_empty()})
	_step("Terminar el turno",
		"[b]Haz esto:[/b] pulsa [b]Terminar turno[/b] y mira cuánto cobras en el turno 3.",
		{"end_turn": true, "done": func(): return board.phase == "REINFORCE" and board.round_number == 3})
	_step("El balance",
		func(): return tr("Este turno cobras [b]%d PP[/b]: %s.\n\nHuelva y Jaén suman producción para ti y la República solo " +
			"cobró [b]%d PP[/b]. Tienes [b]%d PP[/b] para gastar.") % [income(), income_text("NATIONALIST"),
			income("REPUBLICAN"), points()],
		{"next": true, "mark": func(): return own_cities()})
	_step("Fin del tutorial", "", {"free": true, "final": true, "done": func(): return false,
		"enter": func(): board.finish_tutorial(objectives_done())})
