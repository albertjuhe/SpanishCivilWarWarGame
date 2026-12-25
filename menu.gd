extends Control

const Board = preload("res://board.gd")
const Challenges = preload("res://tutorial_challenges.gd")
const Lang = preload("res://lang.gd")
const Recorder = preload("res://recorder.gd")
const INK := Color("#f2e8cf")
const ACCENT := Color("#d8485f")

var side_choice: OptionButton
var difficulty_choice: OptionButton
var challenge_choice: OptionButton
var language_choice: OptionButton
var confirm_new: ConfirmationDialog


func _ready() -> void:
	Lang.ensure()
	var background := ColorRect.new()
	background.color = Color("#101b20")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.custom_minimum_size = Vector2(720, 0)
	center.add_child(column)
	column.add_child(_label(tr("LA GUERRA CIVIL ESPAÑOLA"), 44, INK))
	column.add_child(_label("1936 · 1939", 26, ACCENT))
	column.add_child(_label(tr("Juego de estrategia por hexágonos inspirado en el wargame de NAC (1984)"), 16, Color(INK, 0.7)))
	column.add_child(_spacer(8))
	column.add_child(_label(tr("Tutoriales: aprende jugando, paso a paso"), 18, INK))
	var tutorials := HBoxContainer.new()
	tutorials.add_theme_constant_override("separation", 12)
	column.add_child(tutorials)
	var first: Button
	for entry in [["CAMPAIGN", "Campaña", "Todo lo básico:\nmover, atacar,\naviación y flota"],
			["ECONOMY", "Economía", "Los PP: cobrar,\nfortificar y\ncortar suministro"],
			["COMBAT", "Combate", "Proporciones, terreno,\npilas, aviación\ny resultados"]]:
		var choice := _button(tr(entry[1]), tr(entry[2]))
		choice.custom_minimum_size = Vector2(0, 130)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.pressed.connect(_start_tutorial.bind(entry[0]))
		tutorials.add_child(choice)
		if first == null:
			first = choice
	column.add_child(_spacer(2))
	var challenges := Challenges.load_all()
	var solved := mini(Challenges.solved_count(), challenges.size())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	var challenge_button := _button(tr("Retos"), tr("%d pequeñas misiones · %d superadas") % [challenges.size(), solved])
	challenge_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	challenge_button.pressed.connect(_start_challenge)
	row.add_child(challenge_button)
	challenge_choice = OptionButton.new()
	challenge_choice.custom_minimum_size = Vector2(250, 0)
	for number in mini(solved + 1, challenges.size()):
		challenge_choice.add_item("%s%d. %s" % ["✔ " if number < solved else "", number + 1, tr(challenges[number].title)])
	challenge_choice.select(challenge_choice.item_count - 1)
	row.add_child(challenge_choice)
	var saved := Board.saved_summary()
	var games := HBoxContainer.new()
	games.add_theme_constant_override("separation", 12)
	column.add_child(games)
	if not saved.is_empty():
		var side_name := tr("República") if saved.player == Board.REPUBLIC else tr("Nacional")
		var resume := _button(tr("Continuar partida"), tr("Turno %d · Juegas: %s") % [int(saved.round), side_name])
		resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		resume.pressed.connect(_start.bind("LOAD"))
		games.add_child(resume)
	var play := _button(tr("Nueva partida"), tr("Campaña completa de 17 turnos contra el ordenador"))
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.pressed.connect(_new_game.bind(not saved.is_empty()))
	games.add_child(play)
	confirm_new = ConfirmationDialog.new()
	confirm_new.title = tr("Nueva partida")
	confirm_new.dialog_text = tr("Ya tienes una partida guardada. Si empiezas una nueva, se sustituirá al empezar tu primer turno.\n\n¿Empezar una partida nueva?")
	confirm_new.ok_button_text = tr("Empezar nueva")
	confirm_new.cancel_button_text = tr("Cancelar")
	confirm_new.confirmed.connect(_start.bind("GAME"))
	add_child(confirm_new)
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 12)
	options.alignment = BoxContainer.ALIGNMENT_CENTER
	side_choice = OptionButton.new()
	for label in ["Juegas: República", "Juegas: Nacional"]:
		side_choice.add_item(tr(label))
	side_choice.select(Board.start_side)
	side_choice.custom_minimum_size = Vector2(220, 40)
	difficulty_choice = OptionButton.new()
	for label in ["Fácil", "Normal", "Difícil"]:
		difficulty_choice.add_item(tr(label))
	difficulty_choice.select(Board.start_difficulty)
	difficulty_choice.custom_minimum_size = Vector2(160, 40)
	options.add_child(side_choice)
	options.add_child(difficulty_choice)
	column.add_child(options)
	var settings := HBoxContainer.new()
	settings.add_theme_constant_override("separation", 12)
	settings.alignment = BoxContainer.ALIGNMENT_CENTER
	var settings_label := Label.new()
	settings_label.text = tr("Ajustes · Idioma:")
	settings.add_child(settings_label)
	language_choice = OptionButton.new()
	language_choice.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	language_choice.custom_minimum_size = Vector2(180, 40)
	for entry in Lang.LANGUAGES:
		language_choice.add_item(entry[1])
		if entry[0] == Lang.code:
			language_choice.select(language_choice.item_count - 1)
	language_choice.item_selected.connect(_change_language)
	settings.add_child(language_choice)
	column.add_child(settings)
	var dataset := CheckBox.new()
	dataset.text = tr("Guardar mis partidas para entrenar una IA")
	dataset.tooltip_text = tr("Guarda en la carpeta dataset del proyecto, en formato JSON, las jugadas de retos y campañas.")
	dataset.button_pressed = Recorder.enabled()
	dataset.toggled.connect(func(value): Recorder.save_enabled(value))
	var dataset_row := HBoxContainer.new()
	dataset_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dataset_row.add_child(dataset)
	column.add_child(dataset_row)
	column.add_child(_spacer(4))
	var quit := Button.new()
	quit.text = tr("Salir")
	quit.custom_minimum_size = Vector2(0, 40)
	quit.pressed.connect(func(): get_tree().quit())
	column.add_child(quit)
	first.grab_focus()


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	return spacer


func _button(title: String, subtitle: String) -> Button:
	var button := Button.new()
	button.text = "%s\n%s" % [title, subtitle]
	button.custom_minimum_size = Vector2(0, 86)
	button.add_theme_font_size_override("font_size", 20)
	return button


func _change_language(index: int) -> void:
	var language: String = Lang.LANGUAGES[index][0]
	Lang.save(language)
	Lang.apply(language)
	get_tree().reload_current_scene()


func _new_game(ask: bool) -> void:
	if ask:
		confirm_new.popup_centered()
	else:
		_start("GAME")


func _start_challenge() -> void:
	Board.start_challenge = challenge_choice.selected
	_start("CHALLENGE")


func _start_tutorial(kind: String) -> void:
	Board.start_tutorial = kind
	_start("TUTORIAL")


func _start(mode: String) -> void:
	Board.start_mode = mode
	Board.start_side = side_choice.selected
	Board.start_difficulty = difficulty_choice.selected
	get_tree().change_scene_to_file("res://board.tscn")
