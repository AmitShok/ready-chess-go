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
@onready var panel: PanelContainer = $Panel
@onready var scroll: TouchScroll = $Panel/Box/Scroll
@onready var grid: GridContainer = $Panel/Box/Scroll/Items
@onready var item_name: Label = $Panel/Box/Name
@onready var desc: Label = $Panel/Box/Desc
@onready var status: Label = $Panel/Box/Status
@onready var back: Button = $Panel/Box/Back
@onready var buy_button: Button = $Panel/Box/Buy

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
	buy_button.pressed.connect(buy)


## Landscape: a panel down the left, two columns of looks, the board on the
## right. Portrait: a panel across the bottom, one scrolling column, the board above.
func set_portrait(portrait: bool) -> void:
	if portrait:
		panel.anchor_left = 0.0
		panel.anchor_top = 0.44
		panel.anchor_right = 1.0
		panel.anchor_bottom = 1.0
		panel.offset_left = 4
		panel.offset_top = 0
		panel.offset_right = -4
		panel.offset_bottom = -4
	else:
		panel.anchor_left = 0.0
		panel.anchor_top = 0.0
		panel.anchor_right = 0.0
		panel.anchor_bottom = 1.0
		panel.offset_left = 6
		panel.offset_top = 6
		panel.offset_right = 298
		panel.offset_bottom = -6
	grid.columns = 1 if portrait else 2
	for t in tabs.values():
		(t as Button).custom_minimum_size.x = 72 if portrait else 86
	scroll.custom_minimum_size = Vector2(0, 92 if portrait else 100)
	# Portrait gives spare height to the list; landscape to the description.
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_FILL
	desc.size_flags_vertical = Control.SIZE_FILL if portrait else Control.SIZE_EXPAND_FILL
	for b in grid.get_children():
		(b as Button).custom_minimum_size = Vector2(226 if portrait else 130, 20)   # room for the scroll bar
	for l in [desc, status]:
		(l as Label).custom_minimum_size.x = 236 if portrait else 264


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
		_scroll_to(focus)


## Shows item `i` on the board; equips it if it's been earned.
## Ignored when the finger was scrolling the list rather than tapping.
func pick(i: int) -> void:
	if scroll.dragged:
		return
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
	_scroll_to(grid.get_child(i) as Control)


## Scrolls a look into view once the panel has re-laid itself out (showing or
## hiding BUY changes how tall the list is).
func _scroll_to(c: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(c):
		scroll.ensure_control_visible(c)


func _describe(id: String) -> void:
	var it := Cosmetics.find(category, id)
	item_name.text = it.name
	desc.text = it.desc
	if Cosmetics.is_unlocked(it):
		status.text = "EQUIPPED" if SaveData.selected(category) == id else "UNLOCKED"
		status.modulate = Color(0.95, 0.78, 0.4)
		buy_button.visible = false
	else:
		status.text = "LOCKED - " + Cosmetics.progress_text(it)
		status.modulate = Color(0.9, 0.35, 0.3)
		buy_button.visible = true
		buy_button.text = "BUY %d   (YOU HAVE %d)" % [int(it.get("price", 0)), SaveData.coins]


## Buys the locked look on show (and equips it) if there are enough coins.
func buy() -> void:
	var it := Cosmetics.find(category, looking)
	if it.is_empty() or Cosmetics.is_unlocked(it):
		return
	if SaveData.buy_look(category, looking):
		Sfx.play("buy", -3)
		var i := Cosmetics.items(category).find(it)
		show_category(category)
		if i >= 0:
			(grid.get_child(i) as Button).grab_focus()
		_describe(looking)
	else:
		Sfx.play("tick", -4, 0.6)
		status.text = "NOT ENOUGH COINS (%d / %d)" % [SaveData.coins, int(it.get("price", 0))]


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
