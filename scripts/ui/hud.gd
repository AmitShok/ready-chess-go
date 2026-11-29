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

signal pause_pressed

const HINT_MOUSE := "CLICK A MARKED SQUARE  -  OR ARROWS TO AIM, SPACE TO MOVE"
const HINT_TOUCH := "TAP A MARKED SQUARE TO MOVE"

var _toast_t := 0.0
var _big_t := 0.0
var _hint_t := 0.0
var _time := 0.0


func _ready() -> void:
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	set_touch(DisplayServer.is_touchscreen_available())


## Touchscreens get the on-screen pause button and a tap hint.
func set_touch(on: bool) -> void:
	pause_button.visible = on
	hint.text = HINT_TOUCH if on else HINT_MOUSE


func set_portrait(_portrait: bool) -> void:
	pass   # everything here is anchored to the corners and edges; nothing to move


func reset(kind: String, best_rank: int) -> void:
	visible = true
	set_score(0)
	set_square("e1")
	set_piece(kind)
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
	piece_label.text = ChessMoves.NAMES.get(kind, kind)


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
