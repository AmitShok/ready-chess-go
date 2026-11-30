class_name GameOverPanel
extends Control
## CHECKMATE: how you were taken, the rank you reached, and what you earned.

signal again
signal pieces

@onready var mate: Label = $Center/Panel/Box/Mate
@onready var cause: Label = $Center/Panel/Box/Cause
@onready var line: Label = $Center/Panel/Box/Line
@onready var rank: Label = $Center/Panel/Box/Rank
@onready var best: Label = $Center/Panel/Box/Best
@onready var earned: Label = $Center/Panel/Box/Earned
@onready var mode: Label = $Center/Panel/Box/Mode
@onready var coins: Label = $Center/Panel/Box/Coins
@onready var again_button: Button = $Center/Panel/Box/Buttons/Again
@onready var pieces_button: Button = $Center/Panel/Box/Buttons/Pieces


func _ready() -> void:
	again_button.pressed.connect(func() -> void: again.emit())
	pieces_button.pressed.connect(func() -> void: pieces.emit())


func show_result(cause_title: String, cause_line: String, reached: int, best_rank: int, new_best: bool, unlocked: Array, coins_won: int = 0, mode_name: String = "CLASSIC") -> void:
	mode.text = mode_name
	coins.text = "+%d COINS" % coins_won
	coins.visible = coins_won > 0
	cause.text = cause_title
	line.text = cause_line
	rank.text = "RANK %d" % reached
	best.text = "NEW BEST!" if new_best and reached > 0 else "BEST %d" % best_rank
	best.modulate = Color(1.0, 0.8, 0.4) if new_best and reached > 0 else Color.WHITE
	var names: Array[String] = []
	for n in unlocked:
		names.append(str(n))
	earned.text = ("EARNED: " + ", ".join(names)) if not names.is_empty() else ""
	earned.visible = not names.is_empty()
	visible = true
	again_button.grab_focus()


func set_portrait(portrait: bool) -> void:
	($Center/Panel/Box as Control).custom_minimum_size.x = 230 if portrait else 260
	earned.custom_minimum_size.x = 230 if portrait else 250


func close() -> void:
	visible = false
