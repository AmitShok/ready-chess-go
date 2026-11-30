extends Node
## Modes, coins and the shop, played on the real game scene:
## the main menu and game setup screen, Shifting, Hard (illegal-move penalty),
## coins on the board, the wallet, the Shop and its power-ups, buying looks,
## per-mode bests, and the brightness / enemy-contrast changes.
##   godot --headless --path . res://tests/modes_test.tscn -- --save-profile=modes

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


func fresh(kind: String, shifting := false, hard := false, lanes := 6) -> void:
	game.start_run(kind, shifting, hard)
	game.skip_countdown()
	for r in range(1, lanes + 1):
		game.board.set_lane(r, PLAIN)
	run(0.05)


func coin_lane(col: int, value: int) -> Dictionary:
	return {"type": "rank", "obstacles": [], "promo": -1, "deco": [], "coins": [{"col": col, "value": value}]}


func _ready() -> void:
	SaveData.reset_progress()
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	await get_tree().process_frame

	print("Look of the game")
	check("brightness defaults near the top of its range", is_equal_approx(SaveData.brightness, SaveData.BRIGHTNESS_DEFAULT) and SaveData.BRIGHTNESS_DEFAULT >= 1.5)
	var rim: Color = (Kit.mat("ebony") as ShaderMaterial).get_shader_parameter("rim_color")
	check("the black pieces have a rim light so they stand out from the board", rim.r + rim.g + rim.b > 0.5, str(rim))
	var player_rim: Color = (Kit.mat("ivory") as ShaderMaterial).get_shader_parameter("rim_color")
	check("your own piece doesn't need one", player_rim.r + player_rim.g + player_rim.b < 0.01)

	print("Main menu and game setup")
	check("the main menu is a clean column: play, customize, shop, options", game.title.visible and game.title.shop_button.visible and game.title.customize_button.visible)
	game.title.play_requested.emit()
	check("PLAY opens game setup", game.setup.visible)
	game.setup.set_mode(true, false)
	check("Shifting can be chosen", game.setup.shifting and game.setup.shifting_button.button_pressed and not game.setup.classic_button.button_pressed)
	game.setup.set_mode(true, true)
	check("Hard can be added to it", game.setup.hard and game.setup.hard_button.text == "HARD: ON")
	game.setup.set_mode(false, false)
	check("and both switched back", not game.setup.shifting and not game.setup.hard)
	var got := []
	game.setup.start_requested.connect(func(k: String, s: bool, h: bool) -> void: got.append([k, s, h]), CONNECT_ONE_SHOT)
	game.setup.set_mode(true, true)
	game.setup.start()
	check("START begins the run with the chosen piece and modes", got.size() == 1 and got[0] == ["pawn", true, true] and game.state == game.State.COUNTDOWN and game.shifting and game.hard, str(got))
	check("and the choice is remembered", SaveData.shifting and SaveData.hard)
	check("and no menu is left on screen over the game", not game.title.visible and not game.setup.visible and game.hud.visible)

	print("Shifting mode")
	fresh("king", true, false)
	check("the HUD announces the next piece", game.hud.shift.visible and game.hud.shift.text.begins_with("SHIFT IN 4"), game.hud.shift.text)
	var announced: String = game.next_kind
	check("and it's a different piece", announced != "king" and announced in ChessMoves.KINDS)
	for i in 3:
		game.board.set_lane(game.player.row + 1, PLAIN)
		game.move_by(0, 1)
		run(0.3)
	check("three moves in, still the king", game.player.kind == "king" and game.hud.shift.text.begins_with("SHIFT IN 1"), game.hud.shift.text)
	var moved := false
	game.refresh_moves()
	for m in game.moves:
		if int(m.dz) > 0:
			game.board.set_lane(int(m.row), PLAIN)
	game.refresh_moves()
	for m in game.moves:
		if int(m.dz) > 0:
			moved = game.commit_move(game.moves.find(m))
			break
	run(0.4)
	check("on the fourth move you become the announced piece", moved and game.player.kind == announced, "%s vs %s" % [game.player.kind, announced])
	check("and a new one is announced", game.next_kind != announced and game.shift_left == game.SHIFT_EVERY)

	print("Hard mode")
	fresh("king", false, true)
	run(0.05)
	var shown := 0
	for m in game.markers._marks:
		if m.visible:
			shown += 1
	check("no legal squares are marked, only the cursor", shown == 1, str(shown))
	var scroll_before: float = game.scroll
	game.hard_commit(Vector2i(0, 2))
	check("an illegal move (a king two squares) is refused", game.player.row == 0 and not game.player.moving)
	check("and the Hand lurches a rank closer", is_equal_approx(game.scroll, scroll_before + game.HARD_PENALTY), "%f -> %f" % [scroll_before, game.scroll])
	check("with a warning", game.hud.toast_label.text == "ILLEGAL MOVE")
	check("the cursor stays on the square you tried", game.hard_aim == Vector2i(0, 2))
	game.aim(Vector2i(1, 0))
	game.aim(Vector2i(0, -1))
	check("and moves freely, square by square", game.hard_aim == Vector2i(1, 1), str(game.hard_aim))
	check("a legal move still works", game.hard_commit(Vector2i(0, 1)))
	run(0.3)
	check("and lands", game.player.row == 1)
	var tapped: Variant = game.pick_square(game.camera.unproject_position(Vector3(Kit.file_x(6.0), 0, -3.0)))
	check("clicking any square finds it, legal or not", tapped == Vector2i(2, 2), str(tapped))

	print("Coins")
	fresh("king")
	game.board.set_lane(1, coin_lane(4, 1))
	game.board.set_lane(2, coin_lane(4, LaneGen.GEM_VALUE))
	check("coins lie on the board", game.board.lane(1).coins.has(4))
	game.move_by(0, 1)
	run(0.3)
	check("landing on a coin picks it up", game.run_coins == 1 and not game.board.lane(1).coins.has(4) and game.hud.coins.text == "1")
	game.move_by(0, 1)
	run(0.3)
	check("a red gem is worth 5", game.run_coins == 6)
	var wallet_before := SaveData.coins
	game.start_run("king")
	check("coins are banked when the run ends", SaveData.coins == wallet_before + 6, "%d -> %d" % [wallet_before, SaveData.coins])
	var gen := LaneGen.new(5)
	var coins_seen := 0
	var gems_seen := 0
	for r in 400:
		for c in gen.spec_for(r).coins:
			coins_seen += 1
			if int(c.value) == LaneGen.GEM_VALUE:
				gems_seen += 1
	check("the board generator scatters coins and the odd gem", coins_seen > 40 and gems_seen > 0, "%d coins, %d gems" % [coins_seen, gems_seen])

	print("The shop")
	SaveData.coins = 10
	game.to_title()
	game.title.shop_requested.emit()
	check("SHOP opens the shop", game.shop_menu.visible)
	game.shop_menu.buy(1)
	check("you can't buy what you can't afford", SaveData.coins == 10 and int(SaveData.powerups.get("hourglass", 0)) == 0 and game.shop_menu.status.text.begins_with("NOT ENOUGH"))
	SaveData.coins = 2000
	game.shop_menu.buy(0)
	game.shop_menu.buy(1)
	game.shop_menu.buy(2)
	check("power-ups can be bought", SaveData.coins == 2000 - 40 - 25 - 20 and SaveData.powerups == {"second_chance": 1, "hourglass": 1, "lucky": 1}, str(SaveData.powerups))
	check("the shop sells every piece but the pawn, steeply", game.shop_menu.PIECES == ["king", "knight", "bishop", "rook", "queen"] and int(Shop.PIECE_PRICES["queen"]) >= 1500)
	game.shop_menu.buy(7)
	check("a piece can be bought before its rank", SaveData.is_unlocked("queen") and SaveData.coins == 1915 - int(Shop.PIECE_PRICES["queen"]))
	check("and then shows as owned", (game.shop_menu.rows[7].get_node("Buy") as Button).disabled)
	game.shop_menu.close()

	print("Power-ups in play")
	fresh("king")
	check("one of each owned power-up is used for the run", game.run_powerups.size() == 3 and SaveData.powerups.is_empty())
	check("and shown on the HUD", game.hud.powerups_box.get_child_count() == 3)
	game.board.set_lane(1, coin_lane(4, 1))
	game.move_by(0, 1)
	run(0.3)
	check("Lucky Coin doubles coins", game.run_coins == 2)
	var s0: float = game.scroll
	run(1.0)
	var creep: float = game.scroll - s0
	check("Hourglass slows the Hand's creep", creep < game.CREEP_BASE * 0.7, str(creep))
	game.board.set_lane(2, {"type": "patrol", "dir": 1, "speed": 0.0, "movers": [{"x": 4.0, "kind": "rook"}], "deco": []})
	game.move_by(0, 1)
	run(0.3)
	check("Second Chance: taken by a rook, you rise again", game.state == game.State.PLAY and game.player.alive, str(game.state))
	check("on a safe square, briefly untouchable", game.invuln > 0.0 and game.board.lane(game.player.row).type == LaneGen.RANK)
	check("and it's used up", not game.run_powerups.has("second_chance"))
	run(2.5)
	game.board.set_lane(game.player.row + 1, {"type": "patrol", "dir": 1, "speed": 0.0, "movers": [{"x": game.player.cx, "kind": "rook"}], "deco": []})
	game.move_by(0, 1)
	run(0.3)
	check("the second time, it's checkmate", game.state == game.State.DEAD)
	run(2.0)
	check("the checkmate panel shows the mode and the coins", game.game_over.mode.text == "CLASSIC" and game.game_over.coins.text == "+2 COINS")

	print("Bests per mode")
	SaveData.reset_progress()
	fresh("king", true, true)
	game.move_by(0, 1)
	run(0.3)
	game.start_run("king", false, false)
	check("a Shifting + Hard run records its own best", SaveData.best_in("shifting_hard", "king") == 1 and SaveData.best_in("shifting_hard") == 1)
	check("but not the Classic per-piece best", SaveData.best_for("king") == 0)

	print("Buying looks")
	SaveData.coins = 100
	game.to_title()
	game.title.customize_requested.emit()
	game.customize.show_category(Cosmetics.SKIES)
	game.customize.pick(1)
	check("a locked look offers BUY", game.customize.buy_button.visible and game.customize.buy_button.text.begins_with("BUY 50"))
	game.customize.buy()
	check("buying it unlocks and equips it", SaveData.background == "snowfall" and SaveData.coins == 50 and not game.customize.buy_button.visible)
	game.customize.pick(5)
	game.customize.buy()
	check("not enough coins: nothing happens", SaveData.background == "snowfall" and SaveData.coins == 50 and game.customize.status.text.begins_with("NOT ENOUGH"))
	game.customize.close()

	SaveData.reset_progress()
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)
