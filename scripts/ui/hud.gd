class_name Hud
extends Control
## In-run display: rank reached, your square in chess notation, the piece you
## are, your best, the countdown, toasts and the CHECK! warning.

@onready var score: Label = $Score
@onready var square: Label = $Square
@onready var best: Label = $Best
@onready var piece_label: Label = $Piece
@onready var toast_label: Label = $Toast
@onready var big: Label = $Big
@onready var check: Label = $Check
@onready var hint: Label = $Hint
@onready var pause_button: Button = $PauseButton
@onready var coins: Label = $Coins
@onready var powerups_box: HBoxContainer = $Powerups
@onready var shift: Label = $Shift

## Hard mode adds "- HARD" after the piece's name.
var mode_suffix := ""

signal pause_pressed

const HINT_MOUSE := "CLICK A MARKED SQUARE  -  OR ARROWS TO AIM, SPACE TO MOVE"
const HINT_TOUCH := "TAP A MARKED SQUARE TO MOVE"
const HINT_HARD_MOUSE := "HARD: NOTHING IS MARKED - CLICK A SQUARE, OR AIM AND PRESS SPACE"
const HINT_HARD_TOUCH := "HARD: NOTHING IS MARKED - TAP A SQUARE"

var _touch := false

var _toast_t := 0.0
var _big_t := 0.0
var _hint_t := 0.0
var _time := 0.0


func _ready() -> void:
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	set_touch(DisplayServer.is_touchscreen_available())


## Touchscreens get the on-screen pause button and a tap hint.
func set_touch(on: bool) -> void:
	_touch = on
	pause_button.visible = on
	_set_hint()


func _set_hint() -> void:
	if mode_suffix != "":
		hint.text = HINT_HARD_TOUCH if _touch else HINT_HARD_MOUSE
	else:
		hint.text = HINT_TOUCH if _touch else HINT_MOUSE


func set_portrait(_portrait: bool) -> void:
	pass   # everything here is anchored to the corners and edges; nothing to move


func reset(kind: String, best_rank: int, mode: String = "CLASSIC") -> void:
	visible = true
	mode_suffix = " - HARD" if mode.ends_with("HARD") else ""
	_set_hint()
	set_score(0)
	set_square("e1")
	set_piece(kind)
	set_coins(0)
	set_powerups([])
	set_shift(0, "")
	best.text = "BEST %d" % best_rank
	toast_label.modulate.a = 0.0
	_toast_t = 0.0
	big.visible = false
	check.visible = false
	hint.modulate.a = 1.0
	_hint_t = 6.0


func set_score(n: int) -> void:
	score.text = str(n)


func set_square(s: String) -> void:
	square.text = s


func set_piece(kind: String) -> void:
	piece_label.text = ChessMoves.NAMES.get(kind, kind) + mode_suffix


## Coins picked up this run.
func set_coins(n: int) -> void:
	coins.text = str(n)


## Icons of the power-ups in use this run.
func set_powerups(ids: Array) -> void:
	for c in powerups_box.get_children():
		c.queue_free()
		powerups_box.remove_child(c)
	for id in ids:
		var p := Shop.powerup(str(id))
		if p.is_empty():
			continue
		var t := TextureRect.new()
		t.texture = load("res://assets/textures/%s.png" % p.icon)
		t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		powerups_box.add_child(t)


## Shifting mode: "SHIFT IN 2 > ROOK" (hidden when `moves_left` is 0).
func set_shift(moves_left: int, next_kind: String) -> void:
	shift.visible = moves_left > 0 and next_kind != ""
	if shift.visible:
		shift.text = "SHIFT IN %d > %s" % [moves_left, ChessMoves.NAMES.get(next_kind, next_kind)]


func show_big(text: String, hold := 0.62) -> void:
	big.text = text
	big.visible = true
	big.modulate.a = 1.0
	big.scale = Vector2(1.25, 1.25)
	_big_t = hold


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	_toast_t = 2.2


func set_check(on: bool) -> void:
	check.visible = on


func _process(delta: float) -> void:
	_time += delta
	if _toast_t > 0.0:
		_toast_t -= delta
		toast_label.modulate.a = clampf(_toast_t / 0.5, 0.0, 1.0)
	if big.visible:
		_big_t -= delta
		big.scale = big.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))
		if _big_t < 0.0:
			big.modulate.a = maxf(0.0, big.modulate.a - delta * 4.0)
			if big.modulate.a <= 0.0:
				big.visible = false
	if check.visible:
		check.modulate.a = 0.55 + 0.45 * sin(_time * 18.0)
	if _hint_t > 0.0:
		_hint_t -= delta
		hint.modulate.a = clampf(_hint_t / 1.5, 0.0, 1.0)
