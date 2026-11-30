class_name TitleMenu
extends Control
## The main menu: the logo and one column of buttons. Choosing a mode and a
## piece happens on the game setup screen (PLAY), not here.

signal play_requested
signal customize_requested
signal shop_requested
signal options_requested

@onready var logo: HBoxContainer = $Center/Box/Logo
@onready var play_button: Button = $Center/Box/Menu/Play
@onready var customize_button: Button = $Center/Box/Menu/Customize
@onready var shop_button: Button = $Center/Box/Menu/Shop
@onready var options_button: Button = $Center/Box/Menu/Options
@onready var quit_button: Button = $Center/Box/Menu/Quit
@onready var coins: Label = $Center/Box/Footer/Coins
@onready var best: Label = $Center/Box/Footer/Best


func _ready() -> void:
	play_button.pressed.connect(_emit.bind(play_requested))
	customize_button.pressed.connect(_emit.bind(customize_requested))
	shop_button.pressed.connect(_emit.bind(shop_requested))
	options_button.pressed.connect(_emit.bind(options_requested))
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	quit_button.visible = OS.get_name() != "Web"


func _emit(sig: Signal) -> void:
	if not visible:
		return
	Sfx.play("select", -6)
	sig.emit()


func open() -> void:
	visible = true
	refresh()
	play_button.grab_focus()


func close() -> void:
	visible = false


func refresh() -> void:
	coins.text = str(SaveData.coins)
	best.text = "    BEST RANK %d" % SaveData.best_overall


func set_portrait(portrait: bool) -> void:
	for l in logo.get_children():
		(l as Label).add_theme_font_size_override("font_size", 32 if portrait else 48)
	logo.add_theme_constant_override("separation", 8 if portrait else 14)
	var tag: Label = $Center/Box/Tag
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
	tag.custom_minimum_size.x = 250 if portrait else 0
