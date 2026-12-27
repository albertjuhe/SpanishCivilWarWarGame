import json
from pathlib import Path

NAT = "NATIONALIST"
REP = "REPUBLICAN"
OUTPUT = Path(__file__).resolve().parent.parent / "data" / "challenges.json"


def unit(identifier, name, faction, strength, position, kind="ARMY", **extra):
    entry = {
        "id": identifier,
        "name": name,
        "faction": faction,
        "category": "LAND",
        "sub": "REGULAR",
        "combat_strength": strength,
        "type": kind,
        "movement_allowance": 4 if kind == "ARMY" else 3,
        "position": position,
    }
    if kind == "GARRISON":
        entry["movement_allowance"] = 3
    entry.update(extra)
    return entry


def plane(identifier, name, faction, strength, position, reach=6, sub="REGULAR", **extra):
    entry = {"id": identifier, "name": name, "faction": faction, "category": "AIR", "sub": sub,
             "combat_strength": strength, "type": "AIR", "movement_allowance": 0, "range": reach, "position": position}
    if "class" not in extra:
        role = "BOMBER" if extra.get("bomber", False) else ("FIGHTER_BOMBER" if extra.get("air_role") == "FIGHTER_BOMBER" else "FIGHTER")
        extra.setdefault("air_role", role)
        entry.update(extra)
        entry.pop("bomber", None)
        surface = {"BOMBER": 4, "FIGHTER_BOMBER": 3, "FIGHTER": 2, "TRANSPORT": 0}[entry["air_role"]]
        entry["air_surface"] = surface
    else:
        entry.update(extra)
        entry["air_role"] = "TRANSPORT"
        entry["air_surface"] = 0
    return entry


SHIP_STATS = {
    "BATTLESHIP": (4, 3, 4, "Acorazado"),
    "CRUISER": (3, 4, 3, "Crucero"),
    "DESTROYER": (2, 4, 2, "Destructor"),
    "SUBMARINE": (2, 4, 2, "Submarino"),
    "TRANSPORT": (1, 3, 1, "Transporte"),
}


def ship(identifier, name, faction, strength, position, naval_class=None):
    if naval_class is None:
        if name.startswith("Acorazado"):
            naval_class = "BATTLESHIP"
        elif name.startswith("Crucero"):
            naval_class = "CRUISER"
        elif name.startswith("Submarino"):
            naval_class = "SUBMARINE"
        elif name.startswith(("Transporte", "Transportes", "Flotilla")):
            naval_class = "TRANSPORT"
        else:
            naval_class = "DESTROYER"
    combat, movement, air_surface, _ = SHIP_STATS[naval_class]
    entry = {"id": identifier, "name": name, "faction": faction, "category": "NAVAL", "sub": "REGULAR",
             "combat_strength": combat, "type": "NAVAL", "movement_allowance": movement, "position": position,
             "class": naval_class, "air_surface": air_surface}
    return entry


def africa(identifier, name, position, strength=4):
    return unit(identifier, name, NAT, strength, position, sub="AFRICA")


def engineer(identifier, name, faction, position):
    return unit(identifier, name, faction, 1, position, "ENGINEER", movement_allowance=2)


def artillery(identifier, name, faction, position, strength=4):
    return unit(identifier, name, faction, strength, position, "ARTILLERY", movement_allowance=2)


def antiair(identifier, name, faction, position, strength=2):
    return unit(identifier, name, faction, strength, position, "ANTIAIR", movement_allowance=2)


def later(entry, turn, spawn):
    result = dict(entry)
    result.pop("position")
    result["entry_turn"] = turn
    result["spawn"] = spawn
    return result


SOUTH = ["SEV", "CAD", "ALG", "CDB", "GRA", "CEU", "MEL", "HUV", "JAE", "MAL", "ALM"]
CENTER = ["MAD", "TOL", "GUA", "TAL", "AVI", "SEG", "CUE", "SAL", "VAL", "CIU", "ALB", "CAC"]
NORTH = ["BIL", "SAN", "GIJ", "OVI", "VIT", "BUR", "SSB", "LEO", "PAL", "LOG", "PAM"]
ARAGON = ["ZAR", "HUE", "TER", "LLE", "TAR", "TOR", "BCN", "GIR", "CAS", "VLC", "SOR", "CUE"]
NO_POOL = {NAT: {"ARMY": 0, "GARRISON": 0}, REP: {"ARMY": 0, "GARRISON": 0}}

TIERS = [
    [
        {
            "title": "La pila",
            "text": "Unas milicias defienden [b]Huelva[/b] y una columna republicana baja desde Aracena para socorrerlas. Toma la ciudad y consérvala hasta el final del segundo turno.",
            "hint": "Reúne los dos ejércitos de África y la guarnición en la casilla junto a Huelva: atacan juntos, 4 + 4 + 2 = 10 contra 2, que con la ciudad queda en 4:1. Avanza con un ejército de 4, no con la guarnición, y deja la Columna de Sevilla cubriendo el norte.",
            "lesson": "Hasta 3 fichas por casilla, y las fichas apiladas suman su fuerza. Quien avanza tras el combate es quien defenderá la casilla.",
            "rounds": 2, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "enemy_forts": False, "recruit_pool": NO_POOL,
            "units": [africa("AFR1", "Ejército de África I", [-7, 26]), africa("AFR2", "Ejército de África II", [-6, 25]),
                      unit("GAR", "Guarnición de Sevilla", NAT, 2, "SEV", "GARRISON"), unit("SEV", "Columna de Sevilla", NAT, 3, "SEV"),
                      unit("R_HUV", "Milicias de Huelva", REP, 2, "HUV", "GARRISON"), unit("R_ARA", "Columna de Aracena", REP, 3, [-6, 23])],
            "goals": [{"type": "hold", "city": "HUV"}],
        },
        {
            "title": "Sin mojarse",
            "text": "Conquista [b]Jaén[/b] en dos turnos. Al norte de la ciudad corre el Guadalquivir y desde Úbeda llega una columna de socorro. La República tiene cazas en Cartagena.",
            "hint": "Atacar cruzando un río baja una columna, y sin puente no podrías entrar en la ciudad. Lleva la pila al oeste de Jaén cruzando el puente de Córdoba: allí no hay río. La Legión Cóndor apoya el ataque, pero antes tendrá que ganar el duelo con los cazas.",
            "lesson": "Ciudad, montaña, río y fortificación bajan una columna cada uno. Elige bien desde dónde atacas.",
            "rounds": 2, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "enemy_forts": False, "recruit_pool": NO_POOL,
            "units": [africa("AFR1", "Ejército de África I", [1, 23]), africa("AFR2", "Ejército de África II", [1, 23]),
                      africa("AFR3", "Ejército de África III", [1, 23]), plane("AIR", "Legión Cóndor", NAT, 4, "GRA", 4, "CONDOR"),
                      unit("R_JAE", "Columna de Jaén", REP, 3, "JAE"), unit("R_UBE", "Columna de Úbeda", REP, 2, [6, 24]),
                      plane("R_AIR", "Cazas de Cartagena", REP, 1, "CAR", 8)],
            "cities": SOUTH + ["CAR"],
            "goals": [{"type": "own", "city": "JAE"}],
        },
        {
            "title": "Resistir en Jaén",
            "side": REP,
            "text": "Juegas con la [b]República[/b]. Una pila nacional de fuerza 10 está al oeste de Jaén y la IA atacará cuando vea buena proporción. Resiste dos turnos. Tienes 3 PP y una columna cerca.",
            "hint": "Mete la Columna de Úbeda en Jaén y fortifícala con los 3 PP: 10 contra 4 es 2:1, la ciudad y la fortificación lo bajan a 1:2, donde el atacante no puede ganar. Los cazas de Cartagena pueden quitarle el apoyo aéreo.",
            "lesson": "Defender bien es sumar fuerza en la casilla y aprovechar el terreno: ciudad, río y fortificación.",
            "start_round": 2, "rounds": 2, "points": 3, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "enemy_forts": False,
            "recruit_pool": NO_POOL,
            "cities": SOUTH + ["CAR"],
            "units": [unit("R_JAE", "Milicias de Jaén", REP, 2, "JAE", "GARRISON"), unit("R_UBE", "Columna de Úbeda", REP, 2, [5, 24]),
                      plane("R_AIR", "Cazas de Cartagena", REP, 2, "CAR", 8),
                      unit("N_COL", "Columna de Córdoba", NAT, 4, [2, 24]), unit("N_GAR", "Guarnición de Córdoba", NAT, 2, [2, 24], "GARRISON"),
                      africa("N_AFR", "Ejército de África I", [2, 24]), plane("N_AIR", "Escuadrilla de Tablada", NAT, 2, "GRA", 4)],
            "goals": [{"type": "hold", "city": "JAE"}],
        },
    ],
    [
        {
            "title": "Apoyo aéreo",
            "text": "Tu pila está junto a [b]Málaga[/b], pero tus dos escuadrillas están en Ceuta, fuera de alcance, y en Málaga esperan cazas y una antiaérea republicanos. Tienes dos turnos.",
            "hint": "En la fase de movimiento cambia cada escuadrilla a Cádiz: desde allí llegan a Málaga. Puedes bombardear la antiaérea con un avión en la fase de combate (dado 2/4/5), o aceptar el riesgo: su factor 4 puede derribar al avión que ataque. Antes del combate terrestre los aviones de los dos bandos se enfrentan en un duelo.",
            "lesson": "Un avión cambia de base una vez por turno, a una ciudad propia con aeródromo o de 2 PP o más. Si los dos bandos tienen aviones al alcance, primero hay duelo aéreo. Las antiaéreas solo disparan a aviones.",
            "rounds": 2, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "enemy_forts": False, "recruit_pool": NO_POOL,
            "territory": {NAT: [[-4, 29], [-5, 29]]},
            "units": [africa("AFR1", "Ejército de África I", [-4, 29]), africa("AFR2", "Ejército de África II", [-4, 29]),
                      africa("TAB", "Tabor de Regulares", [-4, 29]), plane("AIR1", "Escuadrilla de Tablada", NAT, 3, "CEU", 5, air_role="FIGHTER_BOMBER"),
                      plane("AIR2", "Escuadrilla Dragón", NAT, 3, "CEU", 5), antiair("R_AA", "Antiaérea de Málaga", REP, "MAL"),
                      unit("R_MAL", "Columna de Málaga", REP, 3, "MAL"),
                      unit("R_MIL", "Milicias de Málaga", REP, 2, "MAL", "GARRISON"), plane("R_AIR", "Cazas de Málaga", REP, 2, "MAL", 4)],
            "goals": [{"type": "own", "city": "MAL"}],
        },
        {
            "title": "Puente aéreo",
            "text": "Julio de 1936. Tres unidades de África esperan en Ceuta. Toma [b]Huelva[/b] y [b]Málaga[/b] en tres turnos.\n\nEl puente aéreo especial lleva [b]dos ejércitos[/b] por turno a Sevilla o Cádiz. Para la tercera unidad tienes un [b]Junkers Ju 52[/b] de transporte.",
            "hint": "Movimiento: selecciona cada ejército de Ceuta y toca Sevilla (en morado). El Tabor vuela con el Ju 52: selecciónalo y toca Sevilla, que tiene aeródromo. Tras el puente aéreo especial aún pueden andar; con el Ju 52 llegan sin PM. Una pila contra Huelva y otra contra Málaga.",
            "lesson": "Un avión de transporte lleva una ficha de tierra de una base aérea propia a otra dentro de su alcance; la ficha llega sin PM y el avión gasta su cambio de base.",
            "rounds": 3, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "enemy_forts": False, "recruit_pool": NO_POOL,
            "units": [africa("AFR1", "Ejército de África I", "CEU"), africa("AFR2", "Ejército de África II", "CEU"),
                      africa("TAB", "Tabor de Regulares", "CEU", 3), plane("JU52", "Transporte Ju 52", NAT, 1, "CEU", 8, "CONDOR", **{"class": "TRANSPORT"}),
                      unit("SEV", "Columna de Sevilla", NAT, 3, "SEV"),
                      unit("R_HUV", "Milicias de Huelva", REP, 2, "HUV", "GARRISON"), unit("R_ARA", "Columna de Aracena", REP, 3, [-6, 23]),
                      unit("R_MAL", "Columna de Málaga", REP, 3, "MAL"), unit("R_MIL", "Milicias de Málaga", REP, 1, "MAL", "GARRISON")],
            "goals": [{"type": "own", "city": "HUV"}, {"type": "own", "city": "MAL"}],
        },
        {
            "title": "La ofensiva de Córdoba",
            "side": REP,
            "text": "Agosto de 1936. La columna de Miaja baja de Sierra Morena hacia [b]Córdoba[/b]. Tómala en tres turnos.\n\nLos nacionales mandarán socorro desde Sevilla por la orilla sur del Guadalquivir, que solo se cruza por los puentes.",
            "hint": "Turno 1: en la fase de combate selecciona los Katiuskas, pulsa Bombardear y toca la casilla de la otra orilla, al suroeste de Córdoba: vuela ese puente (si tocas Córdoba volarías el del este). Sin él, el socorro de Sevilla tendrá que dar un rodeo o atacar cruzando el río. Córdoba tiene una antiaérea: puedes bombardearla primero o atacar desde el norte, donde no hay río, y dejar que los cazas disputen el cielo.",
            "lesson": "Un bombardero puede volar puentes o atacar tropas, barcos y aviones a distancia, pero las antiaéreas disparan solo a aviones y su factor aire-superficie las hace peligrosas. Cortar el camino de los refuerzos aísla el campo de batalla.",
            "start_round": 2, "rounds": 3, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "enemy_forts": False,
            "cities": SOUTH + ["CAR"],
            "recruit_pool": NO_POOL,
            "units": [unit("R_MIA", "Columna Miaja", REP, 4, [1, 22]), unit("R_ALC", "Columna de Alcoy", REP, 3, [1, 22]),
                      unit("R_MON", "Columna de Montoro", REP, 3, [-1, 23]), unit("R_AND", "Columna de Andújar", REP, 3, [-1, 23]), plane("R_BOM", "Bombarderos Katiuska", REP, 2, "CAR", 11, bomber=True),
                      plane("R_CAZ", "Cazas de Cartagena", REP, 2, "CAR", 11),
                      unit("N_GAR", "Guarnición de Córdoba", NAT, 2, "CDB", "GARRISON"), unit("N_COL", "Columna de Córdoba", NAT, 3, "CDB"),
                      africa("N_VAR", "Columna Varela", "SEV"), unit("N_SEV", "Columna de Sevilla", NAT, 3, [-6, 26]),
                      antiair("N_AA", "Antiaérea de Córdoba", NAT, "CDB"),
                      plane("N_AIR", "Escuadrilla de Tablada", NAT, 3, "SEV", 6)],
            "goals": [{"type": "own", "city": "CDB"}],
        },
    ],
    [
        {
            "title": "Escolta",
            "text": "Un crucero y unos destructores republicanos vigilan Málaga. Si tu convoy pasa a su lado, lo interceptarán. Toma [b]Málaga[/b] en tres turnos.",
            "hint": "Primero el mar: junta el crucero y los destructores en la misma casilla junto a un barco enemigo y atácalo; la escuadrilla de Cádiz también ayuda. Con el mar limpio, embarca el ejército en Algeciras, navega junto a Málaga y desembarca con los barcos de guerra al lado.",
            "lesson": "Primero se gana el mar y después se desembarca. Un convoy interceptado puede hundirse con sus tropas.",
            "rounds": 3, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "enemy_forts": False, "recruit_pool": NO_POOL,
            "units": [africa("AFR1", "Ejército de África I", "ALG"), africa("AFR2", "Ejército de África II", "ALG"),
                      ship("FLT", "Flotilla del Estrecho", NAT, 2, "ALG", "TRANSPORT"),
                      ship("CRU", "Crucero Canarias", NAT, 4, "ALG", "CRUISER"), ship("DES", "Destructores Velasco", NAT, 3, "ALG", "DESTROYER"),
                      plane("AIR", "Escuadrilla de Tablada", NAT, 3, "CAD", 6),
                      ship("R_CRU", "Crucero Libertad", REP, 3, [-4, 31], "CRUISER"), ship("R_DES", "Destructores Lepanto", REP, 1, [-2, 30], "DESTROYER"),
                      unit("R_MAL", "Guarnición de Málaga", REP, 2, "MAL", "GARRISON"), unit("R_COL", "Columna de Málaga", REP, 2, "MAL")],
            "goals": [{"type": "own", "city": "MAL"}],
        },
        {
            "title": "Desembarco en Almería",
            "text": "Málaga ya es nacional. Por tierra, [b]Almería[/b] queda lejos, tras las sierras. Llévate dos ejércitos por mar y toma la ciudad en tres turnos.\n\nUnos destructores republicanos patrullan delante del puerto.",
            "hint": "Turno 1: embarca los dos ejércitos en el transporte y navega hacia el este con el crucero delante. Hunde o aparta a los destructores antes de pasar a su lado. Junto a Almería, el crucero bombardea la ciudad (hasta 2 casillas) y luego asalta desde el transporte: los barcos al lado suman su fuerza.",
            "lesson": "El desembarco anfibio baja una columna. El bombardeo previo y los barcos de apoyo lo compensan.",
            "rounds": 3, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "enemy_forts": False, "recruit_pool": NO_POOL,
            "control": {"MAL": NAT},
            "units": [africa("AFR1", "Ejército de África I", "MAL"), africa("AFR2", "Ejército de África II", "MAL"),
                      ship("TRA", "Transporte Ciudad de Ceuta", NAT, 1, "MAL", "TRANSPORT"), ship("CRU", "Crucero Canarias", NAT, 4, [-2, 30], "CRUISER"),
                      unit("N_GAR", "Guarnición de Málaga", NAT, 2, "MAL", "GARRISON"),
                      unit("R_ALM", "Milicias de Almería", REP, 2, "ALM", "GARRISON"), unit("R_COL", "Columna de Almería", REP, 2, "ALM"),
                      unit("R_GUA", "Columna de Guadix", REP, 3, [4, 27]), ship("R_DES", "Destructores Lepanto", REP, 2, [3, 30], "DESTROYER")],
            "goals": [{"type": "own", "city": "ALM"}],
        },
        {
            "title": "El bloqueo del Estrecho",
            "side": REP,
            "text": "Juegas con la [b]República[/b]. Tres ejércitos de África esperan en Ceuta para cruzar el Estrecho y atacar [b]Málaga[/b]. El puente aéreo ya no funciona: solo pueden pasar por mar.\n\nConserva Málaga tres turnos.",
            "hint": "Tus barcos interceptan a todo convoy que entre en una casilla vecina. Pon el crucero y los destructores juntos entre Ceuta y la costa, lejos del Crucero Canarias, y ataca el transporte si puedes. En tierra, mete la columna de Ronda en Málaga.",
            "lesson": "El dominio del mar decide si el enemigo puede trasladar tropas. Un solo transporte hundido vale por dos ejércitos.",
            "start_round": 3, "rounds": 3, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "enemy_forts": False,
            "recruit_pool": NO_POOL,
            "units": [ship("R_CRU", "Crucero Libertad", REP, 4, [-4, 31], "CRUISER"), ship("R_DES", "Destructores Lepanto", REP, 3, [-5, 31], "DESTROYER"), ship("R_SUB", "Submarino B-1", REP, 2, [-2, 32], "SUBMARINE"),
                      unit("R_MAL", "Columna de Málaga", REP, 3, "MAL"), unit("R_MIL", "Milicias de Málaga", REP, 2, "MAL", "GARRISON"),
                      unit("R_RON", "Columna de Ronda", REP, 2, [-4, 28]),
                      africa("N_AFR1", "Ejército de África I", "CEU"), africa("N_AFR2", "Ejército de África II", "CEU"),
                      africa("N_AFR3", "Ejército de África III", "CEU"), ship("N_TRA", "Flotilla del Estrecho", NAT, 2, "CEU", "TRANSPORT"),
                      ship("N_TR2", "Transporte Ciudad de Cádiz", NAT, 1, "CEU", "TRANSPORT"),
                      ship("N_CAN", "Crucero Canarias", NAT, 4, "CAD", "CRUISER"), unit("N_COL", "Columna de Algeciras", NAT, 3, "ALG")],
            "goals": [{"type": "hold", "city": "MAL"}],
        },
    ],
    [
        {
            "title": "Volar el puente",
            "side": REP,
            "text": "Agosto de 1936. La columna de Yagüe sube hacia [b]Badajoz[/b]. El Guadiana solo se cruza por dos puentes: el de la ciudad y el de Medellín, al este.\n\nTienes [b]un solo equipo de ingenieros[/b]. Resiste cuatro turnos. La IA nacional juega de verdad y trae [b]zapadores[/b] que tienden puentes.",
            "hint": "El puente peligroso es el de Medellín: por ahí los nacionales cruzan sin mojarse. Turno 1: lleva los ingenieros a la casilla de la Columna de Mérida, pulsa Puentes y vuela Medellín; mete la columna en Badajoz. Turno 2: vuelve a Badajoz y vuela el puente de la ciudad. Turno 3: los zapadores nacionales habrán tendido un puente al este de Badajoz; ve a la orilla norte de ese puente y vuélalo. Si sus zapadores cruzan, cortan el suministro de la ciudad y su defensa cae a la mitad.",
            "lesson": "Un río sin puentes es una muralla: se puede atacar a través de él, pero el vencedor no puede avanzar.",
            "rounds": 4, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "cities": ["BAD", "CAC", "SEV", "CIU", "HUV", "MAD", "TOL"],
            "territory": {REP: [[-1, 19], [0, 19], [1, 19]]},
            "extra_bridges": [[-1, 19, -1, 20]],
            "marks": [[-1, 19], [-3, 20]],
            "units": [engineer("R_ENG", "Zapadores de Badajoz", REP, "BAD"), unit("R_MIL", "Milicias de Badajoz", REP, 2, "BAD", "GARRISON"),
                      unit("R_MER", "Columna de Mérida", REP, 3, [-1, 19]),
                      africa("N_ASE", "Columna Asensio", [-3, 21]), africa("N_CAS", "Columna Castejón", [-1, 21]),
                      africa("N_TEL", "Columna Tella", [-2, 21], 3), engineer("N_ENG", "Zapadores de Yagüe", NAT, [-2, 23]),
                      plane("N_AIR", "Escuadrilla de Tablada", NAT, 3, "SEV", 8)],
            "goals": [{"type": "hold", "city": "BAD"}],
        },
        {
            "title": "Tender un puente",
            "text": "Los republicanos han volado el puente de Badajoz. Aunque ganes un combate a través del río, [b]no podrás entrar[/b] en la ciudad. Tus ingenieros pueden tender un puente nuevo, pero los zapadores republicanos intentarán volarlo.\n\nToma Badajoz en tres turnos.",
            "hint": "Primero los ingenieros: pulsa Puentes y tiende el puente hacia el norte, al este de Badajoz. Luego cruza con las columnas a esa casilla y ataca desde allí, sin río. Al otro lado del río cortas el suministro de la ciudad y su defensa queda a la mitad. Si el puente cae, tiéndelo otra vez.",
            "lesson": "El orden importa: el puente se tiende antes de mover a las tropas que lo usarán.",
            "rounds": 3, "ai": True, "level": 1,
            "enemy_rebuild": False,
            "cities": ["BAD", "CAC", "SEV", "CIU", "HUV"],
            "territory": {REP: [[-1, 19], [0, 19], [1, 19]]},
            "destroyed_bridges": [[-3, 19, -3, 20]],
            "units": [engineer("ENG", "Zapadores de la Legión", NAT, [-2, 20]), africa("AFR1", "Columna Asensio", [-2, 21]),
                      africa("AFR2", "Columna Castejón", [-1, 21]), africa("TAB", "Columna Tella", [-3, 21], 3),
                      plane("AIR", "Escuadrilla de Tablada", NAT, 3, "SEV", 8),
                      unit("R_MIL", "Milicias de Badajoz", REP, 2, "BAD", "GARRISON"), unit("R_ASA", "Guardia de Asalto", REP, 2, "BAD", "GARRISON"),
                      unit("R_CAR", "Carabineros de Badajoz", REP, 2, "BAD", "GARRISON"), engineer("R_ENG", "Zapadores de Badajoz", REP, [0, 19])],
            "reserve": [later(unit("R_MER", "Columna de Mérida", REP, 3, "BAD"), 2, ["BAD"])],
            "goals": [{"type": "own", "city": "BAD"}],
        },
        {
            "title": "El Alcázar de Toledo",
            "text": "Septiembre de 1936. Toma [b]Toledo[/b] en cuatro turnos. Madrid enviará columnas de socorro, y el Tajo rodea la ciudad por el sur y el este: solo se entra desde el norte y el oeste.",
            "hint": "Cruza por los puentes de Talavera. Pon una pila en la carretera de Madrid, al nordeste de Toledo: frena los refuerzos y corta el suministro. Bombardea con la artillería y asalta desde el norte cuando el defensor esté aislado.",
            "lesson": "Aislar la ciudad antes del asalto vale más que llegar el primero.",
            "rounds": 4, "ai": True, "level": 1, "points": 3,
            "enemy_rebuild": False,
            "cities": CENTER, "control": {"TAL": NAT},
            "recruit_pool": NO_POOL,
            "units": [africa("ASE", "Columna Asensio", "TAL"), africa("CAS", "Columna Castejón", "TAL"),
                      africa("TEL", "Columna Tella", [4, 15], 3), artillery("ART", "Artillería pesada", NAT, [4, 15]),
                      unit("AVI", "Columna de Ávila", NAT, 3, "AVI"), plane("AIR", "Escuadrilla de Tablada", NAT, 3, "SAL", 6, bomber=True),
                      unit("R_TOL", "Columna de Toledo", REP, 3, "TOL"), unit("R_MIL", "Milicias de Toledo", REP, 2, "TOL", "GARRISON"),
                      unit("R_MAD", "Milicias de Madrid", REP, 2, "MAD", "GARRISON"), unit("R_MAN", "Columna Mangada", REP, 3, [8, 14]),
                      plane("R_AIR", "Escuadrilla de Getafe", REP, 2, "MAD", 6)],
            "reserve": [later(unit("R_ROS", "Columna del Rosal", REP, 3, "MAD"), 2, ["MAD"]),
                        later(unit("R_DUR", "Columna Durruti", REP, 3, "MAD"), 3, ["MAD", "GUA"])],
            "goals": [{"type": "own", "city": "TOL"}],
        },
    ],
    [
        {
            "title": "Fuego de artillería",
            "text": "Jaén está defendida por dos fichas que suman 5 y la República tiene artillería en la ciudad. Tu pila de 11 solo saca 1:1 contra ella. Tienes tres turnos y la IA juega al máximo nivel.\n\nLa [b]Artillería pesada[/b] dispara a 2 casillas o menos en la fase de combate.",
            "hint": "En combate, selecciona la artillería, pulsa Bombardear y toca Jaén: con 2, 4 o 5 hiere a la ficha más débil (fuerza a la mitad hasta el final de su turno); si vuelve a acertar cuando ya está herida, la elimina. Después ataca con la pila. Cuidado: su artillería también puede bombardear tu pila. Si falla, bombardea otra vez el turno siguiente antes de que llegue la columna de Úbeda.",
            "lesson": "Bombardear antes de asaltar debilita al defensor sin arriesgar tus tropas.",
            "rounds": 3, "ai": True, "level": 2,
            "units": [artillery("ART", "Artillería pesada de Córdoba", NAT, [1, 24]),
                      africa("AFR1", "Ejército de África I", [2, 24]), unit("CDB", "Columna de Córdoba", NAT, 4, [2, 24]),
                      unit("GRA", "Columna de Granada", NAT, 3, [2, 24]),
                      unit("R_JAE", "Columna de Jaén", REP, 3, "JAE"), unit("R_MIL", "Milicias de Jaén", REP, 2, "JAE", "GARRISON"),
                      artillery("R_ART", "Artillería de Jaén", REP, "JAE", 2)],
            "reserve": [later(unit("R_UBE", "Columna de Úbeda", REP, 3, "JAE"), 2, ["JAE"])],
            "goals": [{"type": "own", "city": "JAE"}],
        },
        {
            "title": "Los tanques de Seseña",
            "side": REP,
            "text": "Octubre de 1936. Llegan los primeros [b]blindados soviéticos[/b]. Las columnas africanas están a las puertas de Madrid y ya han tomado Toledo.\n\nRecupera [b]Toledo[/b] en cuatro turnos sin perder [b]Madrid[/b]. Desde el turno 4 las carreteras están abiertas.",
            "hint": "La carretera Madrid–Toledo da +2 PM a quien empieza con todos sus PM y la sigue. Rompe primero la pila de Seseña con los blindados, la Brigada y el apoyo de la artillería. Toledo está fortificada y tiene el Tajo al sur y al este: atácala desde el norte o el oeste, mejor cuando la hayas aislado. Deja siempre dos fichas en Madrid.",
            "lesson": "Los blindados siguen las reglas de los ejércitos, pero no pueden volar en avión. Las carreteras multiplican su alcance.",
            "start_round": 4, "rounds": 4, "ai": True, "level": 2, "points": 0,
            "ai_attack_column": 2,
            "cities": CENTER, "control": {"TOL": NAT, "TAL": NAT}, "fortifications": {"TOL": NAT},
            "recruit_pool": NO_POOL,
            "units": [unit("R_BLI", "Blindados soviéticos", REP, 4, "MAD", armored=True), unit("R_LIS", "Columna Líster", REP, 3, "MAD"),
                      unit("R_MIL", "Milicias de Madrid", REP, 2, "MAD", "GARRISON"), unit("R_BI", "XI Brigada Internacional", REP, 4, [9, 15], sub="BI"),
                      artillery("R_ART", "Artillería de Madrid", REP, [8, 14], 3), plane("R_CHA", "Cazas Chatos", REP, 3, "MAD", 7, "USSR", air_role="FIGHTER_BOMBER"),
                      africa("N_VAR", "Columna Varela", [8, 15]), africa("N_CAS", "Columna Castejón", [8, 15]), africa("N_ASE", "Columna Asensio", [7, 15]),
                      africa("N_TEL", "Columna Tella", "TOL", 3), unit("N_GAR", "Guarnición de Toledo", NAT, 2, "TOL", "GARRISON"),
                      plane("N_CON", "Legión Cóndor", NAT, 3, "SAL", 8, "CONDOR", bomber=True)],
            "reserve": [later(africa("N_BAR", "Columna Barrón", "TAL"), 5, ["TAL", "TOL"])],
            "goals": [{"type": "own", "city": "TOL"}, {"type": "hold", "city": "MAD"}],
        },
        {
            "title": "La sierra de Granada",
            "side": REP,
            "text": "Agosto de 1936. [b]Granada[/b] ha quedado nacional, rodeada de sierras republicanas. Tómala en cuatro turnos antes de que llegue la columna de socorro de Varela.\n\nGranada está en plena montaña.",
            "hint": "Las guarniciones no pueden entrar en montaña y la montaña cuesta 2 PM: las milicias no te sirven para el asalto. Corta primero el camino del oeste con una columna y bombardea con la artillería. Asalta con las columnas desde las casillas de llano del sur, junto a la costa de Motril.",
            "lesson": "Montaña: cuesta 2 PM, prohibida para guarniciones y baja una columna a quien ataque allí.",
            "start_round": 2, "rounds": 4, "ai": True, "level": 2,
            "ai_attack_column": 2,
            "recruit_pool": NO_POOL,
            "units": [unit("R_MAR", "Columna Maroto", REP, 4, [3, 28]), unit("R_ALM", "Columna de Almería", REP, 3, [4, 27]),
                      unit("R_JAE", "Columna de Jaén", REP, 3, [4, 25]), unit("R_GUA", "Milicias de Guadix", REP, 2, [4, 27], "GARRISON"),
                      artillery("R_ART", "Artillería de Motril", REP, [3, 28], 3), plane("R_AIR", "Escuadrilla de Málaga", REP, 2, "MAL", 6),
                      unit("N_GAR", "Guarnición de Granada", NAT, 2, "GRA", "GARRISON"), unit("N_COL", "Columna de Granada", NAT, 3, "GRA"),
                      africa("N_VAR", "Columna Varela", [-1, 26]), plane("N_AIR", "Escuadrilla de Tablada", NAT, 3, "SEV", 8)],
            "reserve": [later(unit("N_LOJ", "Columna de Loja", NAT, 3, "SEV"), 3, ["SEV", "CDB"])],
            "goals": [{"type": "own", "city": "GRA"}],
        },
    ],
    [
        {
            "title": "Cerco y asalto",
            "text": "Jaén está fortificada, la defiende una columna de fuerza 4 y la IA, al máximo nivel, mandará refuerzos desde Úbeda. Atacar ya es arriesgado. Tienes tres turnos.",
            "hint": "Turno 1: corta su suministro con una pila al oeste (Columna y Guarnición de Córdoba) y la Columna de Granada al este. Turno 2: aislada combate a mitad de fuerza y tú subes una columna. No dejes que la columna de Úbeda rompa el cerco.",
            "lesson": "Primero aislar y después atacar: el defensor pierde la mitad de su fuerza y tú ganas una columna.",
            "rounds": 3, "ai": True, "level": 2, "fortifications": {"JAE": REP},
            "ai_attack_column": 2,
            "recruit_pool": NO_POOL,
            "units": [unit("CDB", "Columna de Córdoba", NAT, 4, "CDB"), unit("GAR", "Guarnición de Córdoba", NAT, 2, "CDB", "GARRISON"),
                      unit("GRA", "Columna de Granada", NAT, 3, "GRA"), plane("AIR", "Escuadrilla de Tablada", NAT, 3, "GRA", 4),
                      africa("AFR", "Ejército de África I", [1, 25]),
                      unit("R_JAE", "Columna de Jaén", REP, 4, "JAE"), unit("R_UBE", "Columna de Úbeda", REP, 3, [7, 24])],
            "goals": [{"type": "own", "city": "JAE"}],
        },
        {
            "title": "Dos frentes, una fortificación",
            "side": REP,
            "text": "Juegas con la [b]República[/b]. Los nacionales atacarán Jaén y Málaga a la vez, y la IA juega al máximo nivel. Solo tienes 3 PP: una fortificación. Resiste tres turnos.",
            "hint": "A Jaén puede llegar la Columna de Úbeda; a Málaga no llega nadie. Fortifica Málaga y mete Úbeda en Jaén. Usa los cazas para disputar el cielo donde ataque la Legión Cóndor.",
            "lesson": "Con recursos escasos, refuerza donde puedas mover tropas y fortifica donde no.",
            "start_round": 2, "rounds": 3, "points": 3, "ai": True, "level": 2,
            "ai_attack_column": 2,
            "recruit_pool": NO_POOL,
            "territory": {NAT: [[-4, 29], [-5, 29]]},
            "units": [unit("R_JAE", "Milicias de Jaén", REP, 2, "JAE", "GARRISON"), unit("R_UBE", "Columna de Úbeda", REP, 3, [5, 24]),
                      unit("R_MAL", "Guarnición de Málaga", REP, 2, "MAL", "GARRISON"), unit("R_COL", "Columna de Málaga", REP, 3, "MAL"),
                      plane("R_AIR", "Cazas de Málaga", REP, 2, "MAL", 4),
                      unit("N_COL", "Columna de Córdoba", NAT, 4, [2, 24]), unit("N_GAR", "Guarnición de Córdoba", NAT, 2, [2, 24], "GARRISON"), africa("N_AF4", "Columna Varela", [2, 24]),
                      africa("N_AFR", "Ejército de África I", [-4, 29]), unit("N_LEG", "Bandera de la Legión", NAT, 2, [-4, 29], sub="AFRICA"),
                      africa("N_AF2", "Ejército de África II", [-5, 29]), plane("N_CON", "Legión Cóndor", NAT, 3, "CAD", 6, "CONDOR")],
            "reserve": [later(africa("N_AF3", "Ejército de África III", "CDB"), 3, ["CDB"])],
            "goals": [{"type": "hold", "city": "JAE"}, {"type": "hold", "city": "MAL"}],
        },
        {
            "title": "Málaga y Almería",
            "text": "Toma [b]Málaga[/b] y [b]Almería[/b] en tres turnos. Málaga está fortificada y tiene cazas; Almería recibirá una columna de refuerzo y tiene el mar al lado.",
            "hint": "Málaga: África I y el Tabor junto a la ciudad, el crucero en el mar y la Legión Cóndor. Almería: la Columna de Granada y la Bandera al oeste de la ciudad y los destructores en el mar de al lado.",
            "lesson": "Dos ofensivas a la vez obligan a repartir bien la aviación y la flota.",
            "rounds": 3, "ai": True, "level": 2, "fortifications": {"MAL": REP},
            "ai_attack_column": 2,
            "units": [africa("AFR1", "Ejército de África I", [-6, 29]), africa("TAB", "Tabor de Regulares", [-6, 29]),
                      ship("CRU", "Crucero Canarias", NAT, 4, "ALG"), plane("AIR", "Legión Cóndor", NAT, 3, "CAD", 6, "CONDOR"),
                      unit("GRA", "Columna de Granada", NAT, 4, "GRA"), unit("LEG", "Bandera de la Legión", NAT, 2, "GRA", sub="AFRICA"),
                      ship("DES", "Destructores Velasco", NAT, 3, [2, 30]),
                      unit("R_MAL", "Columna de Málaga", REP, 3, "MAL"), plane("R_AIR", "Cazas de Málaga", REP, 1, "MAL", 3),
                      unit("R_ALM", "Milicias de Almería", REP, 2, "ALM", "GARRISON")],
            "reserve": [later(unit("R_GUA", "Columna de Guadix", REP, 3, "ALM"), 2, ["ALM"])],
            "goals": [{"type": "own", "city": "MAL"}, {"type": "own", "city": "ALM"}],
        },
    ],
    [
        {
            "title": "No pasarán",
            "side": REP,
            "text": "Noviembre de 1936. Cuatro columnas africanas y la Legión Cóndor atacan [b]Madrid[/b]. Por el norte, otra columna baja hacia [b]Guadalajara[/b], tu salida hacia Valencia.\n\nResiste cuatro turnos sin perder ninguna de las dos. Llegan las Brigadas Internacionales.",
            "hint": "Fortifica Madrid con los PP del primer turno y mete tres fichas fuertes. No dejes fichas sueltas fuera: la IA solo ataca cuando tiene buena proporción. Manda a Guadalajara la Brigada XI cuando llegue y usa los Chatos para defender.",
            "lesson": "En defensa, la fuerza concentrada en buen terreno aguanta; las fichas aisladas caen una a una.",
            "start_round": 2, "rounds": 4, "ai": True, "level": 2, "points": 3,
            "ai_attack_column": 2,
            "cities": CENTER, "control": {"TOL": NAT, "TAL": NAT},
            "recruit_pool": NO_POOL,
            "units": [unit("R_MIL", "Milicias de Madrid", REP, 2, "MAD", "GARRISON"), unit("R_LIS", "Columna Líster", REP, 3, [8, 14]),
                      unit("R_ROS", "Columna del Rosal", REP, 3, [8, 15]), artillery("R_ART", "Artillería de Madrid", REP, "MAD"),
                      unit("R_GUA", "Milicias de Guadalajara", REP, 2, "GUA", "GARRISON"), plane("R_AIR", "Escuadrilla de Getafe", REP, 2, "MAD", 6),
                      africa("N_VAR", "Columna Varela", "TOL"), africa("N_ASE", "Columna Asensio", [7, 15]),
                      africa("N_CAS", "Columna Castejón", [6, 14]), africa("N_BAR", "Columna Barrón", [6, 15]),
                      unit("N_SEG", "Columna García Escámez", NAT, 4, "SEG"), artillery("N_ART", "Artillería pesada", NAT, [6, 15]),
                      plane("N_CON", "Legión Cóndor", NAT, 4, "SAL", 8, "CONDOR", bomber=True)],
            "reserve": [later(unit("R_BI11", "XI Brigada Internacional", REP, 4, "MAD", sub="BI"), 3, ["MAD"]),
                        later(unit("R_DUR", "Columna Durruti", REP, 3, "MAD"), 3, ["GUA", "MAD"]),
                        later(plane("R_CHA", "Cazas Chatos", REP, 3, "MAD", 7, "USSR", air_role="FIGHTER_BOMBER"), 3, ["MAD"]),
                        later(africa("N_YAG", "Columna Yagüe", "TAL"), 2, ["TAL", "TOL"]), later(africa("N_DEL", "Columna Delgado Serrano", "TAL"), 3, ["TAL", "TOL"])],
            "goals": [{"type": "hold", "city": "MAD"}, {"type": "hold", "city": "GUA"}],
        },
        {
            "title": "El Jarama",
            "side": REP,
            "text": "Febrero de 1937. Los nacionales quieren cruzar el [b]Jarama[/b] y cortar la carretera de Valencia. Hay tres puentes: uno al sur de Madrid y dos junto a Guadalajara.\n\nTienes dos equipos de ingenieros y cuatro turnos. Conserva Madrid y Guadalajara.",
            "hint": "Cada ingeniero vuela un puente por turno, pero los nacionales también traen zapadores que pueden tender puentes nuevos: vigila su ficha. Los Zapadores de Madrid vuelan el suyo el turno 1; los de Guadalajara tienen dos, así que protege su casilla con la Brigada XV mientras vuelan el segundo. Si un puente cae en manos nacionales, contraataca antes de que crucen más tropas.",
            "lesson": "Elegir qué puente volar primero es elegir dónde quieres que ataque el enemigo.",
            "start_round": 4, "rounds": 4, "ai": True, "level": 2,
            "ai_attack_column": 2,
            "cities": CENTER, "control": {"TOL": NAT, "TAL": NAT},
            "recruit_pool": NO_POOL,
            "marks": [[9, 15], [11, 14]],
            "units": [engineer("R_EN1", "Zapadores de Madrid", REP, [9, 15]), engineer("R_EN2", "Zapadores de Guadalajara", REP, [11, 14]),
                      unit("R_BI15", "XV Brigada Internacional", REP, 4, [10, 14], sub="BI"), unit("R_LIS", "División Líster", REP, 4, "MAD"),
                      unit("R_MIL", "Milicias de Madrid", REP, 2, "MAD", "GARRISON"), unit("R_GUA", "Milicias de Guadalajara", REP, 2, "GUA", "GARRISON"),
                      plane("R_CHA", "Cazas Chatos", REP, 3, "MAD", 7, "USSR", air_role="FIGHTER_BOMBER"),
                      africa("N_1", "Brigada Rada", [9, 16]), africa("N_2", "Brigada Sáenz de Buruaga", [10, 15]),
                      africa("N_3", "Brigada Barrón", [11, 15]), africa("N_4", "Brigada Asensio", [12, 14]),
                      artillery("N_ART", "Artillería pesada", NAT, [10, 16]), engineer("N_ENG", "Zapadores de Varela", NAT, [10, 16]),
                      plane("N_CON", "Legión Cóndor", NAT, 4, "SAL", 8, "CONDOR", bomber=True)],
            "goals": [{"type": "hold", "city": "MAD"}, {"type": "hold", "city": "GUA"}],
        },
        {
            "title": "Guadalajara",
            "side": REP,
            "text": "Marzo de 1937. Las divisiones italianas del [b]CTV[/b] avanzan bajo la lluvia hacia Guadalajara. Su aviación está en el barro; la tuya despega desde Madrid.\n\nEn cuatro turnos, destruye las dos divisiones de camisas negras y conserva Guadalajara.",
            "hint": "Las Fiamme Nere y las Penne Nere tienen fuerza 2. Junta las dos brigadas internacionales y la División Líster contra una de ellas y suma los dos escuadrones de cazas. Un DR no basta: rodea la casilla para que no puedan retroceder.",
            "lesson": "Con la superioridad aérea de tu lado, un contraataque concentrado destroza a un enemigo que avanza.",
            "start_round": 5, "rounds": 4, "ai": True, "level": 2,
            "cities": CENTER,
            "recruit_pool": NO_POOL,
            "units": [unit("R_BI11", "XI Brigada Internacional", REP, 4, "GUA", sub="BI"), unit("R_BI12", "XII Brigada Internacional", REP, 4, [11, 12], sub="BI"),
                      unit("R_LIS", "División Líster", REP, 4, [10, 12]), unit("R_MER", "División Mera", REP, 3, [12, 13]),
                      unit("R_GUA", "Milicias de Guadalajara", REP, 2, "GUA", "GARRISON"), unit("R_MAD", "Milicias de Madrid", REP, 2, "MAD", "GARRISON"),
                      plane("R_CHA", "Cazas Chatos", REP, 3, "MAD", 7, "USSR", air_role="FIGHTER_BOMBER"), plane("R_MOS", "Cazas Moscas", REP, 3, "MAD", 7, "USSR"),
                      unit("N_LIT", "División Littorio", NAT, 3, [12, 10], sub="CTV"), unit("N_DIO", "División Dio lo Vuole", NAT, 3, [13, 10], sub="CTV"),
                      unit("N_FIA", "División Fiamme Nere", NAT, 2, [12, 11], sub="CTV"), unit("N_PEN", "División Penne Nere", NAT, 2, [13, 11], sub="CTV"),
                      unit("N_MOS", "División Moscardó", NAT, 3, [10, 11]),
                      unit("N_BLI", "Blindados del CTV", NAT, 3, [13, 10], sub="CTV", armored=True)],
            "goals": [{"type": "eliminate", "units": ["N_FIA", "N_PEN"]}, {"type": "hold", "city": "GUA"}],
        },
    ],
    [
        {
            "title": "La campaña del Sur",
            "text": "En cinco turnos toma [b]Huelva, Málaga, Jaén y Almería[/b] sin perder [b]Granada[/b]. Una columna republicana avanza desde el este y la IA defiende.",
            "hint": "Lleva la Columna de Sevilla a Huelva. Cerca Jaén con la pila de Córdoba al oeste y la Columna de Granada al este, y atácala al turno siguiente. Málaga necesita crucero y aviación, y Almería, los destructores. Deja siempre una ficha en Granada. Los PP solo sirven para fortificar.",
            "lesson": "Atacar sin descuidar la retaguardia: una ciudad sin guarnición se pierde en un turno.",
            "start_round": 2, "rounds": 5, "points": 6, "ai": True, "level": 2,
            "ai_attack_column": 2,
            "recruit_pool": NO_POOL,
            "units": [unit("SEV", "Columna de Sevilla", NAT, 4, "SEV"), unit("GAR", "Guarnición de Sevilla", NAT, 2, "SEV", "GARRISON"),
                      africa("AFR1", "Ejército de África I", [-6, 29]), africa("TAB", "Tabor de Regulares", [-6, 29]),
                      ship("CRU", "Crucero Canarias", NAT, 4, "ALG"), plane("AIR", "Legión Cóndor", NAT, 3, "CAD", 6, "CONDOR"),
                      unit("CDB", "Columna de Córdoba", NAT, 4, "CDB"), unit("GCO", "Guarnición de Córdoba", NAT, 2, "CDB", "GARRISON"),
                      unit("GRA", "Columna de Granada", NAT, 3, "GRA"),
                      unit("GGA", "Guarnición de Granada", NAT, 2, "GRA", "GARRISON"), unit("LEG", "Bandera de la Legión", NAT, 2, "GRA", sub="AFRICA"),
                      ship("DES", "Destructores Velasco", NAT, 3, [2, 30]),
                      unit("R_HUV", "Milicias de Huelva", REP, 2, "HUV", "GARRISON"), unit("R_MAL", "Columna de Málaga", REP, 3, "MAL"),
                      unit("R_JAE", "Milicias de Jaén", REP, 2, "JAE", "GARRISON"), unit("R_ALM", "Milicias de Almería", REP, 2, "ALM", "GARRISON"),
                      unit("R_UBE", "Columna de Úbeda", REP, 3, [7, 25])],
            "goals": [{"type": "own", "city": "HUV"}, {"type": "own", "city": "MAL"}, {"type": "own", "city": "JAE"},
                      {"type": "own", "city": "ALM"}, {"type": "hold", "city": "GRA"}],
        },
        {
            "title": "El Cinturón de Hierro",
            "text": "Junio de 1937. [b]Bilbao[/b] está fortificada y bien defendida. Tienes seis turnos, las Brigadas Navarras, la Legión Cóndor y la flota.\n\nUn asalto directo saldría a 1:1 o peor. Piensa cómo debilitar la ciudad antes.",
            "hint": "Bilbao se abastece desde Santander por el oeste. Envía dos brigadas por el sur a cortar la costa al oeste de la ciudad: aislada, su defensa baja a la mitad y tú ganas una columna. Acerca el Cervera para bombardear desde el mar y ataca con todo cuando esté cercada.",
            "lesson": "Una fortaleza se rinde antes por hambre que por asalto.",
            "start_round": 6, "rounds": 6, "ai": True, "level": 2, 
            "ai_attack_column": 2,
            "cities": NORTH, "control": {"SSB": NAT},
            "fortifications": {"BIL": REP},
            "recruit_pool": NO_POOL,
            "units": [unit("N_BN1", "I Brigada Navarra", NAT, 4, [18, 4]), unit("N_BN2", "II Brigada Navarra", NAT, 4, [18, 5]),
                      unit("N_BN3", "III Brigada Navarra", NAT, 4, "VIT"), unit("N_BN4", "IV Brigada Navarra", NAT, 4, [16, 6]),
                      artillery("N_ART", "Artillería pesada", NAT, [18, 4]), plane("N_CON", "Legión Cóndor", NAT, 4, "VIT", 8, "CONDOR", bomber=True),
                      ship("N_CER", "Crucero Almirante Cervera", NAT, 3, [18, 3], "CRUISER"),
                      unit("R_BAT", "Batallones vascos", REP, 3, "BIL"), unit("R_MIL", "Milicias de Bilbao", REP, 2, "BIL", "GARRISON"),
                      engineer("R_ENG", "Zapadores vascos", REP, "BIL"), unit("R_EUS", "Ejército de Euskadi", REP, 3, [15, 5]),
                      unit("R_SAN", "Columna de Santander", REP, 3, "SAN"), unit("R_GAR", "Milicias de Santander", REP, 2, "SAN", "GARRISON")],
            "reserve": [later(unit("R_AST", "Columna asturiana", REP, 3, "SAN"), 8, ["SAN"])],
            "goals": [{"type": "own", "city": "BIL"}],
        },
        {
            "title": "El Frente Norte",
            "text": "Agosto de 1937. Bilbao ya es tuya. Toma [b]Santander[/b] y [b]Gijón[/b] en seis turnos. Santander está fortificada. Entre las dos ciudades están los Picos de Europa: la montaña cuesta 2 PM y protege al defensor.",
            "hint": "Santander primero, con el CTV y dos brigadas por el sur y el crucero en la costa. Mientras, las columnas gallegas de Oviedo fijan a los asturianos. Para Gijón, rodea las montañas por la costa: no ataques en montaña si puedes evitarlo.",
            "lesson": "En una campaña larga, cada turno cuenta: decide qué tropas avanzan y cuáles protegen lo conquistado.",
            "start_round": 8, "rounds": 6, "ai": True, "level": 2, 
            "ai_attack_column": 2,
            "cities": NORTH, "control": {"SSB": NAT, "BIL": NAT}, "fortifications": {"SAN": REP},
            "recruit_pool": NO_POOL,
            "units": [unit("N_BN1", "I Brigada Navarra", NAT, 4, [15, 4]), unit("N_BN2", "II Brigada Navarra", NAT, 4, [15, 5]),
                      unit("N_LIT", "División Littorio", NAT, 4, [14, 6], sub="CTV"), unit("N_BN4", "IV Brigada Navarra", NAT, 4, [13, 6]),
                      unit("N_GAL", "Columnas gallegas", NAT, 4, [8, 3]), unit("N_OVI", "Guarnición de Oviedo", NAT, 2, "OVI", "GARRISON"), unit("N_GA2", "Columna Aranda", NAT, 4, "OVI"),
                      plane("N_CON", "Legión Cóndor", NAT, 4, "BIL", 8, "CONDOR", bomber=True), ship("N_CER", "Crucero Almirante Cervera", NAT, 3, [15, 3], "CRUISER"),
                      unit("R_SAN", "Ejército de Santander", REP, 3, "SAN"), unit("R_GAR", "Milicias de Santander", REP, 2, "SAN", "GARRISON"),
                      unit("R_VAS", "Batallones vascos", REP, 3, [13, 4]), unit("R_MIN", "Mineros asturianos", REP, 3, [10, 4]),
                      unit("R_AST", "Columna asturiana", REP, 3, [11, 3]), unit("R_GIJ", "Milicias de Gijón", REP, 2, "GIJ", "GARRISON"),
                      ship("R_CIS", "Destructor Císcar", REP, 2, "GIJ", "DESTROYER")],
            "goals": [{"type": "own", "city": "SAN"}, {"type": "own", "city": "GIJ"}],
        },
    ],
    [
        {
            "title": "Belchite",
            "side": REP,
            "text": "Agosto de 1937. Ofensiva sobre [b]Zaragoza[/b]. El Ebro la protege por el norte y el este; por el sur se llega en seco, pero antes está [b]Belchite[/b], una posición fortificada.\n\nTienes cuatro turnos. Los nacionales traerán refuerzos.",
            "hint": "No te quedes atascado en Belchite: bombardéala con la artillería, rodéala con una ficha y sigue con el resto hacia Zaragoza por el sur. Ataca Zaragoza desde el suroeste, sin río, y antes de que lleguen los refuerzos del turno 2.",
            "lesson": "Un obstáculo fortificado se puede dejar atrás si lo dejas aislado.",
            "start_round": 8, "rounds": 4, "ai": True, "level": 2,
            "ai_attack_column": 2,
            "cities": ARAGON,
            "fortifications": {"ZAR": NAT},
            "recruit_pool": NO_POOL,
            "units": [unit("R_BI15", "XV Brigada Internacional", REP, 4, [20, 12], sub="BI"), unit("R_BI11", "XI Brigada Internacional", REP, 4, [21, 12], sub="BI"),
                      unit("R_LIS", "División Líster", REP, 4, [20, 13]), unit("R_KM", "División Karl Marx", REP, 3, [21, 11]),
                      artillery("R_ART", "Artillería del Ejército del Este", REP, [21, 12]), plane("R_CHA", "Cazas Chatos", REP, 3, "BCN", 8, "USSR"),
                      unit("N_ZAR", "Guarnición de Zaragoza", NAT, 2, "ZAR", "GARRISON"), unit("N_52", "División 52", NAT, 3, "ZAR"),
                      unit("N_BEL", "Guarnición de Belchite", NAT, 3, [19, 12], "GARRISON"),
                      unit("N_105", "División 105", NAT, 3, [18, 11]), plane("N_AIR", "Escuadrilla de Zaragoza", NAT, 2, "ZAR", 6)],
            "reserve": [later(unit("N_13", "División 13", NAT, 4, "ZAR"), 9, ["ZAR", "HUE"]),
                        later(unit("N_150", "División 150", NAT, 4, "ZAR"), 10, ["ZAR", "HUE"])],
            "goals": [{"type": "own", "city": "ZAR"}],
        },
        {
            "title": "Teruel",
            "side": REP,
            "text": "Diciembre de 1937. Toma [b]Teruel[/b], una ciudad en plena montaña, y [b]consérvala[/b] hasta el final del quinto turno. La contraofensiva nacional llegará desde Zaragoza.",
            "hint": "Teruel está en montaña, que baja una columna al atacante: rodea primero Teruel por el este y el sur para aislarla y tómala el turno 2 o 3. Después deja dentro tres fichas y fortifícala con los PP: atacar una ciudad fortificada en montaña le costará dos columnas a la IA, que llegará con tres cuerpos de ejército y artillería.",
            "lesson": "Conquistar es la mitad del trabajo: hay que llegar al final con fuerzas para conservarlo.",
            "start_round": 9, "rounds": 5, "ai": True, "level": 2, "points": 2,
            "ai_attack_column": 2,
            "cities": ARAGON,
            "recruit_pool": NO_POOL,
            "units": [unit("R_LIS", "División Líster", REP, 4, [17, 15]), unit("R_EI", "Ejército de Levante", REP, 4, [16, 16]),
                      unit("R_CAM", "División El Campesino", REP, 4, [15, 16]), unit("R_XX", "XX Cuerpo de Ejército", REP, 4, [18, 14]),
                      artillery("R_ART", "Artillería de Levante", REP, [17, 16]), plane("R_CHA", "Cazas Chatos", REP, 3, "VLC", 7, "USSR"),
                      unit("N_TER", "Guarnición de Teruel", NAT, 2, "TER", "GARRISON"), unit("N_REY", "Columna Rey d'Harcourt", NAT, 3, "TER"),
                      unit("N_CAL", "Columna de Calatayud", NAT, 3, [17, 12])],
            "reserve": [later(unit("N_GN", "Cuerpo de Galicia", NAT, 4, "ZAR"), 10, ["ZAR"]),
                        later(unit("N_CC", "Cuerpo de Castilla", NAT, 4, "ZAR"), 10, ["ZAR"]),
                        later(artillery("N_ART", "Artillería pesada", NAT, "ZAR"), 11, ["ZAR"]),
                        later(africa("N_MAR", "Cuerpo Marroquí", "ZAR"), 12, ["ZAR"]),
                        later(plane("N_CON", "Legión Cóndor", NAT, 4, "ZAR", 8, "CONDOR", bomber=True), 11, ["ZAR"])],
            "goals": [{"type": "hold", "city": "TER"}],
        },
        {
            "title": "La batalla del Ebro",
            "side": REP,
            "text": "Julio de 1938. El Ejército del Ebro cruzará el río por sorpresa. El puente de Tortosa está volado. Toma [b]Tortosa[/b] y consérvala hasta el final del quinto turno.",
            "hint": "Los ingenieros tienden un puente por turno. Tiéndelo al norte de Tortosa, cruza con las divisiones y ataca la ciudad desde allí, sin río. Usa el segundo equipo para abrir otro paso: si los nacionales bombardean o contraatacan el primero, tus tropas no quedarán atrapadas.",
            "lesson": "Una cabeza de puente necesita más de un puente: si cae el único, todo lo que está al otro lado queda aislado.",
            "start_round": 13, "rounds": 5, "ai": True, "level": 2, "points": 2,
            "cities": ARAGON, "control": {"TOR": NAT, "LLE": NAT, "CAS": NAT, "TER": NAT},
            "destroyed_bridges": [[22, 12, 23, 12]],
            "recruit_pool": NO_POOL,
            "units": [engineer("R_EN1", "Pontoneros del Ebro", REP, [23, 11]), engineer("R_EN2", "Pontoneros de Mora", REP, [23, 10]),
                      unit("R_V", "V Cuerpo de Ejército", REP, 4, [23, 11]), unit("R_XV", "XV Cuerpo de Ejército", REP, 4, [23, 10]),
                      unit("R_35", "35 División Internacional", REP, 4, [24, 10], sub="BI"), unit("R_LIS", "División Líster", REP, 4, [23, 12]),
                      artillery("R_ART", "Artillería del Ebro", REP, [24, 10]),
                      unit("N_50", "División 50", NAT, 3, "TOR"), unit("N_GAR", "Guarnición de Tortosa", NAT, 2, "TOR", "GARRISON"),
                      unit("N_105", "División 105", NAT, 2, [21, 11]), artillery("N_ART", "Artillería pesada", NAT, [21, 12]),
                      plane("N_CON", "Legión Cóndor", NAT, 4, "ZAR", 8, "CONDOR", bomber=True)],
            "reserve": [later(unit("N_MAR", "Cuerpo Marroquí", NAT, 4, "ZAR", sub="AFRICA"), 15, ["CAS", "TER"]),
                        later(unit("N_NAV", "Cuerpo de Navarra", NAT, 4, "ZAR"), 15, ["CAS", "TER"]),
                        later(unit("N_CTV", "Cuerpo de Tropas Voluntarias", NAT, 4, "ZAR", sub="CTV"), 16, ["CAS", "TER"])],
            "goals": [{"type": "hold", "city": "TOR"}],
        },
    ],
    [
        {
            "title": "Al Mediterráneo",
            "text": "Abril de 1938. Rompe el frente de Aragón y llega al mar: toma [b]Tortosa[/b] y [b]Castellón[/b] en cinco turnos para partir en dos la República.",
            "hint": "Concentra el CTV y los navarros en un solo punto del frente, al sur del Ebro, en vez de atacar en todas partes. Tortosa está a 5 hexágonos: llega en dos turnos y deja una guarnición. Después baja por la costa hacia Castellón con el crucero apoyando. Desde Palma, el transporte puede desembarcar la Columna de Baleares junto a Castellón si los destructores no lo interceptan.",
            "lesson": "Una ruptura concentrada en un punto rinde más que presionar todo el frente.",
            "start_round": 11, "rounds": 5, "ai": True, "level": 2, "points": 2, 
            "ai_attack_column": 2,
            "cities": ARAGON + ["PMA"], "control": {"TER": NAT}, "fortifications": {"TOR": REP},
            "recruit_pool": NO_POOL,
            "units": [unit("N_CTV", "Cuerpo de Tropas Voluntarias", NAT, 4, [19, 11], sub="CTV"), unit("N_NAV", "Cuerpo de Navarra", NAT, 4, [19, 11]),
                      africa("N_MAR", "Cuerpo Marroquí", [18, 11]), unit("N_GAL", "Cuerpo de Galicia", NAT, 4, [17, 13]),
                      unit("N_CAS", "Cuerpo de Castilla", NAT, 4, "TER"), artillery("N_ART", "Artillería pesada", NAT, [18, 11]),
                      plane("N_CON", "Legión Cóndor", NAT, 4, "ZAR", 8, "CONDOR", bomber=True), ship("N_CAN", "Crucero Canarias", NAT, 3, [24, 14], "CRUISER"),
                      ship("N_TRA", "Transportes de Mallorca", NAT, 1, "PMA", "TRANSPORT"), unit("N_BAL", "Columna de Baleares", NAT, 4, "PMA"),
                      unit("R_XII", "XII Cuerpo de Ejército", REP, 2, [20, 12]), unit("R_XV", "XV Cuerpo de Ejército", REP, 3, [19, 13]),
                      unit("R_TOR", "Guarnición de Tortosa", REP, 2, "TOR", "GARRISON"), unit("R_TOC", "Columna de Tortosa", REP, 3, "TOR"), unit("R_CAS", "Guarnición de Castellón", REP, 2, "CAS", "GARRISON"),
                      unit("R_LEV", "Ejército de Levante", REP, 3, [17, 15]), unit("R_LLE", "Guarnición de Lérida", REP, 2, "LLE", "GARRISON"),
                      plane("R_CHA", "Cazas Chatos", REP, 3, "VLC", 7, "USSR"), ship("R_LIB", "Destructores de Cartagena", REP, 2, [20, 15], "DESTROYER")],
            "goals": [{"type": "own", "city": "TOR"}, {"type": "own", "city": "CAS"}],
        },
        {
            "title": "Cataluña",
            "text": "Diciembre de 1938. Última ofensiva en el este: toma [b]Barcelona[/b] en cinco turnos. Está fortificada y la República aún tiene reservas. Lérida y Tortosa ya son tuyas.",
            "hint": "Avanza en dos pilas que se cubran entre sí: una por Lérida hacia el nordeste y otra por la costa hacia Tarragona. Toma Tarragona para que la flota apoye y aísla Barcelona por el norte antes del asalto final con artillería, Cóndor y crucero.",
            "lesson": "Las ciudades grandes caen cuando las rodeas; asaltarlas de frente sale carísimo.",
            "start_round": 15, "rounds": 5, "ai": True, "level": 2, "points": 3, 
            "ai_attack_column": 2,
            "cities": ARAGON, "control": {"TOR": NAT, "LLE": NAT, "CAS": NAT, "TER": NAT},
            "fortifications": {"BCN": REP},
            "recruit_pool": NO_POOL,
            "units": [unit("N_NAV", "Cuerpo de Navarra", NAT, 4, "LLE"), unit("N_CTV", "Cuerpo de Tropas Voluntarias", NAT, 4, [24, 8], sub="CTV"),
                      africa("N_MAR", "Cuerpo Marroquí", "TOR"), unit("N_BLI", "Blindados del CTV", NAT, 4, [24, 8], sub="CTV", armored=True), unit("N_MAE", "Cuerpo del Maestrazgo", NAT, 4, [23, 12]),
                      unit("N_ARA", "Cuerpo de Aragón", NAT, 4, "LLE"), artillery("N_ART", "Artillería pesada", NAT, [23, 10]),
                      plane("N_CON", "Legión Cóndor", NAT, 4, "ZAR", 8, "CONDOR", bomber=True), ship("N_CAN", "Crucero Canarias", NAT, 3, [25, 12], "CRUISER"),
                      unit("R_TAR", "Guarnición de Tarragona", REP, 2, "TAR", "GARRISON"), unit("R_V", "V Cuerpo de Ejército", REP, 3, [24, 10]),
                      unit("R_XV", "XV Cuerpo de Ejército", REP, 3, [25, 9]), unit("R_BCN", "Milicias de Barcelona", REP, 2, "BCN", "GARRISON"),
                      unit("R_CAR", "Carabineros", REP, 2, "BCN"), unit("R_GIR", "Guarnición de Gerona", REP, 2, "GIR", "GARRISON"),
                      plane("R_MOS", "Cazas Moscas", REP, 3, "BCN", 7, "USSR"),
                      unit("R_EBR", "Ejército del Ebro", REP, 4, [25, 10]), artillery("R_ART", "Artillería de costa", REP, "BCN", 3)],
            "reserve": [later(unit("R_ULT", "Últimas reservas de Cataluña", REP, 3, "BCN"), 17, ["BCN", "GIR"])],
            "goals": [{"type": "own", "city": "BCN"}],
        },
        {
            "title": "Conquista Madrid",
            "text": "El reto final. Toma [b]Madrid[/b] en seis turnos. Está fortificada, la defienden las mejores tropas de la República y llegarán refuerzos por la carretera de Valencia. El Jarama solo se cruza por sus puentes.\n\nUn asalto directo no funcionará: tendrás que cortar el suministro.",
            "hint": "Madrid se abastece desde Guadalajara y Cuenca. Envía una pila por Sigüenza a tomar Guadalajara y otra a cruzar el puente del Jarama al sur. Cuando Madrid quede aislada, bombardéala cada turno con la artillería y la Cóndor, y asáltala con tres fichas de 4 desde un hexágono sin río.",
            "lesson": "¡Enhorabuena! Has dominado la estrategia del juego. La campaña completa te espera.",
            "start_round": 5, "rounds": 6, "ai": True, "level": 2, "points": 6,
            "ai_attack_column": 2,
            "cities": CENTER, "control": {"TOL": NAT, "TAL": NAT},
            "fortifications": {"MAD": REP},
            "recruit_pool": NO_POOL,
            "units": [africa("N_VAR", "Columna Varela", "TOL"), africa("N_YAG", "Cuerpo de Yagüe", [8, 16]),
                      africa("N_BAR", "Columna Barrón", [7, 15]), unit("N_ORG", "División Orgaz", NAT, 4, [6, 14]),
                      unit("N_LIT", "División Littorio", NAT, 4, [12, 10], sub="CTV"), unit("N_MOS", "División Moscardó", NAT, 4, "SEG"),
                      artillery("N_ART", "Artillería pesada", NAT, [7, 15]), engineer("N_ENG", "Zapadores de Varela", NAT, [8, 16]),
                      plane("N_CON", "Legión Cóndor", NAT, 4, "SAL", 8, "CONDOR", bomber=True), plane("N_JU", "Transporte Ju 52", NAT, 1, "SAL", 8, "CONDOR", **{"class": "TRANSPORT"}),
                      unit("N_RES", "Bandera de reserva", NAT, 3, "SAL", sub="AFRICA"),
                      unit("R_MIL", "Milicias de Madrid", REP, 2, "MAD", "GARRISON"), unit("R_BLI", "Blindados soviéticos", REP, 4, [10, 14], armored=True), unit("R_LIS", "División Líster", REP, 4, "MAD"),
                      unit("R_BI11", "XI Brigada Internacional", REP, 3, [8, 14], sub="BI"), unit("R_BI12", "XII Brigada Internacional", REP, 3, [10, 13], sub="BI"),
                      unit("R_MER", "División Mera", REP, 2, "GUA"), unit("R_CAM", "División El Campesino", REP, 3, [9, 15]),
                      artillery("R_ART", "Artillería de Madrid", REP, "MAD"), engineer("R_ENG", "Zapadores de Madrid", REP, [10, 14]),
                      plane("R_CHA", "Cazas Chatos", REP, 3, "MAD", 7, "USSR", air_role="FIGHTER_BOMBER"), unit("R_CUE", "Milicias de Cuenca", REP, 2, "CUE", "GARRISON")],
            "reserve": [later(unit("R_BI14", "XIV Brigada Internacional", REP, 4, "CUE", sub="BI"), 6, ["CUE", "GUA", "MAD"]), later(unit("R_BI15", "XV Brigada Internacional", REP, 4, "CUE", sub="BI"), 7, ["CUE", "GUA", "MAD"]),
                        later(plane("R_MOSC", "Cazas Moscas", REP, 3, "MAD", 7, "USSR"), 8, ["MAD", "ALB"])],
            "goals": [{"type": "own", "city": "MAD"}],
        },
    ],
]


def main():
    ordered = [challenge for tier in TIERS for challenge in tier]
    titles = [challenge["title"] for challenge in ordered]
    assert len(TIERS) == 10 and all(len(tier) == 3 for tier in TIERS)
    assert len(titles) == 30 and len(set(titles)) == 30
    for number, challenge in enumerate(ordered):
        challenge["id"] = "R%02d" % (number + 1)
        challenge["tier"] = number // 3 + 1
        assert challenge.get("ai"), challenge["title"]
        targets = {target for goal in challenge["goals"] if goal["type"] == "eliminate" for target in goal["units"]}
        enemy = REP if challenge.get("side", NAT) == NAT else NAT
        for entry in challenge["units"]:
            if entry["id"] in targets or (entry["faction"] == enemy and not challenge.get("enemy_rebuild", True)):
                entry["no_rebuild"] = True
    OUTPUT.write_text(json.dumps({"challenges": ordered}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print("Escritos %d retos en %s" % (len(ordered), OUTPUT))


if __name__ == "__main__":
    main()
