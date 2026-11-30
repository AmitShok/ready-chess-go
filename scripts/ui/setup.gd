class_name PlaySetup
extends Control
## The game setup screen (main menu > PLAY): choose the mode and the piece,
## then START. Classic and Shifting are the two modes; Hard can be added to
## either. Locked pieces show what earns them (or that the Shop sells them).

signal start_requested(kind: String, shifting: bool, hard: bool)
signal closed

const ICONS := "res://assets/textures/icon_%s.png"
const MODE_TEXT := {
	"classic": "CLASSIC - You stay the piece you choose.",
	"shifting": "SHIFTING - Every 4 moves you become a different piece. The next one is shown in advance.",
	"hard": "HARD - No squares are marked. Pick a square your piece can't reach and the Hand lurches closer.",
}

@onready var classic_button: Button = $Center/Panel/Box/Modes/Classic
@onready var shifting_button: Button = $Center/Panel/Box/Modes/Shifting
@onready var hard_button: Button = $Center/Panel/Box/Modes/Hard
@onready var pieces_box: GridContainer = $Center/Panel/Box/Pieces
@onready var desc: Label = $Center/Panel/Box/Desc
@onready var best: Label = $Center/Panel/Box/Best
@onready var start_button: Button = $Center/Panel/Box/Buttons/Start
@onready var back_button: Button = $Center/Panel/Box/Buttons/Back

var selected := "knight"
var shifting := false
var hard := false
var buttons := {}


func _ready() -> void:
	for kind in ChessMoves.KINDS:
		var b: Button = pieces_box.get_node(kind.capitalize())
		buttons[kind] = b
		b.pressed.connect(_on_piece.bind(kind))
		b.focus_entered.connect(_describe_piece.bind(kind))
		b.mouse_entered.connect(_describe_piece.bind(kind))
	classic_button.pressed.connect(func() -> void: set_mode(false, hard))
	shifting_button.pressed.connect(func() -> void: set_mode(true, hard))
	hard_button.pressed.connect(func() -> void: set_mode(shifting, not hard))
	for pair in [[classic_button, "classic"], [shifting_button, "shifting"], [hard_button, "hard"]]:
		(pair[0] as Button).focus_entered.connect(func() -> void: desc.text = MODE_TEXT[pair[1]])
		(pair[0] as Button).mouse_entered.connect(func() -> void: desc.text = MODE_TEXT[pair[1]])
	start_button.pressed.connect(start)
	back_button.pressed.connect(close)


func open(kind: String, p_shifting: bool, p_hard: bool) -> void:
	visible = true
	shifting = p_shifting
	hard = p_hard
	refresh()
	_select(kind if SaveData.is_unlocked(kind) else "knight")
	_show_mode()
	start_button.grab_focus()


## Hides the screen. `back` (BACK / Esc) tells the game to show the main menu
## again; starting a run closes it quietly.
func close(back: bool = true) -> void:
	if not visible:
		return
	visible = false
	if back:
		closed.emit()


## Picks Classic or Shifting, and Hard on or off.
func set_mode(p_shifting: bool, p_hard: bool) -> void:
	var changed_hard := p_hard != hard
	shifting = p_shifting
	hard = p_hard
	Sfx.play("select", -6)
	_show_mode()
	desc.text = MODE_TEXT["hard" if changed_hard else ("shifting" if shifting else "classic")]


func _show_mode() -> void:
	classic_button.button_pressed = not shifting
	shifting_button.button_pressed = shifting
	hard_button.button_pressed = hard
	hard_button.text = "HARD: ON" if hard else "HARD: OFF"
	_show_best()


func refresh() -> void:
	for kind in ChessMoves.KINDS:
		var b: Button = buttons[kind]
		var earned := SaveData.is_unlocked(kind)
		b.icon = load(ICONS % (kind if earned else "lock"))
		b.text = ChessMoves.NAMES[kind] if earned else "RANK %d" % SaveData.UNLOCK_RANK[kind]
		b.modulate = Color.WHITE if earned else Color(0.6, 0.58, 0.6)
	if visible and not SaveData.is_unlocked(selected):
		_select("knight")


func _select(kind: String) -> void:
	selected = kind
	for k in buttons:
		(buttons[k] as Button).button_pressed = k == kind
	_describe_piece(kind)
	_show_best()


func _show_best() -> void:
	var mode := SaveData.mode_key(shifting, hard)
	var b := SaveData.best_in(mode, selected)
	best.text = "BEST AS %s IN %s: %d" % [ChessMoves.NAMES[selected], mode.replace("_", " + ").to_upper(), b]


func _describe_piece(kind: String) -> void:
	if SaveData.is_unlocked(kind):
		desc.text = "%s - %s" % [ChessMoves.NAMES[kind], ChessMoves.RULES[kind]]
	else:
		desc.text = "%s - Reach rank %d with any piece to earn it, or buy it in the Shop." % [ChessMoves.NAMES[kind], SaveData.UNLOCK_RANK[kind]]


func _on_piece(kind: String) -> void:
	if not SaveData.is_unlocked(kind):
		Sfx.play("tick", -4, 0.6)
		(buttons[kind] as Button).button_pressed = false
		_describe_piece(kind)
		return
	if kind == selected:
		start()
		return
	Sfx.play("select", -6)
	_select(kind)


func start() -> void:
	if not visible or not SaveData.is_unlocked(selected):
		return
	Sfx.play("select", -4)
	start_requested.emit(selected, shifting, hard)


## Portrait: three pieces per row and narrower text.
func set_portrait(portrait: bool) -> void:
	pieces_box.columns = 3 if portrait else 6
	desc.custom_minimum_size = Vector2(236, 48) if portrait else Vector2(430, 32)
	for b in [classic_button, shifting_button, hard_button]:
		(b as Button).custom_minimum_size.x = 74 if portrait else 110


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
