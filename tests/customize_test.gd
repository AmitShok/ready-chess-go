extends Node
## Customization: the catalog, challenges and how they're earned in play,
## UNLOCK EVERYTHING and RESET PROGRESS (with their confirmations), looks
## applied to the live world, and the Customize screen.
##   godot --headless --path . res://tests/customize_test.tscn -- --save-profile=customize

const DT := 1.0 / 60.0
const PLAIN := {"type": "rank", "obstacles": [], "promo": -1, "deco": []}
const KNOWN_STATS := ["best", "runs", "ranks"]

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


func reader() -> Node:
	var r: Node = load("res://scripts/autoload/save_data.gd").new()
	r.path = SaveData.path
	r.load_data()
	return r


func unlocked_count(cat: String) -> int:
	var n := 0
	for it in Cosmetics.items(cat):
		if Cosmetics.is_unlocked(it):
			n += 1
	return n


func _ready() -> void:
	SaveData.brightness = SaveData.BRIGHTNESS_DEFAULT
	SaveData.reset_progress()

	print("Catalog")
	check("9 piece sets, 7 boards, 6 skies", Cosmetics.PIECE_SETS.size() == 9 and Cosmetics.BOARD_THEMES.size() == 7 and Cosmetics.BACKGROUNDS.size() == 6)
	var ok_ids := true
	var ok_challenges := true
	var ok_defaults := true
	for cat in Cosmetics.CATEGORIES:
		var seen := {}
		var list := Cosmetics.items(cat)
		if not (list[0].challenge as Array).is_empty():
			ok_defaults = false
		for i in list.size():
			var it: Dictionary = list[i]
			if seen.has(it.id):
				ok_ids = false
			seen[it.id] = true
			var c: Array = it.challenge
			if i > 0:
				var stat: String = c[0] if c.size() == 3 else ""
				var known: bool = stat in KNOWN_STATS or stat in Cosmetics.STAT_KEYS or (stat.begins_with("best_") and stat.trim_prefix("best_") in ChessMoves.KINDS)
				if not known or int(c[1]) <= 0:
					ok_challenges = false
	check("ids are unique in every category", ok_ids)
	check("the first item of each category is the free default", ok_defaults)
	check("every other item has a valid challenge", ok_challenges)
	var ok_assets := true
	var missing := []
	for s in Cosmetics.PIECE_SETS:
		for side in ["player", "enemy"]:
			if not ResourceLoader.exists("res://assets/textures/" + s[side].tex):
				ok_assets = false
				missing.append(s[side].tex)
		for k in ChessMoves.KINDS:
			if not ResourceLoader.exists("res://assets/models/piece_%s%s.res" % [k, s.style]):
				ok_assets = false
				missing.append("piece_%s%s" % [k, s.style])
	for b in Cosmetics.BOARD_THEMES:
		for t in b.tiles:
			if not ResourceLoader.exists("res://assets/textures/%s.png" % t):
				ok_assets = false
				missing.append(t)
	check("every texture and mesh the catalog names exists", ok_assets, str(missing))

	print("Challenges")
	check("a new game has only the defaults", unlocked_count(Cosmetics.PIECES) == 1 and unlocked_count(Cosmetics.BOARDS) == 1 and unlocked_count(Cosmetics.SKIES) == 1)
	SaveData.runs = 5
	check("5 runs earn the Snowfall sky", Cosmetics.is_unlocked(Cosmetics.find(Cosmetics.SKIES, "snowfall")))
	var bone := Cosmetics.find(Cosmetics.PIECES, "bone_blood")
	check("but not Bone & Blood yet", not Cosmetics.is_unlocked(bone))
	check("a locked item shows its progress", Cosmetics.progress_text(bone) == "Play 10 runs (5/10)", Cosmetics.progress_text(bone))
	var res := SaveData.record_run("knight", 3, {"crossed_abyss": 30, "nonsense": 9})
	check("a run's counters unlock what they earn", "MARBLE & RUST SET" in res.unlocked, str(res.unlocked))
	check("unknown counters are ignored", not SaveData.stats.has("nonsense"))
	check("a locked look can't be equipped", not SaveData.equip(Cosmetics.PIECES, "infernal") and SaveData.piece_set == "ivory_ebony")
	check("an earned look can", SaveData.equip(Cosmetics.PIECES, "marble_rust"))
	var r := reader()
	check("the equipped look and the counters are saved", r.piece_set == "marble_rust" and int(r.stats.get("crossed_abyss", 0)) == 30)
	r.free()

	print("Unlock everything and reset")
	SaveData.brightness = 1.3
	SaveData.unlock_everything()
	check("UNLOCK EVERYTHING opens every piece and look", unlocked_count(Cosmetics.PIECES) == 9 and unlocked_count(Cosmetics.BOARDS) == 7 and unlocked_count(Cosmetics.SKIES) == 6 and SaveData.is_unlocked("queen"))
	check("it is saved", reader().unlock_all)
	SaveData.reset_progress()
	check("RESET PROGRESS locks it all again", unlocked_count(Cosmetics.PIECES) == 1 and not SaveData.is_unlocked("bishop"))
	check("and wipes bests, runs and counters", SaveData.best_overall == 0 and SaveData.runs == 0 and SaveData.stats.is_empty())
	check("and puts the default looks back", SaveData.piece_set == "ivory_ebony" and SaveData.board_theme == "crypt" and SaveData.background == "crypt")
	check("but keeps the settings", is_equal_approx(SaveData.brightness, 1.3))
	SaveData.brightness = SaveData.BRIGHTNESS_DEFAULT
	SaveData.save()

	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	await get_tree().process_frame

	print("Looks on the world")
	game.show_look(Cosmetics.PIECES, "gold_obsidian")
	await get_tree().process_frame
	var ivory := Kit.mat("ivory") as ShaderMaterial
	var ebony := Kit.mat("ebony") as ShaderMaterial
	check("a set repaints your piece (gold with a sweeping sheen)", int(ivory.get_shader_parameter("effect")) == Cosmetics.FX_SHEEN and str((ivory.get_shader_parameter("albedo_tex") as Texture2D).resource_path).ends_with("gold.png"))
	check("and the black pieces", int(ebony.get_shader_parameter("effect")) == Cosmetics.FX_SHEEN)
	check("and recarves your piece in its style", game.player.model.body.mesh.resource_path.ends_with("_gothic.res"), game.player.model.body.mesh.resource_path)
	var enemy: PieceModel = null
	for n in get_tree().get_nodes_in_group("piece_models"):
		if (n as PieceModel).black:
			enemy = n
			break
	check("and the black pieces too, eyes and all", enemy != null and enemy.body.mesh.resource_path.ends_with("_gothic.res") and enemy.body.get_child_count() == 2)
	var statue_ok := true
	for n in get_tree().get_nodes_in_group("piece_models"):
		var pm := n as PieceModel
		if pm.body_material != "" and pm.body.mesh.resource_path.contains("_gothic"):
			statue_ok = false
	check("statues and the promotion crown keep their own shape", statue_ok)
	game.show_look(Cosmetics.PIECES, "infernal")
	await get_tree().process_frame
	var sparks := 0
	for c in game.player.model.get_children():
		if c is CPUParticles3D:
			sparks += 1
	check("Infernal gives your piece glowing lava and embers", int(ivory.get_shader_parameter("effect")) == Cosmetics.FX_LAVA and sparks == 1)
	game.show_look(Cosmetics.PIECES, "grave_ghost")
	check("Grave & Ghost makes your piece a flickering ghost", int(ivory.get_shader_parameter("effect")) == Cosmetics.FX_GHOST)
	game.show_look(Cosmetics.PIECES, "starlight")
	check("Starlight fills it with stars", int(ivory.get_shader_parameter("effect")) == Cosmetics.FX_STARS)
	game.show_look(Cosmetics.PIECES, "ivory_ebony")
	await get_tree().process_frame
	var plain_sparks := 0
	for c in game.player.model.get_children():
		if c is CPUParticles3D:
			plain_sparks += 1
	check("the default set has no effects or sparks", int(ivory.get_shader_parameter("effect")) == 0 and plain_sparks == 0 and not game.player.model.body.mesh.resource_path.contains("_gothic") and not game.player.model.body.mesh.resource_path.contains("_rune"))
	game.show_look(Cosmetics.BOARDS, "frozen")
	check("a board retextures every square", str((Kit.mat("tile_bone") as ShaderMaterial).get_shader_parameter("albedo_tex").resource_path).ends_with("tile_frozen_light.png") and str((Kit.mat("tile_blood_ebony") as ShaderMaterial).get_shader_parameter("albedo_tex").resource_path).ends_with("tile_frozen_blood_dark.png"))
	game.show_look(Cosmetics.SKIES, "void")
	var env: Environment = game.world_env.environment
	check("a sky changes the fog and light", env.fog_light_color.is_equal_approx(Cosmetics.find(Cosmetics.SKIES, "void").fog) and is_equal_approx(env.fog_density, 0.028))
	check("and what drifts in the air", game.atmosphere.kind == "stars" and game.atmosphere._emitter != null)
	game.show_equipped()
	check("the default Crypt sky is still there, with nothing in the air", env.fog_light_color.is_equal_approx(Color(0.035, 0.035, 0.05)) and game.atmosphere._emitter == null)

	print("The Customize screen")
	game.title.customize_requested.emit()
	check("CUSTOMIZE opens the screen and slides the board aside", game.customize.visible and game.view_shift.is_equal_approx(game.VIEWS[game.view].customize_shift))
	check("it opens on the piece sets, with the equipped one marked", game.customize.category == Cosmetics.PIECES and (game.customize.grid.get_child(0) as Button).button_pressed)
	check("locked items show a padlock", (game.customize.grid.get_child(1) as Button).icon != null)
	game.customize.pick(7)
	check("picking a locked set previews it on the board", Looks.shown[Cosmetics.PIECES] == "infernal")
	check("but doesn't equip it, and says how to earn it", SaveData.piece_set == "ivory_ebony" and game.customize.status.text.begins_with("LOCKED - Reach rank 150"), game.customize.status.text)
	game.customize.show_category(Cosmetics.SKIES)
	check("switching tabs puts the equipped set back", Looks.shown[Cosmetics.PIECES] == "ivory_ebony")
	check("the sky tab lists six skies", (game.customize.grid.get_child(5) as Button).visible and not (game.customize.grid.get_child(6) as Button).visible)
	game.customize.close()
	check("BACK returns to the title with the board centred", game.title.visible and game.view_shift.is_equal_approx(Vector3.ZERO))

	print("Options: unlock and reset")
	game.title.options_requested.emit()
	game.options.unlock_button.pressed.emit()
	check("UNLOCK EVERYTHING asks first, with NO selected", game.options.confirm.visible and game.options.no_button.has_focus())
	game.options.answer(false)
	check("NO leaves everything locked", not SaveData.unlock_all and not game.options.confirm.visible)
	game.options.unlock_button.pressed.emit()
	game.options.answer(true)
	check("YES unlocks everything", SaveData.unlock_all and game.options.unlock_button.disabled and game.options.unlock_button.text == "ALL UNLOCKED")
	game.setup.refresh()
	check("and the setup screen shows every piece", (game.setup.buttons["queen"] as Button).text == "QUEEN")
	game.options.close()
	game.title.customize_requested.emit()
	game.customize.pick(8)
	check("any look can now be equipped", SaveData.piece_set == "starlight" and reader().piece_set == "starlight")
	game.customize.close()
	game.title.options_requested.emit()
	game.options.reset_button.pressed.emit()
	check("RESET PROGRESS asks first", game.options.confirm.visible and game.options.question.text.begins_with("RESET ALL PROGRESS"))
	game.options.answer(true)
	check("YES resets: locked again and default looks back on the board", not SaveData.unlock_all and SaveData.piece_set == "ivory_ebony" and Looks.shown[Cosmetics.PIECES] == "ivory_ebony")
	game.setup.refresh()
	check("the setup screen locks the queen again", (game.setup.buttons["queen"] as Button).text == "RANK 220")
	check("the unlock button is offered again", not game.options.unlock_button.disabled)
	game.options.close()

	print("Challenge counters in play")
	game.start_run("king")
	game.skip_countdown()
	game.board.set_lane(1, {"type": "patrol", "dir": 1, "speed": 0.0, "movers": [{"x": -8.0, "kind": "rook"}], "deco": []})
	game.board.set_lane(2, {"type": "abyss", "dir": 1, "speed": 0.0, "platforms": [{"x": 4.0, "len": 3}]})
	game.board.set_lane(3, {"type": "queen_line", "dir": 1, "first": 99.0, "gap_min": 5.0, "gap_max": 6.0, "seed": 1, "deco": []})
	game.board.set_lane(4, PLAIN)
	game.board.set_lane(5, {"type": "rank", "obstacles": [], "promo": 4, "deco": []})
	for i in 5:
		game.move_by(0, 1)
		run(0.35)
	check("the staged climb reached rank 5", game.best_row == 5 and game.state == game.State.PLAY, "%d %s" % [game.best_row, game.state])
	game.start_run("king")
	check("crossing a patrol, an abyss and a Queen's Line counts each", int(SaveData.stats.get("crossed_patrol", 0)) == 1 and int(SaveData.stats.get("crossed_abyss", 0)) == 1 and int(SaveData.stats.get("crossed_queen", 0)) == 1, str(SaveData.stats))
	check("a promotion counts", int(SaveData.stats.get("promotions", 0)) == 1)
	game.skip_countdown()
	game.board.set_lane(1, {"type": "abyss", "dir": 1, "speed": 0.0, "platforms": [{"x": 0.5, "len": 1}]})
	game.move_by(0, 1)
	run(0.4)
	check("how a run ends counts too (fell into the abyss)", int(SaveData.stats.get("deaths_void", 0)) == 1, str(SaveData.stats))

	SaveData.reset_progress()
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)
