extends Node
## Plays the real game scene frame by frame on hand-built ranks: moving,
## captures, the abyss, the Queen's Line, the Hand, promotion, pausing,
## mouse picking, the game over screen and saved records.
##   godot --headless --path . res://tests/gameplay_test.tscn -- --save-profile=gameplay

const DT := 1.0 / 60.0
const PLAIN := {"type": "rank", "obstacles": [], "promo": -1, "deco": []}

var passed := 0
var failed := 0
var game: Node3D


func check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("  ok   ", name)
	else:
		failed += 1
		print("  FAIL ", name, "  ", detail)


func run(seconds: float) -> void:
	for i in int(seconds / DT):
		game.step(DT)


## Starts a run and replaces ranks 1..4 with plain ones so each test builds its own.
func fresh(kind: String) -> void:
	game.start_run(kind)
	game.skip_countdown()
	for r in range(1, 5):
		game.board.set_lane(r, PLAIN)


func _ready() -> void:
	# Start from a clean, known save.
	SaveData.best = {}
	SaveData.best_overall = 0
	SaveData.runs = 0
	SaveData.unlock_all = false
	SaveData.save()

	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	await get_tree().process_frame

	print("Title and countdown")
	check("the game opens on the title", game.state == game.State.TITLE and game.title.visible)
	check("the main menu has no piece buttons, just the menu", game.title.get_node_or_null("Center/Box/Pieces") == null and game.title.play_button.visible)
	game.title.play_requested.emit()
	check("PLAY opens the game setup screen", game.setup.visible and not game.title.visible)
	check("locked pieces show what earns them", (game.setup.buttons["queen"] as Button).text == "RANK 220")
	var only_pawn := true
	for k in ChessMoves.KINDS:
		if SaveData.is_unlocked(k) != (k == "pawn"):
			only_pawn = false
	check("a new game starts with only the pawn", only_pawn and game.setup.selected == "pawn")
	var ladder: Array = ["king", "knight", "bishop", "rook", "queen"].map(func(k: String) -> int: return int(SaveData.UNLOCK_RANK[k]))
	var rising := true
	for i in range(1, ladder.size()):
		if ladder[i] <= ladder[i - 1]:
			rising = false
	check("the rest unlock in order of power, and late (queen at rank 220)", rising and int(SaveData.UNLOCK_RANK["king"]) >= 30 and int(SaveData.UNLOCK_RANK["queen"]) == 220, str(ladder))
	game.setup.close()
	check("BACK returns to the main menu", game.title.visible)
	game.start_run("king")
	check("PLAY starts the countdown", game.state == game.State.COUNTDOWN and not game.title.visible)
	run(0.1)
	check("READY is called first", game.hud.big.text == "READY")
	run(0.7)
	check("then CHESS", game.hud.big.text == "CHESS")
	run(0.7)
	check("then GO!, and play begins", game.hud.big.text == "GO!" and game.state == game.State.PLAY)

	print("Moving")
	fresh("king")
	check("you start on e1", game.player.row == 0 and is_equal_approx(game.player.cx, 4.0))
	check("the camera waits for your first move", is_equal_approx(game.scroll, -1.0))
	run(0.05)
	check("the king has 5 legal moves on rank 0", game.moves.size() == 5, str(game.moves.size()))
	check("a move outside the rules is refused", not game.move_by(0, 2))
	check("a legal move is accepted", game.move_by(0, 1))
	check("you can't move mid-hop", not game.move_by(0, 1))
	run(0.3)
	check("the piece lands a rank up", game.player.row == 1 and not game.player.moving)
	check("the score counts ranks reached", game.best_row == 1 and game.hud.score.text == "1")
	check("the square is shown in chess notation", game.hud.square.text == "e2")
	game.board.set_lane(2, {"type": "rank", "obstacles": [{"col": 4, "kind": "column", "var": 0, "rot": 0.0, "h": 1.0}], "promo": -1, "deco": []})
	check("a column blocks the square", not game.move_by(0, 1))
	check("but not the diagonal", game.move_by(1, 1))
	run(0.3)

	print("Captured on a patrol rank")
	fresh("king")
	game.board.set_lane(1, {"type": "patrol", "dir": 1, "speed": 0.0, "movers": [{"x": 4.0, "kind": "rook"}], "deco": []})
	game.move_by(0, 1)
	run(0.3)
	check("stepping in front of a black rook is checkmate", game.state == game.State.DEAD and game.death_info.cause == "captured" and game.death_info.by == "rook", str(game.death_info))
	run(1.7)
	check("the game over panel says how", game.game_over.visible and game.game_over.cause.text == "TAKEN BY A BLACK ROOK")
	check("and the rank you reached (the square you were taken on counts)", game.game_over.rank.text == "RANK 1", game.game_over.rank.text)
	fresh("king")
	var patrol: Lane = game.board.set_lane(1, {"type": "patrol", "dir": 1, "speed": 2.0, "movers": [{"x": 1.0, "kind": "rook"}], "deco": []})
	game.move_by(0, 1)
	run(0.3)
	check("an empty patrol square is safe for now", game.state == game.State.PLAY)
	run(2.0)
	check("until the rook slides into you", game.state == game.State.DEAD and game.death_info.cause == "captured", str(patrol.movers[0].x))

	print("The abyss")
	fresh("king")
	game.board.set_lane(1, {"type": "abyss", "dir": 1, "speed": 0.0, "platforms": [{"x": 0.5, "len": 1}]})
	game.move_by(0, 1)
	run(0.3)
	check("stepping onto open abyss is a fall", game.state == game.State.DEAD and game.death_info.cause == "void")
	fresh("king")
	var abyss: Lane = game.board.set_lane(1, {"type": "abyss", "dir": 1, "speed": 0.0, "platforms": [{"x": 4.0, "len": 2}]})
	game.move_by(0, 1)
	run(0.3)
	check("landing on a slab is safe", game.state == game.State.PLAY and not game.player.ride.is_empty())
	check("you stand on one of its squares", is_equal_approx(game.player.cx, 3.5) or is_equal_approx(game.player.cx, 4.5), str(game.player.cx))
	abyss.speed = 2.0
	var before: float = game.player.cx
	run(0.5)
	check("the slab carries you", game.player.cx > before + 0.8, "%f -> %f" % [before, game.player.cx])
	run(3.0)
	check("ride it past the i-file and you're swept off", game.state == game.State.DEAD and game.death_info.cause == "edge", str(game.death_info))

	print("The Queen's Line")
	fresh("king")
	game.board.set_lane(1, {"type": "queen_line", "dir": 1, "first": 0.6, "gap_min": 5.0, "gap_max": 6.0, "seed": 3, "deco": []})
	game.move_by(0, 1)
	run(0.3)
	var saw_check := false
	for i in 240:
		game.step(DT)
		if game.hud.check.visible:
			saw_check = true
		if game.state != game.State.PLAY:
			break
	check("the bell gives a CHECK! warning first", saw_check)
	check("then the black queen takes you", game.state == game.State.DEAD and game.death_info.cause == "queen", str(game.death_info))
	fresh("king")
	game.board.set_lane(1, {"type": "queen_line", "dir": 1, "first": 0.5, "gap_min": 5.0, "gap_max": 6.0, "seed": 3, "deco": []})
	run(2.5)
	game.move_by(0, 1)
	run(0.3)
	check("cross after she has passed and you live", game.state == game.State.PLAY)

	print("The Hand")
	fresh("king")
	game.move_by(0, 1)
	run(0.3)
	run(6.0)
	check("the camera creeps on once you've moved", game.scroll > 0.5, str(game.scroll))
	var danger_seen := false
	for i in int(20.0 / DT):
		game.step(DT)
		if game._danger > 0.5:
			danger_seen = true
		if game.state != game.State.PLAY:
			break
	check("dawdling makes the Hand's shadow spread", danger_seen)
	check("then the Hand takes you", game.state == game.State.DEAD and game.death_info.cause == "hand")
	run(3.0)
	check("and carries the piece away", game.player.global_position.y > 5.0, str(game.player.global_position))
	check("REMOVED FROM PLAY", game.game_over.visible and game.game_over.cause.text == "REMOVED FROM PLAY")

	print("Promotion")
	fresh("pawn")
	var promo_lane: Lane = game.board.set_lane(1, {"type": "rank", "obstacles": [], "promo": 4, "deco": []})
	game.move_by(0, 1)
	run(0.3)
	check("a pawn reaching a gold square is promoted", game.player.kind != "pawn", game.player.kind)
	check("the square is used up", promo_lane.promo_col == -1)
	check("records still go to the piece you chose", game.piece == "pawn")

	print("Pause and restart")
	fresh("king")
	game.move_by(0, 1)
	run(0.5)
	game.pause()
	var s: float = game.scroll
	run(2.0)
	check("pausing stops the board and the creep", game.state == game.State.PAUSED and is_equal_approx(game.scroll, s))
	game.resume()
	run(0.2)
	check("resuming carries on", game.state == game.State.PLAY and game.scroll > s)

	print("Leaving the game")
	game.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("switching to another tab or app pauses the run", game.state == game.State.PAUSED)
	game.resume()

	print("Mouse")
	fresh("king")
	run(0.05)
	var target := -1
	for i in game.moves.size():
		if int(game.moves[i].dx) == 1 and int(game.moves[i].dz) == 1:
			target = i
	var screen: Vector2 = game.camera.unproject_position(Vector3(Kit.file_x(5.0), 0.0, -1.0))
	check("clicking a marked square picks that move", game.pick(screen) == target, "%s -> %d (want %d)" % [screen, game.pick(screen), target])
	check("clicking empty sky picks nothing", game.pick(Vector2(240, 2)) == -1)

	print("Brightness")
	var screen_mat := game.filter.material as ShaderMaterial
	check("brightness starts at its default, near the top of the range", is_equal_approx(float(screen_mat.get_shader_parameter("brightness")), SaveData.BRIGHTNESS_DEFAULT) and SaveData.BRIGHTNESS_DEFAULT >= 1.5 and SaveData.BRIGHTNESS_MAX > SaveData.BRIGHTNESS_DEFAULT)
	game.options.open()
	check("the options open on the brightness slider", game.options.brightness.has_focus())
	game.options.brightness.value = 1.5
	check("the slider brightens the picture at once", is_equal_approx(float(screen_mat.get_shader_parameter("brightness")), 1.5) and is_equal_approx(SaveData.brightness, 1.5))
	game.options.brightness.value = 5.0
	check("it can't go past its maximum", is_equal_approx(SaveData.brightness, SaveData.BRIGHTNESS_MAX))
	game.options.brightness.value = 1.5
	game.options.close()
	var opts := ConfigFile.new()
	opts.load(SaveData.path)
	check("brightness is saved", is_equal_approx(float(opts.get_value("settings", "brightness", 0.0)), 1.5))
	SaveData.brightness = SaveData.BRIGHTNESS_DEFAULT
	SaveData.apply_settings()
	game.title.close()

	print("Records and unlocks")
	fresh("knight")
	game.best_row = 30
	game.board.set_lane(1, {"type": "abyss", "dir": 1, "speed": 0.0, "platforms": [{"x": 0.5, "len": 1}]})
	game.player.begin_move({"x": 4.0, "row": 1, "dist": 1})
	run(0.4)
	check("a run is recorded when it ends", SaveData.runs > 0 and SaveData.best_for("knight") == 30, str(SaveData.best))
	check("rank 30 earns the king, but not the knight", SaveData.is_unlocked("king") and not SaveData.is_unlocked("knight"))
	check("the game over panel announces it", "KING" in game.result.get("unlocked", []), str(game.result))
	var reloaded := ConfigFile.new()
	reloaded.load(SaveData.path)
	check("the record is saved to disk", int((reloaded.get_value("progress", "best", {}) as Dictionary).get("knight", 0)) == 30)
	check("the test used an isolated save file", SaveData.path.begins_with("user://test_"))

	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)
