# La Guerra Civil Española (1936) — Documentación del proyecto

Resumen de lo reunido para recrear en Godot el wargame hexagonal de Juegos NAC. Distingue lo comprobado en material original de lo que procede de resúmenes sin cotejar con el manual.

## 1. Fuentes y grado de fiabilidad

| Dato | Fuente | Estado |
| :--- | :--- | :--- |
| Componentes, 336 fichas, ©1984 Nike and Cooper Española S.A., 2–6 jugadores, 2–4 h, 12+ años, dificultad NAC 4 | Caja (captura `Pasted 2026-12-09 at 10.13.59 PM.png`) | Verificado |
| Plantilla de fichas (dos hojas) | Capturas `10.13.27 PM` y `10.13.43 PM` | Verificado visualmente; valores aún sin transcribir |
| Tablero: península, Portugal, Baleares, norte de África, casilla de turnos | Captura `10.15.23 PM` y anuncio de TodoColección | Verificado visualmente |
| Reglas, CRT, despliegue, calendario, transporte | Textos pegados durante la conversación | **Provisional**: no cotejado con el manual |
| Manual original (fragmentos: apartados 1, 2, 5.1–5.4, 6–10) | Capturas del 2026-12-12, transcritas en `docs/manual_nac_1984.md` | Verificado; faltan los apartados 3, 4, el principio de 5.1, parte del 6 y las plantillas de colocación |

Búsquedas sin resultado: Scribd, BoardGameGeek (bloquea el acceso automático), Internet Archive, Vassal y otros lotes de TodoColección. Las imágenes de BGG `425554`, `437084`, `437085` y `437086` no se pudieron abrir.

### Componentes según la caja

- Dado especial de wargame de madera de 16 mm.
- Libro de instrucciones con grabados y dibujos.
- Tablero de cartón de 64×80 cm con el mapa de España.
- Dos cubetas de plástico para guardar las fichas.
- Cuatro plantillas auxiliares.
- Plantilla de 336 fichas: Ejército Popular Republicano, Brigadas Internacionales, Ejército Nacional, Fuerzas de África (Regulares, Cazadores, Mehal-La, Legión), CTV italiano, Legión Cóndor, Ejército Portugués, fichas de puentes, fichas auxiliares de conquista de ciudad y una ficha NAC para marcar turnos.

### Contradicciones detectadas

| Tema | Textos pegados | Material original |
| :--- | :--- | :--- |
| Año | 1981 | La caja muestra ©1984 (puede ser reedición) |
| Número de fichas | ~300 (≈220 unidades + ≈80 marcadores) | 336 |
| Puentes | «No existen» | Existen: fichas de puente en las marcas del mapa; sin puente el río no se cruza; los destruyen el bombardeo o los ingenieros (manual, apartado 8) |
| Combate | CRT por proporción con retiradas e intercambios | Dado × factor de combate por bando; gana el más alto y el otro se elimina (manual, apartado 8) |
| Apilamiento | Hasta 3 fichas | Una ficha por hexágono, con tres excepciones (manual, apartado 8) |
| Portugal | No aparece | Hay «Ejército Portugués» en caja y plantilla |
| Dado | 1d6; según el usuario, dado NAC `[1, 2, 3, 4, 5, 5]` (el logotipo vale 5) | Manual 5.3: dado especial sin 1 ni 6, caras 2, 3, 3, 4, 4, 5. **Es el que usa el juego.** |
| Apilamiento | «2–3» y después «3» | Sin verificar |
| Canarias | En el tablero o en un recuadro | No se aprecia en la foto del tablero |
| Plantilla de reparto | ≈220 unidades | La plantilla generadora suma 207 |

## 2. Parámetros generales (provisional)

- 17 turnos de dos meses, de julio–agosto de 1936 a marzo–abril de 1939.
- Rejilla axial `(q, r)`; unos 35 km por hexágono.
- Juega primero el bando Nacional y después el Republicano.
- Apilamiento máximo: 3 unidades terrestres al terminar el movimiento.
- Victoria total: aniquilación, rendición o superioridad 10:1 en fichas sobre el tablero.
- Victoria por puntos: más puntos de victoria al terminar el turno 17. Cada ciudad controlada vale su producción (Madrid y Barcelona 4; Bilbao, Valencia, Sevilla y Zaragoza 3). Al empezar, cada bando tiene 40.

## 3. Secuencia del turno

Cada bando, en orden:

1. **Suministro**: ruta libre de enemigos y de ZOC hasta una ciudad o puerto propio abastecido. Las unidades aisladas combaten con la mitad de su fuerza.
2. **Refuerzos**: producción de las ciudades controladas al inicio del turno y llegadas históricas.
3. **Movimiento**: terrestre, naval y aéreo.
4. **Combate**: ataques a hexágonos adyacentes con la CRT.
5. **Control**: cambio de propiedad al ocupar la capital de una provincia o limpiarla de enemigos.

## 4. Unidades

| Tipo | Movimiento | Reglas |
| :--- | :---: | :--- |
| Ejército (infantería, divisiones, cuerpos) | 4 | Entra en montaña; marcha estratégica; ZOC; avanza tras `DR`/`DE` |
| Guarnición | 3 | No entra en montaña ni hace marcha estratégica; ejerce ZOC |
| Caballería | 5 | Mismas reglas de combate y avance que los ejércitos |
| Blindados | 4 | Mismas reglas de combate y avance que los ejércitos |
| Flota | Factor propio (acorazado 3, crucero/destructor/submarino 4, transporte 3) | Transporta hasta 2 unidades terrestres; bombardeo costero; combate naval con la CRT |
| Aviación | 6–8 de radio según ficha | Cambia de base; suma su fuerza a una batalla en su radio; duelo aéreo previo si ambos bandos asignan aviones |

### Colores

| Bando | Fuerza | Color |
| :--- | :--- | :--- |
| República | Ejército Popular y milicias | Verde oscuro |
| República | Brigadas Internacionales | Verde claro u oliva |
| Nacional | Ejército regular y guarniciones | Gris o azul grisáceo |
| Nacional | Ejército de África | Marrón |
| Nacional | CTV italiano | Azul (según la plantilla; un texto decía verde) |
| Nacional | Legión Cóndor | Rojo o naranja |
| — | Ejército Portugués | Azul claro |

Para móvil: borde fijo por bando, relleno por subfacción e icono opcional para daltonismo.

### Reparto aproximado (provisional)

- **Nacional (~110)**: África 12 de 4-4/3-4 y 3 de caballería 2-5/3-5; regulares ~45 de 1-4 a 4-4; ~20 guarniciones 1-3/2-3; 4 caballería/blindados; CTV ~8; Cóndor ~4 aéreas y 1–2 terrestres; ~8 barcos; ~6 escuadrillas.
- **República (~110)**: ~55 infanterías de 1-4 a 4-4; ~20 guarniciones de 1-3 a 3-3; 3 caballería 2-5; ~6 Brigadas Internacionales; 3 blindados soviéticos; ~4 escuadrillas soviéticas; ~10 barcos; ~6 escuadrillas.
- **Marcadores (~80)**: ~60 de control, ~10 de suministro, ~6 de fortificación y ~4 de turno y producción. En la app son estados del hexágono o de la partida.

## 5. Movimiento y terreno

| Elemento | Regla |
| :--- | :--- |
| Despejado | 1 PM |
| Montaña | 2 PM; prohibida a guarniciones; defensa −1 columna |
| Ciudad | Defensa −1 columna |
| Río (arista) | Sin coste extra; −1 columna si todos los atacantes lo cruzan |
| Carreteras (desde el turno 4) | +2 PM siguiendo la vía |
| Marcha estratégica | Ejércitos que no combaten: 7 hexágonos; 10 desde el turno 4 por territorio propio; prohibido entrar en ZOC |
| ZOC | Los 6 hexágonos adyacentes a una unidad terrestre enemiga, salvo a través de un río sin puente; detiene el movimiento y obliga a combatir. Una ficha que empieza el turno en ZOC no se mueve |

## 6. Combate

1. Proporción: fuerza atacante más apoyo, entre fuerza defensora más apoyo, redondeada a favor del defensor. Por debajo de 1:3, `AE`; por encima de 6:1, `DE`.
2. Desplazamientos: montaña, ciudad o fortificación −1; río −1; asalto anfibio −1; defensor sin suministro +1. Se limita a las columnas existentes.
3. Tirada del dado NAC del manual (5.3): caras `[2, 3, 3, 4, 4, 5]` (`Rules.DIE_FACES`), sin 1 ni 6; el 3 y el 4 salen el doble. La CRT tiene 4 filas, del 2 al 5. Se aplica a todas las tiradas (combate, intercepción, duelos aéreos, bombardeo y puente aéreo). Al combatir se muestra el dado rodando y la CRT con la casilla resultante.

Al seleccionar una ficha en la fase de combate, cada objetivo muestra una etiqueta con la fuerza total de cada lado (`Ataque 15 (8 + 4 barcos + 3 aire) · Defensa 4 (3 + 1 aire)`, con barcos y aviones desglosados), la proporción final en notación atacante:defensor con el motivo de cada columna desplazada (`1:2 (río -1)`, `ciudad -1`, `montaña -1`, `fortificación -1`, `anfibio -1`, `sin suministro +1`, de `Rules.column_modifiers()`) y, si la fila de la CRT no tiene DR, DE ni EX (1:3 y 1:2), el aviso «no puedes ganar: solo NE, AR o AE» (`Rules.can_defender_lose()`). Los totales salen de `Rules.battle_values()`.

| Dado | 1:3 | 1:2 | 1:1 | 2:1 | 3:1 | 4:1 | 5:1 | 6:1 |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| 2 | AR | NE | DR | DE | DE | DE | DE | DE |
| 3 (×2) | AE | AR | EX | DR | DE | DE | DE | DE |
| 4 (×2) | AE | AE | AR | NE | EX | DR | DR | DE |
| 5 | AE | AE | AR | AR | NE | EX | DR | DR |

Tabla propia (el manual no tiene CRT: allí el combate es «dado × factor»), adaptada al dado del manual. Las filas del 3 y del 4 son las más probables (1 de cada 3 cada una). Probabilidades:
- 1:3: el atacante muere 5 de cada 6 veces.
- 1:1: el defensor solo retrocede 1 de cada 6; 1 de cada 3, intercambio; la mitad de las veces retrocede el atacante.
- 2:1: el defensor cae o retrocede la mitad de las veces.
- 3:1: el defensor muere la mitad de las veces y 1 de cada 3 hay intercambio.
- 4:1: el defensor siempre muere o retrocede (1 de cada 6 con intercambio).
- Desde 5:1 se gana siempre sin pérdidas.

Con el dado anterior (`[1, 2, 3, 4, 5, 5]`), a 2:1 se ganaba 1 de cada 3 veces; ahora, la mitad.

- `AE`: se eliminan todos los atacantes.
- `AR`: los atacantes retroceden 2 hexágonos.
- `EX`: se elimina el defensor; el atacante pierde al menos la misma fuerza.
- `DR`: el defensor retrocede 2 hexágonos; muere si no hay retirada libre de enemigos, ZOC o mar. El atacante puede avanzar.
- `DE`: se elimina el defensor. El atacante puede avanzar.
- `NE`: sin efecto; las fichas cuentan como que ya atacaron.

## 7. Transporte

### Marítimo

- Cada barco lleva hasta 2 unidades terrestres.
- Embarque en puerto propio, con barco y tropas en el mismo puerto al inicio de la fase. Una unidad que ya se movió por tierra no embarca.
- Cada barco navega tantos hexágonos como su factor de movimiento (segundo número de la ficha: acorazado 4-3, crucero 3-4, destructor y submarino 2-4, transporte 1-3). En la campaña (`travesia_naval: 4` en `data/scenario_1936.json`), un barco sin mover, sin haber combatido y fuera de la ZOC naval enemiga puede hacer una **travesía** de hasta 4 veces su factor (destinos amarillos). La ruta no puede pasar junto a una flota enemiga. Después, ese turno, el barco no combate, no bombardea ni hace desembarco anfibio, y solo desembarca tropas en un puerto propio. Los retos y tutoriales no tienen travesía. Si pasa junto a una flota enemiga o entra en su hexágono, esta puede interceptarlo. Si el transporte es eliminado, mueren las tropas; si se retira, se aborta el desembarco.
- Desembarco en puerto propio: hasta 5 hexágonos de movimiento posterior y, salvo regla del escenario, sin combate ese turno.
- Desembarco anfibio en costa adyacente: asalto con −1 columna. Si falla y no hay retirada, las tropas se eliminan.
- Una flota en puerto ocupa el hexágono de la ciudad. En el mapa se dibuja más pequeña, en el borde de la ciudad que da al mar y unida a ella con una raya (`dock_direction()`), con el número de barcos si hay más de uno; las tropas de la ciudad se desplazan hacia tierra.

### Puente aéreo del Estrecho

- Solo bando Nacional, turnos 1 y 2.
- Hasta 2 unidades terrestres por turno, de Ceuta/Tetuán a Sevilla o Cádiz, sin atravesar el bloqueo naval.
- Con aviación republicana al alcance, se tira el dado por unidad: 3 o 4 aterriza; 2 vuelve y pierde el movimiento; 5 derriba la unidad (1 de cada 6 en cada caso, como antes).
- No usa fichas de avión. Mientras un ejército puede volar, lleva un avión morado en la esquina superior izquierda (en las fases de Refuerzos y Movimiento del jugador), y la leyenda de **Fichas** lo explica. Al aterrizar, el vuelo se anima con el avión llevando la ficha hasta su destino.

## 8. Despliegue y refuerzos

Normas generales:

- Solo en ciudades o puertos controlados desde el inicio del turno.
- Sin unidades terrestres enemigas adyacentes, salvo desembarco especial.
- Sin superar 3 unidades terrestres.
- Si la ciudad prevista está perdida o en ZOC, sirve otra ciudad o puerto principal propio.
- Los PP solo sirven para fortificar (3 PP, máximo 2 por bando). No hay reclutamiento ni reconstrucción con PP.

### Control inicial

- **Nacional**: Galicia, Castilla la Vieja y León, Navarra, Álava, Zaragoza, Huesca, Teruel, Sevilla, Cádiz, Córdoba, Granada, Mallorca, Ibiza, Canarias, Ceuta, Melilla y Tetuán.
- **República**: Madrid, Castilla la Nueva, Extremadura, Cataluña, Comunidad Valenciana, Murcia, Málaga, Almería, Jaén, Huelva, Vizcaya, Guipúzcoa, Santander, Asturias y Menorca.

### Turno 1: Nacional (juega primero)

| Lugar | Fuerzas |
| :--- | :--- |
| Ceuta / Tetuán | 2 ejércitos de África 4-4, guarnición 2-3 |
| Melilla | Ejército de África 3-4, guarnición 2-3 |
| Sevilla | Ejército 2-4, guarnición 2-3, escuadrilla 2-6 |
| Cádiz | Guarnición 2-3, destructores 2 |
| Córdoba | Guarnición 2-3 |
| Granada | Guarnición 2-3 |
| Burgos | Ejército 3-4, guarnición 2-3 |
| Valladolid | Ejército 3-4, escuadrilla 2-6 |
| Pamplona | Brigadas navarras 4-4 y 3-4 |
| Zaragoza | Ejército 3-4, guarnición 2-3, escuadrilla 2-6 |
| A Coruña / El Ferrol | Ejército 3-4, acorazado *España* 4, crucero *Almirante Cervera* 3 |
| Oviedo | Guarnición 2-3, cercada |
| Palma de Mallorca | Guarnición 2-3 |
| Canarias (recuadro) | Guarnición 1-3 |

### Turno 1: República

| Lugar | Fuerzas |
| :--- | :--- |
| Madrid | Columnas 3-4 y 2-4, guarnición 3-3, escuadrilla 3-6 |
| Toledo | Guarnición 1-3 |
| Barcelona | Columnas 3-4 y 2-4, guarnición 2-3, escuadrilla 2-6 |
| Valencia | Ejército 2-4, guarnición 2-3 |
| Bilbao | Ejército 3-4, guarnición 2-3 |
| Santander | Ejército 2-4 |
| Gijón | Ejército 3-4 |
| Cartagena | Guarnición 2-3, escuadrilla 2-6, acorazado *Jaime I* 4, cruceros 4, submarinos 2 |
| Málaga | Ejército 2-4 |
| Estrecho de Gibraltar | Destructores 3 (bloqueo) |
| Badajoz | Ejército 2-4 |
| Mahón | Guarnición 2-3 |

### Calendario

| T | Bimestre | Evento | Nacional | República |
| :---: | :--- | :--- | :--- | :--- |
| 1 | Jul–Ago 1936 | Puente aéreo; bloqueo del Estrecho | Despliegue inicial | Despliegue inicial |
| 2 | Sep–Oct 1936 | Sigue el puente aéreo | Crucero *Canarias* 4 (A Coruña); Voluntarios Italianos 3-4 (Cádiz/Sevilla) | XI BI 4-4 (Alicante); XII BI 4-4 y T-26 3-4 (Cartagena); Chatos 3-7 (Valencia) |
| 3 | Nov–Dic 1936 | Fin del puente aéreo | Legión Cóndor 4-8 (Sevilla/Cádiz); Frecce Nere 4-4 (Cádiz) | XIII–XV BI 4-4 (Valencia y Alicante); 1.ª División EP 3-4 (Madrid); 2.ª División EP 3-4 (Barcelona) |
| 4 | Ene–Feb 1937 | Carreteras +2 | Littorio 4-4 (Cádiz); Flechas Azules 3-4 (Sevilla) | BT-5 4-4 (Cartagena); Moscas 3-7 (Valencia) |
| 5 | Mar–Abr 1937 | — | Crucero *Baleares* 4 (A Coruña); III Brigada de Navarra 4-4 (Pamplona/Burgos) | División Vasca 3-4 (Bilbao); División Santanderina 2-4 (Santander) |
| 6 | May–Jun 1937 | Perder Bilbao: República −3 PP permanentes | Cóndor II 3-8 (Burgos/Vitoria); CE de Castilla 4-4 (Valladolid) | V CE 4-4 (Madrid); División Asturiana 3-4 (Gijón) |
| 7 | Jul–Ago 1937 | — | CE de Galicia 4-4 (León/A Coruña); CE de Navarra 4-4 (Burgos) | XVIII CE 3-4 (Madrid); XII CE 3-4 (Barcelona/Lleida) |
| 8 | Sep–Oct 1937 | Bilbao, Santander y Gijón nacionales: +2 PP | División Marroquí 4-4 (Oviedo/Burgos) | Ejército de Maniobra 3-4 (Valencia) |
| 9 | Nov–Dic 1937 | Invierno sin cambios | CE de Aragón 4-4 (Zaragoza) | XXII CE 3-4 (Valencia/Cuenca) |
| 10 | Ene–Feb 1938 | — | Aviación hispano-alemana 3-7 (Zaragoza) | Ejército del Este 3-4 (Barcelona/Lleida) |
| 11 | Mar–Abr 1938 | Llegar al mar entre Tarragona y Castellón aísla Cataluña por tierra | Agrupación de Divisiones 4-4 (Zaragoza) | Ejército de Levante 3-4 (Valencia) |
| 12 | May–Jun 1938 | — | CE del Maestrazgo 4-4 (Teruel/Zaragoza) | Ejército del Ebro 4-4 (Barcelona/Tarragona) |
| 13 | Jul–Ago 1938 | Último envío soviético si hay puerto catalán | Producción | Refuerzos soviéticos finales 3-4 (Barcelona) |
| 14 | Sep–Oct 1938 | Antes de desplegar se retiran todas las BI y 1 unidad del CTV | Producción | Producción |
| 15 | Nov–Dic 1938 | — | CE de Urgel 4-4 (Lleida/Huesca) | 2 guarniciones 2-3 (Barcelona y Girona) |
| 16 | Ene–Feb 1939 | Si cae Barcelona, se eliminan las unidades republicanas de Cataluña | Producción | 2 reservas 2-4 (Madrid y Valencia) |
| 17 | Mar–Abr 1939 | Fin y recuento tras el turno republicano | Producción | Producción |

## 9. Modelo de datos

- `game_metadata`: turno, bando activo, fase, puntos de producción y banderas globales.
- `hex_states`: coordenada, provincia, ciudad, terreno, puerto, aeródromo, producción, controlador, suministro, fortificación, ríos y carreteras por arista (0 = este, sentido horario) e IDs de ocupantes.
- `units`: ID, nombre, bando, subfacción, categoría, tipo, fuerza, movimiento, turno de entrada, ciudad de aparición, posición y estado (`ACTIVE`, `REINFORCEMENT_POOL`, `EMBARKED`, `ELIMINATED`).
- Datos navales (`embarked_unit_ids`, daños) y aéreos (radio, misión) en subobjetos.
- Doble referencia `position` y `occupying_unit_ids`, que se actualizan juntas.
- El guardado serializa todo el árbol JSON.

### Dataset de entrenamiento (retos y campañas)

`recorder.gd` guarda las partidas de retos y campañas para entrenar modelos (por ejemplo, `PostGrau/DeepLearning/GuerraCivilModel`).

- **Activación:**
  - Para tus partidas: casilla «Guardar mis partidas para entrenar una IA» del menú.
  - En scripts: variable `ESTRATEGIA_DATASET=1`.
- **Carpeta:**
  - Por defecto, `dataset/` del proyecto (con `.gdignore`). Se cambia con `ESTRATEGIA_DATASET_DIR`.
  - Un archivo `RNN_fecha_semilla.jsonl` por reto y `CAMP_fecha_semilla.jsonl` por campaña.
  - Se escribe al acabar la partida. Si se abandona o se reintenta, queda con `terminada: false` y `resultado: null`.
- **Campaña (`modo: campana`):**
  - Graba las 1.571 casillas del mapa completo, no una ventana de radio 5.
  - `radio` es 0 y `normalizacion_coords` es `minmax`: las coordenadas del mapa se normalizan entre −1 y 1.
  - `jugada.destino` nunca vale −1: `cell_index` contiene todas las casillas del mapa.
  - Formato compacto (`version: 3`, `formato: compacto`): unos 17 KB por paso (~6 MB por campaña de 380 pasos), frente a ~52 KB con el formato de retos.
  - `estatico.flags_hex` guarda en la cabecera los flags que no cambian (ciudad, puerto, aeródromo, río, carretera). Cada paso guarda solo lo dinámico.
  - `estado.bando_hex`, `suministro_hex`, `zoc_enemiga` y `meta_hex` van en RLE: pares `[valor, repeticiones]`.
  - `estado.fortificaciones` es la lista de índices de casilla fortificados; `puentes` la lista `[hex, dirección]`.
  - `estado.flags_hex` ya no se emite por paso: se reconstruye con `estatico.flags_hex` + `fortificaciones` + `puentes`.
  - Las campañas antiguas (v2) se convierten con `python3 tools/compact_campaign.py FICHERO.jsonl [SALIDA.jsonl]`.
  - Sin retos, `rondas_restantes` usa el número de rondas del calendario de campaña.
- **Generación masiva:**
  - Comando: `RETOS=1-30 PARTIDAS=20 godot --headless --path . --script tools/generate_dataset.gd`.
  - La IA juega los dos bandos (`NIVELES_BOT`, por defecto `0,1,2`, rotando por partida).
  - Con `EXPLORACION` (0,15) elige un movimiento legal al azar, para que las partidas no se repitan.
  - Unos 4–5 s y 4 KB por paso; una partida tiene 10–60 pasos.
- **Muestra actual (`dataset/`, 15 dic 2026):**
  - 180 partidas completas: 6 por reto, bots de nivel 0, 1 y 2, semilla 100 y exploración 0,15.
  - 5.569 pasos, 27 MB. 2.477 pasos con `resultado: 1` y 3.092 con `0`.
  - Jugadas: 3.204 `MOVER`, 673 `BOMBARDEAR`, 579 `RECLUTAR`, 387 `ATACAR`, 215 `NAVEGAR`, 209 `MARCHA`, 97 `CAMBIO_BASE`, 63 `FORTIFICAR`, 51 `PUENTE`, 34 `EMBARCAR`, 23 `DESEMBARCAR`, 14 `COMBATE_NAVAL`, 12 `PUENTE_AEREO`, 6 `TRANSPORTE_AEREO` y 2 `DESEMBARCO_ANFIBIO`.
  - Ataques resueltos: AE 55, AR 93, EX 50, DR 69, DE 74, NE 46. Bombardeos: 351 aciertos, 217 fallos y 105 puentes volados.
  - El bando del reto ganó 53 de las 180 partidas (el bot no planifica cercos y pierde varios retos fáciles).
  - Los 147 ficheros de los retos anteriores están en `dataset_retos_antiguos/`.
- **Ventana (retos):** hexagonal de radio 5 (91 casillas), centrada en la primera casilla objetivo del reto. Orden: `dq` de −5 a 5 y, dentro, `dr` creciente; las coordenadas están en `celdas_qr`. En campaña, `celdas_qr` son las 1.571 casillas del mapa ordenadas por fila y columna.
- **Primera línea (`tipo: cabecera`):**
  - Reto, título, bando del reto, nivel de la IA, semilla, origen (`partida` o `bot`), ganador, rondas y vocabularios.
  - `vocabulario_unidades`: diccionario global `nombre de unidad → número` (1–275, ordenado por nombre, igual en todos los ficheros). Está congelado en `data/vocabulario_unidades.json`: el número de una unidad nunca cambia; si se añade una unidad nueva se le asigna el siguiente número al final. El 0 queda libre para unidades desconocidas; sirve como tabla de embeddings.
  - Terreno: 0 llanura, 1 montaña, 2 mar, 3 neutral bloqueado, 4 Portugal, 5 fuera del mapa.
  - Fichas: 0 ejército, 1 blindado, 2 guarnición, 3 ingenieros, 4 artillería, 5 caza, 6 bombardero, 7 transporte aéreo, 8 acorazado, 9 crucero, 10 destructor, 11 transporte naval, 12 portugués, 13 vacío, 14 caza-bombardero, 15 submarino.
  - `estatico`, que no cambia en la partida: `id_terreno`, `coords_qr` (en retos, relativas y divididas por 5; en campaña, normalizadas minmax entre −1 y 1), `rios_borde` y `carreteras_borde` (6 bordes en el orden de `direcciones`) y `produccion_hex`.
- **Una línea por jugada (`tipo: paso`), registrada antes de aplicarla:**
  - `faccion` y `bando` (1 nacional, −1 republicano); `jugador` (`humano` o `ia`); `lado` (`reto` o `rival`); `fase`.
  - `global`: ronda, rondas restantes, PP y ciudades propios y enemigos, carreteras y Portugal.
  - `estado`, relativo al que juega (1 propio, −1 enemigo):
	- `bando_hex` (91).
	- `flags_hex` (91×7: ciudad, puerto, aeródromo, fortificación, río, puente, carretera).
	- `meta_hex`, `zoc_enemiga` y `suministro_hex` (91).
	- `puentes`: lista de `[hex, dirección]`.
	- `fichas`: lista con `hex`, `hueco` (0–4: tierra primero, luego mar y aire), `id`, `fuerza` efectiva, `movimiento` restante, `bando`, `unidad`, `suministro`, `ha_atacado`, `reserva` y `herida`.
  - `legales`: por unidad propia, índices de casilla de `mover`, `marcha`, `navegar`, `travesia`, `cambio_base` y `puente` (movimiento), o de `atacar` y `bombardear` (combate). Solo incluye las que caen dentro de la ventana.
  - `jugada`:
	- `tipo`: `MOVER`, `MARCHA`, `NAVEGAR`, `TRAVESIA`, `EMBARCAR`, `DESEMBARCAR`, `PUENTE`, `PUENTE_AEREO`, `TRANSPORTE_AEREO`, `CAMBIO_BASE`, `ATACAR`, `COMBATE_NAVAL`, `DESEMBARCO_ANFIBIO`, `BOMBARDEAR`, `AVANZAR`, `RECLUTAR` o `FORTIFICAR`.
	- `unidad`, `ficha`, `origen` y `destino` (índice de la ventana, o −1 si queda fuera), más `origen_qr` y `destino_qr` absolutos.
  - `efecto`: resultado de la tabla, dado, columna, ataque y defensa en los combates; acierto o fallo en los bombardeos; volar o tender en los puentes.
  - `resultado`: 1 si la facción de ese paso ganó el reto y 0 si lo perdió.
- **Pendiente:** no se registra «pasar» ni el fin de fase. En retos amplios (Andalucía, Campaña del Sur) muchas jugadas caen fuera de la ventana.

## 10. Estado del prototipo en Godot

Abre la carpeta en Godot 4.7.2 y pulsa F5. Eliges bando (República o Nacional) y juegas contra el ordenador en Fácil, Normal o Difícil. Controles y archivos: `README.md`.

**Implementado**

- Mapa de 43×38 hexágonos (~35 km) generado desde la foto del tablero por `tools/build_map_1936.py`: mar, llanura, montaña, Portugal, Francia y resto del norte de África como neutrales, Baleares, recuadro de Canarias y protectorado.
- 60 ciudades del catálogo con control inicial, producción y puertos. Se sitúan por latitud y longitud reales con una corrección local calibrada en 19 puntos de costa, porque las `(q, r)` del catálogo mezclaban sistemas de coordenadas.
- Ocho ríos principales (Ebro, Duero, Tajo, Guadiana, Guadalquivir, Júcar, Segura y Miño) en las aristas, trazados con coordenadas reales; −1 columna al atacar a través de ellos.
- Despliegue completo del turno 1 y los 48 refuerzos de los turnos 2–16, con ciudad alternativa, puertos para barcos y la condición soviética del turno 13.
- Retirada en el turno 14 de las Brigadas Internacionales y de los Voluntarios Italianos (la unidad del CTV elegida).
- Puente aéreo en los turnos 1–2 para dos ejércitos desde Ceuta/Tetuán a Sevilla o Cádiz, con intercepción si hay aviación republicana a su alcance.
- Apilamiento 3, ZOC, montaña prohibida a guarniciones, Estrecho infranqueable por tierra.
- CRT con ciudad, montaña y río; retiradas de 2 hexágonos; intercambio con pérdida mínima suficiente; avance tras combate.
- Producción con el control al inicio del turno; los PP solo se gastan en fortificaciones (3 PP, máximo 2 por bando).
- Suministro al inicio del turno de cada bando. Son fuentes las ciudades propias con 2 PP o más, y los puertos propios que no estén bloqueados (hay flota enemiga al lado y ninguna propia). Ninguna fuente puede tener enemigos dentro. La ruta va por tierra, por territorio propio y fuera de la ZOC enemiga. Un hexágono con una unidad terrestre propia siempre deja pasar. Una unidad aislada combate con la mitad de su fuerza (redondeando hacia abajo, mínimo 1). Si todos los defensores están aislados, el ataque sube 1 columna. Las ciudades sin conexión no aportan PP ese turno. Las fichas aisladas llevan una esquina naranja con «½». Oviedo empieza aislada.\n- Desgaste: un acierto de bombardeo hiere a la ficha más débil (esquina roja «−»): combate con la mitad de su fuerza hasta el final de su propio turno, cuando se recupera. Si ya estaba herida o sin suministro, el acierto la elimina. Los bombardeos contra aviones y el fuego antiaéreo eliminan con normalidad.
- Control por provincias (`data/provinces_1936.json`): 52 provincias con capital, ciudades y bando de julio de 1936. Baleares se divide en Mallorca/Ibiza y Menorca. Cada hexágono de tierra pertenece a la provincia de la ciudad más cercana por tierra, y el mapa colorea el territorio y dibuja las fronteras.
  - Un ejército que se mueve hace suyo todo el camino recorrido.
  - Al final del turno de cada bando, una provincia cuya capital controla y sin tropas terrestres enemigas pasa entera a su poder, ciudades incluidas. Solo si la capital está abastecida desde ciudades que ya eran suyas al empezar la ronda: una incursión aislada toma la capital, pero no la provincia.
  - Entrar en una ciudad enemiga detiene la ficha (como la ZOC), y la marcha estratégica no puede entrar ni pasar por ciudades enemigas.
  - Un hexágono enemigo vacío, junto a tropas propias y fuera de la ZOC enemiga, también cambia de bando, salvo las ciudades.
  - La provincia pertenece a quien tiene su capital. La victoria por puntos solo cuenta la producción de las ciudades.
- Flota:
  - Movimiento con el factor propio de cada barco por turno. Un barco se detiene al entrar junto a una flota enemiga o en un puerto propio, y no puede entrar donde haya flota enemiga.
  - Cada barco lleva 2 unidades terrestres. Embarcan en un puerto propio si ni el barco ni la unidad se han movido; en pantalla, botón **Embarcar**.
  - Si un barco cargado acaba junto a una flota enemiga, lo interceptan con la CRT: AE hunde un interceptor, AR no tiene efecto, EX hunde el convoy y un interceptor, DR devuelve el convoy y DE lo hunde con las tropas.
  - Desembarco en un puerto propio: la unidad aún puede mover (máx. 5) pero no atacar. En costa vacía no puede mover más ese turno.
  - Asalto anfibio contra costa ocupada: −1 columna; con AR o AE las tropas mueren.
  - Combate naval entre hexágonos adyacentes: AR/DR mandan al puerto propio más cercano.
  - Bombardeo costero: los barcos en el mar junto al hexágono atacado suman su fuerza. Los del atacante apoyan una sola vez por turno; los del defensor, en cada combate.
- El rival nacional usa la flota:
  - Lleva a Ceuta a los ejércitos de África que no cruzan por el puente aéreo y los traslada a un puerto peninsular, arriesgando la intercepción en el Estrecho.
  - En Normal busca combates navales a 1:1 o mejor, y en Difícil a 2:1 o mejor.
- Aviación:
  - Bases: ciudades propias con aeródromo o con 2 PP o más, sin enemigos dentro ni aviones enemigos. Los aeródromos extra (Lleida, Tarragona, Girona y Guadalajara) se añadieron porque Barcelona y Madrid no tenían ninguna base propia a su alcance y sus aviones no podían moverse. Una vez por turno, en la fase de movimiento, un avión puede cambiar a otra base dentro de su radio de traslado (una vez y media su alcance: 9–12 según la ficha). El alcance de combate y de apoyo sigue siendo el de la ficha (6–8).
  - Los refuerzos aéreos solo pueden desplegarse en una base propia (`is_air_base`), no en cualquier ciudad.
  - Cada escuadrilla actúa una vez en el turno de cada bando. Se suma sola a la primera batalla terrestre, naval o anfibia que quede dentro de su radio, tanto en ataque como en defensa.
  - Si los dos bandos aportan aviones, primero hay un duelo aéreo con la CRT. AE: cae el avión atacante más débil y el resto no apoya. AR: los atacantes no apoyan. EX: cae uno de cada bando. DR: los defensores no apoyan. DE: cae el defensor más débil y el resto no apoya.
  - El mensaje del combate indica el duelo y el apoyo aéreo de cada bando.
  - El rival nacional (Normal y Difícil) adelanta sus aviones a la base más cercana al frente que esté al menos a 2 hexágonos de una ciudad enemiga.
- Carreteras (`data/roads_1936.json`):
  - 73 tramos entre ciudades siguiendo la red aproximada de 1936: radiales desde Madrid, Mediterráneo, Cantábrico, Ruta de la Plata y transversales.
  - Al cargar, cada tramo se convierte en hexágonos por el camino de tierra más llano. Se dibujan tenues hasta el turno 4 y marcadas desde entonces.
  - Desde el turno 4, cada paso por carretera cuesta 1 aunque haya montaña. Una unidad que empieza el movimiento entera y va solo por carretera tiene +2 PM.
- Marcha estratégica: solo ejércitos que no se han movido ni atacado y que no empiezan en ZOC enemiga.
  - Alcance de 7 hexágonos, o 10 desde el turno 4 si todo el camino va por territorio propio. No puede entrar en ZOC enemiga y después la unidad no ataca.
  - En pantalla, los destinos que solo se alcanzan así salen con borde amarillo.
  - El rival la usa con ejércitos que están al menos a 4 hexágonos del frente.
- Fortificaciones:
  - −1 columna adicional al atacar un hexágono fortificado defendido por su dueño, acumulable con ciudad y montaña.
  - Empiezan Madrid y el Cinturón de Hierro de Bilbao (República).
  - Desde el turno 2, cada bando puede construir 2 más (3 PP) en un hexágono con una unidad propia.
  - La fortificación desaparece si el enemigo entra en el hexágono o se queda con la provincia.
  - El rival fortifica sus ciudades de 2 PP o más que estén a 2 hexágonos o menos de una ciudad enemiga.
- Victoria por aniquilación, superioridad 10:1 o puntos de victoria (producción de las ciudades) al final.
- Zoom (rueda, pellizco, trackpad), arrastre del mapa y botón **Encuadrar**.

**Supuestos del prototipo**

- La silueta y la escala se aproximan a la foto; los ríos no se copian del tablero.
- Los PP solo se gastan en fortificaciones (3 PP, máximo 2 por bando). No hay reclutamiento ni reconstrucción con PP: las tropas nuevas llegan únicamente por el calendario de refuerzos.
- Si una unidad terrestre enemiga entra en el hexágono de un avión o un barco, estos quedan eliminados, junto con las tropas embarcadas. Si el avión estaba en una ciudad, se destruye en tierra: la interfaz lo indica con un mensaje («El avión enemigo … queda destruido en tierra al ocupar la base»). Un avión no puede cambiar de base a una ciudad que tenga un avión enemigo, de modo que dos aviones enemigos no pueden coexistir en la misma base.
- El apoyo aéreo es automático para los combates; además, en la fase de Combate un avión puede bombardear directamente aviones, tierra o barcos dentro de su alcance (dado 2/4/5). El factor aire-superficie son las rallitas de la ficha: se usa al atacar desde el aire y al defenderse de un avión. Los aviones eliminados no se reconstruyen. Un acierto contra una ficha de superficie la hiere en vez de eliminarla, salvo que ya estuviera herida o sin suministro.
- Roles aéreos (`air_role`): **caza** (2-6, 2 rallitas) suma +1 en duelo aéreo y a superficie solo acierta con 4 o 5; **caza-bombardero** (3-6, 3 rallitas, marca «FB») es polivalente; **bombardero** (2-4, 4 rallitas) ataca tierra, barcos y puentes, pero no aviones y resta 1 en duelo; **transporte** (1-4, 0 rallitas).
- Roles navales: **acorazado** 4-3 (4 rallitas), **crucero** 3-4 (3), **destructor** 2-4 (2), **submarino** 2-4 (2) y **transporte** 1-3 (1). El destructor suma +1 contra submarinos y es el único barco que puede atacarlos; el submarino no puede atacar destructores y solo aviones o destructores pueden atacarlo. Contra **cruceros y acorazados** el submarino lanza **torpedos** con tirada propia: 2 hunde el buque, 3 falla, 4 el submarino se retira y 5 lo hunden. Acorazados y cruceros bombardean a 2 hexágonos; destructores y submarinos no bombardean puentes ni tierra.
- Eventos condicionales (se comprueban al final de cada turno y al empezar la producción):
  - **Bilbao**: si pasa a manos nacionales, la República pierde 3 PP por turno de forma permanente desde el turno 6.
  - **Caída del Norte**: mientras el bando Nacional tenga Bilbao, Santander y Gijón, gana +2 PP por turno desde el turno 8.
  - **Ruptura al Mediterráneo**: se anuncia cuando ya no hay camino por territorio republicano entre Barcelona y Valencia. El corte ya lo aplica el suministro: Cataluña depende de sus puertos y de Barcelona.
  - **Caída de Cataluña**: desde el turno 16, si cae Barcelona, se eliminan las fichas republicanas de Barcelona, Tarragona, Lleida y Girona.
  - Los eventos salen en el mensaje al empezar el turno de cada bando y en el Calendario.
- Elección de bando con el selector «Juegas: República / Nacional»; el ordenador lleva el otro. Los Nacionales siempre abren el bimestre.
  - Jugando con los Nacionales, el puente aéreo se hace seleccionando un ejército en Ceuta y tocando Sevilla o Cádiz (marcadas en morado).
- Decisiones manuales:
  - **Avance**: tras DR, DE o EX con el hexágono vacío, el hexágono se marca en verde. Tócalo para avanzar con la ficha seleccionada (o la primera). Si no, no avanzas.
  - **Reserva aérea**: en combate, un avión propio seleccionado puede ponerse en reserva («Av 2 R»). No apoya tus ataques, pero sigue defendiendo.
- Rival mejorado:
  - En Normal y Difícil evita casillas con 4 o más vecinas hostiles y como mucho una propia, porque ahí lo cercarían.
  - En Difícil busca las unidades enemigas aisladas.
  - Desembarca con las tropas que lleva a bordo si la columna es buena: 1:1 en Normal y 2:1 en Difícil, ya contando el −1 anfibio.
  - Puede llevar cualquiera de los dos bandos.
- Las carreteras, el coste y el número de fortificaciones construibles son supuestos del prototipo, porque faltan el manual y el trazado del tablero.
- Pontevedra, Tortosa, Huelva y Sevilla son puertos sin casilla de mar al lado en este mapa. Los barcos no llegan a ellos, aunque siguen contando como puerto para el suministro.
- Las unidades que empiezan en ZOC enemiga no pueden moverse.
- Las bajas de los intercambios (la combinación mínima suficiente) y las retiradas se resuelven automáticamente.
- La ruptura al Mediterráneo se comprueba en cualquier turno, no solo desde el 11. En las pruebas automáticas suele ocurrir pronto porque el bando atacado juega mal.

**Pendiente**

Ninguno de la lista prevista. Quedan como mejoras posibles:

1. Elegir manualmente las bajas de un intercambio y la dirección de las retiradas.
2. Reconstruir aviones y barcos eliminados.
3. Ajustar la CRT al dado del manual (2, 3, 3, 4, 4, 5) y el despliegue a las plantillas de colocación, si aparecen.

### Reglas del manual añadidas (opción 1: se mantiene la CRT)

| Regla | Fuente | En el juego |
| :--- | :--- | :--- |
| Puentes | Manual 5.1 y 8 | Un río solo se cruza por un puente. Sin el manual del tablero, hay puente donde una carretera cruza un río (31). Se dibujan como un tablón marrón; los volados, con un aspa roja. Los retos pueden añadir (`extra_bridges`) o volar (`destroyed_bridges`) puentes. |
| Ingenieros (1-2) | Manual 5.2 y 8 | En movimiento, botón **Puentes**: vuelan un puente de su hexágono o tienden uno hacia un hexágono vecino sin enemigos. Después no se mueven ni atacan ese turno. Las casillas naranjas llevan la etiqueta «Volar puente» o «Tender puente»; tocar la etiqueta o el propio puente cuenta como tocar la casilla (`_special_target_at`), porque la etiqueta sobresale hacia las casillas vecinas. |
| Bombardeo a 2 hexágonos | Manual 8 | En combate. Artillería pesada (botón **Bombardear**), acorazados y cruceros contra fichas de superficie; bombarderos solo contra puentes. Acierta con 2, 4 o 5 y hiere a la ficha más débil (fuerza a la mitad hasta el final de su turno) o destruye el puente; si ya estaba herida o aislada, la elimina. No da avance: si deja la casilla vacía, un mensaje avisa de que se entra en el movimiento del turno siguiente. |
| Clases de barco | Manual 5.2 | Acorazado, crucero, destructor y transporte. Solo los transportes llevan tropas. Los barcos de guerra no asaltan casillas de tierra: apoyan desde el mar adyacente o bombardean (acorazados y cruceros). Si se toca una ciudad con uno seleccionado en combate, un mensaje lo explica y dice a qué distancia está. |
| Aviones de transporte | Manual 5.2 | Llevan una tropa terrestre, sin mover, de un aeródromo propio a otro dentro de su alcance (8). No apoyan combates. |
| Portugal | Manual 5.2 y 7 | Neutral hasta que una ficha republicana entra a propósito. Entonces sus dos ejércitos combaten del lado nacional. Los nacionales no entran antes. |

**Decisiones propias (el manual no lo aclara)**

- Se puede **atacar** a través de un río sin puente (−1 columna), pero el vencedor **no puede avanzar** por ahí.
- El suministro ignora los puentes: va por cualquier hexágono de tierra.
- La **ZOC no cruza un río sin puente** (`Rules.in_enemy_zoc`). Antes, unos zapadores en la orilla norte quedaban clavados por un enemigo al otro lado de un puente volado y no podían ir a volar otro.
- Una ficha que retrocede no puede entrar en Portugal mientras sea neutral. Así una retirada no provoca la guerra con Portugal.
- La IA vuela los puentes cuando hay enemigos a 2 hexágonos o menos, bombardea con artillería y barcos y solo embarca tropas en transportes.
- La IA también **tiende puentes** (`Opponent.best_bridge`): si sus ingenieros no tienen nada que volar, tienden uno cuando la otra orilla los acerca a una ciudad enemiga, no hay ya un puente al lado y tienen cerca al menos 4 de fuerza propia y 1,5 veces la enemiga del otro lado.
- Los ingenieros de la IA **buscan cruces** (`Opponent.build_gain`): se acercan a orillas sin puente que acortan el camino hacia el objetivo. No vuelan un puente por el que su pila (4 o más de fuerza al lado) quiere atacar (`wants_to_cross`) ni uno que tiene tropas propias detrás (`own_strength_near`). Ignoran los puentes cuyo otro extremo ocupa el enemigo al decidir si ya hay un cruce cerca.
- Fichas añadidas a la campaña por estimación (el manual no da el despliegue): 2 ingenieros, 1 artillería pesada 4-2, 2 transportes navales y 1 avión de transporte por bando, y 2 ejércitos portugueses.

### Avisos de refuerzos

- Al empezar tu turno se abre una ventana con **tus refuerzos** (ficha, valores y ciudad) y los que **recibió el enemigo** en su turno: dónde llegaron y dónde están ahora.
- Las casillas se marcan con un anillo y la palabra «Refuerzo» hasta el final de tu turno: dorado para los tuyos y del color del bando para los del enemigo.
- En el turno rival, el mensaje también indica la ciudad de cada refuerzo.

### Ayuda de PP

- Botón **PP ?** (a la izquierda del zoom, en la partida, los tutoriales y los retos). Abre una ventana con tu situación: PP, lo cobrado este turno y fortificaciones restantes. Los PP solo se gastan en fortificaciones.
- Debajo explica las reglas:
  - Cómo se ganan: ciudades propias desde el inicio del turno y con suministro; los PP se acumulan.
  - Modificadores de Bilbao (turno 6) y del Norte (turno 8).
  - Cómo se gastan: fase de Refuerzos desde el turno 2. Solo fortificación: 3 PP (máximo 2 por bando).
  - Dónde aparecen las unidades.
  - Los refuerzos históricos del calendario son gratis.
- No se recluta con PP: los `recruit_pool` de los escenarios quedan sin efecto.

### Guardar y continuar

- Botón **Guardar** en la partida completa. Además, se guarda sola al empezar cada turno tuyo.
- Hay una única partida guardada, en `user://partida_guardada.save`. Guarda todo el estado: fichas, PP, ciudades, puentes, eventos, fase y refuerzos marcados.
- En el menú: **Continuar partida** (turno y bando) y **Nueva partida**. Si ya hay una guardada, pide confirmación porque la nueva la sustituirá.

### Capas y tooltip

- Panel **Mostrar en el mapa** (derecha, bajo el zoom): casillas para tropas de tierra, aviación y flota, y para el alcance de todos los aviones. La elección se guarda en `Board.layers` mientras dura la sesión. Las fichas ocultas no se dibujan ni se pueden seleccionar tocando; la ficha seleccionada y la que se está moviendo siempre se ven.
- Al pasar el ratón por encima de una casilla con ciudad, fichas o fortificación aparece un recuadro con `describe()`: ciudad, provincia, fortificación y todas las fichas, aunque estén ocultas.

### Pantalla inicial y tutorial

- `menu.tscn` es la escena principal: tres tutoriales (**Campaña**, **Economía**, **Combate**), **Jugar** (con selector de bando y dificultad) y **Salir**. En la partida, el botón **Menú** vuelve aquí. `Board.start_tutorial` indica qué tutorial se carga.
- `tutorial.gd` es la base de los tres: pasos, marcas, bloqueo de clics y ganchos que redefinen los otros dos (`scenario_path`, `cpu_actions`, `objectives_done`, `ending`). Un paso puede llevar `roll` (dado preparado, avisado en el texto) y su texto puede ser una función, para mostrar PP reales.
- Los escenarios de economía y combate usan la clave `cities` para dejar activas solo las ciudades del sur; las demás no existen en ese escenario, de modo que los PP son pequeños y legibles. `Rules.last_income` guarda lo último que cobró cada bando.
- Tutorial de **campaña** (`tutorial.gd` + `data/scenario_tutorial.json`): campaña corta en Andalucía de 4 turnos con el bando Nacional. Objetivo: tomar Málaga y Jaén.
  - Turno 1: lectura de fichas, fases, movimiento y ZOC, puente aéreo, cambio de base aérea, embarque, navegación (transporte 1-3 y crucero 3-4), ataque con apoyo aéreo, avance, combate naval y reserva aérea.
  - Turno 2: PP, fortificación y marcha estratégica. Después, la lección de **puentes** junto a Sevilla con cuatro fichas que aparecen en ese paso (`spawn_bridge_units`: Columna de Refuerzo, Ingenieros de Sevilla, Zapadores de la Legión y Artillería de Sevilla, en la reserva de `scenario_tutorial.json`):
	- Ríos y puentes: cómo se dibujan, qué se puede cruzar y la regla de atacar sin puente.
	- Un río sin puente: al seleccionar los ingenieros, la casilla de enfrente no sale en verde.
	- Tender un puente (botón **Puentes**), cruzarlo con la Columna de Refuerzo, volar el puente sur de Sevilla con los zapadores y, ya en combate, bombardear el puente del este con la artillería (dado preparado: 2).
	- Resumen de todas las reglas de puentes.
	El rival ataca Córdoba fortificada y llegan milicias a Jaén.
  - Turnos 3–4: suministro y juego libre. La pista enseña a apilar dos fichas para atacar Jaén a 5:1 y a hacerlo desde el oeste o el sur, porque al norte hay un río sin puente.
  - Al entrar en un paso que pide seleccionar fichas concretas, se deselecciona la ficha anterior: así, tocar la casilla de otra ficha no mueve por error la que seguía seleccionada.
- Tutorial de **economía** (`tutorial_economy.gd` + `data/scenario_tutorial_economy.json`), 3 turnos:
  - Turno 1: marcador de PP con el desglose por ciudad (8 PP), consulta de una ciudad, reglas de cobro (control al inicio del turno + suministro), captura de Huelva vacía (no cobra nadie ese turno) y cerco de Jaén con dos columnas cuyas ZOC cortan su suministro. La República destruye las Milicias de Antequera (dado preparado).
  - Turno 2: la República cobra 3 PP en vez de 5; tú 9 y tienes 17 acumulados. Fortificas Córdoba (3 PP): los PP solo sirven para fortificaciones. Atacas Jaén aislada a 6:1 y la ocupas.
  - Turno 3: balance (10 PP frente a 3 de la República) y final.
- Tutorial de **combate** (`tutorial_combat.gd` + `data/scenario_tutorial_combat.json`), hasta 3 turnos. Objetivo: tomar Huelva y Málaga.
  - Movimiento: completar una pila de 3 junto a Huelva y llevar dos ejércitos junto a Málaga.
  - Combates, con dado preparado en los tres primeros: Niebla a 2:1 con DR sin retirada posible (eliminada) y avance; Osuna aislada (mitad de fuerza y +1 columna) a 3:1 con DE; Huelva con pila 10 contra 2 y ciudad −1 (4:1) con EX, pagado por la guarnición.
  - Málaga con dado real: dos escuadrillas contra unos cazas (duelo a 5:1, imposible de perder) y bombardeo del crucero, a 3:1 o 4:1.
  - Después vienen la explicación de un apoyo aéreo por turno y la reserva, y el contraataque republicano contra Córdoba (ciudad, fortificación y río: 1:3, solo AR o AE).
  - **Ríos y puentes**: aparecen dos columnas en Sevilla y dos milicias al otro lado del Guadalquivir. Las dos atacan a 3:1 (el río baja una columna en ambos casos) con dado preparado 1 (DE). Por el puente, la casilla queda en verde y se avanza; sin puente, la milicia cae pero no se puede avanzar. Termina con juego libre.
- Cada paso marca con un anillo blanco las fichas y casillas que hay que tocar y bloquea el resto. «Terminar fase» solo se activa cuando el paso lo pide. El rival no usa la IA: solo hace los movimientos y ataques del guion.

### Retos

- En el menú, **Retos** abre 30 misiones cortas encadenadas, ordenadas de muy fácil a muy difícil. El desplegable de al lado permite elegir cualquier reto ya desbloqueado. El progreso se guarda en `user://progreso.cfg` (`retos/superados`).
- `tutorial_challenges.gd` carga un reto de `data/challenges.json`. Ese archivo se genera con `python3 tools/build_challenges.py`, que es donde se editan los retos.
- Cada reto define:
  - `title`, `text`, `hint` y `lesson`.
  - `units`, `reserve`, `recruit_pool`, `fortifications` y `cities` (por defecto, las del sur).
  - `side`, `start_round`, `rounds` (turnos disponibles) y `points` (PP iniciales).
  - `territory` / `control`: cambian el dueño de casillas o ciudades al cargar.
  - `cpu`: acciones fijas del rival por turno.
  - `marks`: casillas extra que se marcan en el mapa como ayuda (por ejemplo, dónde poner las fichas en «Cerco»).
  - `goals`.
- Tipos de objetivo:
  - `own`: controlar una ciudad.
  - `at`: una ficha concreta en una casilla.
  - `occupy`: cualquier ficha de tierra propia en una casilla.
  - `eliminate`: eliminar fichas.
  - `isolate`: ficha enemiga sin suministro, comprobado al empezar el turno enemigo.
  - `income`: cobrar al menos X PP en el turno siguiente.
  - `hold`: conservar una ciudad tras el turno enemigo.
- El panel muestra los objetivos con ✔ y los turnos que quedan, y tiene **Pista**, **Reintentar** y, al superar el reto, **Siguiente reto**. Si se acaban los turnos, el reto falla y ofrece reintentar.
- Claves de retos con IA: todos los retos llevan `"ai": true`, así que el rival juega con la IA de la campaña (`board._cpu_turn`) con el nivel `level` (0–2). La IA se concentra en las ciudades de los objetivos (`ai_focus`, que rellena `Opponent.focus`) en vez de dispersarse hacia cualquier ciudad enemiga.
- Claves para ajustar la dificultad:
  - `ai_attack_column`: columna mínima (índice de `ODDS`, 2 = 1:1, 3 = 2:1, por defecto 3) con la que la IA ataca las ciudades objetivo. En los demás ataques mantiene la prudencia normal, así que no abandona sus ciudades para atacar a 1:1.
  - `enemy_forts: false`: el rival no puede fortificar.
  - `enemy_points`: PP iniciales del rival.
  - `enemy_rebuild: false`: las fichas iniciales del rival llevan `no_rebuild`.
  - `tier`: nivel de dificultad (1–10). Lo añade el generador.
- Tipo de objetivo `hold` sobre una ciudad enemiga: el panel lo muestra como «Conquista X y consérvala hasta el final».
- Las fichas de un objetivo `eliminate` llevan `no_rebuild`: no se pueden reconstruir, para que el objetivo no se deshaga.
- Fichas del dataset: 14 caza-bombardero, 15 submarino (además de 0–13).
- Puentes en los retos: `extra_bridges` añade puentes y `destroyed_bridges` los quita.
- Lista de retos: 10 niveles de 3 retos (`TIERS` en el generador). Todos tienen combate contra la IA, y la dificultad sube cada 3 retos.

  | Nivel | Retos | Tema | IA | Turnos |
  | :--- | :--- | :--- | :--- | :--- |
  | 1 | La pila, Sin mojarse, Resistir en Jaén (República) | Apilar, ríos, defender y fortificar | 1 | 2 |
  | 2 | Apoyo aéreo, Puente aéreo, La ofensiva de Córdoba (República) | Cambio de base y duelo aéreo, puente aéreo y Ju 52 de transporte, bombarderos contra puentes | 1 | 2–3 |
  | 3 | Escolta, Desembarco en Almería, El bloqueo del Estrecho (República) | Combate naval, desembarco con bombardeo, intercepción | 1 | 3 |
  | 4 | Volar el puente (República), Tender un puente, El Alcázar de Toledo | Volar y tender puentes, artillería, socorros | 1 | 3–4 |
  | 5 | Fuego de artillería, Los tanques de Seseña (República), La sierra de Granada (República) | Artillería contra artillería, blindados por carretera (turno 4), montaña | 2 | 3–4 |
  | 6 | Cerco y asalto, Dos frentes una fortificación (República), Málaga y Almería | Cerco de una ciudad fortificada, defensa en dos frentes, ofensiva combinada | 2 | 3 |
  | 7 | No pasarán (República), El Jarama (República), Guadalajara (República) | Defensa de Madrid, puentes del Jarama, superioridad aérea contra el CTV y sus blindados | 2 | 4 |
  | 8 | La campaña del Sur, El Cinturón de Hierro, El Frente Norte | Campañas de 5–6 turnos | 2 | 5–6 |
  | 9 | Belchite (República), Teruel (República), La batalla del Ebro (República) | Rodear fortalezas, conservar en montaña, cabeza de puente | 2 | 4–5 |
  | 10 | Al Mediterráneo, Cataluña, Conquista Madrid | Ruptura con desembarco desde Palma, Barcelona fortificada con blindados, Madrid con Ju 52 | 2 | 5–6 |

- IA usada por los retos y por el generador del dataset (`opponent.gd`):
  - `plan_air_transport`: lleva un ejército en avión de transporte a otra base aérea si se acerca al menos 2 casillas al objetivo.
  - `choose_bombard`: los bombarderos vuelan un puente cuando hay más fuerza enemiga que propia a 2 casillas.
  - `landing_turn`: un transporte que no hace falta para traer tropas de África embarca ejércitos en su puerto si el objetivo costero está a 4 casillas o más. Navega hacia él y asalta si la proporción es buena; si no, desembarca al lado.
  - Los buques de guerra sin presa naval navegan hacia la ciudad objetivo costera para bombardearla y apoyar.
  - `sail`: si el objetivo queda fuera del alcance táctico y la travesía acerca al barco 2 casillas más, la IA hace travesía.
- Comprobación (diciembre de 2026):
  - Con `tools/generate_dataset.gd` se jugaron 4 partidas por reto con bots de nivel 1 y 2, sin exploración. Las victorias del bando del reto bajan de unas 3/4 en los primeros niveles a 0–1/4 en los últimos.
  - El bot no planea rutas, cercos ni orden de puentes, así que pierde retos fáciles para una persona: Sin mojarse (ataca cruzando el río) y Volar el puente. La solución guionizada de Volar el puente se sigue superando.
  - Guadalajara, La batalla del Ebro y Cataluña no los ganó el bot en esas pruebas: son los más duros.
  - Siguen pasando los tutoriales en los tres idiomas, el guardado (`save_test`) y 13 turnos de IA contra IA en los dos bandos (`ai_long`).

### Idiomas

- En el menú, **Ajustes · Idioma** permite elegir Castellano, English o Català. La elección se guarda en `user://progreso.cfg` (`ajustes/idioma`) y el menú se recarga al momento; todo el juego (menú, tablero, leyenda, calendario, mensajes de la IA, tutoriales y retos) sale en ese idioma.
- `lang.gd` construye una `Translation` en tiempo de ejecución a partir de `data/lang/<código>.json`. Las claves son los propios textos en castellano (estilo gettext), así que el castellano no necesita archivo.
- En el código, los textos visibles pasan por `tr()`. Los pasos de los tutoriales se traducen al mostrarse (`step_text()` y el título); los textos dinámicos traducen la plantilla antes de aplicar `%`.
- Los nombres de las unidades se traducen al cargarlas con las reglas `unit_names` de cada idioma (por ejemplo, «Columna de Sevilla» → «Sevilla Column»); el nombre original queda en `source_name`. Las abreviaturas de las fichas usan `short_names`. Los nombres de ciudades y provincias no se traducen.
- Flujo de trabajo para textos nuevos o cambiados:
  1. Ejecutar `python3 tools/extract_texts.py` (usa Godot para volcar los pasos de los tutoriales). Regenera `tools/i18n/es.tsv` con todas las claves (identificador + texto) y los `data/lang/*.json`, e informa de cuántas faltan.
  2. Añadir la traducción en `tools/i18n/en.tsv` y `tools/i18n/ca.tsv` con el mismo identificador (`SHOW_MISSING=50` lista los que faltan). Las reglas de nombres están en `tools/i18n/<código>_names.json`.
  3. Volver a ejecutar el extractor; con `--strict` falla si falta alguna traducción o si los `%s`/`%d` no coinciden.
- Si un texto no tiene traducción, se muestra en castellano.

## 11. Qué falta del material original

- Páginas interiores del manual, en especial secuencia, combate y casos especiales.
- La CRT original y las caras del dado especial.
- Transcripción de valores de las dos hojas de fichas en resolución legible.
- Las cuatro plantillas auxiliares y la casilla de turnos del tablero.
- Reglas de puentes, Ejército Portugués, conquista de ciudad, provincias, ríos y carreteras del tablero.
- Foto cenital del tablero con las ciudades legibles.
