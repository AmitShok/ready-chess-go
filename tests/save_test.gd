extends Node
## Saving and loading: every setting and every piece of progress must survive a
## restart, from every way a session can end. Values are checked by reading
## the file back with a separate SaveData instance, the way a fresh launch would.
##   godot --headless --path . res://tests/save_test.tscn -- --save-profile=save

const DT := 1.0 / 60.0
const PLAIN := {"type": "rank", "obstacles": [], "promo": -1, "deco": []}
const SETTINGS := ["master_volume", "sfx_volume", "ambience_volume", "music_volume", "muted", "fullscreen", "screen_shake", "psx_filter", "brightness"]
const PROGRESS := ["best", "best_overall", "runs", "total_ranks", "last_piece", "unlock_all", "stats", "piece_set", "board_theme", "background", "coins", "bought", "powerups", "mode_best", "shifting", "hard"]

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


## A second SaveData reading the same file: what the next launch would see.
func reader() -> Node:
	var r: Node = load("res://scripts/autoload/save_data.gd").new()
	r.path = SaveData.path
	r.load_data()
	return r


func same(a: Variant, b: Variant) -> bool:
	if a is float or b is float:
		return is_equal_approx(float(a), float(b))
	if a is Array and b is Array:
		return str(a) == str(b)   # a typed and a plain array with the same items
	return var_to_str(a) == var_to_str(b)


func wipe() -> void:
	for p in [SaveData.path, SaveData.backup_path(), SaveData.path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func run(seconds: float) -> void:
	for i in int(seconds / DT):
		game.step(DT)


## Plays `kind` up `ranks` plain ranks and leaves the run going.
func climb(kind: String, ranks: int) -> void:
	game.start_run(kind)
	game.skip_countdown()
	for r in range(1, ranks + 2):
		game.board.set_lane(r, PLAIN)
	for i in ranks:
		game.move_by(0, 1)
		run(0.3)


func _ready() -> void:
	check("the test writes to an isolated save file", SaveData.path.begins_with("user://test_"))
	wipe()

	print("Everything round-trips through the file")
	SaveData.master_volume = 0.35
	SaveData.sfx_volume = 0.4
	SaveData.ambience_volume = 0.45
	SaveData.music_volume = 0.55
	SaveData.muted = true
	SaveData.fullscreen = true
	SaveData.screen_shake = false
	SaveData.psx_filter = false
	SaveData.brightness = 1.45
	SaveData.best = {"knight": 33, "pawn": 7}
	SaveData.best_overall = 33
	SaveData.runs = 9
	SaveData.total_ranks = 120
	SaveData.last_piece = "pawn"
	SaveData.unlock_all = true
	SaveData.stats = {"promotions": 4, "crossed_abyss": 31, "deaths_hand": 2}
	SaveData.piece_set = "infernal"
	SaveData.board_theme = "walnut"
	SaveData.background = "void"
	SaveData.coins = 345
	SaveData.bought.assign(["piece:rook", "skies:snowfall"])
	SaveData.powerups = {"hourglass": 2, "lucky": 1}
	SaveData.mode_best = {"shifting": 17, "shifting:pawn": 9, "classic_hard": 4}
	SaveData.shifting = true
	SaveData.hard = true
	SaveData.save()
	var r := reader()
	for n in SETTINGS + PROGRESS:
		check("%s is saved and loaded" % n, same(r.get(n), SaveData.get(n)), "%s vs %s" % [r.get(n), SaveData.get(n)])
	check("unlocks come back with the progress (everything, as UNLOCK EVERYTHING was on)", r.is_unlocked("queen") and Cosmetics.is_unlocked(Cosmetics.find(Cosmetics.PIECES, "starlight"), r))
	r.unlock_all = false
	r.bought.clear()
	check("and without it (or the rook bought), rank 33 earns the bishop but not the rook", r.is_unlocked("bishop") and not r.is_unlocked("rook"))
	r.free()
	check("no temporary file is left behind", not FileAccess.file_exists(SaveData.path + ".tmp"))

	print("Backups and damaged files")
	SaveData.runs = 10
	SaveData.save()
	var bak := ConfigFile.new()
	check("the previous save is kept as a backup", bak.load(SaveData.backup_path()) == OK and int(bak.get_value("progress", "runs", 0)) == 9)
	var f := FileAccess.open(SaveData.path, FileAccess.WRITE)
	f.store_string("\u0000\u0001 this is not a save file [[[")
	f.close()
	r = reader()
	check("a damaged save falls back to the backup", r.runs == 9 and same(r.brightness, 1.45), "runs %d" % r.runs)
	r.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.path))
	r = reader()
	check("a missing save falls back to the backup", r.runs == 9)
	r.free()
	wipe()
	r = reader()
	check("with no save at all, the game starts fresh", r.runs == 0 and r.best.is_empty() and same(r.brightness, SaveData.BRIGHTNESS_DEFAULT) and r.last_piece == "knight")
	r.free()

	print("Browser copy (web builds)")
	SaveData.fake_web_store = true
	SaveData.runs = 21
	SaveData.save()
	wipe()
	r = reader()
	r.fake_web_store = true
	r.load_data()
	check("with the save file and backup gone, the browser copy brings progress back", r.runs == 21, str(r.runs))
	r.free()
	SaveData.runs = 22
	SaveData.save()
	var older := ConfigFile.new()
	older.load(SaveData.path)
	older.set_value("meta", "saved_at", 1.0)
	older.set_value("progress", "runs", 5)
	older.save(SaveData.path)
	r = reader()
	r.fake_web_store = true
	r.load_data()
	check("a newer browser copy beats an older save file", r.runs == 22, str(r.runs))
	r.free()
	var newer := ConfigFile.new()
	newer.load(SaveData.path)
	newer.set_value("meta", "saved_at", Time.get_unix_time_from_system() + 100.0)
	newer.set_value("progress", "runs", 30)
	newer.save(SaveData.path)
	r = reader()
	r.fake_web_store = true
	r.load_data()
	check("and a newer save file beats an older browser copy", r.runs == 30, str(r.runs))
	r.free()
	SaveData.fake_web_store = false
	wipe()

	print("Upgrading old saves")
	var v1 := ConfigFile.new()
	v1.set_value("meta", "version", 1)
	v1.set_value("settings", "brightness", 1.0)
	v1.save(SaveData.path)
	r = reader()
	check("a version 1 save at the old default brightness moves to the new default", same(r.brightness, SaveData.BRIGHTNESS_DEFAULT), str(r.brightness))
	r.free()
	v1.set_value("settings", "brightness", 0.8)
	v1.save(SaveData.path)
	r = reader()
	check("but a brightness the player chose is kept", same(r.brightness, 0.8))
	r.free()
	wipe()

	print("Bad values are cleaned on load")
	var bad := ConfigFile.new()
	bad.set_value("meta", "version", 1)
	bad.set_value("settings", "master_volume", 7.0)
	bad.set_value("settings", "sfx_volume", "loud")
	bad.set_value("settings", "muted", "yes")
	bad.set_value("settings", "brightness", 9.0)
	bad.set_value("progress", "best", {"knight": -4, "queen": 12, "dragon": 50})
	bad.set_value("progress", "best_overall", 3)
	bad.set_value("progress", "runs", -2)
	bad.set_value("progress", "last_piece", "dragon")
	bad.set_value("progress", "stats", {"promotions": -3, "crossed_queen": 4, "made_up": 99})
	bad.set_value("looks", "piece_set", "no_such_set")
	bad.set_value("looks", "board_theme", "gilded")
	bad.set_value("looks", "background", 42)
	bad.set_value("progress", "coins", -50)
	bad.set_value("progress", "bought", ["piece:rook", "piece:dragon", "skies:nowhere", 7, "piece:rook"])
	bad.set_value("progress", "powerups", {"hourglass": 3, "jetpack": 2, "lucky": -1})
	bad.set_value("progress", "mode_best", {"shifting": 8, "speedrun": 99, "classic:dragon": 3, "classic_hard:king": 5})
	bad.save(SaveData.path)
	r = reader()
	check("volumes are clamped to 0..1", same(r.master_volume, 1.0))
	check("a value of the wrong type keeps its default", same(r.sfx_volume, 0.9) and r.muted == false)
	check("brightness is clamped to its range", same(r.brightness, SaveData.BRIGHTNESS_MAX))
	check("unknown pieces and negative bests are dropped", same(r.best, {"queen": 12}), str(r.best))
	check("the overall best is never below a piece's best", r.best_overall == 12)
	check("counters can't go negative", r.runs == 0)
	check("an unknown last piece falls back to the knight", r.last_piece == "knight")
	check("bad challenge counters are dropped", same(r.stats, {"crossed_queen": 4}), str(r.stats))
	check("an unknown look falls back to the default", r.piece_set == "ivory_ebony" and r.background == "crypt")
	check("a look that isn't earned (yet) falls back to the default", r.board_theme == "crypt")
	check("the wallet can't go negative", r.coins == 0)
	check("unknown or repeated purchases are dropped", same(r.bought, ["piece:rook"]), str(r.bought))
	check("unknown power-ups and negative counts are dropped", same(r.powerups, {"hourglass": 3}), str(r.powerups))
	check("unknown modes and pieces are dropped from the mode bests", same(r.mode_best, {"shifting": 8, "classic_hard:king": 5}), str(r.mode_best))
	r.free()
	wipe()

	print("Saving from the game itself")
	SaveData.best = {}
	SaveData.best_overall = 0
	SaveData.runs = 0
	SaveData.total_ranks = 0
	SaveData.muted = false
	SaveData.save()
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	await get_tree().process_frame

	game.title.close()
	game.options.open()
	game.options.music.value = 0.2
	r = reader()
	check("an options change is saved at once (no need to press BACK)", same(r.music_volume, 0.2))
	r.free()
	game.options.filter.button_pressed = false
	r = reader()
	check("toggles are saved at once too", r.psx_filter == false)
	r.free()
	game.options.close()

	Sfx.toggle_mute()
	r = reader()
	check("mute (M) is remembered", r.muted == true)
	r.free()
	Sfx.toggle_mute()

	game.start_run("pawn")
	r = reader()
	check("the piece you pick is remembered as soon as you start", r.last_piece == "pawn")
	r.free()

	climb("king", 2)
	game.start_run("king")   # R: restart mid-run
	r = reader()
	check("restarting mid-run still records the run's best rank", r.best_for("king") == 2, str(r.best))
	r.free()

	climb("king", 3)
	game.pause()
	game.to_title()          # Pause > RESIGN
	r = reader()
	check("resigning records the run", r.best_for("king") == 3, str(r.best))
	r.free()

	climb("king", 4)
	game.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)   # closing the window
	r = reader()
	check("closing the window mid-run records the run", r.best_for("king") == 4, str(r.best))
	r.free()

	var runs_before := SaveData.runs
	game.start_run("king")
	game.skip_countdown()
	game.start_run("king")
	check("a run with no moves made isn't counted", SaveData.runs == runs_before, "%d -> %d" % [runs_before, SaveData.runs])

	climb("king", 1)
	game.board.set_lane(2, {"type": "abyss", "dir": 1, "speed": 0.0, "platforms": [{"x": 0.5, "len": 1}]})
	game.move_by(0, 1)
	run(0.4)
	r = reader()
	check("a run that ends in checkmate is recorded", game.state == game.State.DEAD and r.runs == SaveData.runs and r.total_ranks == SaveData.total_ranks)
	r.free()
	var runs_dead := SaveData.runs
	game.start_run("king")
	check("and isn't recorded twice when you play again", SaveData.runs == runs_dead)

	wipe()
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)
