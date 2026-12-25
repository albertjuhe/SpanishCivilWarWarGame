extends SceneTree

const SEED_BLOCK := 1_000_000
const SEED_PER_CHALLENGE := 10_000

var board


func frames(count := 3) -> void:
	for step in count:
		await process_frame


func settle() -> void:
	var guard := 0
	while (board.dice_rolling or board.moving_unit >= 0) and guard < 20000:
		await process_frame
		guard += 1
	await frames(3)


func challenge_numbers(text: String, total: int) -> Array[int]:
	var numbers: Array[int] = []
	for part in text.split(",", false):
		if "-" in part:
			var bounds := part.split("-")
			for number in range(int(bounds[0]), int(bounds[1]) + 1):
				numbers.append(number)
		else:
			numbers.append(int(part))
	return numbers.filter(func(number): return number >= 1 and number <= total)


func setting(name: String, fallback: String) -> String:
	var value := OS.get_environment(name)
	return value if value != "" else fallback


func _init() -> void:
	var total: int = load("res://tutorial_challenges.gd").load_all().size()
	var numbers := challenge_numbers(setting("RETOS", "1-%d" % total), total)
	var games := int(setting("PARTIDAS", "5"))
	var base_seed := int(setting("SEMILLA", "1"))
	var first_game := int(setting("PARTIDA_INICIAL", "0"))
	var levels := Array(setting("NIVELES_BOT", "0,1,2").split(",", false)).map(func(level): return int(level))
	var exploration := float(setting("EXPLORACION", "0.15"))
	OS.set_environment("ESTRATEGIA_DATASET", "1")
	OS.set_environment("ESTRATEGIA_DATASET_ORIGEN", "bot")
	var wins := 0
	var played := 0
	for number in numbers:
		for game in games:
			var seed := base_seed * SEED_BLOCK + (number - 1) * SEED_PER_CHALLENGE + first_game + game
			var level: int = levels[game % levels.size()]
			var won: bool = await play(number - 1, seed, level, exploration)
			played += 1
			wins += 1 if won else 0
			print("R%02d partida %d semilla %d bot nivel %d -> %s" % [number, first_game + game + 1, seed, level, "gana" if won else "pierde"])
	print("Hecho: %d partidas, %d ganadas por el bando del reto." % [played, wins])
	quit()


func play(index: int, seed: int, level: int, exploration: float) -> bool:
	OS.set_environment("ESTRATEGIA_DATASET_SEMILLA", str(seed))
	var Board = load("res://board.gd")
	Board.start_mode = "CHALLENGE"
	Board.start_challenge = index
	board = load("res://board.tscn").instantiate()
	root.add_child(board)
	await frames(5)
	board.speed = 200.0
	board.random.seed = seed
	board.rules.random.seed = seed + 7
	board.opponent.exploration = exploration
	var tutorial = board.tutorial
	var loops := 0
	while not tutorial.current().get("final", false) and loops < 40:
		loops += 1
		var enemy: String = board.cpu_side
		board.cpu_side = board.player
		board.opponent.faction = board.player
		board.rules.manual_faction = ""
		board.set_process(false)
		var saved_level = tutorial.data.get("level", 1)
		tutorial.data.level = level
		await board._cpu_turn()
		tutorial.data.level = saved_level
		await settle()
		board.round_number -= 1
		board.set_process(true)
		board.cpu_side = enemy
		board.opponent.faction = enemy
		board.rules.manual_faction = board.player
		board.phase = "COMBAT"
		await frames(4)
		if tutorial.current().get("final", false):
			break
		board.rules.pending_advance.clear()
		if tutorial.uses_ai():
			await board._cpu_turn()
		else:
			await board._tutorial_cpu_turn()
		await settle()
		await frames(4)
	var won: bool = tutorial.won()
	if board.rules.recorder != null:
		board._finish_recorder(board.player if won else board.cpu_side)
	board.queue_free()
	await frames(3)
	return won
