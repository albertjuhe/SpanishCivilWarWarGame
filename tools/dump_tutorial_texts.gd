extends SceneTree


func _init() -> void:
	var texts: Array[String] = []
	for path in ["res://tutorial.gd", "res://tutorial_economy.gd", "res://tutorial_combat.gd", "res://tutorial_challenges.gd"]:
		var tutorial = load(path).new(null)
		for step in tutorial.steps:
			if step.title is String and not step.title.is_empty() and not step.title.begins_with("Reto "):
				texts.append(step.title)
			if step.text is String and not step.text.is_empty():
				texts.append(step.text)
	print("TEXTS_JSON " + JSON.stringify(texts))
	quit()
