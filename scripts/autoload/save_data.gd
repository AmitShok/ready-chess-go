extends Node
## Settings, best ranks, challenge stats, unlocks and the chosen looks.
## Tests pass --save-profile=<name> to use an isolated file, so automated runs
## never touch the player's real save.

signal settings_changed
## Progress was wiped or everything was unlocked: menus and looks must refresh.
signal progress_changed

## 2: brightness default raised from 1.0 to 1.6 (old saves are moved up).
const VERSION := 2
## Best rank (on any piece, any mode) needed to unlock each piece. Only the
## pawn is yours at the start; the rest come in order of power, and the queen
## needs rank 220, where the board reaches full difficulty. (Each can also be
## bought in the Shop: see Shop.PIECE_PRICES.)
const UNLOCK_RANK := {"pawn": 0, "king": 30, "knight": 60, "bishop": 100, "rook": 150, "queen": 220}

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
var brightness := BRIGHTNESS_DEFAULT
var muted := false          # M during play
const BRIGHTNESS_DEFAULT := 1.6
const BRIGHTNESS_MIN := 0.7
const BRIGHTNESS_MAX := 2.2
var _applied_fullscreen := false   # the window starts windowed

# Progress
var best := {}              # piece -> best rank
var best_overall := 0
var runs := 0
var total_ranks := 0
var last_piece := "pawn"
## Options > UNLOCK EVERYTHING: every piece and look, no challenges needed.
var unlock_all := false
## Challenge counters (see Cosmetics.STAT_KEYS).
var stats := {}

# Coins and the shop (see Shop)
var coins := 0               # the wallet
var bought: Array[String] = []   # "piece:queen", "skies:void" ...: bought instead of earned
var powerups := {}           # power-up id -> how many are owned (one of each is used per run)

# Modes: the last choice on the game setup screen, and bests per mode.
var shifting := false
var hard := false
var mode_best := {}          # "classic" / "shifting" / "classic_hard" / "shifting_hard", and "<mode>:<piece>"

# Looks (see Cosmetics)
var piece_set := "ivory_ebony"
var board_theme := "crypt"
var background := "crypt"


func _ready() -> void:
	force_english_layout()
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with("--save-profile="):
			path = "user://test_%s.cfg" % arg.get_slice("=", 1)
	_setup_input()
	load_data()
	apply_settings()


## The game is in English only. A phone or browser set to Hebrew (or Arabic)
## would otherwise make Godot mirror every menu right-to-left and reorder
## punctuation in the text. Lock the language and the layout direction.
func force_english_layout() -> void:
	TranslationServer.set_locale("en")
	get_tree().root.set_layout_direction(Window.LAYOUT_DIRECTION_LTR)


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
	return unlock_all or bought.has("piece:" + kind) or best_overall >= int(UNLOCK_RANK.get(kind, 0))


static func mode_key(is_shifting: bool, is_hard: bool) -> String:
	return ("shifting" if is_shifting else "classic") + ("_hard" if is_hard else "")


## Best rank in a mode, overall or with one starting piece.
func best_in(mode: String, kind: String = "") -> int:
	return int(mode_best.get(mode if kind == "" else "%s:%s" % [mode, kind], 0))


# --- The shop ------------------------------------------------------------------------

## Pays `price` coins if there are enough. Returns true if paid.
func spend(price: int) -> bool:
	if price <= 0 or coins < price:
		return false
	coins -= price
	return true


## Buys a locked look (equips it too). Returns true if bought.
func buy_look(category: String, id: String) -> bool:
	var it := Cosmetics.find(category, id)
	if it.is_empty() or Cosmetics.is_unlocked(it) or not spend(int(it.get("price", 0))):
		return false
	bought.append(Cosmetics.buy_key(it))
	save()
	equip(category, id)
	progress_changed.emit()
	return true


## Buys a piece before its rank is reached. Returns true if bought.
func buy_piece(kind: String) -> bool:
	if is_unlocked(kind) or not Shop.PIECE_PRICES.has(kind) or not spend(int(Shop.PIECE_PRICES[kind])):
		return false
	bought.append("piece:" + kind)
	save()
	progress_changed.emit()
	return true


## Buys one more of a power-up. Returns true if bought.
func buy_powerup(id: String) -> bool:
	var p := Shop.powerup(id)
	if p.is_empty() or not spend(int(p.price)):
		return false
	powerups[id] = int(powerups.get(id, 0)) + 1
	save()
	return true


## Takes one of each owned power-up for the run that is starting.
func use_powerups() -> Dictionary:
	var active := {}
	for id in Shop.powerup_ids():
		if int(powerups.get(id, 0)) > 0:
			powerups[id] = int(powerups[id]) - 1
			if int(powerups[id]) <= 0:
				powerups.erase(id)
			active[id] = true
	if not active.is_empty():
		save()
	return active


func best_for(kind: String) -> int:
	return int(best.get(kind, 0))


## Records a finished run and its challenge counters (e.g. {"promotions": 1}),
## banking any coins it collected. `mode` is a mode_key(). Per-piece bests (and
## the challenges that use them) count Classic runs; every mode keeps its own
## bests in mode_best. Returns {new_best: bool, unlocked: Array[String]}: whether
## this beat the best for this mode and piece, and what the run earned.
func record_run(kind: String, rank: int, run_stats: Dictionary = {}, mode: String = "classic") -> Dictionary:
	var before := Cosmetics.unlocked_names()
	for k in run_stats:
		if k in Cosmetics.STAT_KEYS:
			stats[k] = int(stats.get(k, 0)) + int(run_stats[k])
	coins += maxi(0, int(run_stats.get("coins", 0)))
	var piece_key := "%s:%s" % [mode, kind]
	var new_mode_best := rank > best_in(mode, kind)
	if new_mode_best:
		mode_best[piece_key] = rank
	mode_best[mode] = maxi(best_in(mode), rank)
	runs += 1
	total_ranks += rank
	last_piece = kind
	var new_best := new_mode_best
	if mode == "classic" and rank > best_for(kind):
		best[kind] = rank
	best_overall = maxi(best_overall, rank)
	var unlocked: Array[String] = []
	for n in Cosmetics.unlocked_names():
		if not n in before:
			unlocked.append(n)
	save()
	return {"new_best": new_best, "unlocked": unlocked}


## Options > UNLOCK EVERYTHING.
func unlock_everything() -> void:
	unlock_all = true
	save()
	progress_changed.emit()


## Options > RESET PROGRESS: bests, runs, challenge counters, unlocks, coins,
## purchases, power-ups and looks go back to a new game. Settings (volumes, brightness...) are kept.
func reset_progress() -> void:
	best = {}
	best_overall = 0
	runs = 0
	total_ranks = 0
	stats = {}
	unlock_all = false
	last_piece = "pawn"
	coins = 0
	bought = []
	powerups = {}
	mode_best = {}
	shifting = false
	hard = false
	piece_set = Cosmetics.default_id(Cosmetics.PIECES)
	board_theme = Cosmetics.default_id(Cosmetics.BOARDS)
	background = Cosmetics.default_id(Cosmetics.SKIES)
	save()
	progress_changed.emit()


## The equipped look for a category.
func selected(category: String) -> String:
	match category:
		Cosmetics.PIECES:
			return piece_set
		Cosmetics.BOARDS:
			return board_theme
	return background


## Equips a look (only if it's unlocked). Returns true if it changed.
func equip(category: String, id: String) -> bool:
	var it := Cosmetics.find(category, id)
	if it.is_empty() or not Cosmetics.is_unlocked(it):
		return false
	match category:
		Cosmetics.PIECES:
			piece_set = id
		Cosmetics.BOARDS:
			board_theme = id
		_:
			background = id
	save()
	return true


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
	cfg.set_value("progress", "unlock_all", unlock_all)
	cfg.set_value("progress", "stats", stats)
	cfg.set_value("progress", "coins", coins)
	cfg.set_value("progress", "bought", bought)
	cfg.set_value("progress", "powerups", powerups)
	cfg.set_value("progress", "mode_best", mode_best)
	cfg.set_value("progress", "shifting", shifting)
	cfg.set_value("progress", "hard", hard)
	cfg.set_value("looks", "piece_set", piece_set)
	cfg.set_value("looks", "board_theme", board_theme)
	cfg.set_value("looks", "background", background)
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
	_mirror_set(cfg.encode_to_text())


func backup_path() -> String:
	return path + ".bak"


## Loads the save, or the backup if the save is missing or damaged. In a
## browser, the localStorage copy is also considered and the newer one wins.
## Returns true if anything was read.
func load_data() -> bool:
	var found: ConfigFile = null
	for p in [path, backup_path()]:
		var cfg := ConfigFile.new()
		if FileAccess.file_exists(p) and cfg.load(p) == OK and cfg.has_section("meta"):
			found = cfg
			break
	var text := _mirror_get()
	if text != "":
		var m := ConfigFile.new()
		if m.parse(text) == OK and m.has_section("meta"):
			if found == null or saved_at(m) > saved_at(found):
				found = m
	if found == null:
		return false
	_read(found)
	return true


static func saved_at(cfg: ConfigFile) -> float:
	var v: Variant = cfg.get_value("meta", "saved_at", 0.0)
	return float(v) if (v is float or v is int) else 0.0


# --- Browser copy -------------------------------------------------------------------
#
# On the web, user:// is an in-memory folder that Godot copies to the browser's
# IndexedDB a moment later, in the background. Closing the tab first, or a
# browser that won't give an embedded game IndexedDB (iPhones on itch.io), would
# lose progress. So every save is also written straight into localStorage,
# which is immediate, and load_data() takes whichever copy is newer.
# (The same fix Vertical Billiard needed.)

## Tests: stand in for the browser's localStorage outside a web build.
var fake_web_store := false
static var _fake_store := {}


func _mirror_key() -> String:
	return "ready_chess_go:" + path


func _mirror_get() -> String:
	if OS.has_feature("web"):
		var v: Variant = JavaScriptBridge.eval("(function(){try{return localStorage.getItem(%s)||''}catch(e){return ''}})()" % JSON.stringify(_mirror_key()))
		return v if v is String else ""
	if fake_web_store:
		return _fake_store.get(_mirror_key(), "")
	return ""


func _mirror_set(text: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem(%s,%s)}catch(e){}" % [JSON.stringify(_mirror_key()), JSON.stringify(text)])
	elif fake_web_store:
		_fake_store[_mirror_key()] = text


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
	brightness = clampf(float(b), BRIGHTNESS_MIN, BRIGHTNESS_MAX) if (b is float or b is int) else BRIGHTNESS_DEFAULT
	# Saves from before version 2 kept the old 1.0 default: move them to the new one.
	var version: Variant = cfg.get_value("meta", "version", 1)
	if (version is int or version is float) and int(version) < 2 and is_equal_approx(brightness, 1.0):
		brightness = BRIGHTNESS_DEFAULT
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
	var lp: Variant = cfg.get_value("progress", "last_piece", "pawn")
	last_piece = lp if lp is String and lp in ChessMoves.KINDS else "pawn"
	unlock_all = _flag(cfg.get_value("progress", "unlock_all", false), false)
	stats = {}
	var saved_stats: Variant = cfg.get_value("progress", "stats", {})
	if saved_stats is Dictionary:
		for k in Cosmetics.STAT_KEYS:
			var n := _count((saved_stats as Dictionary).get(k, 0))
			if n > 0:
				stats[k] = n
	coins = _count(cfg.get_value("progress", "coins", 0))
	bought = []
	var saved_bought: Variant = cfg.get_value("progress", "bought", [])
	if saved_bought is Array:
		for k in saved_bought:
			if k is String and _valid_purchase(k) and not bought.has(k):
				bought.append(k)
	powerups = {}
	var saved_powerups: Variant = cfg.get_value("progress", "powerups", {})
	if saved_powerups is Dictionary:
		for id in Shop.powerup_ids():
			var n := _count((saved_powerups as Dictionary).get(id, 0))
			if n > 0:
				powerups[id] = n
	mode_best = {}
	var saved_modes: Variant = cfg.get_value("progress", "mode_best", {})
	if saved_modes is Dictionary:
		for k in saved_modes:
			var n := _count(saved_modes[k])
			if k is String and _valid_mode_key(k) and n > 0:
				mode_best[k] = n
	shifting = _flag(cfg.get_value("progress", "shifting", false), false)
	hard = _flag(cfg.get_value("progress", "hard", false), false)
	# A look is only kept if it still exists and is still earned.
	piece_set = _look(Cosmetics.PIECES, cfg.get_value("looks", "piece_set", ""))
	board_theme = _look(Cosmetics.BOARDS, cfg.get_value("looks", "board_theme", ""))
	background = _look(Cosmetics.SKIES, cfg.get_value("looks", "background", ""))


func _valid_purchase(k: String) -> bool:
	if k.begins_with("piece:"):
		return Shop.PIECE_PRICES.has(k.trim_prefix("piece:"))
	var parts := k.split(":")
	return parts.size() == 2 and parts[0] in Cosmetics.CATEGORIES and not Cosmetics.find(parts[0], parts[1]).is_empty()


func _valid_mode_key(k: String) -> bool:
	var parts := k.split(":")
	var modes := ["classic", "shifting", "classic_hard", "shifting_hard"]
	if parts.size() == 1:
		return parts[0] in modes
	return parts.size() == 2 and parts[0] in modes and parts[1] in ChessMoves.KINDS


func _look(category: String, v: Variant) -> String:
	if v is String:
		var it := Cosmetics.find(category, v)
		if not it.is_empty() and Cosmetics.is_unlocked(it, self):
			return v
	return Cosmetics.default_id(category)


func _unit(v: Variant, fallback: float) -> float:
	return clampf(float(v), 0.0, 1.0) if (v is float or v is int) else fallback


func _flag(v: Variant, fallback: bool) -> bool:
	return v if v is bool else fallback


func _count(v: Variant) -> int:
	return maxi(0, int(v)) if (v is int or v is float) else 0
