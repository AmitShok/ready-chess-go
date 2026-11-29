class_name OptionsMenu
extends Control
## Brightness, volumes, fullscreen, screen shake and the PS1 dither filter. Changes apply
## live and are saved immediately.

signal closed

@onready var brightness: HSlider = $Center/Panel/Box/Brightness/Slider
@onready var master: HSlider = $Center/Panel/Box/Master/Slider
@onready var sfx: HSlider = $Center/Panel/Box/Sfx/Slider
@onready var ambience: HSlider = $Center/Panel/Box/Ambience/Slider
@onready var music: HSlider = $Center/Panel/Box/Music/Slider
@onready var fullscreen: CheckButton = $Center/Panel/Box/Fullscreen
@onready var shake: CheckButton = $Center/Panel/Box/Shake
@onready var filter: CheckButton = $Center/Panel/Box/Filter
@onready var back: Button = $Center/Panel/Box/Back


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
	back.pressed.connect(close)


func open() -> void:
	brightness.set_value_no_signal(SaveData.brightness)
	master.set_value_no_signal(SaveData.master_volume)
	sfx.set_value_no_signal(SaveData.sfx_volume)
	ambience.set_value_no_signal(SaveData.ambience_volume)
	music.set_value_no_signal(SaveData.music_volume)
	fullscreen.set_pressed_no_signal(SaveData.fullscreen)
	shake.set_pressed_no_signal(SaveData.screen_shake)
	filter.set_pressed_no_signal(SaveData.psx_filter)
	visible = true
	brightness.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	SaveData.save()
	Sfx.play("select", -6)
	closed.emit()


func _apply(key: String, value: Variant) -> void:
	SaveData.set(key, value)
	SaveData.apply_settings()
	SaveData.save()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
