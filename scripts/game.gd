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
const LOOK_AHEAD := 1.3
const CAMERA_OFFSET := Vector3(1.2, 11.0, 5.6)
const COUNT_STEP := 0.7
const COUNTDOWN := [["READY", "bell_ready"], ["CHESS", "bell_chess"], ["GO!", "bell_go"]]
const HEAR_RANKS := 9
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
## Sideways camera offset: the Customize panel covers the left of the screen,
## so the board slides right while it is open.
var view_shift := 0.0
const CUSTOMIZE_SHIFT := -3.6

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
	title.start_requested.connect(start_run)
	title.options_requested.connect(func() -> void:
		title.close()
		options.open())
	title.customize_requested.connect(func() -> void:
		title.close()
		view_shift = CUSTOMIZE_SHIFT
		customize.open())
	customize.preview_requested.connect(show_look)
	customize.closed.connect(func() -> void:
		view_shift = 0.0
		show_equipped()
		title.open(title.selected))
	SaveData.progress_changed.connect(_on_progress_changed)
	options.closed.connect(func() -> void: title.open(title.selected))
	pause_menu.resumed.connect(resume)
	pause_menu.restart_requested.connect(func() -> void: start_run(piece))
	pause_menu.title_requested.connect(to_title)
	game_over.again.connect(func() -> void: start_run(piece))
	game_over.pieces.connect(to_title)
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
	hand.hide_hand()
	markers.clear()
	board.ensure(AHEAD, -BEHIND)
	_update_camera(0.0)


func to_title() -> void:
	record_abandoned_run()
	state = State.TITLE
	game_over.close()
	pause_menu.close()
	options.visible = false
	hud.visible = false
	new_world(_rng.randi())
	title.open(piece)


func start_run(kind: String) -> void:
	record_abandoned_run()
	piece = kind
	SaveData.last_piece = kind
	SaveData.save()
	title.close()
	game_over.close()
	pause_menu.close()
	new_world(_rng.randi())
	hud.reset(kind, SaveData.best_for(kind))
	state = State.COUNTDOWN
	_count_t = 0.0
	_count_step = -1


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


## A run left early (restart, resign, closing the window) still counts: its
## best rank is recorded like any other run. A run with no moves made doesn't.
func record_abandoned_run() -> void:
	if (state == State.PLAY or state == State.PAUSED) and started:
		result = SaveData.record_run(piece, best_row, run_stats)
		started = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		record_abandoned_run()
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
	if player.step(delta):
		_on_landed()
	if state != State.PLAY:
		return
	if not player.moving:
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
		scroll += (CREEP_BASE + CREEP_GAIN * LaneGen.difficulty(best_row)) * delta
	scroll = maxf(scroll, player.visual_row() - 1.0)
	if not player.moving and player.row < scroll - HAND_LINE:
		_die({"cause": "hand"})
		return
	_danger = clampf((scroll - player.visual_row() - DANGER_START) / (HAND_LINE - DANGER_START), 0.0, 1.0)
	hand.set_warning(_danger, player.global_position)
	_heartbeat(delta)
	board.ensure(best_row + AHEAD, int(scroll) - BEHIND)
	if player.moving:
		markers.clear()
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
func aim(dir: Vector2i) -> void:
	if state != State.PLAY or player.moving or not player.alive:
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
	if player.row > best_row:
		_count_crossed(player.row)
		best_row = player.row
		hud.set_score(best_row)
	hud.set_square(ChessMoves.square_name(roundi(player.cx), player.row))
	var hit := lane.hit_at(player.cx)
	if not hit.is_empty():
		_die(hit)


func _promote(lane: Lane) -> void:
	var choices: Array[String] = []
	for k in ["knight", "bishop", "rook", "queen", "king"]:
		if k != player.kind:
			choices.append(k)
	var kind: String = choices[_rng.randi() % choices.size()]
	player.set_kind(kind)
	lane.use_promotion()
	_bump("promotions")
	hud.set_piece(kind)
	hud.toast("PROMOTED TO %s" % ChessMoves.NAMES[kind])
	Sfx.play("promote", -2.0)
	_flash = Color(1.0, 0.85, 0.45, 0.45)


# --- Dying -------------------------------------------------------------------------

func _die(info: Dictionary) -> void:
	if state != State.PLAY:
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
	result = SaveData.record_run(piece, best_row, run_stats)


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
		game_over.show_result(text[0], text[1], best_row, SaveData.best_for(piece), result.get("new_best", false), result.get("unlocked", []))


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
	var focus := Vector3(view_shift, 0, -(scroll + LOOK_AHEAD))
	var jolt := Vector3.ZERO
	if _shake > 0.0 and SaveData.screen_shake:
		jolt = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * _shake * 0.22
	camera.position = focus + CAMERA_OFFSET + jolt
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
				start_run(piece)
			elif event.is_action_pressed("aim_up"):
				aim(Vector2i(0, 1))
			elif event.is_action_pressed("aim_down"):
				aim(Vector2i(0, -1))
			elif event.is_action_pressed("aim_left"):
				aim(Vector2i(-1, 0))
			elif event.is_action_pressed("aim_right"):
				aim(Vector2i(1, 0))
			elif event.is_action_pressed("move"):
				commit_move(cursor)
			elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				var i := pick(event.position)
				if i >= 0:
					commit_move(i)
			elif event is InputEventMouseMotion and not player.moving:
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
				start_run(piece)
				get_viewport().set_input_as_handled()


## The legal move under a point on the screen (viewport pixels), or -1.
func pick(screen_pos: Vector2) -> int:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return -1
	var hit := from + dir * (-from.y / dir.y)
	var best := -1
	var best_d := 0.75
	for i in moves.size():
		var d := Vector2(Kit.file_x(float(moves[i].x)) - hit.x, -float(moves[i].row) - hit.z).length()
		if d < best_d:
			best_d = d
			best = i
	return best
