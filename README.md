# La Guerra Civil Española (1936) — prototipo en Godot

## Resumen del juego

Wargame hexagonal en Godot 4 sobre la Guerra Civil Española. Se juega por turnos entre dos bandos, República y Nacional, con 17 bimestres de campaña: suministro y refuerzos, movimiento con zona de control, combate terrestre, batallas navales y aéreas, artillería y bombarderos, puentes e ingenieros, transporte marítimo y puente aéreo del Estrecho, fortificaciones con puntos de producción y eventos históricos.

Incluye un rival controlado por la IA, tres niveles de dificultad, tutoriales de campaña, economía y combate, y 30 retos en 10 niveles de dificultad. El mapa, el escenario, las provincias y el calendario están en `data/`, y las reglas implementadas se documentan en `DOCUMENTACION.md`.

### Idea: un agente de IA que juegue

El objetivo es entrenar un agente capaz de jugar partidas completas y tomar decisiones tácticas y estratégicas, no solo seguir reglas. Para ello el juego graba cada jugada en JSONL con el estado del tablero, las acciones legales, la acción tomada, su efecto y el resultado final; ese dataset alimenta modelos supervisados y de refuerzo.
https://github.com/albertjuhe/SpanishCivilWarWarGameModel

La cabecera de cada partida incluye un vocabulario global y congelado de unidades (`data/vocabulario_unidades.json`) para usar como tabla de embeddings, de modo que los identificadores numéricos sean iguales en todas las partidas. La idea es separar la investigación del entorno del modelado: primero generar datos diversos con bots y exploración, después entrenar y evaluar un agente que aprenda a maniobrar, combatir, abastecer y ganar retos.

## Capturas

![Menú principal](docs/images/menu.png)

*Menú principal: tutoriales, retos, nueva partida y ajustes.*

![Campaña completa](docs/images/campana.png)

*Campaña de 17 bimestres sobre el mapa hexagonal de la Península, con suministro, frentes y refuerzos.*

![Fichas ampliadas](docs/images/fichas.png)

*Fichas ampliadas: fuerza, movimiento, factor aire-superficie (rallitas) y pila de unidades.*

![Combate con apoyo aéreo](docs/images/combate.png)

*Combate: proporción, modificadores de terreno y apoyo aéreo antes de resolver el dado.*

![Apoyo aéreo en el combate](docs/images/combate-aereo.png)

*Apoyo aéreo: una escuadrilla en Cádiz suma su fuerza al ataque sobre Málaga.*

![Flota y bloqueo](docs/images/flota.png)

*Flota: acorazado, crucero, destructor, submarino y transportes con su propio factor de movimiento.*

![Leyenda de unidades](docs/images/leyenda.png)

*Leyenda integrada con los distintos tipos de tierra, aviación y flota.*

Abre la carpeta en Godot 4.7 y pulsa F5. Elige bando con «Juegas: República / Nacional» (reinicia la partida). El ordenador lleva el otro, y los Nacionales siempre abren el bimestre. El selector Fácil/Normal/Difícil cambia las decisiones del rival, no sus dados ni su fuerza.

## Controles

- **Zoom**: rueda del ratón, pellizco en pantalla táctil o gesto del trackpad. **Encuadrar** vuelve a ver todo el mapa.
- **Mover el mapa**: arrastrar con el dedo o con cualquier botón del ratón.
- **Seleccionar**: un toque. Tocar de nuevo un apilamiento cambia de ficha.
- **Ver sin tocar**: con el ratón, al pasar por encima de una casilla con ciudad o fichas aparece un recuadro con lo que hay (ciudad, provincia, fortificación y todas las fichas, propias y enemigas).
- **Guardar**: botón **Guardar** en la partida; además se guarda sola al empezar cada turno tuyo. En el menú, **Continuar partida** la recupera y **Nueva partida** empieza otra (pide confirmación si ya hay una guardada).
- **Mostrar en el mapa**: el panel de la derecha, bajo el zoom, permite ocultar tropas de tierra, aviación o flota, y mostrar el alcance de todos los aviones (borde del color de su bando).

## Turno

1. **Suministro y refuerzos**: se comprueba qué fichas tienen ruta hasta un puerto o una ciudad grande propia. Las aisladas llevan una esquina naranja «½» y combaten con la mitad de su fuerza. Llegan las fichas del calendario: una ventana te dice cuáles y en qué ciudad, también las que recibió el enemigo, y quedan marcadas en el mapa con «Refuerzo» durante el turno. Se suman los PP de las ciudades abastecidas que controlabas al empezar el bimestre. Desde el turno 2, elige columna, guarnición o reconstrucción y toca una ciudad propia sin enemigos al lado. Con «Fortificación · 3 PP», toca un hexágono con tropas propias (máximo 2). Las fortificaciones tienen un anillo oscuro y restan 1 columna al atacante.
2. **Movimiento**: los destinos verdes son alcanzables; los naranjas detienen la ficha por ZOC enemiga. Los amarillos son de marcha estratégica (7 hexágonos, 10 desde el turno 4 por territorio propio, sin entrar en ZOC); la unidad que marcha no ataca ni entra en ciudades enemigas. Entrar en una ciudad enemiga detiene la ficha. Desde el turno 4, la carretera cuesta 1 en cualquier terreno y da +2 PM si vas solo por ella. Cada barco navega tantos hexágonos como su factor de movimiento (segundo número de la ficha: acorazado 4-3, crucero 3-4, destructor y submarino 2-4, transporte 1-3); sus destinos se marcan en azul. En la campaña, un barco que empieza lejos de flotas enemigas puede hacer una **travesía** de hasta 4 veces su factor (destinos amarillos): ese turno no combate y solo desembarca en un puerto propio. Con los Nacionales, en los turnos 1 y 2, el puente aéreo se hace seleccionando un ejército en Ceuta y tocando Sevilla o Cádiz (en morado). Los ríos solo se cruzan por los puentes (tablón marrón); unos **ingenieros** seleccionados muestran el botón **Puentes** para volar o tender un puente a su lado. Un ejército sin mover en un aeródromo propio con un avión de transporte puede volar a otro aeródromo (destinos en morado). Para transportar tropas por mar, selecciona una unidad que no se haya movido en un puerto con un **transporte** («T») y pulsa **Embarcar**. Después mueve el barco y toca la costa morada para desembarcar. Al seleccionar un avión se aclara su radio de acción; las bases a las que puede trasladarse aparecen con borde blanco (no puede cambiar de base a una ciudad con un avión enemigo). Si una unidad terrestre entra en una ciudad con un avión enemigo, el avión queda destruido en tierra y se avisa en el mensaje.
3. **Combate**: selecciona tu ficha y toca un enemigo adyacente marcado en rojo. Si el hexágono queda vacío, se marca en verde: tócalo para avanzar. Para elegir quién avanza, toca antes tu hexágono. Un avión seleccionado puede ponerse en reserva con **Reservar avión**. La artillería pesada pulsa **Bombardear**, y los acorazados, cruceros y bombarderos muestran sus objetivos en naranja: a 2 hexágonos o menos, aciertan con 2, 4 o 5 y hieren a la ficha enemiga más débil (fuerza a la mitad hasta el final de su turno; si ya estaba herida o aislada, la eliminan). Portugal es neutral hasta que la República entra en él. Atacan juntas las fichas del hexágono que aún no han atacado. Un barco puede atacar a una flota adyacente o, si lleva tropas, lanzar un asalto anfibio a la costa ocupada (−1 columna). Los barcos en el mar junto a la batalla suman su fuerza, y los aviones de cada bando que tengan la batalla en su radio y aún no hayan actuado también. Si hay aviones de los dos bandos, primero se resuelve un duelo aéreo. Los **submarinos** hunden transportes y, contra cruceros o acorazados, lanzan torpedos con tirada propia: 2 hunde el buque, 3 falla, 4 el submarino se retira y 5 lo hunden.
4. **Fin del turno**: se actualiza el territorio y se comprueban los eventos (Bilbao, caída del Norte, ruptura al Mediterráneo, caída de Cataluña). Una provincia cuya capital controlas y sin tropas enemigas pasa entera a tu poder.
5. **Terminar turno**: juega el bando Nacional. La partida acaba por aniquilación, superioridad 10:1 o, tras el turno 17, por puntos de victoria: cada ciudad vale su producción (Madrid y Barcelona 4).

En las fichas, el relleno indica la subfacción y el marco el bando: rojo para la República y amarillo para el bando Nacional. Los números son fuerza y movimiento; `+Av` y `+Fl` señalan aviación y flota en el hexágono.

## Archivos

- `data/map_1936.json`: 1.571 hexágonos, 60 ciudades, ríos y zona del Estrecho. Se genera con `python3 tools/build_map_1936.py --preview` a partir de la foto del tablero.
- `data/scenario_1936.json`: despliegue del turno 1 (27 fichas nacionales y 24 republicanas), 48 refuerzos y reserva de reclutamiento.
- `data/provinces_1936.json`: 52 provincias con capital, ciudades y bando inicial.
- `data/roads_1936.json`: 73 tramos de carretera entre ciudades (aproximados).
- `data/campaign_calendar.json`: textos de los 17 bimestres.
- `movement.gd`: reglas. `opponent.gd`: rival. `board.gd`: pantalla y controles.
- `tutorial*.gd`: tutoriales (campaña, economía y combate; los de campaña y combate tienen lecciones de puentes) y retos. `tools/build_challenges.py` genera `data/challenges.json` (30 retos con batallas contra la IA, en 10 niveles de dificultad de 3 retos).
- `recorder.gd` y `tools/generate_dataset.gd`: datos para entrenar una IA (una línea JSON por jugada en retos y campañas; ver «Dataset de entrenamiento» en `DOCUMENTACION.md`).
- `lang.gd`, `data/lang/*.json` y `tools/i18n/`: idiomas (Castellano, English, Català), elegidos en **Ajustes · Idioma** del menú. Tras cambiar textos, ejecuta `python3 tools/extract_texts.py`.

El estado de cada regla y las fuentes están en `DOCUMENTACION.md`.
