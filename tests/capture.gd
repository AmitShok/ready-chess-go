extends Node
## Renders the README screenshots into docs/screenshots/ (needs a real window,
## not --headless). Each shot is the 480 x 270 console frame scaled 3x.
##   godot --path . res://tests/capture.tscn -- --save-profile=capture

const DT := 1.0 / 60.0
const OUT := "res://docs/screenshots/"

var game: Node3D


func run(seconds: float) -> void:
	for i in int(seconds / DT):
		game.step(DT)


func shot(name: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("  saved ", name)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	SaveData.best = {"knight": 41, "king": 18}
	SaveData.best_overall = 41
	SaveData.runs = 12
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	game._rng.seed = 38
	game.to_title()
	run(1.0)
	await shot("title")

	# A staged opening: plain ranks, a patrol, the abyss and the Queen's Line.
	game._rng.seed = 7
	game.start_run("knight")
	game.skip_countdown()
	var b: Board = game.board
	b.set_lane(1, {"type": "rank", "obstacles": [{"col": 2, "kind": "candles", "var": 0, "rot": 0.4, "h": 1.0}, {"col": 6, "kind": "column", "var": 0, "rot": 0.0, "h": 0.8}], "promo": -1, "deco": [{"x": -3.0, "kind": "obelisk", "h": 1.2, "rot": 0.3, "var": 0}]})
	b.set_lane(2, {"type": "patrol", "dir": 1, "speed": 0.6, "movers": [{"x": 0.5, "kind": "rook"}, {"x": 7.6, "kind": "rook"}], "deco": []})
	b.set_lane(3, {"type": "patrol", "dir": -1, "speed": 0.9, "movers": [{"x": 1.0, "kind": "pawn"}, {"x": 2.05, "kind": "pawn"}, {"x": 3.1, "kind": "pawn"}], "deco": [{"x": 11.0, "kind": "giant", "h": 0.8, "rot": 0.6, "var": 5}]})
	b.set_lane(4, {"type": "rank", "obstacles": [{"col": 2, "kind": "fallen", "var": 4, "rot": 0.7, "h": 1.0}, {"col": 0, "kind": "tomb", "var": 2, "rot": 0.0, "h": 1.0}], "promo": 6, "deco": []})
	b.set_lane(5, {"type": "abyss", "dir": 1, "speed": 0.8, "platforms": [{"x": 1.0, "len": 3}, {"x": 6.5, "len": 2}, {"x": 11.0, "len": 3}]})
	b.set_lane(6, {"type": "abyss", "dir": -1, "speed": 1.1, "platforms": [{"x": 3.5, "len": 4}, {"x": 9.0, "len": 2}]})
	b.set_lane(7, {"type": "rank", "obstacles": [{"col": 3, "kind": "candles", "var": 1, "rot": 1.0, "h": 1.0}], "promo": -1, "deco": []})
	var ql: Lane = b.set_lane(8, {"type": "queen_line", "dir": 1, "first": 3.0, "gap_min": 4.0, "gap_max": 5.0, "seed": 2, "deco": [{"x": -2.5, "kind": "candles", "h": 1.0, "rot": 0.0, "var": 0}]})
	b.set_lane(9, {"type": "rank", "obstacles": [], "promo": -1, "deco": []})
	run(0.4)
	await shot("play_start")
	game.move_by(1, 2)
	run(0.6)
	await shot("patrol")
	game.move_by(1, 2)
	run(0.4)
	await shot("promotion")
	for i in 600:
		game.step(DT)
		if ql.is_warning() and ql.charge_timer < 0.6:
			break
	await shot("queen_line")
	for i in 600:
		game.step(DT)
		if ql.charge_state == "charge" and ql.queen_x > 2.5:
			break
	await shot("queen_charge")
	print("  staged run alive: ", game.player.alive, " as ", game.player.kind)

	# The Hand.
	game._rng.seed = 9
	game.start_run("king")
	game.skip_countdown()
	game.board.set_lane(1, {"type": "rank", "obstacles": [], "promo": -1, "deco": []})
	game.move_by(0, 1)
	run(0.3)
	for i in int(30.0 / DT):
		game.step(DT)
		if game._danger > 0.85:
			break
	await shot("hand_shadow")
	for i in int(30.0 / DT):
		game.step(DT)
		if game.state == game.State.DEAD:
			break
	run(0.85)
	await shot("hand_grab")
	run(2.2)
	await shot("game_over")

	game.to_title()
	game.title.close()
	game.options.open()
	await shot("options")

	# The same opening at the default brightness and turned up, for comparison.
	game.options.close()
	game.title.close()
	game._rng.seed = 7
	game.start_run("knight")
	game.skip_countdown()
	run(0.4)
	await shot("brightness_default")
	SaveData.brightness = 1.6
	SaveData.apply_settings()
	await shot("brightness_1_6")
	SaveData.brightness = SaveData.BRIGHTNESS_DEFAULT
	SaveData.apply_settings()
	# The game setup screen, the shop, and the new modes in play.
	game.to_title()
	game.title.play_requested.emit()
	game.setup.set_mode(true, false)
	game.setup._select("knight")
	run(0.2)
	await shot("setup")
	game.setup.close()
	var wallet := SaveData.coins
	SaveData.coins = 240
	SaveData.powerups = {"hourglass": 1}
	game.title.close()
	game.title.shop_requested.emit()
	await shot("shop")
	game.shop_menu.close()
	SaveData.powerups = {}
	game._rng.seed = 7
	game.start_run("knight", false, false)
	game.skip_countdown()
	game.board.set_lane(1, {"type": "rank", "obstacles": [], "promo": -1, "deco": [], "coins": [{"col": 3, "value": 1}]})
	game.board.set_lane(2, {"type": "patrol", "dir": 1, "speed": 0.4, "movers": [{"x": 0.5, "kind": "rook"}, {"x": 7.5, "kind": "rook"}], "deco": [], "coins": [{"col": 5, "value": 5}]})
	game.board.set_lane(3, {"type": "rank", "obstacles": [{"col": 2, "kind": "column", "var": 0, "rot": 0.0, "h": 0.9}], "promo": -1, "deco": [], "coins": [{"col": 6, "value": 1}]})
	run(0.4)
	await shot("coins")
	game.start_run("king", true, false)
	game.skip_countdown()
	run(0.3)
	await shot("shifting")
	game.start_run("knight", false, true)
	game.skip_countdown()
	run(0.2)
	game.hard_commit(Vector2i(0, 1))
	run(0.1)
	await shot("hard_illegal")
	SaveData.coins = wallet

	# A HUD-free scene for the itch.io cover (tools/make_cover.ps1 adds the logo).
	game._rng.seed = 7
	game.start_run("knight")
	game.skip_countdown()
	var cb: Board = game.board
	cb.set_lane(1, {"type": "rank", "obstacles": [{"col": 1, "kind": "candles", "var": 0, "rot": 0.4, "h": 1.0}, {"col": 7, "kind": "column", "var": 0, "rot": 0.0, "h": 0.8}], "promo": -1, "deco": []})
	cb.set_lane(2, {"type": "patrol", "dir": 1, "speed": 0.0, "movers": [{"x": 2.0, "kind": "rook"}, {"x": 6.0, "kind": "rook"}], "deco": []})
	cb.set_lane(3, {"type": "patrol", "dir": -1, "speed": 0.0, "movers": [{"x": 3.0, "kind": "pawn"}, {"x": 4.05, "kind": "pawn"}, {"x": 5.1, "kind": "pawn"}], "deco": []})
	cb.set_lane(4, {"type": "rank", "obstacles": [{"col": 2, "kind": "fallen", "var": 4, "rot": 0.7, "h": 1.0}], "promo": 6, "deco": []})
	run(0.3)
	game.hud.visible = false
	game.markers.visible = false
	await shot("cover_scene")
	game.hud.visible = true
	game.markers.visible = true

	# Customization: the screen, then whole looks in play.
	SaveData.unlock_all = true
	game.to_title()
	game.title.customize_requested.emit()
	game.customize.pick(4)
	run(0.3)
	await shot("customize_pieces")
	game.customize.show_category(Cosmetics.BOARDS)
	game.customize.pick(3)
	run(0.2)
	await shot("customize_board")
	game.customize.show_category(Cosmetics.SKIES)
	game.customize.pick(2)
	run(1.0)
	await shot("customize_sky")
	game.customize.close()
	for look in [["infernal", "bloodstone", "ashfall"], ["frost_shadow", "frozen", "snowfall"], ["grave_ghost", "overgrown", "wisps"], ["starlight", "gilded", "void"], ["gold_obsidian", "walnut", "crypt"], ["jade_onyx", "ashen", "crypt"]]:
		SaveData.piece_set = look[0]
		SaveData.board_theme = look[1]
		SaveData.background = look[2]
		game.show_equipped()
		game._rng.seed = 11
		game.start_run("knight")
		game.skip_countdown()
		for r in range(1, 4):
			game.board.set_lane(r, {"type": "rank", "obstacles": [], "promo": -1, "deco": []})
		game.move_by(1, 2)
		run(0.5)
		await shot("look_%s" % look[0])
	SaveData.piece_set = "ivory_ebony"
	SaveData.board_theme = "crypt"
	SaveData.background = "crypt"
	SaveData.unlock_all = false
	game.show_equipped()
	# Phones: portrait (19.5:9) and landscape.
	for device in [["portrait", Vector2i(540, 1170)], ["phone_landscape", Vector2i(1170, 540)]]:
		get_window().size = device[1]
		for i in 3:
			await get_tree().process_frame
		game._on_window_resized()
		game.hud.set_touch(true)
		game._rng.seed = 38
		game.to_title()
		run(0.5)
		await shot("%s_title" % device[0])
		game._rng.seed = 7
		game.start_run("knight")
		game.skip_countdown()
		var pb: Board = game.board
		pb.set_lane(1, {"type": "rank", "obstacles": [{"col": 2, "kind": "candles", "var": 0, "rot": 0.4, "h": 1.0}], "promo": -1, "deco": []})
		pb.set_lane(2, {"type": "patrol", "dir": 1, "speed": 0.6, "movers": [{"x": 0.5, "kind": "rook"}, {"x": 7.6, "kind": "rook"}], "deco": []})
		pb.set_lane(3, {"type": "patrol", "dir": -1, "speed": 0.9, "movers": [{"x": 1.0, "kind": "pawn"}, {"x": 2.05, "kind": "pawn"}, {"x": 3.1, "kind": "pawn"}], "deco": []})
		pb.set_lane(4, {"type": "rank", "obstacles": [{"col": 2, "kind": "fallen", "var": 4, "rot": 0.7, "h": 1.0}], "promo": 6, "deco": []})
		pb.set_lane(5, {"type": "abyss", "dir": 1, "speed": 0.8, "platforms": [{"x": 1.0, "len": 3}, {"x": 6.5, "len": 2}]})
		pb.set_lane(6, {"type": "abyss", "dir": -1, "speed": 1.1, "platforms": [{"x": 3.5, "len": 4}, {"x": 9.0, "len": 2}]})
		pb.set_lane(8, {"type": "queen_line", "dir": 1, "first": 0.5, "gap_min": 4.0, "gap_max": 5.0, "seed": 2, "deco": []})
		run(0.4)
		await shot("%s_play" % device[0])
		pb.set_lane(2, {"type": "rank", "obstacles": [], "promo": -1, "deco": []})
		game.move_by(1, 2)
		run(0.6)
		for i in int(20.0 / DT):
			game.step(DT)
			if game._danger > 0.8:
				break
		await shot("%s_hand" % device[0])
		game.to_title()
		game.title.close()
		game.title.customize_requested.emit()
		game.customize.pick(4)
		run(0.3)
		await shot("%s_customize" % device[0])
		game.customize.close()
		game.title.close()
		game.title.play_requested.emit()
		await shot("%s_setup" % device[0])
		game.setup.close()
		game.title.close()
		game.title.shop_requested.emit()
		await shot("%s_shop" % device[0])
		game.shop_menu.close()
		game.title.close()
		game.options.open()
		await shot("%s_options" % device[0])
		game.options.close()
		game.title.close()
		game.game_over.show_result("TAKEN BY A BLACK ROOK", "It never even slowed down.", 12, 40, true, ["MARBLE & RUST SET"])
		await shot("%s_game_over" % device[0])
		game.game_over.close()
	get_window().size = Vector2i(1440, 810)
	print("capture done")
	get_tree().quit()
