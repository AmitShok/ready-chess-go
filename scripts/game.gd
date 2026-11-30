extends Node3D
## Ready Chess Go: one run on the endless board.
##
## TITLE -> COUNTDOWN (READY... CHESS... GO!) -> PLAY -> DEAD (CHECKMATE) -> again.
## The camera creeps forward once you make your first move; fall more than
## HAND_LINE ranks behind it and the Hand takes you off the board.
##
## Everything runs through step(delta) so tests can drive the game frame by frame.

enum State { TITLE, COUNTDOWN, PLAY, PAUSED, DEAD }

const AHEAD := 26            # ranks built ahead of your best
const BEHIND := 12           # ranks kept behind the camera
const CREEP_BASE := 0.3      # ranks per second the camera creeps at the start
const CREEP_GAIN := 0.55     # extra creep at full difficulty
const HAND_LINE := 2.7       # this far behind the camera, the Hand takes you
const DANGER_START := 0.8    # the shadow starts spreading here
const BACK_LIMIT := 8        # how far back below your best you may retreat
## Screen orientations. The game picks one from the window's shape and
## switches live (e.g. when a phone is rotated).
##   landscape  the original framing: 480 x 270, field of view fitted to the height
##   portrait   270 x 480, a higher and steeper camera whose field of view is
##              fitted to the WIDTH, so all nine files always fit across a narrow
##              phone; it shows far more of the board ahead and keeps your piece
##              in the lower third, with the Hand line still on screen
## The low resolution flips with the screen, so the PS1 pixels stay the same
## size, and "expand" stretching fills any phone shape edge to edge.
const LANDSCAPE := "landscape"
const PORTRAIT := "portrait"
const VIEWS := {
	LANDSCAPE: {"size": Vector2i(480, 270), "offset": Vector3(1.2, 11.0, 5.6), "fov": 40.0, "keep_width": false,
		"look_ahead": 1.3, "customize_shift": Vector3(-3.6, 0, 0)},
	PORTRAIT: {"size": Vector2i(270, 480), "offset": Vector3(0.6, 13.5, 5.0), "fov": 40.0, "keep_width": true,
		"look_ahead": 3.5, "customize_shift": Vector3(0, 0, 6.0)},
}
const COUNT_STEP := 0.7
const COUNTDOWN := [["READY", "bell_ready"], ["CHESS", "bell_chess"], ["GO!", "bell_go"]]
const HEAR_RANKS := 9
## Shifting mode: your piece changes into another every this many moves.
const SHIFT_EVERY := 4
## Hard mode: an illegal move pulls the Hand this many ranks closer.
const HARD_PENALTY := 1.0
## Hard mode: how far (in squares) the free cursor can be moved from your piece.
const HARD_REACH := 3
## Second Chance: how long you can't be taken after rising again.
const INVULN_TIME := 2.0
const DEATHS := {
	"rook": ["TAKEN BY A BLACK ROOK", "It never even slowed down."],
	"pawn": ["TRAMPLED BY PAWNS", "Even the smallest pieces take."],
	"queen": ["THE BLACK QUEEN STRUCK", "The bell tolled for you."],
	"void": ["LOST TO THE ABYSS", "The board gave way beneath you."],
	"edge": ["SWEPT OFF THE BOARD", "You rode the slab past the last file."],
	"hand": ["REMOVED FROM PLAY", "You lingered. The Hand took you."],
}

@onready var board: Board = $Board
@onready var player: PlayerPiece = $Player
@onready var markers: MoveMarkers = $MoveMarkers
@onready var hand: TheHand = $TheHand
@onready var camera: Camera3D = $Camera3D
@onready var filter: ColorRect = $Screen/PsxFilter
@onready var hud: Hud = $UI/Hud
@onready var title: TitleMenu = $UI/Title
@onready var options: OptionsMenu = $UI/Options
@onready var pause_menu: PauseMenu = $UI/Pause
@onready var game_over: GameOverPanel = $UI/GameOver
@onready var customize: CustomizeMenu = $UI/Customize
@onready var atmosphere: Atmosphere = $Atmosphere
@onready var moon: DirectionalLight3D = $Moon
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var setup: PlaySetup = $UI/Setup
@onready var shop_menu: ShopMenu = $UI/Shop

var state := State.TITLE
## The piece this run started as (records are kept for it even after promotion).
var piece := "knight"
var scroll := -1.0
var best_row := 0
var started := false
var moves: Array[Dictionary] = []
var cursor := -1
var death_info := {}
var result := {}
## Challenge counters gathered this run (see Cosmetics.STAT_KEYS).
var run_stats := {}
var _counted_to := 0
## Modes of the run in progress (chosen on the game setup screen).
var shifting := false
var hard := false
## Power-ups in use this run (id -> true), coins picked up this run.
var run_powerups := {}
var run_coins := 0
## Shifting: moves left before the next change, and what you'll become.
var shift_left := 0
var next_kind := ""
## Hard: the free cursor, as an offset from your piece (files, ranks forward).
var hard_aim := Vector2i(0, 1)
## Second Chance: time left that you can't be taken.
var invuln := 0.0
## The orientation in use (LANDSCAPE / PORTRAIT).
var view := ""
## Camera offset while Customize is open, so its panel doesn't cover the board
## (it sits on the left in landscape, at the bottom in portrait).
var view_shift := Vector3.ZERO

var _cursor_key := Vector2i.ZERO
var _cursor_set := false
var _count_t := 0.0
var _count_step := -1
var _dead_t := 0.0
var _over_shown := false
var _danger := 0.0
var _flash := Color(0, 0, 0, 0)
var _shake := 0.0
var _heart_t := 0.0
var _checked := false
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	board.tolled.connect(_on_tolled)
	board.charged.connect(_on_charged)
	title.play_requested.connect(func() -> void:
		title.close()
		setup.open(piece, SaveData.shifting, SaveData.hard))
	setup.start_requested.connect(start_run)
	setup.closed.connect(func() -> void: title.open())
	title.shop_requested.connect(func() -> void:
		title.close()
		shop_menu.open())
	shop_menu.closed.connect(func() -> void: title.open())
	title.options_requested.connect(func() -> void:
		title.close()
		options.open())
	title.customize_requested.connect(func() -> void:
		title.close()
		view_shift = VIEWS[view].customize_shift
		customize.open())
	customize.preview_requested.connect(show_look)
	customize.closed.connect(func() -> void:
		view_shift = Vector3.ZERO
		show_equipped()
		title.open())
	SaveData.progress_changed.connect(_on_progress_changed)
	hud.pause_pressed.connect(pause)
	get_tree().root.size_changed.connect(_on_window_resized)
	_on_window_resized()
	options.closed.connect(func() -> void: title.open())
	pause_menu.resumed.connect(resume)
	pause_menu.restart_requested.connect(func() -> void: start_run(piece, shifting, hard))
	pause_menu.title_requested.connect(to_title)
	game_over.again.connect(func() -> void: start_run(piece, shifting, hard))
	game_over.pieces.connect(func() -> void:
		to_title()
		title.close()
		setup.open(piece, shifting, hard))
	SaveData.settings_changed.connect(_apply_filter)
	_apply_filter()
	piece = SaveData.last_piece if SaveData.is_unlocked(SaveData.last_piece) else "knight"
	show_equipped()
	to_title()
	Sfx.start_loops()


# --- Flow --------------------------------------------------------------------------

func new_world(seed_value: int) -> void:
	board.reset(seed_value)
	player.set_kind(piece)
	player.place(4.0, 0)
	scroll = -1.0
	best_row = 0
	started = false
	moves.clear()
	cursor = -1
	_cursor_set = false
	_danger = 0.0
	_checked = false
	run_stats = {}
	_counted_to = 0
	run_powerups = {}
	run_coins = 0
	invuln = 0.0
	hard_aim = Vector2i(0, 1)
	hand.hide_hand()
	markers.clear()
	board.ensure(AHEAD, -BEHIND)
	_update_camera(0.0)


func to_title() -> void:
	record_abandoned_run()
	state = State.TITLE
	game_over.close()
	pause_menu.close()
	setup.close(false)
	options.visible = false
	hud.visible = false
	new_world(_rng.randi())
	title.open()


## Starts a run as `kind`, in Shifting and/or Hard mode. One of each owned
## power-up is used up for the run.
func start_run(kind: String, p_shifting: bool = shifting, p_hard: bool = hard) -> void:
	record_abandoned_run()
	piece = kind
	shifting = p_shifting
	hard = p_hard
	SaveData.last_piece = kind
	SaveData.shifting = p_shifting
	SaveData.hard = p_hard
	SaveData.save()
	title.close()
	setup.close(false)
	game_over.close()
	pause_menu.close()
	new_world(_rng.randi())
	run_powerups = SaveData.use_powerups()
	hud.reset(kind, SaveData.best_in(mode_key(), kind), mode_name())
	hud.set_coins(0)
	hud.set_powerups(run_powerups.keys())
	if shifting:
		_pick_next()
		shift_left = SHIFT_EVERY
		hud.set_shift(shift_left, next_kind)
	else:
		hud.set_shift(0, "")
	state = State.COUNTDOWN
	_count_t = 0.0
	_count_step = -1


# --- Screen orientation -------------------------------------------------------------

static func orientation_for(size: Vector2) -> String:
	return PORTRAIT if size.y > size.x else LANDSCAPE


func _on_window_resized() -> void:
	set_view(orientation_for(Vector2(get_window().size)))


## Switches the camera, the low resolution and every menu's layout.
func set_view(v: String) -> void:
	if v == view:
		return
	view = v
	var c: Dictionary = VIEWS[v]
	get_window().content_scale_size = c.size
	RenderingServer.global_shader_parameter_set("psx_snap_res", Vector2(c.size) * 0.5)
	camera.fov = c.fov
	camera.keep_aspect = Camera3D.KEEP_WIDTH if c.keep_width else Camera3D.KEEP_HEIGHT
	if customize.visible:
		view_shift = c.customize_shift
	var portrait := v == PORTRAIT
	for ui in [hud, title, setup, shop_menu, options, customize, game_over]:
		ui.set_portrait(portrait)
	_update_camera(0.0)


# --- Looks ------------------------------------------------------------------------

## Puts a set / board / sky on the world (equipped or just being previewed).
func show_look(category: String, id: String) -> void:
	Looks.show(category, id, get_tree(), world_env.environment, moon, atmosphere)


func show_equipped() -> void:
	for cat in Cosmetics.CATEGORIES:
		show_look(cat, SaveData.selected(cat))


## Progress was reset or everything unlocked: refresh what's on show.
func _on_progress_changed() -> void:
	show_equipped()
	if not SaveData.is_unlocked(piece):
		piece = "knight"
	title.refresh()
	setup.refresh()


func _bump(stat: String, n: int = 1) -> void:
	run_stats[stat] = int(run_stats.get(stat, 0)) + n


## Counts every hazard rank now left behind you (for the challenges).
func _count_crossed(new_best: int) -> void:
	for r in range(_counted_to + 1, new_best):
		var lane := board.lane(r)
		if lane == null:
			continue
		match lane.type:
			LaneGen.PATROL:
				_bump("crossed_patrol")
			LaneGen.ABYSS:
				_bump("crossed_abyss")
			LaneGen.QUEEN:
				_bump("crossed_queen")
	_counted_to = maxi(_counted_to, new_best - 1)


func mode_key() -> String:
	return SaveData.mode_key(shifting, hard)


## "CLASSIC", "SHIFTING", "CLASSIC - HARD"...
func mode_name() -> String:
	return ("SHIFTING" if shifting else "CLASSIC") + (" - HARD" if hard else "")


## A run left early (restart, resign, closing the window) still counts: its
## best rank (and its coins) are recorded like any other run. A run with no
## moves made doesn't.
func record_abandoned_run() -> void:
	if (state == State.PLAY or state == State.PAUSED) and started:
		result = SaveData.record_run(piece, best_row, run_stats, mode_key())
		started = false


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			record_abandoned_run()
			SaveData.save()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			# Another tab or app, or the phone was locked: stop the clock (the
			# camera creep would otherwise feed you to the Hand) and save.
			pause()
			SaveData.save()


## Skips READY... CHESS... GO! (tests).
func skip_countdown() -> void:
	if state == State.COUNTDOWN:
		state = State.PLAY


func pause() -> void:
	if state != State.PLAY:
		return
	state = State.PAUSED
	markers.clear()
	pause_menu.open()


func resume() -> void:
	if state != State.PAUSED:
		return
	pause_menu.close()
	state = State.PLAY


# --- Frame -------------------------------------------------------------------------

func _process(delta: float) -> void:
	step(minf(delta, 0.05))


func step(delta: float) -> void:
	_time += delta
	match state:
		State.TITLE:
			board.tick(delta)
			player.step(delta)
		State.COUNTDOWN:
			board.tick(delta)
			player.step(delta)
			_step_countdown(delta)
		State.PLAY:
			_step_play(delta)
		State.DEAD:
			_step_dead(delta)
	_update_camera(delta)
	_update_fx(delta)


func _step_countdown(delta: float) -> void:
	_count_t += delta
	var i := int(_count_t / COUNT_STEP)
	if i != _count_step and i < COUNTDOWN.size():
		_count_step = i
		hud.show_big(COUNTDOWN[i][0])
		Sfx.play(COUNTDOWN[i][1], -2.0)
	if i >= COUNTDOWN.size() - 1:
		state = State.PLAY


func _step_play(delta: float) -> void:
	board.tick(delta)
	if invuln > 0.0:
		invuln = maxf(0.0, invuln - delta)
		player.model.visible = invuln <= 0.0 or fmod(_time, 0.2) < 0.12
	if player.step(delta):
		_on_landed()
	if state != State.PLAY:
		return
	if not player.moving and invuln <= 0.0:
		if not player.ride.is_empty() and (player.cx < -0.55 or player.cx > ChessMoves.FILES - 0.45):
			_die({"cause": "edge"})
			return
		var lane := board.lane(player.row)
		if lane:
			var hit := lane.hit_at(player.cx)
			if not hit.is_empty():
				_die(hit)
				return
	if started:
		var creep := (CREEP_BASE + CREEP_GAIN * LaneGen.difficulty(best_row)) * delta
		if run_powerups.has("hourglass"):
			creep *= Shop.HOURGLASS_CREEP
		scroll += creep
	scroll = maxf(scroll, player.visual_row() - 1.0)
	if not player.moving and player.row < scroll - HAND_LINE and invuln <= 0.0:
		_die({"cause": "hand"})
		return
	_danger = clampf((scroll - player.visual_row() - DANGER_START) / (HAND_LINE - DANGER_START), 0.0, 1.0)
	hand.set_warning(_danger, player.global_position)
	_heartbeat(delta)
	board.ensure(best_row + AHEAD, int(scroll) - BEHIND)
	if player.moving:
		markers.clear()
	elif hard:
		# Hard: no legal squares are shown, only where you're aiming.
		refresh_moves()
		markers.show_aim(_aim_x(hard_aim), player.row + hard_aim.y, board)
	else:
		refresh_moves()
		markers.show_moves(moves, cursor, board)
	var here := board.lane(player.row)
	var checked := here != null and here.is_warning() and not player.moving
	if checked and not _checked:
		Sfx.play("check", -3.0)
	_checked = checked
	hud.set_check(checked)


func _heartbeat(delta: float) -> void:
	if _danger < 0.35:
		_heart_t = 0.0
		return
	_heart_t -= delta
	if _heart_t <= 0.0:
		Sfx.play("heartbeat", lerpf(-14.0, -1.0, _danger))
		_heart_t = lerpf(1.0, 0.42, _danger)


# --- Moving ------------------------------------------------------------------------

func refresh_moves() -> void:
	moves = ChessMoves.legal_moves(player.kind, player.cx, player.row, board, maxi(0, best_row - BACK_LIMIT))
	cursor = -1
	if _cursor_set:
		for i in moves.size():
			if int(moves[i].dx) == _cursor_key.x and int(moves[i].dz) == _cursor_key.y:
				cursor = i
				break
	if cursor < 0:
		_cursor_set = false
		cursor = ChessMoves.default_move(moves, player.cx, player.kind)


## Moves the aim to the next legal move in direction `dir` (x = files, y = ranks forward).
## In Hard mode the cursor moves freely, one square at a time.
func aim(dir: Vector2i) -> void:
	if state != State.PLAY or player.moving or not player.alive:
		return
	if hard:
		var a := hard_aim + dir
		if absi(a.x) <= HARD_REACH and absi(a.y) <= HARD_REACH and _aim_on_board(a):
			hard_aim = a
			Sfx.play("tick", -10.0)
		return
	refresh_moves()
	var from := Vector2i.ZERO
	if cursor >= 0:
		from = Vector2i(int(moves[cursor].dx), int(moves[cursor].dz))
	var i := ChessMoves.step_cursor(moves, from, dir)
	if i < 0:
		i = ChessMoves.step_cursor(moves, Vector2i.ZERO, dir)
	if i >= 0 and i != cursor:
		_set_cursor(i)
		Sfx.play("tick", -10.0)


func _set_cursor(i: int) -> void:
	cursor = i
	_cursor_key = Vector2i(int(moves[i].dx), int(moves[i].dz))
	_cursor_set = true


## Makes move `i` from the current legal list. Returns false if it can't.
func commit_move(i: int) -> bool:
	if state != State.PLAY or player.moving or not player.alive:
		return false
	if i < 0 or i >= moves.size():
		return false
	player.begin_move(moves[i])
	started = true
	_cursor_set = false
	markers.clear()
	Sfx.play("lift", -6.0)
	return true


## Hard mode: tries to move to the square at `offset` from your piece. If your
## piece can't legally go there, it's an illegal move: the Hand lurches closer.
## Returns true if the piece moved.
func hard_commit(offset: Vector2i) -> bool:
	if state != State.PLAY or player.moving or not player.alive or offset == Vector2i.ZERO:
		return false
	hard_aim = offset
	refresh_moves()
	for i in moves.size():
		if int(moves[i].dx) == offset.x and int(moves[i].dz) == offset.y:
			return commit_move(i)
	_illegal()
	return false


func _illegal() -> void:
	scroll += HARD_PENALTY
	started = true
	_flash = Color(0.7, 0.05, 0.03, 0.5)
	_shake = maxf(_shake, 0.4)
	Sfx.play("buzz", -2.0)
	hud.toast("ILLEGAL MOVE")


## The file the Hard cursor points at (fractional over the abyss, like real moves).
func _aim_x(a: Vector2i) -> float:
	var lane := board.lane(player.row + a.y)
	if lane and lane.is_void():
		return player.cx + a.x
	return float(roundi(player.cx) + a.x)


func _aim_on_board(a: Vector2i) -> bool:
	var x := _aim_x(a)
	return player.row + a.y >= 0 and x > -0.5 and x < ChessMoves.FILES - 0.5


## Finds a legal move by its offset (tests and touch).
func move_by(dx: int, dz: int) -> bool:
	refresh_moves()
	for i in moves.size():
		if int(moves[i].dx) == dx and int(moves[i].dz) == dz:
			return commit_move(i)
	return false


func _on_landed() -> void:
	Sfx.play("land", -2.0, 1.0, 3)
	var lane := board.lane(player.row)
	if lane == null:
		return
	if lane.is_void():
		var p := lane.platform_at(player.cx)
		if p.is_empty():
			_die({"cause": "void"})
			return
		player.mount(p)
		Sfx.play("ride", -12.0)
	if lane.promo_col >= 0 and roundi(player.cx) == lane.promo_col:
		_promote(lane)
	if not lane.is_void():
		var value := lane.take_coin(roundi(player.cx))
		if value > 0:
			if run_powerups.has("lucky"):
				value *= 2
			run_coins += value
			_bump("coins", value)
			hud.set_coins(run_coins)
			Sfx.play("gem" if value >= LaneGen.GEM_VALUE else "coin", -4.0)
	if player.row > best_row:
		_count_crossed(player.row)
		best_row = player.row
		hud.set_score(best_row)
	hud.set_square(ChessMoves.square_name(roundi(player.cx), player.row))
	var hit := lane.hit_at(player.cx)
	if not hit.is_empty():
		_die(hit)
	if shifting and state == State.PLAY and player.alive:
		shift_left -= 1
		if shift_left <= 0:
			_shift_piece()
		hud.set_shift(shift_left, next_kind)


## Shifting: become the piece that was announced, and pick the next one.
func _shift_piece() -> void:
	player.set_kind(next_kind)
	hud.set_piece(next_kind)
	hud.toast("YOU ARE NOW A %s" % ChessMoves.NAMES[next_kind])
	Sfx.play("shift", -3.0)
	_flash = Color(0.55, 0.3, 0.9, 0.35)
	_pick_next()
	shift_left = SHIFT_EVERY


func _pick_next() -> void:
	var choices: Array[String] = []
	for k in ChessMoves.KINDS:
		if k != player.kind:
			choices.append(k)
	next_kind = choices[_rng.randi() % choices.size()]


func _promote(lane: Lane) -> void:
	var choices: Array[String] = []
	for k in ["knight", "bishop", "rook", "queen", "king"]:
		if k != player.kind:
			choices.append(k)
	var kind: String = choices[_rng.randi() % choices.size()]
	player.set_kind(kind)
	lane.use_promotion()
	_bump("promotions")
	if shifting and next_kind == kind:
		_pick_next()
		hud.set_shift(shift_left, next_kind)
	hud.set_piece(kind)
	hud.toast("PROMOTED TO %s" % ChessMoves.NAMES[kind])
	Sfx.play("promote", -2.0)
	_flash = Color(1.0, 0.85, 0.45, 0.45)


# --- Dying -------------------------------------------------------------------------

func _die(info: Dictionary) -> void:
	if state != State.PLAY:
		return
	if run_powerups.has("second_chance") and _revive():
		return
	state = State.DEAD
	death_info = info
	_dead_t = 0.0
	_over_shown = false
	_checked = false
	hud.set_check(false)
	markers.clear()
	var cause: String = info.cause
	_bump("deaths_" + cause)
	player.kill(cause, int(info.get("dir", 1)))
	match cause:
		"captured", "queen":
			Sfx.play("capture")
			_flash = Color(0.6, 0.02, 0.02, 0.55)
			_shake = 0.7
		"void", "edge":
			Sfx.play("fall", -2.0)
		"hand":
			hand.grab(player)
			Sfx.play("hand")
	result = SaveData.record_run(piece, best_row, run_stats, mode_key())


## Second Chance: rise again on a safe square near where you fell, and can't
## be taken for a moment. Returns false if there's nowhere safe (you fall).
func _revive() -> bool:
	run_powerups.erase("second_chance")
	hud.set_powerups(run_powerups.keys())
	var spot := _safe_square()
	if spot.x < 0:
		return false
	player.place(float(spot.x), spot.y)
	scroll = minf(scroll, spot.y - 1.0)
	invuln = INVULN_TIME
	_flash = Color(0.4, 1.0, 0.6, 0.45)
	Sfx.play("promote", -2.0)
	hud.toast("SECOND CHANCE")
	return true


## The plain-rank square nearest the middle, from just ahead of the Hand
## upwards. (-1, -1) if there is none.
func _safe_square() -> Vector2i:
	var from := maxi(0, ceili(scroll - 1.0))
	for r in range(from, best_row + 8):
		var lane := board.lane(r)
		if lane == null or lane.type != LaneGen.RANK:
			continue
		for d in [0, -1, 1, -2, 2, -3, 3, -4, 4]:
			if not lane.is_blocked(4 + d):
				return Vector2i(4 + d, r)
	return Vector2i(-1, -1)


func _step_dead(delta: float) -> void:
	_dead_t += delta
	board.tick(delta)
	_danger = maxf(0.0, _danger - delta)
	var by_hand: bool = death_info.cause == "hand"
	if by_hand:
		# Pan back to the piece so you watch the Hand take it.
		scroll = move_toward(scroll, player.row - 0.6, delta * 5.0)
		hand.step(delta)
	else:
		player.step_death(delta)
	if not _over_shown and _dead_t > (2.7 if by_hand else 1.5):
		_over_shown = true
		var key: String = death_info.cause
		if key == "captured":
			key = death_info.get("by", "rook")
		var text: Array = DEATHS.get(key, ["CHECKMATE", ""])
		game_over.show_result(text[0], text[1], best_row, SaveData.best_in(mode_key(), piece), result.get("new_best", false), result.get("unlocked", []), run_coins, mode_name())


# --- Threat sounds -----------------------------------------------------------------

func _on_tolled(lane: Lane) -> void:
	var dist := absi(lane.row - player.row)
	if dist <= HEAR_RANKS and state != State.DEAD:
		Sfx.play("toll", -3.0 - dist * 1.3)


func _on_charged(lane: Lane) -> void:
	var dist := absi(lane.row - player.row)
	if dist <= HEAR_RANKS and state != State.DEAD:
		Sfx.play("charge", -2.0 - dist * 1.5)
		if dist <= 1 and state == State.PLAY:
			_shake = maxf(_shake, 0.35)


# --- Camera and screen -------------------------------------------------------------

## Locked to the middle of the board so all nine files are always in view; it
## follows the creep line exactly (no smoothing or lag).
func _update_camera(_delta: float) -> void:
	var c: Dictionary = VIEWS[view if view != "" else LANDSCAPE]
	var focus := Vector3(0, 0, -(scroll + float(c.look_ahead))) + view_shift
	var jolt := Vector3.ZERO
	if _shake > 0.0 and SaveData.screen_shake:
		jolt = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * _shake * 0.22
	camera.position = focus + (c.offset as Vector3) + jolt
	camera.look_at(focus + jolt * 0.5, Vector3.UP)
	atmosphere.follow(focus)


func _update_fx(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 2.0)
	_flash.a = maxf(0.0, _flash.a - delta * 1.6)
	var mat := filter.material as ShaderMaterial
	mat.set_shader_parameter("danger", _danger)
	mat.set_shader_parameter("flash", _flash)


func _apply_filter() -> void:
	var mat := filter.material as ShaderMaterial
	mat.set_shader_parameter("enabled", SaveData.psx_filter)
	mat.set_shader_parameter("brightness", SaveData.brightness)


# --- Input -------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		Sfx.toggle_mute()
		return
	match state:
		State.PLAY:
			if event.is_action_pressed("pause"):
				pause()
			elif event.is_action_pressed("restart"):
				start_run(piece, shifting, hard)
			elif event.is_action_pressed("aim_up"):
				aim(Vector2i(0, 1))
			elif event.is_action_pressed("aim_down"):
				aim(Vector2i(0, -1))
			elif event.is_action_pressed("aim_left"):
				aim(Vector2i(-1, 0))
			elif event.is_action_pressed("aim_right"):
				aim(Vector2i(1, 0))
			elif event.is_action_pressed("move"):
				if hard:
					hard_commit(hard_aim)
				else:
					commit_move(cursor)
			elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				if hard:
					var off: Variant = pick_square(event.position)
					if off != null:
						hard_commit(off)
				else:
					var i := pick(event.position)
					if i >= 0:
						commit_move(i)
			elif event is InputEventMouseMotion and not player.moving:
				if hard:
					var off: Variant = pick_square(event.position)
					if off != null and off != Vector2i.ZERO:
						hard_aim = off
				else:
					var i := pick(event.position)
					if i >= 0 and i != cursor:
						_set_cursor(i)
			else:
				return
			get_viewport().set_input_as_handled()
		State.PAUSED:
			if event.is_action_pressed("pause"):
				resume()
				get_viewport().set_input_as_handled()
		State.DEAD:
			if _over_shown and event.is_action_pressed("restart"):
				start_run(piece, shifting, hard)
				get_viewport().set_input_as_handled()


## The legal move under a point on the screen (viewport pixels), or -1.
## Matches against where each marked square appears on screen, within most of
## a square's width, so a finger doesn't have to be exact (and a tap on a tall
## piece standing on a square still counts as that square).
func pick(screen_pos: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in moves.size():
		var w := Vector3(Kit.file_x(float(moves[i].x)), 0.0, -float(moves[i].row))
		if camera.is_position_behind(w):
			continue
		var d := camera.unproject_position(w).distance_to(screen_pos)
		if d < best_d:
			best_d = d
			best = i
	return best if best_d <= square_px() * 0.75 else -1


## Hard mode: the square under a point on the screen, as an offset from your
## piece (Vector2i), whether or not your piece could go there. null if the point
## is off the board or too far away to mean anything.
func pick_square(screen_pos: Vector2) -> Variant:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return null
	var hit := from + dir * (-from.y / dir.y)
	var file := hit.x + 4.0
	var row := roundi(-hit.z)
	if row < 0 or file < -0.5 or file > ChessMoves.FILES - 0.5:
		return null
	var off := Vector2i(roundi(file - player.cx), row - player.row)
	if absi(off.x) > HARD_REACH + 1 or absi(off.y) > HARD_REACH + 1:
		return null
	return off


## How wide one square looks on screen, in viewport pixels, where your piece is.
func square_px() -> float:
	var p := Vector3(Kit.file_x(player.cx), 0, -player.row)
	return camera.unproject_position(p).distance_to(camera.unproject_position(p + Vector3.RIGHT))
