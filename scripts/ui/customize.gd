class_name CustomizeMenu
extends Control
## Pick your piece set, board and sky. Every pick shows at once on the board
## beside the panel. Locked ones can still be previewed but not equipped, and
## say which challenge earns them and how close you are.

signal preview_requested(category: String, id: String)
signal closed

const LOCK := "res://assets/textures/icon_lock.png"

@onready var tabs := {
	Cosmetics.PIECES: $Panel/Box/Tabs/Pieces as Button,
	Cosmetics.BOARDS: $Panel/Box/Tabs/Board as Button,
	Cosmetics.SKIES: $Panel/Box/Tabs/Sky as Button,
}
@onready var grid: GridContainer = $Panel/Box/Items
@onready var item_name: Label = $Panel/Box/Name
@onready var desc: Label = $Panel/Box/Desc
@onready var status: Label = $Panel/Box/Status
@onready var back: Button = $Panel/Box/Back

var category := Cosmetics.PIECES
## The id on show in this category (equipped, or a locked one being previewed).
var looking := ""


func _ready() -> void:
	for cat in tabs:
		(tabs[cat] as Button).pressed.connect(show_category.bind(cat))
	for i in grid.get_child_count():
		var b: Button = grid.get_child(i)
		b.pressed.connect(pick.bind(i))
	back.pressed.connect(close)


func open() -> void:
	visible = true
	show_category(Cosmetics.PIECES)


func close() -> void:
	if not visible:
		return
	visible = false
	Sfx.play("select", -6)
	closed.emit()


func show_category(cat: String) -> void:
	# Leaving a tab puts its equipped look back (in case a locked one was previewed).
	if looking != "" and looking != SaveData.selected(category):
		preview_requested.emit(category, SaveData.selected(category))
	category = cat
	for c in tabs:
		(tabs[c] as Button).button_pressed = c == cat
	var list := Cosmetics.items(cat)
	var focus: Button = null
	for i in grid.get_child_count():
		var b: Button = grid.get_child(i)
		if i >= list.size():
			b.visible = false
			continue
		var it: Dictionary = list[i]
		var have := Cosmetics.is_unlocked(it)
		b.visible = true
		b.text = it.name
		b.icon = null if have else load(LOCK)
		b.modulate = Color.WHITE if have else Color(0.62, 0.6, 0.62)
		b.button_pressed = it.id == SaveData.selected(cat)
		if b.button_pressed:
			focus = b
	looking = SaveData.selected(cat)
	_describe(looking)
	if focus:
		focus.grab_focus()


## Shows item `i` on the board; equips it if it's been earned.
func pick(i: int) -> void:
	var list := Cosmetics.items(category)
	if i < 0 or i >= list.size():
		return
	var it: Dictionary = list[i]
	looking = it.id
	preview_requested.emit(category, it.id)
	if SaveData.equip(category, it.id):
		Sfx.play("select", -6)
	else:
		Sfx.play("tick", -4, 0.6)
	for j in grid.get_child_count():
		(grid.get_child(j) as Button).button_pressed = j == i
	_describe(it.id)


func _describe(id: String) -> void:
	var it := Cosmetics.find(category, id)
	item_name.text = it.name
	desc.text = it.desc
	if Cosmetics.is_unlocked(it):
		status.text = "EQUIPPED" if SaveData.selected(category) == id else "UNLOCKED"
		status.modulate = Color(0.95, 0.78, 0.4)
	else:
		status.text = "LOCKED - " + Cosmetics.progress_text(it)
		status.modulate = Color(0.9, 0.35, 0.3)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
