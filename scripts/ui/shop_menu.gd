class_name ShopMenu
extends Control
## The Shop (main menu > SHOP): spend coins on power-ups for your next run, or
## on any piece but the pawn before you've reached its rank. (Looks are bought
## in Customize.)

signal closed

const ICONS := "res://assets/textures/%s.png"
const PIECES: Array[String] = ["king", "knight", "bishop", "rook", "queen"]
const ROWS := 8   # 3 power-ups, then the 5 pieces

@onready var wallet: Label = $Center/Panel/Box/Wallet/Coins
@onready var scroll: TouchScroll = $Center/Panel/Box/Scroll
@onready var status: Label = $Center/Panel/Box/Status
@onready var back: Button = $Center/Panel/Box/Back

## Row nodes: 3 power-ups then 5 pieces. Each row: Icon, Info/Name, Info/Desc, Buy.
var rows: Array[Control] = []


func _ready() -> void:
	var list := $Center/Panel/Box/Scroll/Rows
	for i in ROWS:
		var row: Control = list.get_node("Row%d" % i)
		rows.append(row)
		(row.get_node("Buy") as Button).pressed.connect(buy.bind(i))
	back.pressed.connect(close)


func open() -> void:
	visible = true
	status.text = "Power-ups are used up on your next run, one of each."
	refresh()
	(rows[0].get_node("Buy") as Button).grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	Sfx.play("select", -6)
	closed.emit()


func refresh() -> void:
	wallet.text = str(SaveData.coins)
	for i in 3:
		var p: Dictionary = Shop.POWERUPS[i]
		var owned := int(SaveData.powerups.get(p.id, 0))
		_fill(rows[i], load(ICONS % p.icon), p.name + ("  x%d" % owned if owned > 0 else ""), p.desc, int(p.price), true)
	for i in PIECES.size():
		var kind: String = PIECES[i]
		var have := SaveData.is_unlocked(kind)
		_fill(rows[3 + i], load(ICONS % ("icon_" + kind)), ChessMoves.NAMES[kind],
			"Yours." if have else "Play it now instead of reaching rank %d first." % SaveData.UNLOCK_RANK[kind],
			int(Shop.PIECE_PRICES[kind]), not have)


func _fill(row: Control, icon: Texture2D, title: String, text: String, price: int, for_sale: bool) -> void:
	(row.get_node("Icon") as TextureRect).texture = icon
	(row.get_node("Info/Name") as Label).text = title
	(row.get_node("Info/Desc") as Label).text = text
	var b: Button = row.get_node("Buy")
	b.text = str(price) if for_sale else "OWNED"
	b.icon = load(ICONS % "icon_coin") if for_sale else null
	b.disabled = not for_sale
	b.modulate = Color.WHITE if SaveData.coins >= price or not for_sale else Color(0.75, 0.6, 0.6)


## Buys row `i` (0-2 power-ups, 3-7 pieces).
func buy(i: int) -> void:
	var ok := false
	var price := 0
	if i < 3:
		var p: Dictionary = Shop.POWERUPS[i]
		price = int(p.price)
		ok = SaveData.buy_powerup(p.id)
	else:
		var kind: String = PIECES[i - 3]
		price = int(Shop.PIECE_PRICES[kind])
		ok = SaveData.buy_piece(kind)
	if ok:
		Sfx.play("buy", -3)
		status.text = "BOUGHT!"
	else:
		Sfx.play("tick", -4, 0.6)
		status.text = "NOT ENOUGH COINS (%d / %d)" % [SaveData.coins, price]
	refresh()


## Portrait: narrower descriptions and a taller list.
func set_portrait(portrait: bool) -> void:
	for row in rows:
		(row.get_node("Info/Desc") as Label).custom_minimum_size.x = 116 if portrait else 250
	scroll.custom_minimum_size = Vector2(0, 300 if portrait else 150)
	status.custom_minimum_size.x = 220 if portrait else 250


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
