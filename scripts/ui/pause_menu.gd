class_name PauseMenu
extends Control
## Paused mid-run: resume, start over with the same piece, or give up.

signal resumed
signal restart_requested
signal title_requested

@onready var resume_button: Button = $Center/Panel/Box/Resume
@onready var restart_button: Button = $Center/Panel/Box/Restart
@onready var title_button: Button = $Center/Panel/Box/Title


func _ready() -> void:
	resume_button.pressed.connect(func() -> void: resumed.emit())
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	title_button.pressed.connect(func() -> void: title_requested.emit())


func open() -> void:
	visible = true
	resume_button.grab_focus()


func close() -> void:
	visible = false
