class_name OptionsMenu
extends Control
## Brightness, volumes, fullscreen, screen shake and the PS1 dither filter
## (applied live and saved immediately), plus UNLOCK EVERYTHING and RESET
## PROGRESS, each of which asks first.

signal closed

const COLS := "Center/Panel/Box/Cols/"

@onready var brightness: HSlider = get_node(COLS + "Left/Brightness/Slider")
@onready var master: HSlider = get_node(COLS + "Left/Master/Slider")
@onready var sfx: HSlider = get_node(COLS + "Left/Sfx/Slider")
@onready var ambience: HSlider = get_node(COLS + "Left/Ambience/Slider")
@onready var music: HSlider = get_node(COLS + "Left/Music/Slider")
@onready var fullscreen: CheckButton = get_node(COLS + "Right/Fullscreen")
@onready var shake: CheckButton = get_node(COLS + "Right/Shake")
@onready var filter: CheckButton = get_node(COLS + "Right/Filter")
@onready var unlock_button: Button = get_node(COLS + "Right/Unlock")
@onready var reset_button: Button = get_node(COLS + "Right/Reset")
@onready var back: Button = $Center/Panel/Box/Back
@onready var confirm: Control = $Confirm
@onready var question: Label = $Confirm/Center/Panel/Box/Question
@onready var yes_button: Button = $Confirm/Center/Panel/Box/Buttons/Yes
@onready var no_button: Button = $Confirm/Center/Panel/Box/Buttons/No

@onready var cols: GridContainer = $Center/Panel/Box/Cols

## What the confirmation box is asking about: "unlock", "reset" or "".
var pending := ""


func _ready() -> void:
	brightness.min_value = SaveData.BRIGHTNESS_MIN
	brightness.max_value = SaveData.BRIGHTNESS_MAX
	brightness.value_changed.connect(func(v: float) -> void: _apply("brightness", v))
	master.value_changed.connect(func(v: float) -> void: _apply("master_volume", v))
	sfx.value_changed.connect(func(v: float) -> void:
		_apply("sfx_volume", v)
		Sfx.play("land", -4, 1.0, 3))
	ambience.value_changed.connect(func(v: float) -> void: _apply("ambience_volume", v))
	music.value_changed.connect(func(v: float) -> void: _apply("music_volume", v))
	fullscreen.toggled.connect(func(on: bool) -> void: _apply("fullscreen", on))
	shake.toggled.connect(func(on: bool) -> void: _apply("screen_shake", on))
	filter.toggled.connect(func(on: bool) -> void: _apply("psx_filter", on))
	unlock_button.pressed.connect(func() -> void:
		ask("unlock", "UNLOCK EVERYTHING?\nEvery piece, set, board and sky becomes yours without the challenges."))
	reset_button.pressed.connect(func() -> void:
		ask("reset", "RESET ALL PROGRESS?\nBests, runs, challenges and unlocks are erased. Your settings are kept. This can't be undone."))
	yes_button.pressed.connect(answer.bind(true))
	no_button.pressed.connect(answer.bind(false))
	back.pressed.connect(close)


## Portrait stacks the sliders above the switches and buttons.
func set_portrait(portrait: bool) -> void:
	cols.columns = 1 if portrait else 2


func open() -> void:
	brightness.set_value_no_signal(SaveData.brightness)
	master.set_value_no_signal(SaveData.master_volume)
	sfx.set_value_no_signal(SaveData.sfx_volume)
	ambience.set_value_no_signal(SaveData.ambience_volume)
	music.set_value_no_signal(SaveData.music_volume)
	fullscreen.set_pressed_no_signal(SaveData.fullscreen)
	shake.set_pressed_no_signal(SaveData.screen_shake)
	filter.set_pressed_no_signal(SaveData.psx_filter)
	_refresh_buttons()
	confirm.visible = false
	pending = ""
	visible = true
	brightness.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	confirm.visible = false
	SaveData.save()
	Sfx.play("select", -6)
	closed.emit()


## Opens the confirmation box. NO has the focus, so a stray key press is safe.
func ask(what: String, text: String) -> void:
	pending = what
	question.text = text
	confirm.visible = true
	Sfx.play("tick", -6)
	no_button.grab_focus()


func answer(yes: bool) -> void:
	var what := pending
	pending = ""
	confirm.visible = false
	if yes:
		match what:
			"unlock":
				SaveData.unlock_everything()
				Sfx.play("promote", -4)
			"reset":
				SaveData.reset_progress()
				Sfx.play("toll", -6)
	_refresh_buttons()
	if unlock_button.disabled:
		reset_button.grab_focus()
	else:
		(reset_button if what == "reset" else unlock_button).grab_focus()


func _refresh_buttons() -> void:
	unlock_button.disabled = SaveData.unlock_all
	unlock_button.text = "ALL UNLOCKED" if SaveData.unlock_all else "UNLOCK EVERYTHING"


func _apply(key: String, value: Variant) -> void:
	SaveData.set(key, value)
	SaveData.apply_settings()
	SaveData.save()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if confirm.visible:
			answer(false)
		else:
			close()
		get_viewport().set_input_as_handled()
