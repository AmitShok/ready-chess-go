class_name TitleMenu
extends Control
## Title screen: pick your piece (locked ones show the rank that earns them),
## then PLAY. Clicking the selected piece again also starts.

signal start_requested(kind: String)
signal options_requested
signal customize_requested

const ICONS := "res://assets/textures/icon_%s.png"

@onready var pieces_box: GridContainer = $Center/Box/Pieces
@onready var buttons_box: GridContainer = $Center/Box/Buttons
@onready var logo: HBoxContainer = $Center/Box/Logo
@onready var desc: Label = $Center/Box/Desc
@onready var best: Label = $Center/Box/Best
@onready var play_button: Button = $Center/Box/Buttons/Play
@onready var options_button: Button = $Center/Box/Buttons/Options
@onready var customize_button: Button = $Center/Box/Buttons/Customize
@onready var quit_button: Button = $Center/Box/Buttons/Quit

var selected := "knight"
var buttons := {}


func _ready() -> void:
	for kind in ChessMoves.KINDS:
		var b: Button = pieces_box.get_node(kind.capitalize())
		buttons[kind] = b
		b.pressed.connect(_on_piece.bind(kind))
		b.focus_entered.connect(_describe.bind(kind))
		b.mouse_entered.connect(_describe.bind(kind))
	play_button.pressed.connect(func() -> void: _start())
	options_button.pressed.connect(func() -> void:
		Sfx.play("select", -6)
		options_requested.emit())
	customize_button.pressed.connect(func() -> void:
		Sfx.play("select", -6)
		customize_requested.emit())
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	quit_button.visible = OS.get_name() != "Web"


## Portrait: 3 pieces and 2 buttons per row, a smaller logo, narrower text.
func set_portrait(portrait: bool) -> void:
	pieces_box.columns = 3 if portrait else 6
	buttons_box.columns = 2 if portrait else 4
	for l in logo.get_children():
		(l as Label).add_theme_font_size_override("font_size", 32 if portrait else 48)
	logo.add_theme_constant_override("separation", 8 if portrait else 14)
	desc.custom_minimum_size = Vector2(250, 48) if portrait else Vector2(430, 32)
	var tag: Label = $Center/Box/Tag
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
	tag.custom_minimum_size.x = 250 if portrait else 0


func open(kind: String) -> void:
	visible = true
	refresh()
	_select(kind if SaveData.is_unlocked(kind) else "knight")
	(buttons[selected] as Button).grab_focus()


func close() -> void:
	visible = false


func refresh() -> void:
	for kind in ChessMoves.KINDS:
		var b: Button = buttons[kind]
		var earned := SaveData.is_unlocked(kind)
		b.icon = load(ICONS % (kind if earned else "lock"))
		b.text = ChessMoves.NAMES[kind] if earned else "RANK %d" % SaveData.UNLOCK_RANK[kind]
		b.modulate = Color.WHITE if earned else Color(0.6, 0.58, 0.6)
	best.text = "BEST RANK %d    RUNS %d" % [SaveData.best_overall, SaveData.runs]


func _select(kind: String) -> void:
	selected = kind
	for k in buttons:
		(buttons[k] as Button).button_pressed = k == kind
	_describe(kind)


func _describe(kind: String) -> void:
	if SaveData.is_unlocked(kind):
		var b := SaveData.best_for(kind)
		desc.text = "%s - %s%s" % [ChessMoves.NAMES[kind], ChessMoves.RULES[kind], ("   Best: %d" % b) if b > 0 else ""]
	else:
		desc.text = "%s - Reach rank %d with any piece to earn it." % [ChessMoves.NAMES[kind], SaveData.UNLOCK_RANK[kind]]


func _on_piece(kind: String) -> void:
	if not SaveData.is_unlocked(kind):
		Sfx.play("tick", -4, 0.6)
		(buttons[kind] as Button).button_pressed = false
		_describe(kind)
		return
	if kind == selected and visible and is_inside_tree():
		_start()
		return
	Sfx.play("select", -6)
	_select(kind)


func _start() -> void:
	if not SaveData.is_unlocked(selected):
		return
	Sfx.play("select", -4)
	start_requested.emit(selected)

