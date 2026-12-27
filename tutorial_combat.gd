extends "res://tutorial.gd"

const COMBAT_LAST_ROUND := 3
const STACK_STAND := Vector2i(-7, 26)
const MALAGA_STAND := Vector2i(-4, 29)
const NIEBLA := Vector2i(-7, 25)
const OSUNA := Vector2i(-3, 25)
const JAEN_ATTACK := Vector2i(1, 24)
const BRIDGE_ORIGIN := Vector2i(-5, 26)
const BRIDGE_TARGET := Vector2i(-5, 27)
const FORD_ORIGIN := Vector2i(-6, 27)
const FORD_TARGET := Vector2i(-6, 28)


func display_name() -> String:
	return tr("combate")


func scenario_path() -> String:
	return "res://data/scenario_tutorial_combat.json"


func objectives_done() -> bool:
	return owns("HUV") and owns("MAL")


func cpu_actions(round_number: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if round_number == 1 and alive("CMB_R_JAE") and alive("CMB_CDB"):
		actions.append({"move": "CMB_R_JAE", "to": JAEN_ATTACK})
		actions.append({"attack": "CMB_R_JAE", "target": city("CDB")})
	return actions


func spawn_river_units() -> void:
	for entry in [["CMB_UTR", BRIDGE_ORIGIN], ["CMB_R_DOS", BRIDGE_TARGET], ["CMB_ECI", FORD_ORIGIN], ["CMB_R_COR", FORD_TARGET]]:
		var index: int = unit(entry[0])
		if index >= 0 and not board.rules.units[index].alive and not board.rules.units[index].has("eliminated_turn"):
			board.rules.deploy(index, entry[1])
	board.queue_redraw()


func pending_here(cell: Vector2i) -> bool:
	return not board.rules.pending_advance.is_empty() and board.rules.pending_advance.target == cell


func missing_text() -> String:
	var missing := PackedStringArray()
	for id in ["HUV", "MAL"]:
		if not owns(id):
			missing.append(city_name(id))
	return tr(" y ").join(missing)


func ending(success: bool) -> Array[String]:
	var lessons := tr("Ya sabes calcular la proporción, aprovechar pilas, aviación y barcos, castigar a los aislados, cruzar ríos por los puentes y leer cada resultado de la tabla." + \
		"\n\nDesde el menú puedes probar el tutorial de economía o jugar la campaña completa.")
	if success:
		return [tr("¡Tutorial de combate completado!"), tr("Huelva y Málaga son tuyas. ") + lessons]
	return [tr("Fin del tutorial de combate"), tr("Se acabaron los turnos sin tomar [b]%s[/b]. ") % missing_text() + lessons]


func _build() -> void:
	_step("Tutorial de combate",
		"Aquí aprenderás a ganar batallas con el bando [b]Nacional[/b]: proporciones, terreno, pilas, aviación, barcos y " +
		"todos los resultados de la tabla.\n\n[b]Objetivo:[/b] tomar [b]Huelva[/b] y [b]Málaga[/b] antes de que acabe el turno %d." % COMBAT_LAST_ROUND,
		{"next": true, "enter": func(): board.rules.update_supply("REPUBLICAN"),
			"focus": func(): return [city("HUV"), city("SEV"), city("MAL"), city("CDB")],
			"mark": func(): return [city("HUV"), city("MAL")]})
	_step("Cómo se resuelve un ataque",
		"1. Se suma la [b]fuerza[/b] (primer número de la ficha) de los atacantes y la de los defensores.\n" +
		"2. Se divide y se [b]redondea a favor del defensor[/b]: 11 contra 4 es 2,75, así que va a la columna [b]2:1[/b].\n" +
		"3. El terreno mueve la columna.\n4. Se tira el [b]dado NAC[/b] (caras 2, 3, 3, 4, 4 y 5: no hay ni 1 ni 6) y se cruza con la tabla. " +
		"[b]Cuanto más bajo, mejor para el atacante.[/b]\n\nEl panel del dado muestra la tabla con tu columna resaltada.",
		{"next": true})
	_step("A la fase de movimiento",
		"Primero prepara los ataques.\n\n[b]Haz esto:[/b] pulsa [b]Ir a movimiento[/b].",
		{"end_turn": true, "done": func(): return board.phase == "MOVE"})
	_step("Apilar fichas",
		"Hasta [b]3 fichas[/b] caben en una casilla y atacan juntas, sumando su fuerza. Junto a Huelva esperan los ejércitos de África I y II.\n\n" +
		"[b]Haz esto:[/b] lleva la [b]Guarnición de Sevilla[/b] a esa casilla para completar la pila.",
		{"select": ["CMB_GAR"], "unit": "CMB_GAR", "cells": func(): return [STACK_STAND],
			"done": func(): return at("CMB_GAR") == STACK_STAND, "focus": func(): return [city("SEV"), city("HUV")]})
	_step("Acercarse a Málaga",
		"El [b]Ejército de África III[/b] y el [b]Tabor de Regulares[/b] están juntos, cerca de Málaga. En una pila, cada toque elige la ficha siguiente.\n\n" +
		"[b]Haz esto:[/b] mueve [b]las dos[/b] a la casilla marcada junto a Málaga.",
		{"select": ["CMB_AFR3", "CMB_TAB"], "cells": func(): return [MALAGA_STAND],
			"done": func(): return at("CMB_AFR3") == MALAGA_STAND and at("CMB_TAB") == MALAGA_STAND,
			"focus": func(): return [MALAGA_STAND, city("MAL")]})
	_step("A la fase de combate",
		"[b]Haz esto:[/b] pulsa [b]Ir a combate[/b]. Cada ficha puede atacar una vez por turno a una casilla vecina.",
		{"end_turn": true, "done": func(): return board.phase == "COMBAT", "focus": func(): return [NIEBLA, city("HUV")]})
	_step("Primer ataque: la proporción",
		"Toca la [b]Columna de Sevilla[/b]: las [b]Milicias de Niebla[/b] se marcan en rojo con la etiqueta [b]2:1[/b]. " +
		"Es 4 contra 2 en llano, sin modificadores.\n\nEn la columna 2:1 el dado da: 2 DE · 3 DR · 4 NE · 5 AR (el 3 y el 4 salen el doble). " +
		"Para este ejemplo el dado está preparado y saldrá un [b]3[/b].\n\n[b]Haz esto:[/b] ataca a las milicias.",
		{"select": ["CMB_SEV"], "unit": "CMB_SEV", "cells": func(): return [NIEBLA], "event": "attack", "roll": 3,
			"skip": func(): return not alive("CMB_R_NIE"), "focus": func(): return [at("CMB_SEV"), NIEBLA, city("HUV")]})
	_step("Sin retirada",
		"[b]DR[/b] obliga al defensor a retroceder 2 casillas alejándose del atacante. Si no puede (mar, frontera, casillas llenas " +
		"o zona de control enemiga), [b]es eliminado[/b].\n\nLas milicias tenían Portugal detrás y tu pila junto a Huelva: no tenían salida.",
		{"next": true, "skip": func(): return alive("CMB_R_NIE"), "mark": func(): return [NIEBLA]})
	_step("Avanzar tras el combate",
		"Si la casilla atacada queda vacía, tus atacantes pueden [b]avanzar[/b] a ella. Es opcional, pero así ganas terreno.\n\n" +
		"[b]Haz esto:[/b] toca la casilla liberada para avanzar.",
		{"skip": func(): return not pending_here(NIEBLA), "cells": func(): return [NIEBLA],
			"done": func(): return not pending_here(NIEBLA)})
	_step("Defensor aislado",
		"Las [b]Milicias de Osuna[/b] han quedado en tu retaguardia sin ruta de suministro: llevan la esquina naranja [b]½[/b].\n\n" +
		"Un aislado combate a [b]mitad de fuerza[/b] (2 → 1) y quien lo ataca sube [b]una columna[/b]: tu guarnición de 2 " +
		"pasa de 2:1 a [b]3:1[/b]. El dado está preparado: saldrá un [b]2[/b].\n\n[b]Haz esto:[/b] ataca con la [b]Guarnición de Carmona[/b].",
		{"select": ["CMB_CAR"], "unit": "CMB_CAR", "cells": func(): return [OSUNA], "event": "attack", "roll": 2,
			"skip": func(): return not alive("CMB_R_OSU"), "focus": func(): return [at("CMB_CAR"), OSUNA]})
	_step("Defensor eliminado",
		"[b]DE[/b]: el defensor es eliminado. Puedes avanzar a la casilla vacía o quedarte donde estás.\n\n" +
		"Pulsa [b]Siguiente[/b] para seguir (o toca la casilla para avanzar).",
		{"next": true, "cells": func(): return [OSUNA], "skip": func(): return not pending_here(OSUNA), "mark": func(): return [OSUNA]})
	_step("Pila y terreno",
		"La pila junto a Huelva suma 4 + 4 + 2 = [b]10[/b] contra 2: [b]5:1[/b]. Pero Huelva es una ciudad.\n\n" +
		"[b]Ciudad, montaña, cruzar un río y fortificación[/b] bajan una columna cada uno: aquí queda en [b]4:1[/b].\n\n" +
		"El dado está preparado: saldrá un [b]5[/b].\n\n[b]Haz esto:[/b] selecciona cualquier ficha de la pila y ataca [b]Huelva[/b].",
		{"select": ["CMB_AFR1", "CMB_AFR2", "CMB_GAR"], "cells": func(): return [city("HUV")], "event": "attack", "roll": 5,
			"skip": func(): return not alive("CMB_R_HUV"), "focus": func(): return [STACK_STAND, city("HUV")]})
	_step("Intercambio",
		"[b]EX[/b] es un intercambio: el defensor es eliminado, pero tú pierdes [b]al menos tanta fuerza como la suya[/b]. " +
		"El juego elige la ficha más pequeña que lo cubra: la Guarnición de Sevilla (2) paga por las milicias (2).\n\n" +
		"Por eso conviene meter alguna ficha pequeña en las pilas.",
		{"next": true, "focus": func(): return [STACK_STAND, city("HUV")]})
	_step("Ocupar Huelva",
		"[b]Haz esto:[/b] toca [b]Huelva[/b] para ocuparla con uno de los ejércitos.",
		{"skip": func(): return not pending_here(city("HUV")), "cells": func(): return [city("HUV")],
			"done": func(): return not pending_here(city("HUV"))})
	_step("Aviación y barcos",
		"Selecciona la pila junto a Málaga. La etiqueta muestra [b]aire +5 vs +1[/b]: tus dos escuadrillas de Ceuta llegan " +
		"(alcance 6, borde discontinuo al seleccionarlas) y los [b]Cazas de Málaga[/b] defienden.\n\n" +
		"Antes del ataque hay un [b]duelo aéreo[/b]: 5 contra 1 es 5:1, así que no lo puedes perder. Además, el [b]Crucero Canarias[/b], " +
		"en el mar junto a Málaga, suma su fuerza: es el [b]bombardeo costero[/b].\n\n4 + 4 + 3 + 5 = 16 contra 3 + 1 es 4:1; la ciudad lo baja a 3:1. " +
		"Si ganas el duelo quedará 16 contra 3: [b]4:1[/b].\n\nEsta vez el dado es de verdad.\n\n[b]Haz esto:[/b] ataca [b]Málaga[/b].",
		{"select": ["CMB_AFR3", "CMB_TAB"], "cells": func(): return [city("MAL")], "event": "attack",
			"skip": func(): return not board.rules.enemy_at(city("MAL"), "NATIONALIST"),
			"mark": func(): return [at("CMB_SHIP")], "focus": func(): return [MALAGA_STAND, city("MAL"), city("CEU")]})
	_step("Ocupar Málaga",
		"Málaga ha quedado libre.\n\n[b]Haz esto:[/b] tócala para ocuparla.",
		{"skip": func(): return not pending_here(city("MAL")), "cells": func(): return [city("MAL")],
			"done": func(): return not pending_here(city("MAL"))})
	_step("Ríos y puentes",
		"Junto a Sevilla han aparecido dos columnas tuyas y, al otro lado del [b]Guadalquivir[/b], dos milicias.\n\n" +
		"Atacar cruzando un río siempre baja [b]una columna[/b], haya puente o no. La diferencia está en lo que pasa después:\n" +
		"• [b]Con puente[/b] (el tablón marrón de Sevilla), si ganas puedes [b]avanzar[/b] al otro lado.\n" +
		"• [b]Sin puente[/b], puedes atacar, pero aunque ganes [b]no puedes entrar[/b]: el río no se cruza.\n\n" +
		"La etiqueta de cada objetivo lo avisa: «puente: puedes avanzar» o «sin puente: no avanzas».",
		{"next": true, "enter": func(): spawn_river_units(),
			"mark": func(): return [BRIDGE_ORIGIN, BRIDGE_TARGET, FORD_ORIGIN, FORD_TARGET],
			"focus": func(): return [BRIDGE_ORIGIN, BRIDGE_TARGET, FORD_ORIGIN, FORD_TARGET]})
	_step("Atacar por el puente",
		"La [b]Columna de Utrera[/b], en Sevilla, ataca a las [b]Milicias de Dos Hermanas[/b] por el puente: 4 contra 1 es 4:1, " +
		"y el río lo baja a [b]3:1[/b]. El dado está preparado: saldrá un [b]2[/b] (DE).\n\n[b]Haz esto:[/b] selecciona la Columna de Utrera y ataca.",
		{"select": ["CMB_UTR"], "unit": "CMB_UTR", "cells": func(): return [BRIDGE_TARGET], "event": "attack", "roll": 2,
			"skip": func(): return not alive("CMB_R_DOS") or not alive("CMB_UTR"), "focus": func(): return [BRIDGE_ORIGIN, BRIDGE_TARGET]})
	_step("Cruzar el puente",
		"La casilla ha quedado vacía y se marca en verde: el puente te deja pasar.\n\n[b]Haz esto:[/b] tócala para avanzar al otro lado del río.",
		{"skip": func(): return not pending_here(BRIDGE_TARGET), "cells": func(): return [BRIDGE_TARGET],
			"done": func(): return not pending_here(BRIDGE_TARGET)})
	_step("Atacar sin puente",
		"La [b]Columna de Écija[/b] ataca a las [b]Milicias de Coria[/b] cruzando el río por donde no hay puente. " +
		"La proporción es la misma, [b]3:1[/b], y el dado saldrá otra vez [b]2[/b] (DE).\n\n[b]Haz esto:[/b] selecciona la Columna de Écija y ataca.",
		{"select": ["CMB_ECI"], "unit": "CMB_ECI", "cells": func(): return [FORD_TARGET], "event": "attack", "roll": 2,
			"skip": func(): return not alive("CMB_R_COR") or not alive("CMB_ECI"), "focus": func(): return [FORD_ORIGIN, FORD_TARGET]})
	_step("Sin puente no hay avance",
		"Las milicias han caído, pero la casilla [b]no se marca en verde[/b]: sin puente nadie cruza el río, ni siquiera tras una victoria.\n\n" +
		"Para pasar por aquí necesitarías [b]ingenieros[/b] que tiendan un puente, o dar un rodeo hasta otro puente. " +
		"Y al revés: si el enemigo [b]vuela[/b] tus puentes, tu ataque se queda en la orilla. Un río sin puentes es una muralla.",
		{"next": true, "mark": func(): return [FORD_TARGET, BRIDGE_TARGET], "focus": func(): return [FORD_ORIGIN, FORD_TARGET, BRIDGE_TARGET]})
	_step("Cada avión, una vez",
		"Cada avión apoya [b]un solo combate[/b] en tu turno, el primero que hagas dentro de su alcance. Si quieres guardarlo, " +
		"selecciónalo en la fase de combate y pulsa [b]Reservar avión[/b]: no apoyará tus ataques.\n\n" +
		"También puedes usarlo para [b]bombardear directamente[/b] un avión, unidad terrestre o barco enemigo dentro de su alcance " +
		"(al seleccionarlo, los objetivos salen en naranja): acierta con 2, 4 o 5; hiere a la ficha más débil (fuerza a la mitad hasta el final de su turno), y el factor de las rallitas decide si el avión sobrevive.\n\n" +
		"Por rol: el [b]caza[/b] es superior en duelo aéreo pero a superficie solo acierta con 4 o 5; el [b]caza-bombardero[/b] " +
		"es polivalente; el [b]bombardero[/b] castiga tierra, barcos y puentes pero no ataca aviones. En el mar, el [b]destructor[/b] " +
		"es el único que ataca submarinos y suma +1 contra ellos; el [b]submarino[/b] solo es atacable por destructores o aviones, " +
		"pero contra cruceros y acorazados lanza torpedos (2 hunde, 3 falla, 4 se retira, 5 lo hunden).\n\n" +
		"En el turno enemigo tus aviones vuelven a estar listos y [b]defienden[/b] en los combates que haya dentro de su alcance.",
		{"next": true, "mark": func(): return [city("CEU")]})
	_step("Terminar el turno",
		"[b]Haz esto:[/b] pulsa [b]Terminar turno[/b] y mira el contraataque republicano.",
		{"end_turn": true, "done": func(): return board.phase == "REINFORCE" and board.round_number == 2,
			"focus": func(): return [city("CDB"), city("JAE")]})
	_step("La defensa",
		func(): return tr("La [b]Columna de Jaén[/b] (4) ha atacado tu guarnición de Córdoba (2): 2:1 sobre el papel. " +
			"Pero la ciudad (−1), tu fortificación (−1) y el río que cruzaba (−1) la han dejado en la peor columna, [b]1:3[/b]: " +
			"solo puede salir AR o AE.\n\n%s") % (tr("Ha salido [b]AE[/b]: el atacante es eliminado.") if board.tutorial_events.has("cpu_AE") \
			else tr("Ha salido [b]AR[/b]: el atacante retrocede 2 casillas (o muere si no puede).")),
		{"next": true, "focus": func(): return [city("CDB"), city("JAE")]})
	_step("Ahora juegas tú",
		func(): return (tr("Ya conoces todo el combate. ") + (tr("[b]Objetivo:[/b] toma [b]%s[/b] antes de que acabe el turno %d.\n\n") \
			% [missing_text(), COMBAT_LAST_ROUND] if not objectives_done() else tr("Huelva y Málaga ya son tuyas. Termina el turno cuando quieras.\n\n")) +
			tr("Pistas: acerca fichas para formar pilas, mira la etiqueta de cada objetivo y busca 3:1 o más. Evita las columnas bajas: " +
			"con 1:1 o menos te arriesgas a AR (retroceder) o AE (perder la pila).")),
		{"free": true, "done": func(): return (objectives_done() and board.phase != "CPU") or board.round_number > COMBAT_LAST_ROUND,
			"mark": func(): return [city("HUV"), city("MAL")], "focus": func(): return [city("HUV"), city("MAL"), city("SEV")]})
	_step("Fin del tutorial", "", {"free": true, "final": true, "done": func(): return false,
		"enter": func(): board.finish_tutorial(objectives_done())})
