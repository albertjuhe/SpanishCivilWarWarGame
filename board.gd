extends Control

const Rules = preload("res://movement.gd")
const Opponent = preload("res://opponent.gd")
const TUTORIALS := {"CAMPAIGN": preload("res://tutorial.gd"), "ECONOMY": preload("res://tutorial_economy.gd"),
	"COMBAT": preload("res://tutorial_combat.gd")}
const Challenges = preload("res://tutorial_challenges.gd")
const Lang = preload("res://lang.gd")
const Recorder = preload("res://recorder.gd")
const REPUBLIC := "REPUBLICAN"
const NATIONALIST := "NATIONALIST"
const MAP := "res://data/map_1936.json"
const SCENARIO := "res://data/scenario_1936.json"
const CALENDAR := "res://data/campaign_calendar.json"
const PROVINCES := "res://data/provinces_1936.json"
const ROADS := "res://data/roads_1936.json"
const SAVE_PATH := "user://partida_guardada.save"
const WORLD_RADIUS := 20.0
const TOP_BAR := 68.0
const BOTTOM_BAR := 74.0
const MAX_ZOOM := 5.0
const DRAG_THRESHOLD := 8.0
const INK := Color("#f2e8cf")
const COUNTER_INK := Color("#141414")
const NAME_ABBREVIATIONS := [
	["Cuerpo de Ejército del ", "C.E. "], ["Cuerpo de Ejército de ", "C.E. "], [" Cuerpo de Ejército", " C.E."],
	["División del Ejército Popular", "Div. EP"], ["Agrupación de Divisiones de Enlace", "Agr. Enlace"],
	["Flotilla de destructores", "Destructores"], ["Últimos refuerzos soviéticos", "Ref. soviéticos"],
	["Aviación hispano-alemana", "Hispano-alemana"], ["Voluntarios Italianos", "Volunt. italianos"],
	["Brigada Internacional", "BI"], ["Brigada de Navarra", "Br. Navarra"], ["Últimas reservas ", "Res. "],
	["Ejército del ", ""], ["Ejército de ", ""], ["Guarnición de ", ""], ["Escuadrilla de ", ""],
	["Acorazado ", ""], ["Crucero ", ""], ["Almirante ", "Alm. "], ["Flotilla del ", ""],
	["Brigada Blindada ", ""], ["Blindados ", ""], ["Cazas ", ""], ["División ", "Div. "], ["Columna de ", "Col. "],
]
const TERRAIN_COLORS := {
	"SEA": Color("#2d5a70"), "PLAIN": Color("#bba679"), "MOUNTAIN": Color("#7a6550"), "NEUTRAL": Color("#5b5d5a"),
}
const FACTION_FRAMES := {REPUBLIC: Color("#d8485f"), NATIONALIST: Color("#f0c419")}
const FILLS := {
	REPUBLIC: {"REGULAR": Color("#2f6b3f"), "BI": Color("#86a94a"), "USSR": Color("#5b8a36")},
	NATIONALIST: {"REGULAR": Color("#8d979f"), "AFRICA": Color("#8a5a33"), "CTV": Color("#3f6fb5"),
		"CONDOR": Color("#c4572e"), "PORTUGAL": Color("#4f86b0")},
}
const RECRUIT_KINDS := ["FORT"]
const SIDE_NAMES := {REPUBLIC: "Republicano", NATIONALIST: "Nacional"}
const SIDE_ADJECTIVES := {REPUBLIC: "republicanos", NATIONALIST: "nacionales"}

static var start_mode := "GAME"
static var start_tutorial := "CAMPAIGN"
static var start_challenge := 0
static var start_side := 0
static var start_difficulty := 1
static var layers := {"LAND": true, "AIR": true, "NAVAL": true, "RANGES": false}

var rules := Rules.new()
var opponent := Opponent.new()
var player := REPUBLIC
var cpu_side := NATIONALIST
var random := RandomNumberGenerator.new()
var selected := -1
var reachable: Dictionary[Vector2i, int] = {}
var strategic: Dictionary[Vector2i, int] = {}
var landing: Array[Vector2i] = []
var airlift_cells: Array[Vector2i] = []
var air_cells: Array[Vector2i] = []
var special_mode := ""
var special_index := -1
var special_cells: Dictionary[Vector2i, String] = {}
var targets: Array[Vector2i] = []
var target_previews: Dictionary[Vector2i, Dictionary] = {}
var round_number := 1
var phase := "CPU"
var message := ""
var calendar: Array = []
var map_data: Dictionary
var scenario_data: Dictionary
var province_data: Array = []
var road_data: Array = []
var view_zoom := 1.0
var fit_zoom := 1.0
var view_offset := Vector2.ZERO
var pointer_down := false
var dragging := false
var press_position := Vector2.ZERO
var touches: Dictionary[int, Vector2] = {}
var pinch_distance := 0.0
var generation := 0
var tutorial = null
var tutorial_events: Dictionary = {}
var tutorial_panel: PanelContainer
var tutorial_progress: Label
var tutorial_title: Label
var tutorial_text: RichTextLabel
var tutorial_next: Button
var tutorial_play: Button
var tutorial_shown := -1
var tutorial_hint: Button
var tutorial_retry: Button
var tutorial_last_text := ""
var pulse_time := 0.0
var canvas: CanvasItem = self
var moving_unit := -1
var moving_point := Vector2.ZERO
var flying := false
var hover_cell := Vector2i(-9999, -9999)
var trails: Array[Dictionary] = []
var speed := 1.0
var dice_focus := Vector2.ZERO
var legend_dialog: AcceptDialog
var reinforcement_dialog: AcceptDialog
var save_button: Button
var points_button: Button
var points_dialog: AcceptDialog
var points_text: RichTextLabel
var arrival_marks: Dictionary[Vector2i, String] = {}
var enemy_arrivals: Array[int] = []
var arrival_cells: Dictionary[int, Vector2i] = {}
var legend_view: Control
var dice_face := 0
var dice_value := 0
var thrown_face := 1
var dice_rolling := false
var dice_title := ""
var dice_result := ""
var dice_column := 0
var dice_kind := "CRT"
var special_label_rects: Dictionary[Vector2i, Rect2] = {}
var dice_serial := 0


func _ready() -> void:
	Lang.ensure()
	calendar = JSON.parse_string(FileAccess.get_file_as_string(CALENDAR))
	map_data = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	scenario_data = JSON.parse_string(FileAccess.get_file_as_string(SCENARIO))
	province_data = JSON.parse_string(FileAccess.get_file_as_string(PROVINCES)).provinces
	road_data = JSON.parse_string(FileAccess.get_file_as_string(ROADS)).roads
	for level in [tr("Fácil"), tr("Normal"), tr("Difícil")]:
		$Difficulty.add_item(level)
	$Difficulty.select(start_difficulty)
	for side in [tr("Juegas: República"), tr("Juegas: Nacional")]:
		$Side.add_item(side)
	$Side.select(start_side)
	$Side.item_selected.connect(func(_index): _restart())
	for label in [tr("Fortificación · 3 PP")]:
		$RecruitKind.add_item(label)
	$EndTurn.pressed.connect(_advance)
	$Action.pressed.connect(_action)
	$Restart.text = tr("Menú")
	$Legend.text = tr("Fichas")
	$Calendar.text = tr("Calendario")
	$Fit.text = tr("Encuadrar")
	$ZoomIn.tooltip_text = tr("Ampliar")
	$ZoomOut.tooltip_text = tr("Reducir")
	$CalendarDialog.title = tr("Calendario de campaña")
	$CalendarDialog.ok_button_text = tr("Cerrar")
	$Restart.pressed.connect(_to_menu)
	reinforcement_dialog = AcceptDialog.new()
	reinforcement_dialog.title = tr("Refuerzos")
	reinforcement_dialog.ok_button_text = tr("Entendido")
	add_child(reinforcement_dialog)
	save_button = Button.new()
	save_button.text = tr("Guardar")
	save_button.tooltip_text = tr("Guarda la partida para continuarla desde el menú. También se guarda sola al empezar cada turno tuyo.")
	save_button.anchor_left = 1.0
	save_button.anchor_right = 1.0
	save_button.offset_left = -922.0
	save_button.offset_top = 14.0
	save_button.offset_right = -834.0
	save_button.offset_bottom = 54.0
	save_button.visible = start_mode in ["GAME", "LOAD"]
	save_button.pressed.connect(func(): save_game(false))
	add_child(save_button)
	var quit_button := Button.new()
	quit_button.name = "Quit"
	quit_button.text = tr("Salir")
	quit_button.tooltip_text = tr("Guarda la partida (si es posible) y cierra el juego.")
	quit_button.anchor_left = 1.0
	quit_button.anchor_right = 1.0
	quit_button.offset_left = -826.0
	quit_button.offset_top = 14.0
	quit_button.offset_right = -742.0
	quit_button.offset_bottom = 54.0
	quit_button.pressed.connect(_quit_game)
	add_child(quit_button)
	_build_points_help()
	if start_mode in ["TUTORIAL", "CHALLENGE"]:
		$Side.visible = false
		$Difficulty.visible = false
		_build_tutorial_panel()
	$Calendar.pressed.connect(_show_calendar)
	$Legend.pressed.connect(func(): legend_dialog.popup_centered(Vector2i(840, 720)))
	_build_legend()
	_build_layer_panel()
	$Fit.pressed.connect(fit_view)
	$ZoomIn.pressed.connect(func(): zoom_at(map_area().get_center(), 1.5))
	$ZoomOut.pressed.connect(func(): zoom_at(map_area().get_center(), 1.0 / 1.5))
	resized.connect(fit_view)
	_restart()


func _restart() -> void:
	generation += 1
	if start_mode in ["TUTORIAL", "CHALLENGE"]:
		_start_tutorial()
		return
	arrival_marks.clear()
	enemy_arrivals.clear()
	if start_mode == "LOAD":
		start_mode = "GAME"
		if load_game():
			return
	player = REPUBLIC if $Side.selected == 0 else NATIONALIST
	cpu_side = NATIONALIST if player == REPUBLIC else REPUBLIC
	opponent.faction = cpu_side
	rules.load_scenario(map_data, scenario_data, province_data, road_data)
	rules.manual_faction = player
	round_number = 1
	_start_recorder()
	fit_view()
	if cpu_side == NATIONALIST:
		await _cpu_turn()
	else:
		_start_player()


func world_size() -> Vector2:
	var width := sqrt(3.0) * WORLD_RADIUS
	return Vector2(width * (rules.dimensions.x + 0.5), 1.5 * WORLD_RADIUS * (rules.dimensions.y - 1) + 2 * WORLD_RADIUS)


func map_area() -> Rect2:
	return Rect2(0, TOP_BAR, size.x, maxf(1.0, size.y - TOP_BAR - BOTTOM_BAR))


func fit_view() -> void:
	if rules.tiles.is_empty():
		return
	var area := map_area()
	var world := world_size()
	fit_zoom = minf(area.size.x / world.x, area.size.y / world.y)
	view_zoom = fit_zoom
	view_offset = area.position + (area.size - world * view_zoom) / 2.0
	queue_redraw()


func zoom_at(anchor: Vector2, factor: float) -> void:
	var new_zoom := clampf(view_zoom * factor, fit_zoom * 0.8, MAX_ZOOM)
	view_offset = anchor - (anchor - view_offset) * (new_zoom / view_zoom)
	view_zoom = new_zoom
	clamp_view()


func clamp_view() -> void:
	var area := map_area()
	var world := world_size() * view_zoom
	var margin := 120.0
	view_offset.x = clampf(view_offset.x, area.end.x - world.x - margin, area.position.x + margin) \
		if world.x + 2 * margin > area.size.x else area.position.x + (area.size.x - world.x) / 2.0
	view_offset.y = clampf(view_offset.y, area.end.y - world.y - margin, area.position.y + margin) \
		if world.y + 2 * margin > area.size.y else area.position.y + (area.size.y - world.y) / 2.0
	queue_redraw()


func world_center(cell: Vector2i) -> Vector2:
	var width := sqrt(3.0) * WORLD_RADIUS
	return Vector2(width * (cell.x + cell.y / 2.0) + width / 2.0, 1.5 * WORLD_RADIUS * cell.y + WORLD_RADIUS)


func screen_center(cell: Vector2i) -> Vector2:
	return view_offset + world_center(cell) * view_zoom


func cell_at(point: Vector2) -> Vector2i:
	var world := (point - view_offset) / view_zoom
	var row := roundi((world.y - WORLD_RADIUS) / (1.5 * WORLD_RADIUS))
	var best := Vector2i(-999, -999)
	var best_distance := INF
	var width := sqrt(3.0) * WORLD_RADIUS
	for candidate_row in range(row - 1, row + 2):
		var column := roundi((world.x - width / 2.0) / width - 0.5 * (candidate_row % 2))
		for candidate_column in range(column - 1, column + 2):
			var cell := Vector2i(candidate_column - floori(candidate_row / 2.0), candidate_row)
			if not rules.tiles.has(cell):
				continue
			var gap := world.distance_to(world_center(cell))
			if gap < best_distance:
				best_distance = gap
				best = cell
	return best if best_distance <= WORLD_RADIUS else Vector2i(-999, -999)


func _show_calendar() -> void:
	var sections := PackedStringArray([
		tr("[b]Referencia provisional.[/b] Las fichas listadas en cada bimestre entran en juego. Eventos aplicados: puente aéreo, carreteras (turno 4), Bilbao (−3 PP, turno 6), caída del Norte (+2 PP, turno 8), ruptura al Mediterráneo, soviéticos finales (turno 13), retirada de voluntarios (turno 14) y caída de Cataluña (turno 16)."),
		tr("[b]Eventos ocurridos:[/b] ") + _event_status()
	])
	for index in calendar.size():
		var entry: Dictionary = calendar[index]
		var heading := tr("%d · %s%s") % [index + 1, tr(entry.date), tr("  (actual)") if index + 1 == round_number else ""]
		var details := tr("[b]%s[/b]\nNacional: %s\nRepública: %s") % [heading, tr(entry.nationalist), tr(entry.republican)]
		if entry.has("event"):
			details += tr("\nEvento: ") + tr(entry.event)
		var arrivals := PackedStringArray()
		for unit in rules.units:
			if int(unit.get("entry_turn", 0)) == index + 1:
				arrivals.append(tr("%s (%s)") % [unit.name, counter_label(unit)])
		if not arrivals.is_empty():
			details += tr("\nEn juego: ") + ", ".join(arrivals)
		sections.append(details)
	$CalendarDialog/Schedule.text = "\n\n".join(sections)
	$CalendarDialog.popup_centered(Vector2i(720, 520))
	$CalendarDialog/Schedule.scroll_to_line(0)


func _build_legend() -> void:
	legend_dialog = AcceptDialog.new()
	legend_dialog.title = tr("Cómo leer las fichas")
	legend_dialog.ok_button_text = tr("Cerrar")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(790, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	legend_dialog.add_child(scroll)
	legend_view = Control.new()
	legend_view.custom_minimum_size = Vector2(780, 1060)
	legend_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend_view.draw.connect(_draw_legend)
	scroll.add_child(legend_view)
	add_child(legend_dialog)


func _build_points_help() -> void:
	points_button = Button.new()
	points_button.text = tr("PP ?")
	points_button.tooltip_text = tr("Cómo se ganan y se gastan los puntos de producción (PP)")
	points_button.anchor_left = 1.0
	points_button.anchor_right = 1.0
	points_button.offset_left = -166.0
	points_button.offset_top = 84.0
	points_button.offset_right = -94.0
	points_button.offset_bottom = 148.0
	points_button.pressed.connect(_show_points_help)
	add_child(points_button)
	points_dialog = AcceptDialog.new()
	points_dialog.title = tr("Puntos de producción (PP)")
	points_dialog.ok_button_text = tr("Cerrar")
	points_text = RichTextLabel.new()
	points_text.bbcode_enabled = true
	points_text.custom_minimum_size = Vector2(660, 520)
	points_dialog.add_child(points_text)
	add_child(points_dialog)


func _show_points_help() -> void:
	var lines := PackedStringArray()
	lines.append("[b]%s[/b]" % tr("Tu situación"))
	lines.append(tr("Tienes %d PP. Al empezar este turno cobraste %d PP.") % [rules.points.get(player, 0), rules.last_income.get(player, 0)])
	lines.append(tr("Fortificaciones: te quedan %d de %d.") % [maxi(0, Rules.FORT_LIMIT - rules.forts_built.get(player, 0)), Rules.FORT_LIMIT])
	if round_number < 2:
		lines.append("[color=#f0c419]%s[/color]" % tr("En el turno 1 no se pueden gastar PP: se guardan para el turno siguiente."))
	lines.append("")
	lines.append("[b]%s[/b]" % tr("Cómo se ganan"))
	lines.append(tr("Al empezar tu turno cobras la producción de cada ciudad que ya era tuya al empezar el turno y que tiene suministro; pasa el ratón por una ciudad para ver cuántos PP da. Lo que no gastes se guarda para más adelante."))
	lines.append(tr("Desde el turno 6, si Bilbao ha caído, la República cobra 3 PP menos. Desde el turno 8, si los nacionales tienen Bilbao, Santander y Gijón, cobran 2 PP más."))
	lines.append("")
	lines.append("[b]%s[/b]" % tr("Cómo se gastan"))
	lines.append(tr("Solo en la fase de Refuerzos y desde el turno 2. Elige una opción en el desplegable que aparece junto al botón de avanzar y toca una ciudad (o la casilla a fortificar)."))
	lines.append(tr("• Fortificación: 3 PP, en una casilla con una ficha tuya. Baja una columna a quien la ataque. Como mucho 2 por bando en toda la partida."))
	lines.append(tr("• Los PP no se gastan en reclutar ni reconstruir: las tropas nuevas llegan solo por el calendario de refuerzos."))
	lines.append("")
	lines.append("[b]%s[/b]" % tr("Dónde se construyen"))
	lines.append(tr("En cualquier casilla con una ficha de tierra tuya, al principio de la fase de Refuerzos. La fortificación queda en esa casilla."))
	lines.append(tr("Los refuerzos históricos del calendario llegan gratis en su turno: no cuestan PP."))
	points_text.text = "\n".join(lines)
	points_dialog.popup_centered(Vector2i(700, 600))


func _draw_legend() -> void:
	var font := ThemeDB.fallback_font
	var samples := [
		[{"category": "LAND", "type": "ARMY", "faction": NATIONALIST, "sub": "AFRICA", "name": Lang.unit_name("Ejército de África I"), "source_name": "Ejército de África I",
			"combat_strength": 4, "movement_allowance": 4, "air_surface": 1}, tr("Ejército (cuadro con aspa)"), [
			tr("Arriba: nombre de la unidad."),
			tr("Primer número (4): fuerza de combate. Segundo (4): movimiento (montaña cuesta 2)."),
			tr("Rallitas a la derecha: factor aire-superficie (1 en infantería; 2 en blindados; 4 en antiaéreas)."),
			tr("Blindados: cuadro con un óvalo. Mismas reglas que los ejércitos.")]],
		[{"category": "LAND", "type": "GARRISON", "faction": REPUBLIC, "sub": "REGULAR", "name": Lang.unit_name("Guarnición de Oviedo"), "source_name": "Guarnición de Oviedo",
			"combat_strength": 2, "movement_allowance": 3, "supplied": false}, tr("Guarnición (cuadro con punto)"), [
			tr("2-3: fuerza 2 y movimiento 3."),
			tr("No entra en montaña ni hace marcha estratégica."),
			tr("Esquina naranja «½»: sin suministro; combate con la mitad de su fuerza. Esquina roja «−»: herida por un bombardeo; fuerza a la mitad hasta el final de su turno.")]],
		[{"category": "AIR", "type": "AIR", "faction": REPUBLIC, "sub": "USSR", "name": Lang.unit_name("Cazas Chatos"), "source_name": "Cazas Chatos",
			"combat_strength": 3, "range": 7, "reserve": true, "air_role": "FIGHTER", "air_surface": 2}, tr("Aviación (avión de fondo)"), [
			tr("Caza (2-6, 2 rallitas): +1 en duelo aéreo; a superficie solo acierta con 4 o 5."),
			tr("Caza-bombardero (3-6, 3 rallitas, «FB»): polivalente, sin bonus."),
			tr("Bombardero (2-4, 4 rallitas): ataca tierra, barcos y puentes; no ataca aviones."),
			tr("Izquierda: fuerza. Derecha: alcance desde su base."),
			tr("«R»: en reserva; no apoya tus ataques, pero sí defiende.")]],
		[{"category": "NAVAL", "type": "NAVAL", "faction": NATIONALIST, "sub": "REGULAR", "name": Lang.unit_name("Crucero Canarias"), "source_name": "Crucero Canarias",
			"combat_strength": 3, "movement_allowance": 4, "cargo": [0], "air_surface": 3}, tr("Flota (barco de perfil)"), [
			tr("Acorazado 4-3 (4 rallitas): buque insignia; crucero 3-4 (3); destructor 2-4 (2); submarino 2-4 (2); transporte 1-3 (1)."),
			tr("Primer número: fuerza de combate. Segundo: hexágonos que puede navegar por turno."),
			tr("Destructor: +1 contra submarinos y único barco que puede atacarlos."),
			tr("Submarino: solo lo atacan destructores o aviones; hunde transportes y, contra cruceros o acorazados, lanza torpedos."),
			tr("Rallitas: factor aire-superficie (4 el acorazado, 3 el crucero, 2 el destructor)."),
			tr("Cada barco usa su propio factor de movimiento; «+1»: tropas embarcadas (máx. 2).")]],
		[{"category": "LAND", "type": "ANTIAIR", "faction": REPUBLIC, "sub": "REGULAR", "name": Lang.unit_name("Artillería antiaérea"), "source_name": "Artillería antiaérea",
			"combat_strength": 2, "movement_allowance": 2, "air_surface": 4}, tr("Antiaérea (A)"), [
			tr("Antiaérea: solo dispara a aviones enemigos en su alcance (dado 2/4/5)."),
			tr("No ataca tierra ni puentes; tiene 4 rallitas (factor aire-superficie)."),
			tr("Artillería y acorazados/cruceros: bombardean a 2 hexágonos (aciertan con 2, 4 o 5)."),
			tr("Azul claro: ejército portugués, neutral hasta que la República entre en Portugal.")]],
		[{"category": "LAND", "type": "ENGINEER", "faction": REPUBLIC, "sub": "REGULAR", "name": Lang.unit_name("Zapadores de Madrid"), "source_name": "Zapadores de Madrid",
			"combat_strength": 1, "movement_allowance": 2, "air_surface": 0}, tr("Ingenieros (puente) y transportes"), [
			tr("Ingenieros: botón Puentes en movimiento; vuelan o tienden un puente junto a ellos. 0 rallitas."),
			tr("«T»: transporte. Solo los barcos de transporte llevan tropas; los aviones de transporte, una tropa entre aeródromos.")]],
	]
	canvas = legend_view
	var body_width := 600.0
	var cursor := 8.0
	for row in samples.size():
		var top := cursor
		var unit: Dictionary = samples[row][0]
		_draw_counter(font, unit, Rect2(16, top, 116, 100), 56)
		legend_view.draw_string(font, Vector2(156, top + 20), samples[row][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
		var body_top := top + 42.0
		for line in samples[row][2].size():
			var text: String = samples[row][2][line]
			legend_view.draw_multiline_string(font, Vector2(156, body_top), text,
				HORIZONTAL_ALIGNMENT_LEFT, body_width, 14, -1, Color(INK, 0.82))
			var wrapped := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, body_width, 14)
			body_top += wrapped.y + 4.0
		cursor = maxf(top + 100.0, body_top) + 18.0
	canvas = self
	var top := cursor + 6.0
	legend_view.draw_string(font, Vector2(16, top + 14), tr("Colores y marcas"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	var swatches := [
		[REPUBLIC, "REGULAR", tr("Ejército Popular")], [REPUBLIC, "BI", tr("Brigadas Int.")], [REPUBLIC, "USSR", tr("Soviéticos")],
		[NATIONALIST, "REGULAR", tr("Ejército Nacional")], [NATIONALIST, "AFRICA", tr("África")], [NATIONALIST, "CTV", tr("CTV italiano")],
		[NATIONALIST, "CONDOR", tr("Legión Cóndor")], [NATIONALIST, "PORTUGAL", tr("Portugal")],
	]
	for index in swatches.size():
		var spot := Vector2(16 + (index % 4) * 196, top + 30 + int(index / 4) * 28)
		var swatch := Rect2(spot, Vector2(30, 20))
		legend_view.draw_rect(swatch, FILLS[swatches[index][0]][swatches[index][1]].lightened(0.28))
		legend_view.draw_rect(swatch, FACTION_FRAMES[swatches[index][0]], false, 3.0)
		legend_view.draw_string(font, spot + Vector2(38, 15), swatches[index][2], HORIZONTAL_ALIGNMENT_LEFT, 150, 14, Color(INK, 0.82))
	var notes_top := top + 104.0
	var notes := [
		tr("Borde rojo: República · Borde amarillo: Nacional. El relleno indica el contingente."),
		tr("Círculo negro con número: fichas apiladas en el hexágono (se ve la más fuerte; tócalo para elegir otra)."),
		tr("«+Av» / «+Fl»: aviones o barcos en el mismo hexágono. Amplía el mapa para ver dibujos y nombres."),
		tr("Si una unidad terrestre entra en una ciudad con un avión enemigo, el avión queda destruido en tierra. Un avión no puede cambiar de base a una ciudad con avión enemigo."),
		tr("Avión morado en la esquina: el ejército puede volar con el puente aéreo (Ceuta → Sevilla o Cádiz, turnos 1 y 2)."),
		tr("Rallitas junto al tipo: factor aire-superficie (1 infantería; 2 blindados, cazas y destructores; 3 cruceros; 4 antiaéreas, bombarderos y acorazados)."),
		tr("Barco en el borde de una ciudad, unido con una raya: flota amarrada en ese puerto."),
		tr("Tablón marrón sobre un río: puente. Solo se cruzan los ríos por los puentes; aspa roja: puente volado."),
	]
	var note_width := 750.0
	var note_y := notes_top
	for line in notes.size():
		legend_view.draw_multiline_string(font, Vector2(16, note_y), notes[line],
			HORIZONTAL_ALIGNMENT_LEFT, note_width, 14, -1, Color(INK, 0.82))
		note_y += font.get_multiline_string_size(notes[line], HORIZONTAL_ALIGNMENT_LEFT, note_width, 14).y + 5.0
	var needed := Vector2(780, note_y + 8.0)
	if legend_view.custom_minimum_size != needed:
		legend_view.custom_minimum_size = needed


func _event_status() -> String:
	var names := {"bilbao": tr("Cae Bilbao"), "north": tr("Cae el Frente Norte"), "breakthrough": tr("Ruptura al Mediterráneo"), "catalonia": tr("Cae Cataluña")}
	var parts := PackedStringArray()
	for key in names:
		if rules.flags.has(key):
			parts.append(tr("%s (turno %d)") % [names[key], rules.flags[key]])
	return ", ".join(parts) if not parts.is_empty() else tr("ninguno todavía.")


func _event_text() -> String:
	var events := rules.take_events()
	return "" if events.is_empty() else tr("EVENTO: ") + " ".join(events) + "  ·  "


func _start_player() -> void:
	phase = "REINFORCE"
	rules.reset_movement(player)
	rules.begin_reinforcements(player, round_number)
	var arrivals := arrival_texts(rules.last_arrivals)
	_mark_arrivals(rules.last_arrivals, enemy_arrivals)
	_select(-1)
	if round_number == 1:
		message = tr("Tu turno. Las fortificaciones con PP se abren en el segundo bimestre.")
		if player == NATIONALIST and range(rules.units.size()).any(func(index): return rules.can_airlift(index)):
			message += tr(" Puente aéreo: selecciona un ejército en Ceuta y toca Sevilla o Cádiz.")
	elif arrivals.is_empty():
		message = tr("Puedes fortificar una casilla con una ficha tuya (3 PP).")
	else:
		message = tr("Llegan: ") + ", ".join(arrivals)
	if round_number == Rules.ROAD_TURN:
		message += tr("  ·  Carreteras abiertas: +2 PM siguiendo carretera y marcha estratégica de 10 por territorio propio.")
	message = _event_text() + message
	var isolated := rules.isolated_count(player)
	if isolated > 0:
		message += tr("  ·  1 unidad sin suministro (fuerza a la mitad).") if isolated == 1 \
			else tr("  ·  %d unidades sin suministro (fuerza a la mitad).") % isolated
	$EndTurn.text = tr("Ir a movimiento")
	_set_busy(false)
	queue_redraw()
	if tutorial == null:
		_report_arrivals(rules.last_arrivals.duplicate(), enemy_arrivals.duplicate())
		save_game(true)


func arrival_texts(indices: Array) -> PackedStringArray:
	var lines := PackedStringArray()
	for index in indices:
		var unit: Dictionary = rules.units[index]
		if not unit.alive:
			continue
		var origin: Vector2i = arrival_cells.get(index, unit.position)
		var line: String = tr("%s (%s) en %s") % [unit.name, counter_label(unit), place_name(origin)]
		if origin != unit.position:
			line += tr(" · ahora %s") % place_name(unit.position)
		lines.append(line)
	return lines


func _mark_arrivals(own: Array, enemy: Array) -> void:
	arrival_marks.clear()
	for index in own + enemy:
		var unit: Dictionary = rules.units[index]
		if unit.alive and unit.get("embarked_on", -1) < 0:
			arrival_marks[unit.position] = unit.faction


func _report_arrivals(own: Array, enemy: Array) -> void:
	var mine := arrival_texts(own)
	var theirs := arrival_texts(enemy)
	if mine.is_empty() and theirs.is_empty():
		return
	var lines := PackedStringArray([tr("Turno %d") % round_number])
	if not mine.is_empty():
		lines.append("")
		lines.append(tr("Tus refuerzos:"))
		for line in mine:
			lines.append("  • " + line)
	if not theirs.is_empty():
		lines.append("")
		lines.append(tr("El enemigo ha recibido:"))
		for line in theirs:
			lines.append("  • " + line)
	lines.append("")
	lines.append(tr("Están marcados en el mapa con un anillo y la palabra «Refuerzo» durante este turno."))
	reinforcement_dialog.dialog_text = "\n".join(lines)
	reinforcement_dialog.popup_centered(Vector2i(560, 0))


func save_game(silent: bool) -> bool:
	if tutorial != null or phase not in ["REINFORCE", "MOVE", "COMBAT"] or dice_rolling or moving_unit >= 0:
		if not silent:
			message = tr("Solo se puede guardar durante tu turno.")
			queue_redraw()
		return false
	var data := {"version": 1, "rules": rules.save_state(), "round": round_number, "player": player,
		"difficulty": $Difficulty.selected, "phase": phase, "message": message, "enemy_arrivals": enemy_arrivals, "arrival_cells": arrival_cells,
		"date": Time.get_datetime_string_from_system(false, true)}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		if not silent:
			message = tr("No se ha podido guardar la partida.")
			queue_redraw()
		return false
	file.store_string(var_to_str(data))
	file.close()
	if not silent:
		message = tr("Partida guardada (turno %d). Podrás continuarla desde el menú.") % round_number
		queue_redraw()
	return true


static func saved_summary() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var data: Variant = str_to_var(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary or not data.has("rules"):
		return {}
	return {"round": data.round, "player": data.player, "date": data.get("date", "")}


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var data: Variant = str_to_var(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary or not data.has("rules"):
		return false
	player = data.player
	cpu_side = NATIONALIST if player == REPUBLIC else REPUBLIC
	opponent.faction = cpu_side
	$Side.select(0 if player == REPUBLIC else 1)
	$Difficulty.select(int(data.difficulty))
	rules.load_scenario(map_data, scenario_data, province_data, road_data)
	rules.load_state(data.rules)
	rules.manual_faction = player
	round_number = int(data.round)
	phase = data.phase
	enemy_arrivals.assign(data.get("enemy_arrivals", []))
	arrival_cells.clear()
	arrival_cells.merge(data.get("arrival_cells", {}))
	_mark_arrivals(rules.last_arrivals, enemy_arrivals)
	$EndTurn.text = {"REINFORCE": tr("Ir a movimiento"), "MOVE": tr("Ir a combate"), "COMBAT": tr("Terminar turno")}.get(phase, tr("Ir a movimiento"))
	message = tr("Partida cargada: turno %d. ") % round_number + str(data.get("message", ""))
	fit_view()
	_select(-1)
	_set_busy(false)
	queue_redraw()
	return true


func _set_busy(busy: bool) -> void:
	$Difficulty.disabled = busy
	if save_button != null:
		save_button.disabled = busy
	$Side.disabled = busy
	$Restart.disabled = busy
	$EndTurn.disabled = busy or (tutorial != null and not tutorial.allows_end_turn())
	$RecruitKind.visible = phase == "REINFORCE" and round_number > 1
	_update_action(busy)


func _update_action(busy := false) -> void:
	$Action.visible = false
	if busy or selected < 0 or rules.units[selected].faction != player:
		return
	if phase == "MOVE" and rules.embark_fleet(selected) >= 0:
		$Action.text = tr("Embarcar")
		$Action.visible = true
	elif phase == "MOVE" and rules.is_engineer(selected) and not rules.engineer_targets(selected).is_empty():
		$Action.text = tr("Mover") if special_mode == "ENGINEER" else tr("Puentes")
		$Action.visible = true
	elif phase == "COMBAT" and (rules.is_land(selected) or rules.is_naval(selected)) \
			and rules.can_bombard(selected) and not rules.bombard_targets(selected).is_empty():
		$Action.text = tr("Atacar") if special_mode == "BOMBARD" else tr("Bombardear")
		$Action.visible = true
	elif phase == "COMBAT" and rules.is_air(selected):
		$Action.text = tr("Activar avión") if rules.units[selected].get("reserve", false) else tr("Reservar avión")
		$Action.visible = true


func _action() -> void:
	if selected >= 0 and phase == "MOVE" and rules.is_engineer(selected) and rules.embark_fleet(selected) < 0:
		special_mode = "" if special_mode == "ENGINEER" else "ENGINEER"
		message = tr("Toca un hexágono marcado en naranja al otro lado del río: con puente lo vuelas, sin puente lo construyes. El ingeniero no podrá moverse ni atacar este turno.") \
			if special_mode == "ENGINEER" else tr("Toca un destino para mover a los ingenieros.")
		_select(selected)
		queue_redraw()
		return
	if selected >= 0 and phase == "COMBAT" and not rules.is_air(selected) \
			and rules.can_bombard(selected) and not rules.bombard_targets(selected).is_empty():
		special_mode = "" if special_mode == "BOMBARD" else "BOMBARD"
		message = tr("Toca un objetivo naranja dentro del alcance. Acierta con dado 2, 4 o 5.") \
			if special_mode == "BOMBARD" else tr("Toca un enemigo adyacente para atacar.")
		_select(selected)
		queue_redraw()
		return
	if phase == "COMBAT" and selected >= 0 and rules.is_air(selected):
		var unit: Dictionary = rules.units[selected]
		unit.reserve = not unit.get("reserve", false)
		message = tr("%s %s.") % [unit.name, tr("queda en reserva: no apoyará tus ataques, pero sí defenderá") if unit.reserve else tr("vuelve a apoyar tus ataques")]
		_update_action()
		queue_redraw()
		return
	_embark()


func _embark() -> void:
	var fleet := rules.embark_fleet(selected)
	if fleet >= 0 and rules.embark(selected, fleet):
		_note("embark")
		message = tr("%s embarca en %s. Mueve el barco y toca la costa morada para desembarcar.") % [rules.units[selected].name, rules.units[fleet].name]
		var next := fleet
		for other in rules.land_stack(rules.units[fleet].position):
			if rules.units[other].faction == player and rules.embark_fleet(other) == fleet:
				next = other
				message = tr("%s embarca en %s. Queda sitio: pulsa otra vez Embarcar para subir %s.") % [rules.units[selected].name,
					rules.units[fleet].name, rules.units[other].name]
				break
		_select(next)
	queue_redraw()


func _advance() -> void:
	if phase == "REINFORCE":
		phase = "MOVE"
		trails.clear()
		rules.begin_naval(player)
		message = tr("Toca una ficha propia y después un destino resaltado. Cada barco navega tantos hexágonos como su factor de movimiento (segundo número).")
		if rules.voyage_factor > 1:
			message += tr(" Los destinos amarillos son de travesía (×%d, sin entrar en ZOC naval): ese barco ya no combate y solo desembarca en un puerto propio.") % rules.voyage_factor
		$EndTurn.text = tr("Ir a combate")
	elif phase == "MOVE":
		phase = "COMBAT"
		_select(-1)
		message = tr("Toca una ficha propia y luego un enemigo adyacente marcado en rojo. Cada objetivo muestra la proporción y el apoyo aéreo (tuyo vs. del enemigo).")
		$EndTurn.text = tr("Terminar turno")
	elif phase == "COMBAT":
		rules.pending_advance.clear()
		rules.end_turn(player)
		if _check_result(player == REPUBLIC and round_number >= calendar.size()):
			return
		if player == REPUBLIC and tutorial == null:
			round_number += 1
		if tutorial != null and not tutorial.uses_ai():
			_tutorial_cpu_turn()
		else:
			_cpu_turn()
		return
	_set_busy(false)
	queue_redraw()


func _animate_flight(index: int, origin: Vector2i, destination: Vector2i) -> void:
	var start := world_center(origin)
	var finish := world_center(destination)
	var duration := 0.9
	var elapsed := 0.0
	moving_unit = index
	flying = true
	while elapsed < duration:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		var progress := minf(1.0, elapsed / duration)
		moving_point = start.lerp(finish, progress) + Vector2(0, -sin(progress * PI) * start.distance_to(finish) * 0.15)
		queue_redraw()
	flying = false
	moving_unit = -1
	queue_redraw()


func _pause(seconds: float, token: int) -> bool:
	await get_tree().create_timer(seconds).timeout
	return token == generation


func _replay_moves(token: int) -> bool:
	var entries := rules.move_log.duplicate()
	rules.move_log.clear()
	for entry in entries:
		var route: Array[Vector2i] = entry.route
		var unit: Dictionary = rules.units[entry.unit]
		trails.append({"route": route, "faction": unit.faction, "attack": false, "label": ""})
		if not unit.alive:
			continue
		_show_cells([route[0], route[-1]])
		moving_unit = entry.unit
		for step in range(1, route.size()):
			var start := world_center(route[step - 1])
			var finish := world_center(route[step])
			var duration := 0.24 / speed
			var elapsed := 0.0
			while elapsed < duration:
				await get_tree().process_frame
				if token != generation:
					moving_unit = -1
					return false
				elapsed += get_process_delta_time()
				moving_point = start.lerp(finish, minf(1.0, elapsed / duration))
				queue_redraw()
		moving_unit = -1
		queue_redraw()
		if not await _pause(0.2 / speed, token):
			return false
	return true


func _show_attack(origin: Vector2i, target: Vector2i, token: int) -> bool:
	var route: Array[Vector2i] = [origin, target]
	trails.append({"route": route, "faction": cpu_side, "attack": true, "label": ""})
	_show_cells([origin, target])
	queue_redraw()
	return await _pause(0.6 / speed, token)


func _label_last_attack(result: String) -> void:
	if not trails.is_empty() and trails[-1].attack:
		trails[-1].label = result


func _show_cells(cells: Array) -> void:
	dice_focus = screen_center(cells[-1])
	if view_zoom <= fit_zoom * 1.05:
		return
	var area := map_area().grow(-40)
	for cell in cells:
		if not area.has_point(screen_center(cell)):
			var middle := (world_center(cells[0]) + world_center(cells[-1])) / 2.0
			view_offset = map_area().get_center() - middle * view_zoom
			clamp_view()
			dice_focus = screen_center(cells[-1])
			return


func _throw(forced := 0) -> int:
	if forced == 0 and tutorial != null:
		forced = tutorial.forced_roll()
	if forced > 0:
		thrown_face = clampi(forced, Rules.DIE_MIN, Rules.DIE_MAX)
		return thrown_face
	thrown_face = Rules.DIE_FACES[random.randi_range(0, Rules.DIE_FACES.size() - 1)]
	return thrown_face


func _roll_dice(roll: int, title: String, kind := "CRT") -> bool:
	var token := generation
	var face := thrown_face
	dice_serial += 1
	dice_title = title
	dice_kind = kind
	dice_result = ""
	dice_rolling = true
	var was_busy: bool = $EndTurn.disabled
	_set_busy(true)
	for step in 12:
		dice_face = Rules.DIE_FACES[randi_range(0, Rules.DIE_FACES.size() - 1)]
		queue_redraw()
		await get_tree().create_timer(0.04 + step * 0.012).timeout
		if token != generation:
			dice_rolling = false
			return false
	dice_face = face
	dice_value = roll
	dice_rolling = false
	_set_busy(was_busy)
	queue_redraw()
	return true


func _show_dice_result(result: String) -> void:
	dice_result = result
	dice_column = rules.last_column
	_hide_dice_later()


func _show_bombard_result(outcome: String) -> void:
	dice_result = outcome
	_hide_dice_later()


func _hide_dice_later() -> void:
	queue_redraw()
	var serial := dice_serial
	await get_tree().create_timer(4.0).timeout
	if serial == dice_serial:
		dice_face = 0
		queue_redraw()


func _cpu_turn() -> void:
	var token := generation
	phase = "CPU"
	_select(-1)
	_set_busy(true)
	trails.clear()
	rules.move_log.clear()
	message = tr("El bando %s está jugando…") % tr(SIDE_NAMES[cpu_side])
	arrival_marks.clear()
	var arrived: Array[int] = []
	queue_redraw()
	if not await _pause(0.2, token):
		return
	var level: int = $Difficulty.selected if tutorial == null else tutorial.ai_level()
	rules.reset_movement(cpu_side)
	rules.begin_reinforcements(cpu_side, round_number)
	arrived.append_array(rules.last_arrivals)
	arrival_cells.clear()
	var events := _event_text()
	if not events.is_empty():
		message = events
		queue_redraw()
		if not await _pause(2.0, token):
			return
	var recruited := opponent.recruit(rules)
	arrived.append_array(rules.last_arrivals.filter(func(index): return index not in arrived))
	for index in arrived:
		arrival_cells[index] = rules.units[index].position
	var isolated := rules.isolated_count(cpu_side)
	var arrivals := arrival_texts(arrived)
	for text in recruited:
		if text.begins_with(tr("fortificación en ")):
			arrivals.append(text)
	if not arrivals.is_empty() or isolated > 0:
		message = tr("Refuerzos %s: ") % tr(SIDE_ADJECTIVES[cpu_side]) + (", ".join(arrivals) if not arrivals.is_empty() else tr("ninguno"))
		if isolated > 0:
			message += tr("  ·  1 unidad sin suministro.") if isolated == 1 else tr("  ·  %d unidades sin suministro.") % isolated
		queue_redraw()
		if not await _pause(1.2 / speed, token):
			return
	for order in opponent.plan_airlift(rules):
		var roll := _throw()
		var outcome := rules.airlift(order[0], order[1], roll)
		var texts := {"LANDED": tr("aterriza en %s"), "ABORTED": tr("aborta el vuelo hacia %s"), "DESTROYED": tr("es derribado rumbo a %s")}
		if texts.has(outcome):
			message = tr("Puente aéreo: %s %s.") % [rules.units[order[0]].name, texts[outcome] % rules.cities[order[1]].name]
			message += _overrun_text()
			queue_redraw()
			if not await _replay_moves(token) or not await _pause(0.5 / speed, token):
				return
	for order in opponent.plan_air_transport(rules):
		if rules.air_transport(order[0], order[1]):
			message = tr("Transporte aéreo: %s vuela a %s.") % [rules.units[order[0]].name, rules.cities[order[1]].name]
			queue_redraw()
			if not await _pause(0.8 / speed, token):
				return
	rules.begin_naval(cpu_side)
	var naval_log := opponent.naval_turn(rules, level, random)
	opponent.rebase_air(rules, level)
	if not naval_log.is_empty():
		message = tr("Flota %s: ") % tr(SIDE_ADJECTIVES[cpu_side]) + "; ".join(naval_log) + "."
		queue_redraw()
	if not await _replay_moves(token):
		return
	if not naval_log.is_empty():
		if not await _pause(0.7 / speed, token):
			return
	for index in rules.units.size():
		var unit: Dictionary = rules.units[index]
		if not unit.alive or unit.faction != cpu_side or not rules.is_land(index):
			continue
		var destination := opponent.choose_move(rules, index, level, random)
		if destination != unit.position and (rules.move(index, destination) or rules.strategic_move(index, destination)):
			message = tr("Movimiento %s: %s.") % [tr(SIDE_ADJECTIVES[cpu_side]), unit.name] + _overrun_text()
			if not await _replay_moves(token):
				return
	for order in opponent.engineer_orders(rules):
		var built := rules.use_engineer(order[0], order[1])
		if built == "BLOW":
			message = tr("%s vuela el puente junto a %s.") % [rules.units[order[0]].name, place_name(order[1])]
		elif built == "BUILD":
			message = tr("%s tiende un puente hacia %s.") % [rules.units[order[0]].name, place_name(order[1])]
		if not built.is_empty():
			queue_redraw()
			if not await _pause(1.0 / speed, token):
				return
	while true:
		var order := opponent.choose_bombard(rules)
		if order.is_empty():
			break
		var gunner: Dictionary = rules.units[order[0]]
		if not await _show_attack(gunner.position, order[1], token):
			return
		var roll := _throw()
		if not await _roll_dice(roll, tr("Bombardeo %s en %s") % [tr(SIDE_ADJECTIVES[cpu_side]), place_name(order[1])], "BOMBARD"):
			return
		var outcome := rules.bombard(order[0], order[1], roll)
		if outcome.is_empty():
			break
		_show_bombard_result(outcome)
		message = tr("Bombardeo de %s en %s: dado %d · %s") % [gunner.name, place_name(order[1]), roll, bombard_text(outcome)]
		queue_redraw()
		if not await _pause(1.2 / speed, token):
			return
	while true:
		var order := opponent.choose_attack(rules, level, random)
		if order.is_empty():
			break
		if not await _show_attack(order[0], order[1], token):
			return
		var roll := _throw()
		if not await _roll_dice(roll, tr("Ataque %s en %s") % [tr(SIDE_ADJECTIVES[cpu_side]), place_name(order[1])]):
			return
		var result := rules.attack(order[0], order[1], cpu_side, roll)
		if result.is_empty():
			break
		_show_dice_result(result)
		_label_last_attack(result)
		message = tr("Ataque %s en %s: dado %d · %s") % [tr(SIDE_ADJECTIVES[cpu_side]), place_name(order[1]), roll, result]
		if not rules.air_report.is_empty():
			message += tr(" (%s)") % rules.air_report
		message += _overrun_text()
		queue_redraw()
		if not await _pause(1.2 / speed, token):
			return
		if _check_result():
			return
	while true:
		var order := opponent.choose_naval_attack(rules, level, random)
		if order.is_empty():
			break
		if not await _show_attack(order[0], order[1], token):
			return
		var roll := _throw()
		if not await _roll_dice(roll, tr("Combate naval en %s") % place_name(order[1])):
			return
		var result := rules.naval_attack(order[0], order[1], cpu_side, roll)
		if result.is_empty():
			break
		_show_dice_result(result)
		_label_last_attack(result)
		message = tr("Combate naval en %s: dado %d · %s") % [place_name(order[1]), roll, result]
		queue_redraw()
		if not await _pause(1.2 / speed, token):
			return
	while true:
		var order := opponent.choose_assault(rules, level)
		if order.is_empty():
			break
		if not await _show_attack(rules.units[order[0]].position, order[1], token):
			return
		var roll := _throw()
		if not await _roll_dice(roll, tr("Desembarco %s en %s") % [tr(SIDE_ADJECTIVES[cpu_side]), place_name(order[1])]):
			return
		var result := rules.assault(order[0], order[1], roll)
		if result.is_empty():
			break
		_show_dice_result(result)
		_label_last_attack(result)
		message = tr("Desembarco anfibio %s en %s: dado %d · %s") % [tr(SIDE_ADJECTIVES[cpu_side]), place_name(order[1]), roll, result]
		message += _overrun_text()
		queue_redraw()
		if not await _pause(1.2 / speed, token):
			return
	rules.end_turn(cpu_side)
	if _check_result(cpu_side == REPUBLIC and round_number >= calendar.size()):
		return
	if cpu_side == REPUBLIC or tutorial != null:
		round_number += 1
	enemy_arrivals.assign(arrived)
	_start_player()
	if tutorial != null:
		_tutorial_refresh()


func bombard_text(outcome: String) -> String:
	if outcome == "MISS":
		return tr("fallo")
	if outcome == "BRIDGE":
		return tr("puente destruido")
	if outcome.begins_with("SHOT_DOWN:"):
		return tr("%s derribado") % outcome.trim_prefix("SHOT_DOWN:")
	if outcome.begins_with("DUEL_"):
		var code := outcome.trim_prefix("DUEL_")
		return tr("duelo aéreo %s") % code
	if outcome.begins_with("DAMAGED:"):
		return tr("%s desgastado (fuerza a la mitad hasta el final de su turno)") % outcome.trim_prefix("DAMAGED:")
	return tr("%s eliminado") % outcome.trim_prefix("HIT:")


func place_name(cell: Vector2i) -> String:
	if rules.cities.has(cell):
		return rules.cities[cell].name
	var nearest := Vector2i(-999, -999)
	for other in rules.cities:
		if nearest.x == -999 or Rules.distance(other, cell) < Rules.distance(nearest, cell):
			nearest = other
	if nearest.x == -999:
		return tr("(%d, %d)") % [cell.x, cell.y]
	var prefix := tr("aguas de") if rules.tiles.get(cell, "") == "SEA" else tr("cerca de")
	return tr("%s %s") % [prefix, rules.cities[nearest].name]


func _overrun_text() -> String:
	if rules.overrun_aircraft.is_empty():
		return ""
	if rules.overrun_aircraft.size() == 1:
		return " " + tr("El avión enemigo %s queda destruido en tierra al ocupar la base.") % rules.overrun_aircraft[0]
	return " " + tr("Los aviones enemigos %s quedan destruidos en tierra al ocupar la base.") % ", ".join(PackedStringArray(rules.overrun_aircraft))


func _check_result(final_round := false) -> bool:
	if tutorial != null:
		return false
	var republic := rules.land_count(REPUBLIC)
	var nationalist := rules.land_count(NATIONALIST)
	var outcome := ""
	var winner := ""
	if republic == 0 or nationalist == 0:
		outcome = tr("Empate.") if republic == nationalist else (tr("Victoria republicana por aniquilación.") if nationalist == 0 else tr("Victoria nacional por aniquilación."))
		winner = "" if republic == nationalist else (REPUBLIC if nationalist == 0 else NATIONALIST)
	elif republic >= nationalist * 10:
		outcome = tr("Victoria republicana por superioridad 10:1.")
		winner = REPUBLIC
	elif nationalist >= republic * 10:
		outcome = tr("Victoria nacional por superioridad 10:1.")
		winner = NATIONALIST
	elif final_round:
		var republic_points := rules.victory_points(REPUBLIC)
		var nationalist_points := rules.victory_points(NATIONALIST)
		if republic_points == nationalist_points:
			outcome = tr("Empate: %d puntos de victoria por bando.") % republic_points
		elif republic_points > nationalist_points:
			outcome = tr("Victoria republicana por puntos de victoria (%d a %d).") % [republic_points, nationalist_points]
			winner = REPUBLIC
		else:
			outcome = tr("Victoria nacional por puntos de victoria (%d a %d).") % [nationalist_points, republic_points]
			winner = NATIONALIST
	if outcome.is_empty():
		return false
	message = outcome
	phase = "FINISHED"
	_finish_recorder(winner)
	_select(-1)
	_set_busy(false)
	$EndTurn.disabled = true
	queue_redraw()
	return true


func _select(index: int) -> void:
	selected = index
	reachable.clear()
	strategic.clear()
	landing.clear()
	airlift_cells.clear()
	air_cells.clear()
	targets.clear()
	special_cells.clear()
	if selected < 0 or index != special_index:
		special_mode = ""
	special_index = index
	if selected >= 0 and phase == "MOVE":
		if rules.is_air(selected):
			reachable = rules.air_bases(selected)
		elif rules.is_naval(selected):
			reachable = rules.naval_reachable(selected)
			landing = rules.landing_cells(selected)
			if rules.units[selected].faction == player:
				strategic = rules.voyage_reachable(selected)
				for cell in reachable:
					strategic.erase(cell)
		else:
			strategic = rules.strategic_reachable(selected)
			reachable = rules.reachable(selected)
			for cell in reachable:
				strategic.erase(cell)
			if rules.can_airlift(selected) and rules.units[selected].faction == player:
				for city_id in Rules.AIRLIFT_DESTINATIONS:
					if rules.can_end_at(selected, rules.city_cells[city_id]):
						airlift_cells.append(rules.city_cells[city_id])
			if rules.units[selected].faction == player and rules.air_transport_for(selected) >= 0:
				for cell in rules.air_transport_cells(selected):
					if not reachable.has(cell) and cell not in airlift_cells:
						air_cells.append(cell)
		if special_mode == "ENGINEER":
			special_cells = rules.engineer_targets(selected)
			reachable.clear()
			strategic.clear()
			airlift_cells.clear()
			air_cells.clear()
	elif selected >= 0 and phase == "COMBAT":
		targets = rules.attack_targets(selected)
		if rules.units[selected].faction == player and rules.can_bombard(selected) \
				and (special_mode == "BOMBARD" or rules.is_air(selected) or rules.is_naval(selected)):
			special_cells = rules.bombard_targets(selected)
			if special_mode == "BOMBARD":
				targets.clear()
			for cell in targets:
				special_cells.erase(cell)
	target_previews.clear()
	for cell in targets:
		target_previews[cell] = _preview_attack(selected, cell)
	_update_action()


func _preview_attack(index: int, target: Vector2i) -> Dictionary:
	var unit: Dictionary = rules.units[index]
	var faction: String = unit.faction
	var origin: Vector2i = unit.position
	if rules.is_naval(index) and rules.enemy_fleet_at(target, faction):
		var attackers := rules.naval_stack(origin).filter(func(other): return rules.units[other].faction == faction and not rules.units[other].attacked)
		var defenders := rules.naval_stack(target).filter(func(other): return rules.units[other].faction != faction \
			and attackers.any(func(attacker): return rules.naval_pair_allowed(attacker, other)))
		if defenders.is_empty():
			return {}
		var air := rules.air_support(target, faction, rules.units[defenders[0]].faction, false)
		var naval := Vector2i(rules.naval_battle_strength(attackers, defenders) + air.x, rules.naval_battle_strength(defenders, attackers) + air.y)
		if rules.torpedo_only(attackers, defenders):
			return {"torpedo": true, "column": -2, "air": air, "values": naval, "raw": -2}
		var naval_column := rules.odds_column(naval.x, naval.y)
		return {"column": naval_column, "air": air, "values": naval, "raw": naval_column}
	var defenders := rules.land_stack(target)
	var air := rules.air_support(target, faction, rules.units[defenders[0]].faction, false)
	var attackers: Array = rules.fighters(origin)
	var shift := 0
	if rules.is_naval(index):
		attackers = unit.cargo.filter(func(other): return not rules.units[other].attacked)
		shift = Rules.AMPHIBIOUS_SHIFT
	var values: Vector2i = rules.battle_values(attackers, target, faction, air)
	var fleets := Vector2i(rules.strength(rules.supporting_fleets(target, faction, true)),
		rules.strength(rules.supporting_fleets(target, rules.units[defenders[0]].faction, false)))
	return {"column": rules.battle_column(attackers, origin, target, faction, shift, air), "air": air, "values": values,
		"fleets": fleets, "raw": rules.odds_column(values.x, values.y), "modifiers": rules.column_modifiers(origin, target, shift)}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
		else:
			touches.erase(event.index)
		pinch_distance = touches.values()[0].distance_to(touches.values()[1]) if touches.size() == 2 else 0.0
		if touches.size() >= 2:
			dragging = true
	elif event is InputEventScreenDrag:
		touches[event.index] = event.position
		if touches.size() == 2:
			var points := touches.values()
			var distance: float = points[0].distance_to(points[1])
			if pinch_distance > 0:
				zoom_at((points[0] + points[1]) / 2.0, distance / pinch_distance)
			pinch_distance = distance
			dragging = true
	elif event is InputEventMagnifyGesture:
		zoom_at(event.position, event.factor)
	elif event is InputEventPanGesture:
		view_offset -= event.delta * 12.0
		clamp_view()
	elif event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			zoom_at(event.position, 1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15)
		elif event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if event.pressed:
				pointer_down = true
				dragging = event.button_index != MOUSE_BUTTON_LEFT
				press_position = event.position
			else:
				var was_click: bool = pointer_down and not dragging and event.button_index == MOUSE_BUTTON_LEFT
				pointer_down = false
				dragging = false
				if was_click and touches.size() < 2:
					_click(event.position)
	elif event is InputEventMouseMotion and pointer_down and touches.size() < 2:
		if not dragging and event.position.distance_to(press_position) > DRAG_THRESHOLD:
			dragging = true
		if dragging:
			view_offset += event.relative
			clamp_view()
			_set_hover(Vector2i(-9999, -9999))
	elif event is InputEventMouseMotion:
		_set_hover(cell_at(event.position) if map_area().has_point(event.position) else Vector2i(-9999, -9999))
	accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT_SELF:
		_set_hover(Vector2i(-9999, -9999))


func _set_hover(cell: Vector2i) -> void:
	if cell != hover_cell:
		hover_cell = cell
		queue_redraw()


func _draw_hover(font: Font, radius: float) -> void:
	if not rules.tiles.has(hover_cell) or dice_rolling or moving_unit >= 0:
		return
	if not rules.cities.has(hover_cell) and rules.occupants.get(hover_cell, []).is_empty() and not rules.fortifications.has(hover_cell):
		return
	var lines := describe(hover_cell).split("  |  ")
	var font_size := 14
	var line_height := font_size + 6
	var width := 0.0
	for line in lines:
		width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var box_size := Vector2(width + 20, lines.size() * line_height + 12)
	var anchor := screen_center(hover_cell) + Vector2(radius * 1.1, -box_size.y / 2.0)
	if anchor.x + box_size.x > size.x - 8:
		anchor.x = screen_center(hover_cell).x - radius * 1.1 - box_size.x
	var area := map_area()
	anchor.x = clampf(anchor.x, 8, maxf(8, size.x - box_size.x - 8))
	anchor.y = clampf(anchor.y, area.position.y + 4, maxf(area.position.y + 4, area.end.y - box_size.y - 4))
	var box := Rect2(anchor, box_size)
	draw_rect(box, Color(0.04, 0.07, 0.09, 0.92))
	draw_rect(box, Color(INK, 0.45), false, 1.5)
	for line in lines.size():
		var tone := Color("#f0c419") if line == 0 and rules.cities.has(hover_cell) else INK
		draw_string(font, box.position + Vector2(10, 6 + (line + 1) * line_height - 6), lines[line], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tone)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed:
		return
	var center := map_area().get_center()
	match event.keycode:
		KEY_F11, KEY_F:
			_toggle_fullscreen()
		KEY_ENTER when event.alt_pressed:
			_toggle_fullscreen()
		KEY_ESCAPE when DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
			zoom_at(center, 1.25)
		KEY_MINUS, KEY_KP_SUBTRACT:
			zoom_at(center, 1.0 / 1.25)
		KEY_SPACE:
			speed = 4.0 if speed == 1.0 else 1.0
			queue_redraw()
		KEY_0, KEY_KP_0:
			fit_view()
		KEY_LEFT, KEY_A:
			view_offset.x += 80.0
			clamp_view()
		KEY_RIGHT, KEY_D:
			view_offset.x -= 80.0
			clamp_view()
		KEY_UP, KEY_W:
			view_offset.y += 80.0
			clamp_view()
		KEY_DOWN, KEY_S:
			view_offset.y -= 80.0
			clamp_view()
		_:
			return
	get_viewport().set_input_as_handled()


func _toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _click(point: Vector2) -> void:
	if dice_rolling or phase not in ["REINFORCE", "MOVE", "COMBAT"] or not map_area().has_point(point):
		return
	var cell := _special_target_at(point)
	if tutorial != null:
		var hint: String = tutorial.click_hint(cell)
		if not hint.is_empty():
			message = hint
			queue_redraw()
			return
	if not rules.tiles.has(cell):
		_select(-1)
		queue_redraw()
		return
	_click_cell(cell)


func _special_target_at(point: Vector2) -> Vector2i:
	var cell := cell_at(point)
	if special_cells.is_empty() or special_cells.has(cell):
		return cell
	for target in special_label_rects:
		if special_cells.has(target) and special_label_rects[target].has_point(point):
			return target
	if special_mode == "ENGINEER" and selected >= 0:
		var origin := screen_center(rules.units[selected].position)
		for target in special_cells:
			if point.distance_to((origin + screen_center(target)) / 2.0) <= WORLD_RADIUS * view_zoom * 0.45:
				return target
	return cell


func _click_cell(cell: Vector2i) -> void:
	rules.move_log.clear()
	rules.overrun_aircraft.clear()
	if phase == "REINFORCE":
		var kind: String = RECRUIT_KINDS[$RecruitKind.selected]
		if round_number > 1 and kind == "FORT":
			if rules.build_fort(player, cell):
				_note("fort")
				message = tr("Fortificación construida en %s (−1 columna al atacarla).") % place_name(cell)
			else:
				message = tr("No es posible: hace falta una unidad propia en el hexágono, %d PP y no superar %d fortificaciones.") % [Rules.FORT_COST, Rules.FORT_LIMIT]
		else:
			_select_in(cell)
	elif phase == "MOVE" and selected >= 0 and cell in airlift_cells:
		var roll := _throw()
		var origin: Vector2i = rules.units[selected].position
		var outcome := rules.airlift(selected, cell, roll)
		if not outcome.is_empty():
			_note("airlift")
		if outcome == "LANDED":
			_animate_flight(selected, origin, cell)
		var texts := {"LANDED": tr("aterriza en %s"), "ABORTED": tr("aborta el vuelo hacia %s (dado 2)"), "DESTROYED": tr("es derribado rumbo a %s (dado 5)")}
		message = tr("Puente aéreo: %s %s.") % [rules.units[selected].name, texts.get(outcome, tr("no puede volar a %s")) % place_name(cell)]
		message += _overrun_text()
		_select(selected if rules.units[selected].alive else -1)
	elif phase == "MOVE" and selected >= 0 and cell in air_cells:
		var origin: Vector2i = rules.units[selected].position
		if rules.air_transport(selected, cell):
			_note("air_transport")
			_animate_flight(selected, origin, cell)
			message = tr("%s vuela en avión de transporte a %s. Ya no puede moverse este turno.") % [rules.units[selected].name, place_name(cell)]
		_select(selected)
	elif phase == "MOVE" and selected >= 0 and special_cells.has(cell):
		var name: String = rules.units[selected].name
		var done := rules.use_engineer(selected, cell)
		if not done.is_empty():
			_note("engineer")
			message = tr("%s vuela el puente hacia %s: nadie podrá cruzar el río por ahí.") % [name, place_name(cell)] if done == "BLOW" \
				else tr("%s tiende un puente hacia %s.") % [name, place_name(cell)]
		special_mode = ""
		_select(selected)
	elif phase == "COMBAT" and selected >= 0 and special_cells.has(cell) and (rules.pending_advance.is_empty() or cell != rules.pending_advance.target):
		var gunner: Dictionary = rules.units[selected]
		var roll := _throw()
		dice_focus = screen_center(cell)
		if not await _roll_dice(roll, tr("Bombardeo en %s") % place_name(cell), "BOMBARD"):
			return
		var outcome := rules.bombard(selected, cell, roll)
		if not outcome.is_empty():
			_show_bombard_result(outcome)
			_note("bombard")
			message = tr("Bombardeo de %s en %s: dado %d · %s") % [gunner.name, place_name(cell), roll, bombard_text(outcome)]
			if outcome.begins_with("HIT:") and not rules.enemy_at(cell, player):
				message += "  ·  " + tr("%s queda vacía, pero el bombardeo no permite avanzar: solo se avanza tras ganar un ataque. Entra en la fase de movimiento del turno siguiente.") % place_name(cell)
		special_mode = ""
		_select(-1)
	elif phase == "COMBAT" and not rules.pending_advance.is_empty() and cell == rules.pending_advance.target:
		var candidates: Array = rules.pending_advance.units
		var index: int = selected if selected in candidates else candidates[0]
		var name: String = rules.units[index].name
		var advanced := rules.advance(index)
		if advanced:
			_note("advance")
		message = (tr("%s avanza a %s.") % [name, place_name(cell)] + _overrun_text()) if advanced else tr("No se puede avanzar.")
		_select(-1)
	elif phase == "MOVE" and selected >= 0 and rules.is_air(selected) and reachable.has(cell):
		if rules.rebase(selected, cell):
			_note("rebase")
			message = tr("%s cambia su base a %s.") % [rules.units[selected].name, place_name(cell)]
		_select(selected)
	elif phase == "MOVE" and selected >= 0 and rules.is_naval(selected) and reachable.has(cell):
		var roll := _throw()
		var outcome := rules.move_fleet(selected, cell, roll)
		if outcome.begins_with("INTERCEPT"):
			var texts := {"AE": tr("el interceptor se hunde"), "AR": tr("el interceptor se retira"), "EX": tr("ambos pierden barcos"),
				"DR": tr("el convoy vuelve atrás"), "DE": tr("el convoy se hunde con las tropas"), "NE": tr("el convoy pasa sin daños")}
			message = tr("¡Interceptado! Dado %d: %s.") % [roll, texts[outcome.trim_prefix("INTERCEPT_")]]
		else:
			message = tr("Detenido junto a la flota enemiga.") if rules.in_naval_zoc(cell, player) else tr("Navegación realizada.")
		_select(selected if rules.units[selected].alive else -1)
	elif phase == "MOVE" and selected >= 0 and rules.is_naval(selected) and cell in landing:
		var name := rules.disembark(selected, cell)
		message = tr("%s desembarca en %s.") % [name, place_name(cell)] + _overrun_text()
		_select(selected)
	elif phase == "MOVE" and selected >= 0 and rules.is_naval(selected) and strategic.has(cell) and rules.voyage(selected, cell):
		_note("voyage")
		message = tr("Travesía realizada: el barco no podrá combatir este turno y solo desembarca en un puerto propio.")
		_select(selected)
	elif phase == "MOVE" and selected >= 0 and reachable.has(cell) and rules.move(selected, cell):
		message = tr("Detenida por ZOC enemiga.") if rules.in_enemy_zoc(cell, player) else tr("Movimiento realizado.")
		message += _overrun_text()
		_select(selected)
	elif phase == "MOVE" and selected >= 0 and strategic.has(cell) and rules.strategic_move(selected, cell):
		_note("strategic")
		message = tr("Marcha estratégica: la unidad no podrá atacar este turno.") + _overrun_text()
		_select(selected)
	elif phase == "COMBAT" and selected >= 0 and cell in targets:
		var origin: Vector2i = rules.units[selected].position
		var roll := _throw()
		var result: String
		var kind := tr("Ataque")
		var dice_kind := "CRT"
		var naval: bool = rules.is_naval(selected) and rules.enemy_fleet_at(cell, player)
		if naval:
			kind = tr("Combate naval")
			if rules.is_torpedo_attack(origin, cell, player):
				kind = tr("Ataque de torpedo")
				dice_kind = "TORPEDO"
		elif rules.is_naval(selected):
			kind = tr("Desembarco anfibio")
		dice_focus = screen_center(cell)
		if not await _roll_dice(roll, tr("%s en %s") % [kind, place_name(cell)], dice_kind):
			return
		if naval:
			result = rules.naval_attack(origin, cell, player, roll)
		elif rules.is_naval(selected):
			result = rules.assault(selected, cell, roll)
		else:
			result = rules.attack(origin, cell, player, roll)
		if result.is_empty():
			dice_face = 0
			message = tr("Ese ataque no es posible: debe ser adyacente y con fichas que no hayan atacado.")
		else:
			_note("naval_attack" if naval else ("assault" if kind == tr("Desembarco anfibio") else "attack"))
			_show_dice_result(result)
			message = tr("%s en %s: dado %d · %s") % [kind, place_name(cell), roll, result]
			if not rules.air_report.is_empty():
				message += tr(" (%s)") % rules.air_report
			message += _overrun_text()
			if not rules.pending_advance.is_empty():
				message += tr("  ·  Toca el hexágono liberado para avanzar (toca antes el origen para elegir la ficha).")
			elif rules.advance_blocked:
				message += tr("  ·  No hay puente: no puedes avanzar a través del río.")
			_select(-1)
			_check_result()
	elif phase == "COMBAT" and selected >= 0 and rules.is_naval(selected) and rules.units[selected].cargo.is_empty() \
			and rules.enemy_at(cell, player) and not rules.enemy_fleet_at(cell, player):
		message = tr("Un barco no asalta ciudades ni tropas: si está en el mar junto al objetivo, suma su fuerza al ataque de tus fichas de tierra. Ataca con ellas.")
		if rules.can_bombard(selected):
			message += " " + tr("También puede bombardear objetivos a 2 casillas o menos (acierta con 2, 4 o 5), pero está a %d: acércalo en la fase de movimiento.") \
				% Rules.distance(rules.units[selected].position, cell)
		elif rules.naval_class(selected) in Rules.BOMBARD_SHIPS:
			message += " " + tr("Este turno ya ha disparado.")
	else:
		_select_in(cell)
	queue_redraw()


func _select_in(cell: Vector2i) -> void:
	var stack: Array = rules.occupants.get(cell, []).filter(
		func(index): return rules.units[index].faction == player and layer_visible(index))
	if stack.is_empty():
		_select(-1)
		message = describe(cell)
		return
	var next := (stack.find(selected) + 1) % stack.size()
	_select(stack[next])
	message = describe(cell)


func describe(cell: Vector2i) -> String:
	var parts := PackedStringArray()
	if rules.cities.has(cell):
		var city: Dictionary = rules.cities[cell]
		parts.append(tr("%s · %s · %d PP%s") % [city.name, tr("República") if rules.control.get(cell, "") == REPUBLIC else tr("Nacional"),
			int(city.production), tr(" · puerto") if city.port else ""])
	if rules.province_of.has(cell):
		var province: String = rules.province_of[cell]
		parts.append(tr("Provincia de %s (%s)") % [rules.provinces[province].name,
			tr("República") if rules.province_controller(province) == REPUBLIC else tr("Nacional")])
	if rules.portugal.has(cell) and not rules.cities.has(cell):
		parts.append(tr("Portugal (en guerra)") if rules.portugal_at_war else tr("Portugal (neutral)"))
	if rules.fortifications.has(cell):
		parts.append(tr("Fortificada (%s, −1 columna)") % (tr("República") if rules.fortifications[cell] == REPUBLIC else tr("Nacional")))
	for index in rules.occupants.get(cell, []):
		var unit: Dictionary = rules.units[index]
		var supply := "" if unit.get("supplied", true) or not rules.is_land(index) \
			else tr(" (aislada: fuerza %d)") % rules.effective_strength(index)
		if unit.get("damaged", false):
			supply += tr(" (herida: fuerza %d)") % rules.effective_strength(index)
		for cargo in unit.cargo:
			supply += tr(" [a bordo: %s %s]") % [rules.units[cargo].name, counter_label(rules.units[cargo])]
		if rules.is_air(index):
			supply += tr(" (radio %d%s)") % [int(unit.get("range", 6)), tr(", ya actuó") if unit.get("mission", "") == rules.mission_key() else ""]
		if rules.is_neutral(index):
			supply += tr(" (neutral)")
		parts.append(("» " if index == selected else "") + tr("%s %s%s") % [unit.name, counter_label(unit), supply])
	return "  |  ".join(parts) if not parts.is_empty() else tr("Hexágono vacío.")


func counter_label(unit: Dictionary) -> String:
	match unit.category:
		"AIR":
			return tr("Av %d%s") % [unit.combat_strength, " R" if unit.get("reserve", false) else ""]
		"NAVAL":
			return "%d-%d" % [unit.combat_strength, unit.movement_allowance] + (tr(" +%d") % unit.cargo.size() if not unit.cargo.is_empty() else "")
	return "%d-%d" % [unit.combat_strength, unit.movement_allowance]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#15232a"))
	var font := ThemeDB.fallback_font
	var radius := WORLD_RADIUS * view_zoom
	var view := map_area().grow(radius * 2)
	for cell in rules.tiles:
		var center := screen_center(cell)
		if not view.has_point(center):
			continue
		_draw_cell(cell, center, radius)
	_draw_provinces(radius, view)
	_draw_rivers(radius, view)
	_draw_roads(radius, view)
	for cell in rules.cities:
		var center := screen_center(cell)
		if view.has_point(center):
			_draw_city(font, cell, center, radius)
	for cell in rules.fortifications:
		var center := screen_center(cell)
		if view.has_point(center):
			var ring := _hex(center, radius * 0.86)
			ring.append(ring[0])
			draw_polyline(ring, Color("#262626"), maxf(2.0, radius * 0.16), true)
			draw_polyline(ring, FACTION_FRAMES[rules.fortifications[cell]], maxf(1.0, radius * 0.06), true)
	_draw_trails(font, radius)
	for cell in rules.occupants:
		var center := screen_center(cell)
		if view.has_point(center):
			_draw_stack(font, cell, center, radius)
	_draw_attack_labels(font, radius)
	_draw_arrivals(font, radius)
	_draw_tutorial_marks(radius)
	_draw_air_range(font, radius)
	_draw_target_previews(font, radius)
	_draw_hover(font, radius)
	if moving_unit >= 0:
		var point := view_offset + moving_point * view_zoom
		var box := Rect2(point - Vector2(radius * 0.64, radius * 0.56), Vector2(radius * 1.28, radius * 1.12))
		draw_rect(box.grow(maxf(3.0, radius * 0.12)), Color(1, 1, 1, 0.55))
		_draw_counter(font, rules.units[moving_unit], box, radius)
		if flying:
			_draw_airlift_badge(Rect2(box.position - Vector2(0, box.size.y * 0.9), box.size), radius * 1.6)
	_draw_hud(font)
	_draw_dice(font)


func _draw_arrivals(font: Font, radius: float) -> void:
	if phase == "CPU":
		return
	for cell in arrival_marks:
		var center := screen_center(cell)
		var color: Color = Color("#ffd54a") if arrival_marks[cell] == player else FACTION_FRAMES[arrival_marks[cell]].lightened(0.2)
		draw_arc(center, radius * 1.02, 0, TAU, 40, Color(0, 0, 0, 0.6), maxf(4.0, radius * 0.2), true)
		draw_arc(center, radius * 1.02, 0, TAU, 40, color, maxf(2.0, radius * 0.11), true)
		if radius >= 9:
			var label := tr("Refuerzo")
			var label_size := clampi(roundi(radius * 0.3), 10, 15)
			var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
			var anchor := center - Vector2(0, radius * 1.08)
			draw_rect(Rect2(anchor - Vector2(width / 2.0 + 4, label_size), Vector2(width + 8, label_size + 6)), Color(0, 0, 0, 0.8))
			_center_text(font, anchor + Vector2(0, 1), label, label_size, color)


func _draw_dice(font: Font) -> void:
	if dice_face == 0:
		return
	var cell_size := Vector2(44, 24)
	var table_origin := Vector2(132, 64)
	var panel_width := table_origin.x + cell_size.x * 9 + 12
	var panel_x := size.x - panel_width - 12 if dice_focus.x < size.x / 2.0 else 12.0
	var panel := Rect2(panel_x, size.y - BOTTOM_BAR - 12 - 224, panel_width, 224)
	draw_rect(panel, Color(0.06, 0.1, 0.12, 0.92))
	draw_rect(panel, Color(INK, 0.5), false, 2.0)
	draw_string(font, panel.position + Vector2(14, 26), dice_title, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 28, 17, INK)
	var die := Rect2(panel.position + Vector2(20, 84), Vector2(88, 88))
	if dice_rolling:
		die.position += Vector2(randf_range(-4, 4), randf_range(-4, 4))
	draw_rect(die, Color("#f4ecd8"))
	draw_rect(die, Color("#3a2f25"), false, 3.0)
	var pips := {1: [Vector2(0, 0)], 2: [Vector2(-1, -1), Vector2(1, 1)], 3: [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
		4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
		5: [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)],
		6: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]}
	for pip in pips.get(dice_face, []):
		draw_circle(die.get_center() + pip * 24.0, 8.0, Color("#2a211b"))
	if dice_kind == "BOMBARD":
		_draw_bombard_table(font, panel, table_origin, cell_size)
		return
	if dice_kind == "TORPEDO":
		_draw_torpedo_table(font, panel, table_origin, cell_size)
		return
	var column := clampi(dice_column, 0, Rules.ODDS.size() - 1)
	var settled := not dice_rolling and not dice_result.is_empty()
	var in_table := settled and dice_column == column
	var start := panel.position + table_origin
	for index in Rules.ODDS.size():
		var ratio: Vector2i = Rules.ODDS[index]
		var header := Rect2(start + Vector2(cell_size.x * (index + 1), 0), cell_size)
		if in_table and index == column:
			draw_rect(header, Color(INK, 0.25))
		_center_text(font, header.get_center() + Vector2(0, 5), "%d:%d" % [ratio.x, ratio.y], 13, INK)
	for row in Rules.CRT[0].size():
		var face := row + Rules.DIE_MIN
		var label := Rect2(start + Vector2(0, cell_size.y * (row + 1)), cell_size)
		if not dice_rolling and face == dice_value:
			draw_rect(label, Color(INK, 0.25))
		_center_text(font, label.get_center() + Vector2(0, 5), str(face), 13, INK)
		for index in Rules.ODDS.size():
			var box := Rect2(start + Vector2(cell_size.x * (index + 1), cell_size.y * (row + 1)), cell_size)
			var code: String = Rules.CRT[index][row]
			var hit := in_table and index == column and face == dice_value
			if hit:
				draw_rect(box.grow(-1), _result_color(code))
			elif in_table and (index == column or face == dice_value):
				draw_rect(box.grow(-1), Color(INK, 0.1))
			_center_text(font, box.get_center() + Vector2(0, 5), code, 13, Color.WHITE if hit else Color(INK, 0.75))
	if settled:
		var names := {"AE": tr("Atacante eliminado"), "AR": tr("Atacante retrocede"), "EX": tr("Intercambio"),
			"DR": tr("Defensor retrocede"), "DE": tr("Defensor eliminado"), "NE": tr("Sin efecto")}
		var note := ""
		if dice_column < 0:
			note = tr(" (menos de 1:3)")
		elif dice_column >= Rules.ODDS.size():
			note = tr(" (más de 6:1)")
		draw_string(font, panel.position + Vector2(14, 52), tr("Dado %d · %s%s") % [dice_value, names.get(dice_result, dice_result), note],
			HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 28, 15, _result_color(dice_result).lightened(0.35))
	else:
		draw_string(font, panel.position + Vector2(14, 52), tr("Tirando el dado…"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(INK, 0.7))


func _draw_bombard_table(font: Font, panel: Rect2, table_origin: Vector2, cell_size: Vector2) -> void:
	var settled := not dice_rolling and not dice_result.is_empty()
	var start := panel.position + table_origin
	var wide := Vector2((panel.size.x - table_origin.x - 12) / 5.0, cell_size.y)
	_center_text(font, start + Vector2(wide.x / 2.0, cell_size.y + 5), tr("Dado"), 13, INK)
	_center_text(font, start + Vector2(wide.x / 2.0, cell_size.y * 2 + 5), tr("Resultado"), 13, INK)
	for index in range(Rules.DIE_MIN, Rules.DIE_MAX + 1):
		var offset := Vector2(wide.x * (index - Rules.DIE_MIN + 1), cell_size.y * 0.5)
		var hit: bool = index in Rules.BOMBARD_HITS
		var rolled := settled and index == dice_value
		var box := Rect2(start + offset + Vector2(0, cell_size.y), wide)
		if rolled:
			draw_rect(Rect2(start + offset, wide).grow(-1), Color(INK, 0.25))
			draw_rect(box.grow(-1), _result_color("DE" if hit else "NE"))
		_center_text(font, start + offset + Vector2(wide.x / 2.0, 17), str(index), 13, INK)
		_center_text(font, box.get_center() + Vector2(0, 5), tr("acierto") if hit else tr("fallo"), 13,
			Color.WHITE if rolled else Color(INK, 0.75))
	draw_string(font, panel.position + Vector2(14, panel.size.y - 22),
		tr("Acierta con 2, 4 o 5: hiere a la ficha enemiga más débil (fuerza a la mitad hasta el final de su turno) o destruye el puente. Si ya estaba herida o aislada, la elimina."), HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 28, 13, Color(INK, 0.7))
	if settled:
		var hit_now := dice_result.begins_with("HIT:") or dice_result.begins_with("DAMAGED:") or dice_result == "BRIDGE" \
			or dice_result in ["DUEL_DE", "DUEL_EX", "DUEL_DR"]
		draw_string(font, panel.position + Vector2(14, 52), tr("Dado %d · %s") % [dice_value, bombard_text(dice_result)],
			HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 28, 15, _result_color("DE" if hit_now else "NE").lightened(0.35))
	else:
		draw_string(font, panel.position + Vector2(14, 52), tr("Tirando el dado…"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(INK, 0.7))


func _draw_torpedo_table(font: Font, panel: Rect2, table_origin: Vector2, cell_size: Vector2) -> void:
	var settled := not dice_rolling and not dice_result.is_empty()
	var start := panel.position + table_origin
	var wide := Vector2((panel.size.x - table_origin.x - 12) / 5.0, cell_size.y)
	_center_text(font, start + Vector2(wide.x / 2.0, cell_size.y + 5), tr("Dado"), 13, INK)
	_center_text(font, start + Vector2(wide.x / 2.0, cell_size.y * 2 + 5), tr("Resultado"), 13, INK)
	var outcomes := {Rules.TORPEDO_HIT: ["DE", tr("hunde")], Rules.TORPEDO_MISS: ["NE", tr("falla")],
		Rules.TORPEDO_RETREAT: ["AR", tr("se retira")], Rules.TORPEDO_CAUGHT: ["AE", tr("lo hunden")]}
	for index in range(Rules.DIE_MIN, Rules.DIE_MAX + 1):
		var offset := Vector2(wide.x * (index - Rules.DIE_MIN + 1), cell_size.y * 0.5)
		var outcome: Array = outcomes.get(index, ["NE", tr("falla")])
		var rolled := settled and index == dice_value
		var box := Rect2(start + offset + Vector2(0, cell_size.y), wide)
		if rolled:
			draw_rect(Rect2(start + offset, wide).grow(-1), Color(INK, 0.25))
			draw_rect(box.grow(-1), _result_color(outcome[0]))
		_center_text(font, start + offset + Vector2(wide.x / 2.0, 17), str(index), 13, INK)
		_center_text(font, box.get_center() + Vector2(0, 5), outcome[1], 13,
			Color.WHITE if rolled else Color(INK, 0.75))
	draw_string(font, panel.position + Vector2(14, panel.size.y - 22),
		tr("Torpedo: 2 hunde el buque, 3 falla, 4 el submarino se retira y 5 lo hunden."), HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 28, 13, Color(INK, 0.7))
	if settled:
		draw_string(font, panel.position + Vector2(14, 52), tr("Dado %d · %s") % [dice_value, dice_result],
			HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 28, 15, _result_color(dice_result).lightened(0.35))
	else:
		draw_string(font, panel.position + Vector2(14, 52), tr("Tirando el dado…"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(INK, 0.7))


func _result_color(code: String) -> Color:
	match code:
		"DE", "DR":
			return Color("#3f8a4a")
		"EX":
			return Color("#b08a2e")
		"NE":
			return Color("#6a7378")
	return Color("#b0413e")


func _draw_cell(cell: Vector2i, center: Vector2, radius: float) -> void:
	var terrain: String = rules.tiles[cell]
	var color: Color = TERRAIN_COLORS[terrain]
	if rules.africa.has(cell) and terrain != "SEA":
		color = color.lerp(Color("#c9935b"), 0.25)
	if rules.territory.has(cell):
		color = color.lerp(FACTION_FRAMES[rules.territory[cell]], 0.17)
	var border := Color(0, 0, 0, 0.18)
	var width := 1.0
	var naval := selected >= 0 and rules.is_naval(selected)
	var air := selected >= 0 and rules.is_air(selected)
	if air and Rules.distance(cell, rules.units[selected].position) <= int(rules.units[selected].get("range", 6)):
		color = color.lerp(Color("#bfe6ff"), 0.38)
	if reachable.has(cell) and air:
		border = Color("#ffffff")
		color = color.lerp(Color("#8fd8ff"), 0.5)
		width = 3.0
	elif reachable.has(cell):
		var stops := rules.in_naval_zoc(cell, player) if naval else rules.in_enemy_zoc(cell, player)
		border = Color("#ffb26b") if stops else (Color("#8fd8ff") if naval else Color("#b3eaa0"))
		color = color.lerp(border, 0.4)
		width = 2.0
	elif strategic.has(cell):
		border = Color("#ffe08a")
		color = color.lerp(border, 0.3)
		width = 2.0
	elif special_cells.has(cell):
		border = Color("#ff9d2e")
		color = color.lerp(border, 0.4)
		width = 3.0
	elif cell in landing or cell in airlift_cells or cell in air_cells:
		border = Color("#c58cff")
		color = color.lerp(border, 0.45)
		width = 2.5
	elif not rules.pending_advance.is_empty() and cell == rules.pending_advance.target:
		border = Color("#7dffb0")
		color = color.lerp(border, 0.35)
		width = 3.0
	elif cell in targets:
		border = Color("#ff5a4a")
		width = 3.0
	if selected >= 0 and rules.units[selected].position == cell:
		border = Color.WHITE
		width = 3.0
	var shape := _hex(center, radius - 0.5)
	draw_colored_polygon(shape, color)
	if terrain == "MOUNTAIN" and radius > 9:
		var peak := radius * 0.38
		draw_polyline(PackedVector2Array([center + Vector2(-peak, peak * 0.5), center + Vector2(-peak * 0.2, -peak * 0.6),
			center + Vector2(peak * 0.2, 0), center + Vector2(peak * 0.5, -peak * 0.4), center + Vector2(peak, peak * 0.5)]),
			Color(0.15, 0.1, 0.05, 0.55), maxf(1.0, radius * 0.06), true)
	if radius > 7 or width > 1.0:
		shape.append(shape[0])
		draw_polyline(shape, border, width, true)


func _draw_rivers(radius: float, view: Rect2) -> void:
	for key in rules.rivers:
		var first := screen_center(Vector2i(key.x, key.y))
		if not view.has_point(first):
			continue
		var second := screen_center(Vector2i(key.z, key.w))
		var middle := (first + second) / 2.0
		var along := (second - first).orthogonal().normalized() * radius / 2.0
		draw_line(middle - along, middle + along, Color("#3a8fd6"), maxf(2.0, radius * 0.16), true)
	if radius < 6:
		return
	for key in rules.bridges:
		_draw_bridge(key, radius, view, false)
	for key in rules.blown_bridges:
		_draw_bridge(key, radius, view, true)


func _draw_bridge(key: Vector4i, radius: float, view: Rect2, blown: bool) -> void:
	var first := screen_center(Vector2i(key.x, key.y))
	if not view.has_point(first):
		return
	var second := screen_center(Vector2i(key.z, key.w))
	var middle := (first + second) / 2.0
	var span := (second - first).normalized() * radius * 0.32
	var side := span.orthogonal().normalized() * radius * 0.11
	var deck := Color("#8a5a2e")
	var width := maxf(1.5, radius * 0.07)
	if blown:
		for rail in [side, -side]:
			draw_line(middle - span + rail, middle - span * 0.35 + rail, deck, width, true)
			draw_line(middle + span * 0.35 + rail, middle + span + rail, deck, width, true)
		var cross := radius * 0.12
		draw_line(middle - Vector2(cross, cross), middle + Vector2(cross, cross), Color("#e03a2f"), width, true)
		draw_line(middle - Vector2(cross, -cross), middle + Vector2(cross, -cross), Color("#e03a2f"), width, true)
		return
	draw_line(middle - span, middle + span, Color("#2a1a0c"), radius * 0.3, true)
	draw_line(middle - span, middle + span, deck, radius * 0.2, true)
	for rail in [side, -side]:
		draw_line(middle - span + rail, middle + span + rail, Color("#f2e8cf"), maxf(1.0, radius * 0.04), true)


func _draw_provinces(radius: float, view: Rect2) -> void:
	if radius < 5:
		return
	for cell in rules.province_of:
		var first := screen_center(cell)
		if not view.has_point(first):
			continue
		for direction in Rules.PROVINCE_EDGES:
			var neighbor: Vector2i = cell + direction
			if not rules.province_of.has(neighbor) or rules.province_of[neighbor] == rules.province_of[cell]:
				continue
			var middle := (first + screen_center(neighbor)) / 2.0
			var along := (screen_center(neighbor) - first).orthogonal().normalized() * radius / 2.0
			draw_line(middle - along, middle + along, Color("#2a1630"), maxf(1.5, radius * 0.12), true)


func _draw_roads(radius: float, view: Rect2) -> void:
	if radius < 4:
		return
	var color := Color("#5a2f12", 0.9 if rules.roads_open() else 0.4)
	for key in rules.roads:
		var first := screen_center(Vector2i(key.x, key.y))
		if not view.has_point(first):
			continue
		draw_line(first, screen_center(Vector2i(key.z, key.w)), color, maxf(1.2, radius * 0.1), true)


func _draw_city(font: Font, cell: Vector2i, center: Vector2, radius: float) -> void:
	var city: Dictionary = rules.cities[cell]
	var owner: String = rules.control.get(cell, "")
	var dot := center + Vector2(0, -radius * 0.55)
	var major := int(city.production) >= 2
	draw_circle(dot, maxf(2.5, radius * (0.2 if major else 0.13)), FACTION_FRAMES[owner])
	draw_circle(dot, maxf(2.5, radius * (0.2 if major else 0.13)), Color("#1c1c1c"), false, 1.0, true)
	if radius >= 15 or (major and radius >= 8):
		var font_size := clampi(roundi(radius * 0.42), 9, 18)
		_center_text(font, center + Vector2(0, radius * 0.95), city.name, font_size, Color("#fff8e6"), Color(0, 0, 0, 0.75))


func _draw_trails(font: Font, radius: float) -> void:
	var width := maxf(2.0, radius * 0.14)
	for trail in trails:
		var points := PackedVector2Array()
		for cell in trail.route:
			points.append(screen_center(cell))
		var color: Color = Color("#ff5a36") if trail.attack else FACTION_FRAMES[trail.faction]
		var start := points[0]
		var finish := points[-1]
		if trail.attack:
			finish = start.lerp(finish, 0.72)
			points[-1] = finish
		draw_polyline(points, Color(0, 0, 0, 0.55), width + 3.0, true)
		draw_polyline(points, Color(color, 0.9), width, true)
		draw_circle(start, width * 0.9, Color(color, 0.9))
		var direction := (finish - points[-2]).normalized()
		var side := direction.orthogonal() * width * 1.8
		var head := finish + direction * width * 2.2
		draw_colored_polygon(PackedVector2Array([head, finish + side, finish - side]), Color(color, 0.95))


func range_outline(unit: Dictionary) -> PackedVector2Array:
	var reach := int(unit.get("range", 6))
	var center := screen_center(unit.position)
	var corners: Array[Vector2] = []
	for direction in Rules.DIRECTIONS:
		corners.append(screen_center(unit.position + direction * reach))
	corners.sort_custom(func(first, second): return (first - center).angle() < (second - center).angle())
	var outline := PackedVector2Array()
	for corner in corners:
		outline.append(center + (corner - center) * (1.0 + 0.9 / reach))
	outline.append(outline[0])
	return outline


func _draw_all_ranges(radius: float) -> void:
	if not layers.RANGES:
		return
	for index in rules.units.size():
		var unit: Dictionary = rules.units[index]
		if unit.alive and rules.is_air(index) and index != selected:
			var outline := range_outline(unit)
			var tone: Color = FACTION_FRAMES[unit.faction]
			draw_colored_polygon(outline, Color(tone, 0.07))
			for step in outline.size() - 1:
				draw_dashed_line(outline[step], outline[step + 1], Color(tone, 0.75), maxf(1.5, radius * 0.07), maxf(5.0, radius * 0.3), true)


func _draw_air_range(font: Font, radius: float) -> void:
	_draw_all_ranges(radius)
	if selected < 0 or not rules.is_air(selected):
		return
	var unit: Dictionary = rules.units[selected]
	var reach := int(unit.get("range", 6))
	var outline := range_outline(unit)
	for step in outline.size() - 1:
		draw_dashed_line(outline[step], outline[step + 1], Color("#e6f6ff"), maxf(2.0, radius * 0.12), maxf(6.0, radius * 0.4), true)
	var top := outline[0]
	for point in outline:
		if point.y < top.y:
			top = point
	var label := tr("Alcance %d · apoya combates dentro de esta zona") % reach
	var label_size := clampi(roundi(radius * 0.4), 12, 18)
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
	var spot := Vector2(clampf(top.x, width / 2.0 + 8, size.x - width / 2.0 - 8), maxf(top.y - 8, TOP_BAR + label_size + 6))
	draw_rect(Rect2(spot - Vector2(width / 2.0 + 6, label_size + 2), Vector2(width + 12, label_size + 10)), Color(0, 0, 0, 0.7))
	_center_text(font, spot, label, label_size, Color("#e6f6ff"))


func _draw_target_previews(font: Font, radius: float) -> void:
	if radius < 7:
		return
	var special_labels := {"BLOW": tr("Volar puente"), "BUILD": tr("Tender puente"), "UNIT": tr("Bombardear · 2/4/5"),
		"BRIDGE": tr("Bombardear puente · 2/4/5"), "AIR": tr("Objetivo aéreo · 2/4/5")}
	special_label_rects.clear()
	for cell in special_cells:
		var label: String = special_labels.get(special_cells[cell], "")
		var label_size := clampi(roundi(radius * 0.28), 10, 16)
		var label_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
		var anchor := screen_center(cell) + Vector2(0, radius * 0.7)
		var label_rect := Rect2(anchor - Vector2(label_width / 2.0 + 5, label_size), Vector2(label_width + 10, label_size + 8))
		special_label_rects[cell] = label_rect
		draw_rect(label_rect, Color(0, 0, 0, 0.82))
		_center_text(font, anchor, label, label_size, Color("#ffc27a"))
	for cell in target_previews:
		var preview: Dictionary = target_previews[cell]
		var column: int = preview.column
		var torpedo: bool = preview.get("torpedo", false)
		var odds := tr("Torpedo · 2 hunde") if torpedo else ("<1:3" if column < 0 else (">6:1" if column >= Rules.ODDS.size() else "%d:%d" % [Rules.ODDS[column].x, Rules.ODDS[column].y]))
		var modifiers: Array = preview.get("modifiers", [])
		if not torpedo and not modifiers.is_empty() and column >= 0 and column < Rules.ODDS.size():
			odds += " (" + ", ".join(modifiers) + ")"
		var air: Vector2i = preview.air
		var values: Vector2i = preview.get("values", Vector2i(-1, -1))
		var lines := [odds]
		if values.x >= 0:
			var fleets: Vector2i = preview.get("fleets", Vector2i.ZERO)
			var attack_text := _strength_breakdown(values.x, fleets.x, air.x)
			var defense_text := _strength_breakdown(values.y, fleets.y, air.y)
			lines.push_front(tr("Ataque %s · Defensa %s") % [attack_text, defense_text])
		var crossing := ""
		if selected >= 0 and rules.is_land(selected) and rules.has_river(rules.units[selected].position, cell):
			crossing = tr("puente: puedes avanzar") if rules.has_bridge(rules.units[selected].position, cell) else tr("sin puente: no avanzas")
			lines.append(crossing)
		var hopeless := ""
		if not torpedo and not rules.can_defender_lose(column):
			hopeless = tr("no puedes ganar: solo NE, AR o AE")
			lines.append(hopeless)
		var font_size := clampi(roundi(radius * 0.28), 10, 16)
		var width := 0.0
		for line in lines:
			width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		var height := lines.size() * (font_size + 4) + 6
		var anchor := screen_center(cell) + Vector2(0, radius * 0.56 + height / 2.0 - radius * 0.1)
		var box := Rect2(anchor - Vector2(width / 2.0 + 6, height / 2.0), Vector2(width + 12, height))
		var tone := Color("#b08a2e") if torpedo else (Color("#3f8a4a") if column >= 4 else (Color("#b08a2e") if column >= 2 else Color("#b0413e")))
		draw_rect(box, Color(0, 0, 0, 0.82))
		draw_rect(box, tone.lightened(0.2), false, 2.0)
		for line in lines.size():
			_center_text(font, Vector2(box.get_center().x, box.position.y + 3 + (line + 1) * (font_size + 4) - 4), lines[line], font_size,
				Color("#ff9a8a") if lines[line] == hopeless \
				else (Color("#ffc27a") if lines[line] == crossing else Color.WHITE))


func _strength_breakdown(total: int, fleet: int, air: int) -> String:
	if fleet <= 0 and air <= 0:
		return str(total)
	var parts := [str(total - fleet - air)]
	if fleet > 0:
		parts.append(tr("%d barcos") % fleet)
	if air > 0:
		parts.append(tr("%d aire") % air)
	return "%d (%s)" % [total, " + ".join(parts)]


func _draw_attack_labels(font: Font, radius: float) -> void:
	if radius < 8:
		return
	for trail in trails:
		if not trail.attack or trail.label.is_empty():
			continue
		var spot := (screen_center(trail.route[0]) + screen_center(trail.route[-1])) / 2.0
		var font_size := clampi(roundi(radius * 0.3), 9, 16)
		draw_circle(spot, maxf(11.0, radius * 0.34), Color(0, 0, 0, 0.85))
		draw_arc(spot, maxf(11.0, radius * 0.34), 0, TAU, 24, _result_color(trail.label).lightened(0.3), 2.0, true)
		_center_text(font, spot + Vector2(0, font_size * 0.36), trail.label, font_size, Color.WHITE)


func _draw_stack(font: Font, cell: Vector2i, center: Vector2, radius: float) -> void:
	var stack: Array = rules.occupants[cell]
	var land := rules.land_stack(cell).filter(func(index): return index != moving_unit and layer_visible(index))
	var support := stack.filter(func(index): return not rules.is_land(index) and index != moving_unit and layer_visible(index))
	var docked: Array = []
	if rules.tiles.get(cell, "") != "SEA":
		docked = support.filter(func(index): return rules.is_naval(index))
		support = support.filter(func(index): return index not in docked)
	if not docked.is_empty():
		_draw_dock_line(cell, screen_center(cell), radius)
	if not docked.is_empty() and land.is_empty() and support.is_empty():
		_draw_docked(font, cell, center, radius, docked)
		return
	if selected in support:
		_draw_counter(font, rules.units[selected], Rect2(center - Vector2(radius * 0.56, radius * 0.5), Vector2(radius * 1.12, radius)), radius)
		if support.size() > 1 and radius >= 10:
			var others := PackedStringArray()
			for index in support:
				if index != selected:
					others.append("Av" if rules.units[index].category == "AIR" else "Fl")
			_center_text(font, center + Vector2(-radius * 0.62, radius * 0.75), "+" + " ".join(others),
				clampi(roundi(radius * 0.36), 8, 16), FACTION_FRAMES[rules.units[selected].faction], Color(0, 0, 0, 0.8))
		return
	if not land.is_empty() and not docked.is_empty():
		center -= dock_direction(cell) * radius * 0.32
	if not land.is_empty():
		var index: int = selected if selected in land else land[0]
		for other in land:
			if selected not in land and _stronger(rules.units[other], rules.units[index]):
				index = other
		_draw_counter(font, rules.units[index], Rect2(center - Vector2(radius * 0.64, radius * 0.56), Vector2(radius * 1.28, radius * 1.12)), radius)
		if land.size() > 1:
			var badge := center + Vector2(radius * 0.64, -radius * 0.56)
			draw_circle(badge, maxf(5.0, radius * 0.24), Color("#111111"))
			_center_text(font, badge + Vector2(0, radius * 0.12), str(land.size()), clampi(roundi(radius * 0.32), 7, 16), Color.WHITE)
	if not support.is_empty():
		var labels := PackedStringArray()
		var shown: int = _display_index(support)
		var unit: Dictionary = rules.units[shown]
		for index in support:
			if index != shown or not land.is_empty():
				labels.append("Av" if rules.units[index].category == "AIR" else "Fl")
		if land.is_empty():
			_draw_counter(font, unit, Rect2(center - Vector2(radius * 0.56, radius * 0.5), Vector2(radius * 1.12, radius)), radius)
		if radius >= 10 and not labels.is_empty():
			var text := "+" + " ".join(labels)
			_center_text(font, center + Vector2(-radius * 0.62, radius * 0.75), text, clampi(roundi(radius * 0.36), 8, 16),
				FACTION_FRAMES[unit.faction], Color(0, 0, 0, 0.8))
	if not docked.is_empty():
		_draw_docked(font, cell, screen_center(cell), radius, docked)


func dock_direction(cell: Vector2i) -> Vector2:
	var direction := Vector2.ZERO
	for offset in Rules.DIRECTIONS:
		if rules.tiles.get(cell + offset, "") == "SEA":
			direction += (world_center(cell + offset) - world_center(cell)).normalized()
	var average := direction.normalized() if direction.length() > 0.01 else Vector2(0, 1)
	direction = Vector2.ZERO
	for offset in Rules.DIRECTIONS:
		if rules.tiles.get(cell + offset, "") == "SEA":
			var toward := (world_center(cell + offset) - world_center(cell)).normalized()
			if direction == Vector2.ZERO or toward.dot(average) > direction.dot(average):
				direction = toward
	if direction == Vector2.ZERO:
		direction = average
	return direction


func _stronger(first: Dictionary, second: Dictionary) -> bool:
	var first_value := int(first.combat_strength) - (2 if first.get("damaged", false) else 0)
	var second_value := int(second.combat_strength) - (2 if second.get("damaged", false) else 0)
	return first_value > second_value


func _display_index(stack: Array) -> int:
	var chosen: int = stack[0]
	for index in stack:
		if _stronger(rules.units[index], rules.units[chosen]):
			chosen = index
	return chosen


func _draw_docked(font: Font, cell: Vector2i, center: Vector2, radius: float, docked: Array) -> void:
	var direction := dock_direction(cell)
	var index: int = selected if selected in docked else docked[0]
	if selected not in docked:
		for other in docked:
			if _stronger(rules.units[other], rules.units[index]):
				index = other
	var spot := center + direction * radius * 1.12
	var box := Rect2(spot - Vector2(radius * 0.36, radius * 0.31), Vector2(radius * 0.72, radius * 0.62))
	_draw_counter(font, rules.units[index], box, radius * 0.7)
	if docked.size() > 1:
		var badge := box.end - Vector2(0, box.size.y)
		draw_circle(badge, maxf(5.0, radius * 0.2), Color("#111111"))
		_center_text(font, badge + Vector2(0, radius * 0.1), str(docked.size()), clampi(roundi(radius * 0.28), 7, 14), Color.WHITE)


func _draw_dock_line(cell: Vector2i, center: Vector2, radius: float) -> void:
	var direction := dock_direction(cell)
	var spot := center + direction * radius * 0.78
	draw_line(center, spot, Color(0.1, 0.1, 0.1, 0.7), maxf(1.5, radius * 0.08))


func _draw_counter(font: Font, unit: Dictionary, box: Rect2, radius: float) -> void:
	var fills: Dictionary = FILLS[unit.faction]
	canvas.draw_rect(box, fills.get(unit.sub, fills.REGULAR).lightened(0.28))
	canvas.draw_rect(box, FACTION_FRAMES[unit.faction], false, maxf(1.5, radius * 0.1))
	if radius >= 13:
		_draw_pictogram(font, unit, box, radius)
	elif radius >= 8:
		var font_size := clampi(roundi(radius * 0.44), 7, 20)
		_center_text(font, box.get_center() + Vector2(0, font_size * 0.35), counter_label(unit), font_size, COUNTER_INK)
	var isolated: bool = unit.category == "LAND" and not unit.get("supplied", true)
	if unit.get("damaged", false) or isolated:
		var corner := box.position + Vector2(0, box.size.y)
		var mark := maxf(4.0, radius * 0.22)
		canvas.draw_colored_polygon(PackedVector2Array([corner, corner + Vector2(mark * 2, 0), corner + Vector2(0, -mark * 2)]), Color("#ff8c1a") if isolated else Color("#c8382a"))
		if radius >= 14:
			_center_text(font, corner + Vector2(mark * 0.6, -mark * 0.3), "½" if isolated else "−", clampi(roundi(radius * 0.3), 7, 14), Color.BLACK)
	if canvas == self and not flying and phase in ["REINFORCE", "MOVE"] and unit.faction == player and rules.can_airlift_unit(unit):
		_draw_airlift_badge(box, radius)


func _draw_pictogram(font: Font, unit: Dictionary, box: Rect2, radius: float) -> void:
	var font_size := clampi(roundi(radius * 0.36), 8, 22)
	var small := clampi(roundi(radius * 0.22), 7, 14)
	var center := box.get_center()
	var baseline := box.end.y - box.size.y * 0.08
	var named := radius >= 28
	var marks := int(unit.get("air_surface", 0))
	if named:
		_draw_counter_name(font, short_name(unit), box, clampi(roundi(radius * 0.2), 8, 15))
	var drop := box.size.y * (0.08 if named else 0.0)
	match unit.category:
		"AIR":
			var role: String = Rules.air_role(unit)
			var fighter: bool = role != "BOMBER" and role != "TRANSPORT"
			var span := minf(box.size.x * 0.44, box.size.y * (0.44 if named else 0.52))
			var shift := Vector2(-box.size.x * 0.09, 0) if marks > 0 else Vector2.ZERO
			_draw_plane(center + shift + Vector2(0, -box.size.y * 0.06 + drop), span, fighter)
			canvas.draw_string(font, Vector2(box.position.x + box.size.x * 0.06, baseline), str(int(unit.combat_strength)),
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, COUNTER_INK)
			var reach := str(int(unit.get("range", 6)))
			var reach_width := font.get_string_size(reach, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			canvas.draw_string(font, Vector2(box.end.x - box.size.x * 0.06 - reach_width, baseline), reach,
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, COUNTER_INK)
			if unit.get("reserve", false):
				_center_text(font, Vector2(center.x, baseline), "R", small, Color("#8a1f1f"))
			elif role == "TRANSPORT":
				_center_text(font, Vector2(center.x, baseline), "T", small, Color("#6a2f9e"))
			elif role == "FIGHTER_BOMBER":
				_center_text(font, Vector2(center.x, baseline), "FB", small, Color("#5a2a00"))
			_draw_air_surface(unit, Vector2(box.end.x - maxf(3.0, radius * 0.1), center.y - box.size.y * 0.04), radius, false)
		"NAVAL":
			var naval_kind: String = unit.get("class", "")
			if naval_kind.is_empty():
				var source: String = unit.get("source_name", unit.name)
				naval_kind = "BATTLESHIP" if source.begins_with("Acorazado") else ("CRUISER" if source.begins_with("Crucero") \
					else ("TRANSPORT" if source.begins_with("Transporte") else ("SUBMARINE" if source.begins_with("Submarino") else "DESTROYER")))
			var naval_shift := Vector2(-box.size.x * 0.09, 0) if marks > 0 else Vector2.ZERO
			_draw_ship(center + naval_shift + Vector2(0, -box.size.y * 0.12 + drop), box.size.x * 0.38, naval_kind)
			var label := "%d-%d" % [int(unit.combat_strength), int(unit.movement_allowance)]
			if unit.get("class", "") == "TRANSPORT":
				label = "T " + label
			_center_text(font, Vector2(center.x, baseline), label, font_size, COUNTER_INK)
			_draw_air_surface(unit, Vector2(box.end.x - maxf(3.0, radius * 0.1), center.y + box.size.y * 0.04), radius, false)
		_:
			var top := box.size.y * (-0.24 if named else -0.4)
			var height := box.size.y * (0.28 if named else 0.4)
			var symbol := Rect2(center + Vector2(-box.size.x * 0.24, top), Vector2(box.size.x * 0.48, height))
			_draw_land_symbol(unit, symbol, radius)
			_center_text(font, Vector2(center.x, baseline), "%d-%d" % [unit.combat_strength, unit.movement_allowance], font_size, COUNTER_INK)
			_draw_air_surface(unit, Vector2(symbol.end.x + maxf(2.0, radius * 0.05), symbol.end.y - maxf(1.5, radius * 0.06)), radius, true)


func short_name(unit: Dictionary) -> String:
	if Lang.code != "es" and Lang.code != "":
		return Lang.short_name(unit.name)
	var result: String = unit.get("source_name", unit.name)
	for pair in NAME_ABBREVIATIONS:
		result = result.replace(pair[0], pair[1])
	return result


func _draw_counter_name(font: Font, label: String, box: Rect2, font_size: int) -> void:
	var limit := box.size.x * 0.9
	var size_now := font_size
	while size_now > 7 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x > limit:
		size_now -= 1
	var text := label
	while text.length() > 1 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x > limit:
		text = text.substr(0, text.length() - 2) + "…"
	canvas.draw_string(font, box.position + Vector2(box.size.x * 0.05, box.size.y * 0.04 + size_now), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size_now, COUNTER_INK)


func _draw_land_symbol(unit: Dictionary, symbol: Rect2, radius: float) -> void:
	var width := maxf(1.0, radius * 0.07)
	canvas.draw_rect(symbol, COUNTER_INK, false, width)
	var inner := symbol.grow(-width)
	if unit.type == "ANTIAIR":
		var center := symbol.get_center()
		var half := symbol.size.y * 0.3
		canvas.draw_line(center + Vector2(-half, half), center + Vector2(0, -half), COUNTER_INK, width, true)
		canvas.draw_line(center + Vector2(0, -half), center + Vector2(half, half), COUNTER_INK, width, true)
		canvas.draw_line(center + Vector2(-half * 0.55, half * 0.1), center + Vector2(half * 0.55, half * 0.1), COUNTER_INK, width, true)
	elif unit.type == "GARRISON":
		canvas.draw_circle(symbol.get_center(), symbol.size.y * 0.18, COUNTER_INK)
	elif unit.type == "ENGINEER":
		var deck_y := inner.position.y + inner.size.y * 0.42
		var left := inner.position.x + inner.size.x * 0.18
		var right := inner.end.x - inner.size.x * 0.18
		canvas.draw_line(Vector2(left, deck_y), Vector2(right, deck_y), COUNTER_INK, width, true)
		for post in [left, (left + right) / 2.0, right]:
			canvas.draw_line(Vector2(post, deck_y), Vector2(post, inner.end.y - inner.size.y * 0.15), COUNTER_INK, width, true)
	elif unit.type == "ARTILLERY":
		for step in 3:
			canvas.draw_circle(Vector2(inner.position.x + inner.size.x * (0.25 + step * 0.25), symbol.get_center().y), symbol.size.y * 0.12, COUNTER_INK)
	elif unit.get("source_name", unit.name).begins_with("Blindad") or unit.get("source_name", unit.name).begins_with("Brigada Blindada"):
		var oval := PackedVector2Array()
		for step in 25:
			var angle := TAU * step / 24.0
			oval.append(symbol.get_center() + Vector2(cos(angle) * inner.size.x * 0.36, sin(angle) * inner.size.y * 0.3))
		canvas.draw_polyline(oval, COUNTER_INK, width, true)
	else:
		canvas.draw_line(inner.position, inner.end, COUNTER_INK, width, true)
		canvas.draw_line(Vector2(inner.position.x, inner.end.y), Vector2(inner.end.x, inner.position.y), COUNTER_INK, width, true)


func _draw_air_surface(unit: Dictionary, origin: Vector2, radius: float, rightward: bool) -> void:
	var marks := int(unit.get("air_surface", 0))
	if marks <= 0:
		return
	var width := maxf(1.1, radius * 0.05)
	var gap := maxf(2.2, radius * 0.095)
	var length := maxf(3.6, radius * 0.14)
	for step in marks:
		var y := origin.y - step * gap
		var start_x := origin.x if rightward else origin.x - length
		canvas.draw_line(Vector2(start_x, y), Vector2(start_x + length, y), COUNTER_INK, width, true)


func _draw_airlift_badge(box: Rect2, radius: float) -> void:
	var size := maxf(6.0, radius * 0.34)
	var center := box.position
	canvas.draw_circle(center, size, Color("#f2e8cf"))
	canvas.draw_arc(center, size, 0, TAU, 24, Color("#9b59d0"), maxf(1.5, radius * 0.07))
	_draw_plane(center, size * 0.75, true, Color("#6a2f9e"))


func _draw_plane(center: Vector2, span: float, fighter: bool, color := COUNTER_INK) -> void:
	var parts: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-0.1, -0.56), Vector2(-0.06, -0.7), Vector2(0.06, -0.7), Vector2(0.1, -0.56),
			Vector2(0.07, 0.6), Vector2(-0.07, 0.6)]),
		PackedVector2Array([Vector2(-1, -0.12), Vector2(-0.1, -0.3), Vector2(0.1, -0.3), Vector2(1, -0.12),
			Vector2(1, 0.0), Vector2(0.1, 0.06), Vector2(-0.1, 0.06), Vector2(-1, 0.0)]),
		PackedVector2Array([Vector2(-0.4, 0.5), Vector2(-0.06, 0.4), Vector2(0.06, 0.4), Vector2(0.4, 0.5),
			Vector2(0.4, 0.6), Vector2(-0.4, 0.62)]),
	]
	if not fighter:
		for side in [-0.42, 0.42]:
			parts.append(PackedVector2Array([Vector2(side - 0.08, -0.42), Vector2(side + 0.08, -0.42),
				Vector2(side + 0.08, 0.1), Vector2(side - 0.08, 0.1)]))
	for part in parts:
		var points := PackedVector2Array()
		for point in part:
			points.append(center + point * span)
		canvas.draw_colored_polygon(points, color)


func _draw_ship(center: Vector2, length: float, kind: String = "DESTROYER") -> void:
	var submarine: bool = kind == "SUBMARINE"
	var parts: Array[PackedVector2Array]
	if submarine:
		parts = [
			PackedVector2Array([Vector2(-1, 0), Vector2(-0.8, -0.1), Vector2(0.8, -0.1), Vector2(1, 0), Vector2(0.8, 0.1), Vector2(-0.8, 0.1)]),
			PackedVector2Array([Vector2(-0.12, -0.1), Vector2(-0.08, -0.3), Vector2(0.1, -0.3), Vector2(0.14, -0.1)]),
		]
	elif kind == "TRANSPORT":
		parts = [
			PackedVector2Array([Vector2(-1, -0.04), Vector2(1, -0.1), Vector2(0.86, 0.14), Vector2(-0.9, 0.14)]),
			PackedVector2Array([Vector2(-0.5, -0.06), Vector2(-0.5, -0.26), Vector2(-0.1, -0.26), Vector2(-0.1, -0.08)]),
			PackedVector2Array([Vector2(0.02, -0.08), Vector2(0.02, -0.32), Vector2(0.4, -0.32), Vector2(0.4, -0.1)]),
			PackedVector2Array([Vector2(-0.07, -0.32), Vector2(-0.07, -0.46), Vector2(0.03, -0.46), Vector2(0.03, -0.32)]),
		]
	elif kind == "BATTLESHIP":
		parts = [
			PackedVector2Array([Vector2(-1, -0.04), Vector2(1, -0.1), Vector2(0.86, 0.15), Vector2(-0.9, 0.15)]),
			PackedVector2Array([Vector2(-0.5, -0.06), Vector2(-0.5, -0.26), Vector2(0.45, -0.26), Vector2(0.45, -0.08)]),
			PackedVector2Array([Vector2(-0.24, -0.26), Vector2(-0.24, -0.48), Vector2(0.08, -0.48), Vector2(0.08, -0.26)]),
			PackedVector2Array([Vector2(0.18, -0.26), Vector2(0.18, -0.4), Vector2(0.32, -0.4), Vector2(0.32, -0.26)]),
			PackedVector2Array([Vector2(-0.72, -0.05), Vector2(-0.7, -0.14), Vector2(-0.56, -0.14), Vector2(-0.54, -0.06)]),
			PackedVector2Array([Vector2(0.58, -0.08), Vector2(0.6, -0.16), Vector2(0.72, -0.16), Vector2(0.74, -0.09)]),
		]
	elif kind == "CRUISER":
		parts = [
			PackedVector2Array([Vector2(-1, -0.04), Vector2(1, -0.1), Vector2(0.86, 0.14), Vector2(-0.9, 0.14)]),
			PackedVector2Array([Vector2(-0.42, -0.06), Vector2(-0.42, -0.24), Vector2(0.36, -0.24), Vector2(0.36, -0.08)]),
			PackedVector2Array([Vector2(-0.2, -0.24), Vector2(-0.2, -0.44), Vector2(0.06, -0.44), Vector2(0.06, -0.24)]),
			PackedVector2Array([Vector2(0.14, -0.24), Vector2(0.16, -0.36), Vector2(0.28, -0.36), Vector2(0.28, -0.24)]),
			PackedVector2Array([Vector2(-0.66, -0.05), Vector2(-0.64, -0.14), Vector2(-0.46, -0.14), Vector2(-0.44, -0.06)]),
			PackedVector2Array([Vector2(0.44, -0.08), Vector2(0.46, -0.16), Vector2(0.64, -0.16), Vector2(0.66, -0.09)]),
		]
	else:
		parts = [
			PackedVector2Array([Vector2(-1, -0.04), Vector2(1, -0.1), Vector2(0.84, 0.14), Vector2(-0.9, 0.14)]),
			PackedVector2Array([Vector2(-0.36, -0.06), Vector2(-0.36, -0.22), Vector2(0.3, -0.22), Vector2(0.3, -0.08)]),
			PackedVector2Array([Vector2(-0.16, -0.22), Vector2(-0.16, -0.4), Vector2(0.02, -0.4), Vector2(0.02, -0.22)]),
			PackedVector2Array([Vector2(0.1, -0.22), Vector2(0.12, -0.36), Vector2(0.22, -0.36), Vector2(0.22, -0.22)]),
			PackedVector2Array([Vector2(-0.66, -0.05), Vector2(-0.64, -0.14), Vector2(-0.46, -0.14), Vector2(-0.44, -0.06)]),
			PackedVector2Array([Vector2(0.44, -0.08), Vector2(0.46, -0.16), Vector2(0.64, -0.16), Vector2(0.66, -0.09)]),
		]
	for part in parts:
		var points := PackedVector2Array()
		for point in part:
			points.append(center + point * length)
		canvas.draw_colored_polygon(points, COUNTER_INK)
	if not submarine:
		var mast_x := -0.24 if kind == "BATTLESHIP" else (-0.2 if kind == "CRUISER" else (-0.16 if kind != "TRANSPORT" else -0.07))
		var mast_y := -0.48 if kind == "BATTLESHIP" else (-0.44 if kind == "CRUISER" else (-0.4 if kind != "TRANSPORT" else -0.46))
		canvas.draw_line(center + Vector2(mast_x, mast_y) * length, center + Vector2(mast_x, mast_y - 0.22) * length, COUNTER_INK, maxf(1.0, length * 0.03))
		if kind != "TRANSPORT":
			canvas.draw_line(center + Vector2(-0.6, -0.1) * length, center + Vector2(-0.84, -0.13) * length, COUNTER_INK, maxf(1.0, length * 0.03))
			canvas.draw_line(center + Vector2(0.6, -0.12) * length, center + Vector2(0.84, -0.15) * length, COUNTER_INK, maxf(1.0, length * 0.03))


func _draw_hud(font: Font) -> void:
	draw_rect(Rect2(0, 0, size.x, TOP_BAR), Color("#101b20"))
	draw_rect(Rect2(0, size.y - BOTTOM_BAR, size.x, BOTTOM_BAR), Color("#101b20"))
	draw_string(font, Vector2(18, 32), tr("La Guerra Civil Española (1936)"), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	var labels := {"REINFORCE": tr("Refuerzos"), "MOVE": tr("Movimiento"), "COMBAT": tr("Combate"), "CPU": tr("Turno rival"), "FINISHED": tr("Fin")}
	var date: String = tr(calendar[round_number - 1].date) if round_number <= calendar.size() else ""
	var status := tr("Turno %d/%d · %s · %s · PP %d · Ciudades R%d N%d · PV R%d N%d") % [round_number,
		calendar.size(), date, labels[phase], rules.points.get(player, 0), rules.city_count(REPUBLIC),
		rules.city_count(NATIONALIST), rules.victory_points(REPUBLIC), rules.victory_points(NATIONALIST)]
	draw_string(font, Vector2(18, 56), status, HORIZONTAL_ALIGNMENT_LEFT, size.x - 760, 15, INK)
	var info := message
	if selected >= 0:
		var unit: Dictionary = rules.units[selected]
		info = tr("%s %s · %d PM  |  %s") % [unit.name, counter_label(unit), unit.remaining_movement, message]
	var limit := size.x - (460 if $RecruitKind.visible or $Action.visible else 220)
	draw_string(font, Vector2(18, size.y - 44), info, HORIZONTAL_ALIGNMENT_LEFT, limit, 15, INK)
	draw_string(font, Vector2(18, size.y - 20), tr("Zoom: rueda, pellizco o +/− · 0: encuadrar · Mover: arrastrar o flechas · Espacio: acelerar la IA · F: pantalla completa"),
		HORIZONTAL_ALIGNMENT_LEFT, limit, 12, Color(INK, 0.6))


func _hex(center: Vector2, radius: float) -> PackedVector2Array:
	var vertices := PackedVector2Array()
	for corner in 6:
		vertices.append(center + Vector2.from_angle(PI / 6.0 + corner * TAU / 6.0) * radius)
	return vertices


func _center_text(font: Font, position: Vector2, label: String, font_size: int, color: Color, outline := Color.TRANSPARENT) -> void:
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var origin := position - Vector2(width / 2.0, 0)
	if outline.a > 0:
		canvas.draw_string_outline(font, origin, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(2, font_size / 4), outline)
	canvas.draw_string(font, origin, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _note(event: String) -> void:
	tutorial_events[event] = tutorial_events.get(event, 0) + 1


func _to_menu() -> void:
	generation += 1
	get_tree().change_scene_to_file("res://menu.tscn")


func _quit_game() -> void:
	generation += 1
	if tutorial == null and start_mode in ["GAME", "LOAD"]:
		save_game(true)
	get_tree().quit()


func choose_recruit(kind: int) -> void:
	$RecruitKind.select(kind)


func _start_tutorial() -> void:
	if start_mode == "CHALLENGE":
		tutorial = Challenges.new(self, start_challenge)
	else:
		tutorial = TUTORIALS.get(start_tutorial, TUTORIALS.CAMPAIGN).new(self)
	player = tutorial.side()
	cpu_side = NATIONALIST if player == REPUBLIC else REPUBLIC
	opponent.faction = cpu_side
	rules.load_scenario(map_data, tutorial.scenario(), province_data, road_data)
	opponent.focus = tutorial.ai_focus()
	opponent.attack_column = int(tutorial.data.get("ai_attack_column", 3)) if tutorial.is_challenge() else 3
	rules.manual_faction = player
	round_number = tutorial.start_round()
	tutorial_events.clear()
	trails.clear()
	tutorial_shown = -1
	_start_recorder()
	fit_view()
	_start_player()
	tutorial.start()
	tutorial.update()
	_tutorial_refresh()


func _build_layer_panel() -> void:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.09, 0.11, 0.9)
	style.border_color = Color(INK, 0.35)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -206.0
	panel.offset_right = -22.0
	panel.offset_top = 232.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)
	var title := Label.new()
	title.text = tr("Mostrar en el mapa")
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(INK, 0.75))
	column.add_child(title)
	for entry in [["LAND", tr("Tropas de tierra")], ["AIR", tr("Aviación")], ["NAVAL", tr("Flota")], ["RANGES", tr("Alcance de los aviones")]]:
		var check := CheckBox.new()
		check.text = entry[1]
		check.button_pressed = layers[entry[0]]
		check.focus_mode = Control.FOCUS_NONE
		check.add_theme_font_size_override("font_size", 14)
		check.add_theme_icon_override("unchecked", _box_icon(false))
		check.add_theme_icon_override("checked", _box_icon(true))
		check.toggled.connect(func(pressed: bool):
			layers[entry[0]] = pressed
			queue_redraw())
		column.add_child(check)
	add_child(panel)


func _box_icon(checked: bool) -> ImageTexture:
	var image := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for x in 18:
		for y in 18:
			var border := x < 2 or y < 2 or x > 15 or y > 15
			if border:
				image.set_pixel(x, y, INK)
			elif checked and x >= 4 and y >= 4 and x <= 13 and y <= 13:
				image.set_pixel(x, y, Color("#f0c419"))
	return ImageTexture.create_from_image(image)


func layer_visible(index: int) -> bool:
	return index == selected or index == moving_unit or layers.get(rules.units[index].category, true)


func _build_tutorial_panel() -> void:
	tutorial_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.09, 0.11, 0.95)
	style.border_color = Color("#f0c419")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	tutorial_panel.add_theme_stylebox_override("panel", style)
	tutorial_panel.position = Vector2(12, TOP_BAR + 12)
	tutorial_panel.custom_minimum_size = Vector2(430, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	tutorial_panel.add_child(column)
	tutorial_progress = Label.new()
	tutorial_progress.add_theme_font_size_override("font_size", 13)
	tutorial_progress.add_theme_color_override("font_color", Color(INK, 0.6))
	column.add_child(tutorial_progress)
	tutorial_title = Label.new()
	tutorial_title.add_theme_font_size_override("font_size", 21)
	tutorial_title.add_theme_color_override("font_color", Color("#f0c419"))
	column.add_child(tutorial_title)
	tutorial_text = RichTextLabel.new()
	tutorial_text.bbcode_enabled = true
	tutorial_text.fit_content = true
	tutorial_text.scroll_active = false
	tutorial_text.custom_minimum_size = Vector2(400, 0)
	tutorial_text.add_theme_font_size_override("normal_font_size", 15)
	tutorial_text.add_theme_font_size_override("bold_font_size", 15)
	tutorial_text.add_theme_color_override("default_color", INK)
	column.add_child(tutorial_text)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	tutorial_next = Button.new()
	tutorial_next.text = tr("Siguiente ▸")
	tutorial_next.custom_minimum_size = Vector2(140, 38)
	tutorial_next.pressed.connect(func():
		tutorial.press_next()
		if tutorial.update():
			_tutorial_refresh())
	buttons.add_child(tutorial_next)
	tutorial_play = Button.new()
	tutorial_play.text = tr("Jugar partida completa")
	tutorial_play.custom_minimum_size = Vector2(200, 38)
	tutorial_play.pressed.connect(func():
		if start_mode == "CHALLENGE":
			start_challenge += 1
		else:
			start_mode = "GAME"
			start_side = 1
		get_tree().reload_current_scene())
	buttons.add_child(tutorial_play)
	tutorial_hint = Button.new()
	tutorial_hint.text = tr("Pista")
	tutorial_hint.custom_minimum_size = Vector2(90, 38)
	tutorial_hint.pressed.connect(func():
		tutorial.show_hint = true
		_tutorial_refresh())
	buttons.add_child(tutorial_hint)
	tutorial_retry = Button.new()
	tutorial_retry.text = tr("Reintentar")
	tutorial_retry.custom_minimum_size = Vector2(110, 38)
	tutorial_retry.pressed.connect(func():
		generation += 1
		get_tree().reload_current_scene())
	buttons.add_child(tutorial_retry)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(spacer)
	var leave := Button.new()
	leave.text = tr("Salir")
	leave.custom_minimum_size = Vector2(80, 38)
	leave.pressed.connect(_to_menu)
	buttons.add_child(leave)
	add_child(tutorial_panel)


func _process(delta: float) -> void:
	if tutorial == null:
		return
	pulse_time += delta
	if tutorial.update() or (tutorial.is_challenge() and not tutorial.current().get("final", false) \
			and tutorial.step_text() != tutorial_last_text):
		_tutorial_refresh()
	queue_redraw()


func _tutorial_refresh() -> void:
	var step: Dictionary = tutorial.current()
	var final: bool = step.get("final", false)
	var challenge: bool = tutorial.is_challenge()
	tutorial_progress.text = tutorial.progress_text(round_number)
	if not final:
		tutorial_title.text = tr(step.title)
		tutorial_last_text = tutorial.step_text()
		tutorial_text.text = tutorial_last_text
	tutorial_next.visible = step.get("next", false)
	tutorial_play.visible = final and (not challenge or (tutorial.objectives_done() and tutorial.has_next()))
	tutorial_play.text = tr("Siguiente reto ▸") if challenge else tr("Jugar partida completa")
	tutorial_hint.visible = challenge and not final and not tutorial.show_hint
	tutorial_retry.visible = challenge
	tutorial_panel.reset_size()
	if phase in ["REINFORCE", "MOVE", "COMBAT"] and not dice_rolling and moving_unit < 0:
		$EndTurn.disabled = not tutorial.allows_end_turn()
	if tutorial_shown != tutorial.index:
		tutorial_shown = tutorial.index
		_focus_cells(tutorial.focus())
	queue_redraw()


func _focus_cells(cells: Array[Vector2i]) -> void:
	if cells.is_empty():
		return
	var low := world_center(cells[0])
	var high := low
	for cell in cells:
		var point := world_center(cell)
		low = Vector2(minf(low.x, point.x), minf(low.y, point.y))
		high = Vector2(maxf(high.x, point.x), maxf(high.y, point.y))
	var area := map_area()
	var left := tutorial_panel.position.x + tutorial_panel.size.x + 12 if tutorial_panel != null else area.position.x
	var free := Rect2(left, area.position.y + 10, maxf(200.0, area.end.x - left - 80), area.size.y - 20)
	var span := (high - low) + Vector2.ONE * WORLD_RADIUS * 6
	view_zoom = clampf(minf(free.size.x / span.x, free.size.y / span.y), fit_zoom, 3.2)
	view_offset = free.get_center() - (low + high) / 2.0 * view_zoom
	clamp_view()


func _draw_tutorial_marks(radius: float) -> void:
	if tutorial == null or tutorial.current().get("final", false):
		return
	var glow := 0.5 + 0.5 * sin(pulse_time * 4.0)
	for cell in tutorial.highlight():
		var ring := _hex(screen_center(cell), radius * (1.0 + 0.08 * glow))
		ring.append(ring[0])
		draw_polyline(ring, Color(0, 0, 0, 0.6), maxf(4.0, radius * 0.2), true)
		draw_polyline(ring, Color(1, 1, 1, 0.55 + 0.45 * glow), maxf(2.5, radius * 0.12), true)


func _start_recorder() -> void:
	rules.recorder = null
	if start_mode not in ["CHALLENGE", "GAME"] or not Recorder.enabled():
		return
	var seed_text := OS.get_environment("ESTRATEGIA_DATASET_SEMILLA")
	var campaign := start_mode == "GAME"
	var focus := Vector2i.ZERO
	var details := {}
	if campaign:
		details = {
			"reto": "CAMP", "titulo": "Campaña completa", "bando_reto": player,
			"nivel_ia": int($Difficulty.selected), "ia_rival": true,
			"ronda_inicial": 1, "rondas_reto": calendar.size(), "ciudades_reto": rules.cities.size(),
			"ciudades_iniciales": {"nacional": rules.control.values().count(NATIONALIST),
				"republicano": rules.control.values().count(REPUBLIC)},
			"semilla": int(seed_text) if seed_text != "" else randi() % 1000000,
			"origen": OS.get_environment("ESTRATEGIA_DATASET_ORIGEN") if OS.get_environment("ESTRATEGIA_DATASET_ORIGEN") != "" else "partida"}
	else:
		var focus_cells: Array[Vector2i] = tutorial.marks()
		focus = focus_cells[0] if not focus_cells.is_empty() else tutorial.view()[0]
		details = {
			"reto": tutorial.data.get("id", "R%02d" % (start_challenge + 1)), "titulo": tutorial.data.title,
			"bando_reto": player, "nivel_ia": int(tutorial.data.get("level", 1)), "ia_rival": tutorial.uses_ai(),
			"ronda_inicial": tutorial.start_round(),
			"rondas_reto": tutorial.end_round() - tutorial.start_round(),
			"ciudades_reto": rules.cities.size(),
			"ciudades_iniciales": {"nacional": rules.control.values().count(NATIONALIST),
				"republicano": rules.control.values().count(REPUBLIC)},
			"semilla": int(seed_text) if seed_text != "" else randi() % 1000000,
			"origen": OS.get_environment("ESTRATEGIA_DATASET_ORIGEN") if OS.get_environment("ESTRATEGIA_DATASET_ORIGEN") != "" else "partida"}
	rules.recorder = Recorder.new(rules, self, focus, details, campaign)


func _finish_recorder(winner: String) -> void:
	if rules.recorder == null:
		return
	var path: String = rules.recorder.finish(winner, round_number)
	rules.recorder = null
	if path != "":
		print("Dataset: ", path)


func _exit_tree() -> void:
	_finish_recorder("")


func finish_tutorial(success: bool) -> void:
	if tutorial.is_challenge():
		_finish_recorder(player if success else cpu_side)
	_select(-1)
	var ending: Array[String] = tutorial.ending(success)
	tutorial_title.text = ending[0]
	tutorial_text.text = ending[1]
	message = tr("Reto terminado.") if tutorial.is_challenge() else tr("Tutorial terminado.")
	phase = "FINISHED"
	$EndTurn.disabled = true
	_tutorial_refresh()


func _tutorial_cpu_turn() -> void:
	var token := generation
	phase = "CPU"
	_select(-1)
	_set_busy(true)
	trails.clear()
	rules.move_log.clear()
	message = tr("Turno republicano…")
	queue_redraw()
	if not await _pause(0.5, token):
		return
	rules.reset_movement(cpu_side)
	rules.begin_reinforcements(cpu_side, round_number)
	for action in tutorial.cpu_actions(round_number):
		var index: int = tutorial.unit(action.get("move", action.get("attack", "")))
		if index < 0 or not rules.units[index].alive:
			continue
		var unit: Dictionary = rules.units[index]
		if action.has("move"):
			var goal: Vector2i = action.to
			var best: Vector2i = unit.position
			var options := rules.reachable(index)
			for cell in options:
				if Rules.distance(cell, goal) < Rules.distance(best, goal):
					best = cell
			if best != unit.position and rules.move(index, best):
				message = tr("Movimiento republicano: %s.") % unit.name + _overrun_text()
				if not await _replay_moves(token):
					return
		else:
			var origin: Vector2i = unit.position
			var target: Vector2i = action.target
			if Rules.distance(origin, target) != 1 or not rules.enemy_at(target, cpu_side):
				continue
			if not await _show_attack(origin, target, token):
				return
			var roll := _throw(int(action.get("roll", 0)))
			if not await _roll_dice(roll, tr("Ataque republicano en %s") % place_name(target)):
				return
			var result := rules.attack(origin, target, cpu_side, roll)
			if result.is_empty():
				continue
			_note("cpu_" + result)
			_show_dice_result(result)
			_label_last_attack(result)
			message = tr("Ataque republicano en %s: dado %d · %s") % [place_name(target), roll, result]
			if not rules.air_report.is_empty():
				message += tr(" (%s)") % rules.air_report
			message += _overrun_text()
			queue_redraw()
			if not await _pause(1.6 / speed, token):
				return
	rules.end_turn(cpu_side)
	round_number += 1
	_start_player()
	_tutorial_refresh()
