extends Node
## Mobile and screen shapes: phones and tablets in portrait and landscape, plus
## desktop. For each, the right camera is picked, the whole board width and the
## Hand line are on screen, squares are big enough to tap, and every menu fits.
## Then touch: real screen-touch events (Godot turns them into clicks, as on a
## phone) move the piece and press the pause button, and rotating mid-run works.
##   godot --headless --path . res://tests/view_test.tscn -- --save-profile=view

const DT := 1.0 / 60.0
const PLAIN := {"type": "rank", "obstacles": [], "promo": -1, "deco": []}
const DEVICES := [
	["phone portrait (19.5:9)", Vector2i(540, 1170), "portrait"],
	["phone landscape", Vector2i(1170, 540), "landscape"],
	["tablet portrait (4:3)", Vector2i(768, 1024), "portrait"],
	["tablet landscape", Vector2i(1024, 768), "landscape"],
	["desktop window", Vector2i(1440, 810), "landscape"],
]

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


func frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func screen() -> Rect2:
	return get_viewport().get_visible_rect()


func on_screen(w: Vector3, margin: float = 1.0) -> bool:
	if game.camera.is_position_behind(w):
		return false
	return screen().grow(-margin).has_point(game.camera.unproject_position(w))


func fits(c: Control) -> bool:
	return screen().grow(0.5).encloses(c.get_global_rect())


## A finger touching (and lifting off) a point given in viewport pixels.
func tap(at: Vector2) -> void:
	var window_pos: Vector2 = get_viewport().get_screen_transform() * at
	for pressed in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = window_pos
		t.pressed = pressed
		Input.parse_input_event(t)
		Input.flush_buffered_events()
		await get_tree().process_frame


func set_device(size: Vector2i) -> void:
	get_window().size = size
	await frames()
	game._on_window_resized()
	await frames()


func _ready() -> void:
	SaveData.reset_progress()
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	await frames()

	print("Orientation")
	check("a tall screen is portrait", game.orientation_for(Vector2(1080, 2340)) == game.PORTRAIT)
	check("a wide screen is landscape", game.orientation_for(Vector2(2340, 1080)) == game.LANDSCAPE)
	check("a square screen is landscape", game.orientation_for(Vector2(800, 800)) == game.LANDSCAPE)

	for d in DEVICES:
		var label: String = d[0]
		print(label)
		await set_device(d[1])
		check("%s: uses the %s camera" % [label, d[2]], game.view == d[2], game.view)
		var size: Vector2i = game.VIEWS[game.view].size
		var snap: Variant = RenderingServer.global_shader_parameter_get("psx_snap_res")
		check("%s: the PS1 resolution follows the screen" % label, get_window().content_scale_size == size and (snap == null or snap == Vector2(size) * 0.5), "%s %s" % [get_window().content_scale_size, snap])
		check("%s: the screen is filled edge to edge" % label, is_equal_approx(screen().size.x / screen().size.y, float(d[1].x) / d[1].y))
		game.start_run("king")
		game.skip_countdown()
		run(0.1)
		var row: int = game.player.row
		check("%s: all nine files are on screen" % label, on_screen(Vector3(Kit.file_x(0), 0, -row)) and on_screen(Vector3(Kit.file_x(8), 0, -row)))
		var hand_z: float = -(game.scroll - game.HAND_LINE)
		check("%s: the rank where the Hand strikes is on screen" % label, on_screen(Vector3(0, 0.5, hand_z)), str(game.camera.unproject_position(Vector3(0, 0.5, hand_z))))
		var ahead := 0
		while ahead < 30 and on_screen(Vector3(0, 0, -(row + ahead + 1))):
			ahead += 1
		var want_ahead := 9 if game.view == game.PORTRAIT else 5
		check("%s: at least %d ranks ahead are visible (%d)" % [label, want_ahead, ahead], ahead >= want_ahead)
		var piece_y: float = game.camera.unproject_position(game.player.global_position).y / screen().size.y
		check("%s: your piece sits low on the screen (%.2f of the height)" % [label, piece_y], piece_y > 0.5 and piece_y < 0.9)
		var physical: float = game.square_px() * float(d[1].y) / screen().size.y
		check("%s: a square is big enough to tap (%d px)" % [label, int(physical)], physical >= 40.0)

		game.to_title()
		await frames()
		check("%s: the title screen fits" % label, fits(game.title.get_node("Center/Box")), str(game.title.get_node("Center/Box").get_global_rect()))
		game.title.close()
		game.options.open()
		await frames()
		check("%s: the options fit" % label, fits(game.options.get_node("Center/Panel")), str(game.options.get_node("Center/Panel").get_global_rect()))
		game.options.close()
		game.title.close()
		game.title.customize_requested.emit()
		game.step(0.0)
		await frames()
		check("%s: the customize panel fits" % label, fits(game.customize.panel), str(game.customize.panel.get_global_rect()))
		var at: Vector2 = game.camera.unproject_position(game.player.global_position + Vector3(0, 0.4, 0))
		game.customize.pick(7)
		await frames()
		check("%s: a picked look is scrolled into view" % label, game.customize.scroll.get_global_rect().grow(1).encloses((game.customize.grid.get_child(7) as Control).get_global_rect()))
		check("%s: your piece stays in view beside the panel" % label, not game.customize.panel.get_global_rect().has_point(at) and screen().has_point(at), "%s vs panel %s" % [at, game.customize.panel.get_global_rect()])
		game.customize.close()
		game.game_over.show_result("TAKEN BY A BLACK ROOK", "It never even slowed down.", 12, 40, true, ["MARBLE & RUST SET"])
		await frames()
		check("%s: the checkmate panel fits" % label, fits(game.game_over.get_node("Center/Panel")), str(game.game_over.get_node("Center/Panel").get_global_rect()))
		game.game_over.close()

	print("Touch (phone, portrait)")
	await set_device(Vector2i(540, 1170))
	game.hud.set_touch(true)
	game.start_run("king")
	game.skip_countdown()
	for r in range(1, 5):
		game.board.set_lane(r, PLAIN)
	run(0.1)
	await frames()
	check("the pause button shows on touchscreens", game.hud.pause_button.visible and game.hud.hint.text.begins_with("TAP"))
	var target := Vector3(Kit.file_x(5.0), 0, -1.0)
	await tap(game.camera.unproject_position(target))
	run(0.4)
	check("tapping a marked square moves there", game.player.row == 1 and is_equal_approx(game.player.cx, 5.0), "%d %f" % [game.player.row, game.player.cx])
	var off: Vector2 = game.camera.unproject_position(Vector3(Kit.file_x(5.0), 0, -2.0)) + Vector2(game.square_px() * 0.3, -game.square_px() * 0.2)
	await tap(off)
	run(0.4)
	check("a slightly-off tap still counts", game.player.row == 2, str(game.player.row))
	var far: Vector2 = game.camera.unproject_position(Vector3(Kit.file_x(5.0), 0, -7.0))
	await tap(far)
	run(0.4)
	check("a tap far from any marked square does nothing", game.player.row == 2)
	var pb: Rect2 = game.hud.pause_button.get_global_rect()
	await tap(pb.get_center())
	check("the on-screen pause button pauses", game.state == game.State.PAUSED, str(game.state))
	await tap(game.pause_menu.resume_button.get_global_rect().get_center())
	check("and RESUME (tapped) carries on", game.state == game.State.PLAY, str(game.state))

	print("Rotating mid-run")
	await set_device(Vector2i(1170, 540))
	check("turning the phone sideways switches to the landscape camera", game.view == game.LANDSCAPE)
	check("without disturbing the run", game.state == game.State.PLAY and game.player.row == 2)
	run(0.1)
	await tap(game.camera.unproject_position(Vector3(Kit.file_x(5.0), 0, -3.0)))
	run(0.4)
	check("and tapping still works after rotating", game.player.row == 3, str(game.player.row))
	await set_device(Vector2i(540, 1170))
	check("turning it back goes back to portrait", game.view == game.PORTRAIT and game.state == game.State.PLAY)

	SaveData.reset_progress()
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)
