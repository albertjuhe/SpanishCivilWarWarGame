extends RefCounted

const SETTINGS := "user://progreso.cfg"
const LANGUAGES := [["es", "Castellano"], ["en", "English"], ["ca", "Català"]]

static var code := ""
static var translation: Translation
static var unit_rules: Array = []
static var short_rules: Array = []


static func saved() -> String:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	return str(config.get_value("ajustes", "idioma", "es"))


static func save(language: String) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value("ajustes", "idioma", language)
	config.save(SETTINGS)


static func ensure() -> void:
	if code.is_empty():
		apply(saved())


static func apply(language: String) -> void:
	if translation != null:
		TranslationServer.remove_translation(translation)
		translation = null
	code = language
	unit_rules = []
	short_rules = []
	var path := "res://data/lang/%s.json" % language
	if language != "es" and FileAccess.file_exists(path):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		translation = Translation.new()
		translation.locale = language
		for source in data.get("texts", {}):
			translation.add_message(source, data.texts[source])
		TranslationServer.add_translation(translation)
		unit_rules = data.get("unit_names", [])
		short_rules = data.get("short_names", [])
	TranslationServer.set_locale(language)


static func t(text: String) -> String:
	return TranslationServer.translate(text)


static func unit_name(name: String) -> String:
	var result := name
	for rule in unit_rules:
		if rule.size() == 3 and rule[2] == "suffix":
			if result.begins_with(rule[0]):
				result = result.substr(rule[0].length()) + rule[1]
		else:
			result = result.replace(rule[0], rule[1])
	return result


static func short_name(name: String) -> String:
	var result := name
	for rule in short_rules:
		result = result.replace(rule[0], rule[1])
	return result
