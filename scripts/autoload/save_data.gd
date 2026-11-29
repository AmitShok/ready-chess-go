extends Node
## Settings, best ranks and which pieces are unlocked.
## Tests pass --save-profile=<name> to use an isolated file, so automated runs
## never touch the player's real save.

signal settings_changed

const VERSION := 1
## Best rank (on any piece) needed to unlock each piece.
const UNLOCK_RANK := {"pawn": 0, "knight": 0, "king": 0, "bishop": 25, "rook": 50, "queen": 100}

var path := "user://ready_chess_go.cfg"

# Settings
var master_volume := 0.8
var sfx_volume := 0.9
var ambience_volume := 0.7
var music_volume := 0.5
var fullscreen := false
var screen_shake := true
var psx_filter := true
## Options > Brightness: a gamma lift on the final picture (1.0 = as designed).
var brightness := 1.0
var muted := false          # M during play
const BRIGHTNESS_MIN := 0.7
const BRIGHTNESS_MAX := 1.8
var _applied_fullscreen := false   # the window starts windowed

# Progress
var best := {}              # piece -> best rank
var best_overall := 0
var runs := 0
var total_ranks := 0
var last_piece := "knight"
var all_unlocked := false   # debug builds: U on the title screen


func _ready() -> void:
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with("--save-profile="):
			path = "user://test_%s.cfg" % arg.get_slice("=", 1)
	_setup_input()
	load_data()
	apply_settings()


func _setup_input() -> void:
	var binds := {
		"aim_up": [KEY_UP, KEY_W, JOY_BUTTON_DPAD_UP],
		"aim_down": [KEY_DOWN, KEY_S, JOY_BUTTON_DPAD_DOWN],
		"aim_left": [KEY_LEFT, KEY_A, JOY_BUTTON_DPAD_LEFT],
		"aim_right": [KEY_RIGHT, KEY_D, JOY_BUTTON_DPAD_RIGHT],
		"move": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, JOY_BUTTON_A],
		"pause": [KEY_ESCAPE, KEY_P, JOY_BUTTON_START],
		"restart": [KEY_R, JOY_BUTTON_Y],
		"mute": [KEY_M],
	}
	for action in binds:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in binds[action]:
			var ev: InputEvent
			if int(code) < 64:
				# Small numbers are joypad buttons; key codes are all far larger.
				var jb := InputEventJoypadButton.new()
				jb.button_index = code
				ev = jb
			else:
				var k := InputEventKey.new()
				k.physical_keycode = code
				ev = k
			InputMap.action_add_event(action, ev)
	# Left stick aims too.
	var axes := {"aim_up": [JOY_AXIS_LEFT_Y, -1.0], "aim_down": [JOY_AXIS_LEFT_Y, 1.0], "aim_left": [JOY_AXIS_LEFT_X, -1.0], "aim_right": [JOY_AXIS_LEFT_X, 1.0]}
	for action in axes:
		var m := InputEventJoypadMotion.new()
		m.axis = axes[action][0]
		m.axis_value = axes[action][1]
		InputMap.action_add_event(action, m)
		InputMap.action_set_deadzone(action, 0.5)


func is_unlocked(kind: String) -> bool:
	return all_unlocked or best_overall >= int(UNLOCK_RANK.get(kind, 0))


func best_for(kind: String) -> int:
	return int(best.get(kind, 0))


## Records a finished run. Returns {new_best: bool, unlocked: Array[String]}.
func record_run(kind: String, rank: int) -> Dictionary:
	var before := {}
	for k in ChessMoves.KINDS:
		before[k] = is_unlocked(k)
	runs += 1
	total_ranks += rank
	last_piece = kind
	var new_best := rank > best_for(kind)
	if new_best:
		best[kind] = rank
	best_overall = maxi(best_overall, rank)
	var unlocked: Array[String] = []
	for k in ChessMoves.KINDS:
		if is_unlocked(k) and not before[k]:
			unlocked.append(k)
	save()
	return {"new_best": new_best, "unlocked": unlocked}


func apply_settings() -> void:
	if fullscreen != _applied_fullscreen and DisplayServer.get_name() != "headless":
		# Only touch the window when the setting actually changes, so it never
		# shrinks or jumps on its own.
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		_applied_fullscreen = fullscreen
	settings_changed.emit()


# --- Saving and loading -------------------------------------------------------------
#
# Everything lives in one ConfigFile. Writes are safe: the new save goes to a
# temporary file first, the previous good save is kept as <path>.bak, and only
# then does the new file take its place. If the save is ever missing or
# unreadable, loading falls back to the backup. Every value is checked on
# load, so a hand-edited or damaged file can't break the game.

func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", VERSION)
	cfg.set_value("meta", "saved_at", Time.get_unix_time_from_system())
	cfg.set_value("settings", "master_volume", master_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "ambience_volume", ambience_volume)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "muted", muted)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "screen_shake", screen_shake)
	cfg.set_value("settings", "psx_filter", psx_filter)
	cfg.set_value("settings", "brightness", brightness)
	cfg.set_value("progress", "best", best)
	cfg.set_value("progress", "best_overall", best_overall)
	cfg.set_value("progress", "runs", runs)
	cfg.set_value("progress", "total_ranks", total_ranks)
	cfg.set_value("progress", "last_piece", last_piece)
	var tmp := path + ".tmp"
	if cfg.save(tmp) != OK:
		push_warning("could not write the save file")
		return
	var abs_path := ProjectSettings.globalize_path(path)
	var abs_bak := ProjectSettings.globalize_path(backup_path())
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup_path()):
			DirAccess.remove_absolute(abs_bak)
		DirAccess.rename_absolute(abs_path, abs_bak)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_path)


func backup_path() -> String:
	return path + ".bak"


## Loads the save, or the backup if the save is missing or damaged.
## Returns true if either was read.
func load_data() -> bool:
	for p in [path, backup_path()]:
		var cfg := ConfigFile.new()
		if FileAccess.file_exists(p) and cfg.load(p) == OK and cfg.has_section("meta"):
			_read(cfg)
			return true
	return false


func _read(cfg: ConfigFile) -> void:
	master_volume = _unit(cfg.get_value("settings", "master_volume", master_volume), master_volume)
	sfx_volume = _unit(cfg.get_value("settings", "sfx_volume", sfx_volume), sfx_volume)
	ambience_volume = _unit(cfg.get_value("settings", "ambience_volume", ambience_volume), ambience_volume)
	music_volume = _unit(cfg.get_value("settings", "music_volume", music_volume), music_volume)
	muted = _flag(cfg.get_value("settings", "muted", muted), muted)
	fullscreen = _flag(cfg.get_value("settings", "fullscreen", fullscreen), fullscreen)
	screen_shake = _flag(cfg.get_value("settings", "screen_shake", screen_shake), screen_shake)
	psx_filter = _flag(cfg.get_value("settings", "psx_filter", psx_filter), psx_filter)
	var b: Variant = cfg.get_value("settings", "brightness", brightness)
	brightness = clampf(float(b), BRIGHTNESS_MIN, BRIGHTNESS_MAX) if (b is float or b is int) else 1.0
	best = {}
	var saved_best: Variant = cfg.get_value("progress", "best", {})
	if saved_best is Dictionary:
		for k in ChessMoves.KINDS:
			var v: Variant = (saved_best as Dictionary).get(k, 0)
			if (v is int or v is float) and int(v) > 0:
				best[k] = int(v)
	best_overall = _count(cfg.get_value("progress", "best_overall", 0))
	for k in best:
		best_overall = maxi(best_overall, int(best[k]))
	runs = _count(cfg.get_value("progress", "runs", 0))
	total_ranks = _count(cfg.get_value("progress", "total_ranks", 0))
	var lp: Variant = cfg.get_value("progress", "last_piece", "knight")
	last_piece = lp if lp is String and lp in ChessMoves.KINDS else "knight"


func _unit(v: Variant, fallback: float) -> float:
	return clampf(float(v), 0.0, 1.0) if (v is float or v is int) else fallback


func _flag(v: Variant, fallback: bool) -> bool:
	return v if v is bool else fallback


func _count(v: Variant) -> int:
	return maxi(0, int(v)) if (v is int or v is float) else 0
