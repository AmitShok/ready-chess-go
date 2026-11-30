class_name Lane
extends Node3D
## One rank of the endless board, built from a LaneGen spec. Owns everything
## standing or moving on it and answers the questions the rules ask:
## is a square blocked, is it the abyss, is something about to take you here.

signal tolled(lane: Lane)    # the bell before the black queen charges
signal charged(lane: Lane)   # she is on her way

const CHARGE_SPEED := 24.0
const WARN_TIME := 1.3
const PLAYER_HALF := 0.28
const MILESTONE_EVERY := 10

var row := 0
var type := LaneGen.RANK
var dir := 1
var speed := 0.0
## patrol: {x, hw, node, kind, bob}
var movers: Array[Dictionary] = []
## abyss: {x, len, node, phase}
var platforms: Array[Dictionary] = []
var blocked := {}
var promo_col := -1
var promo_node: Node3D
var promo_tile: MeshInstance3D
## Coins lying on this rank: file -> {node, value}.
var coins := {}
var charge_state := "idle"
var charge_timer := 0.0
var queen_x := 0.0
var queen: PieceModel

var _spec: Dictionary
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _flames: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _lamp_lights: Array[OmniLight3D] = []
var _lamp_mat: ShaderMaterial


func setup(spec: Dictionary) -> void:
	_spec = spec
	row = spec.row
	type = spec.type
	position = Vector3(0, 0, -row)
	_time = float(posmod(row * 7919, 1000)) * 0.01
	match type:
		LaneGen.PATROL:
			_build_patrol()
		LaneGen.ABYSS:
			_build_abyss()
		LaneGen.QUEEN:
			_build_queen_line()
		_:
			_build_rank()
	if row > 0 and row % MILESTONE_EVERY == 0:
		_milestone()
	for c in spec.get("coins", []):
		_add_coin(int(c.col), int(c.value))


# --- Queries -------------------------------------------------------------------------

func is_void() -> bool:
	return type == LaneGen.ABYSS


func is_blocked(col: int) -> bool:
	return blocked.has(col)


func is_warning() -> bool:
	return type == LaneGen.QUEEN and charge_state == "warn"


## What would take a piece standing at file `x` right now, or {} if nothing.
func hit_at(x: float) -> Dictionary:
	if type == LaneGen.PATROL:
		for m in movers:
			var mx: float = m.x
			var hw: float = m.hw
			if absf(mx - x) < hw + PLAYER_HALF:
				return {"cause": "captured", "by": m.kind, "dir": dir}
	elif type == LaneGen.QUEEN and charge_state == "charge":
		if absf(queen_x - x) < 0.55 + PLAYER_HALF:
			return {"cause": "queen", "by": "queen", "dir": dir}
	return {}


## The slab under file `x`, or {} if it is open abyss.
func platform_at(x: float) -> Dictionary:
	for p in platforms:
		var px: float = p.x
		var plen: int = p.len
		if absf(x - px) <= plen * 0.5 + 0.12:
			return p
	return {}


## The centre of the slab square nearest `x` (pieces always stand on a square).
static func snap_on(p: Dictionary, x: float) -> float:
	var plen: int = p.len
	var px: float = p.x
	var i := clampi(roundi(x - px + (plen - 1) * 0.5), 0, plen - 1)
	return px - (plen - 1) * 0.5 + i


static func platform_y(p: Dictionary) -> float:
	var n: Node3D = p.node
	return n.position.y


## Picks up the coin on file `col`, if there is one. Returns its value (0 if none).
func take_coin(col: int) -> int:
	if not coins.has(col):
		return 0
	var c: Dictionary = coins[col]
	coins.erase(col)
	(c.node as Node3D).queue_free()
	return int(c.value)


func _add_coin(col: int, value: int) -> void:
	if col < 0 or col >= ChessMoves.FILES or blocked.has(col):
		return
	var root := Node3D.new()
	root.position = Vector3(Kit.file_x(col), 0.42, 0)
	root.scale = Vector3.ONE * 1.45   # big enough to spot on a phone
	add_child(root)
	var gem := value >= LaneGen.GEM_VALUE
	var mesh := Kit.make("gem" if gem else "coin", "gem" if gem else "gold")
	if not gem:
		mesh.rotation.x = PI / 2
	root.add_child(mesh)
	var shadow := Kit.make("quad", "blob", Vector3(0, -0.28, 0))
	shadow.scale = Vector3(0.4, 1, 0.4)
	root.add_child(shadow)
	coins[col] = {"node": root, "value": value}


## A promotion square works once; the gold fades from the stone after.
func use_promotion() -> void:
	promo_col = -1
	if promo_node:
		promo_node.queue_free()
		promo_node = null
	if promo_tile:
		promo_tile.queue_free()
		promo_tile = null


# --- Simulation ----------------------------------------------------------------------

func tick(delta: float) -> void:
	_time += delta
	match type:
		LaneGen.PATROL:
			for m in movers:
				var x: float = m.x + dir * speed * delta
				if x > LaneGen.WRAP_MAX:
					x -= LaneGen.WRAP_LEN
				elif x < LaneGen.WRAP_MIN:
					x += LaneGen.WRAP_LEN
				m.x = x
				var n: Node3D = m.node
				n.position.x = Kit.file_x(x)
				if m.kind == "pawn":
					n.position.y = absf(sin(_time * 7.0 + float(m.bob))) * 0.07
		LaneGen.ABYSS:
			for p in platforms:
				var plen: int = p.len
				var x: float = p.x + dir * speed * delta
				if dir > 0 and x - plen * 0.5 > LaneGen.WRAP_MAX:
					x -= LaneGen.WRAP_LEN
				elif dir < 0 and x + plen * 0.5 < LaneGen.WRAP_MIN:
					x += LaneGen.WRAP_LEN
				p.x = x
				var n: Node3D = p.node
				n.position = Vector3(Kit.file_x(x), sin(_time * 1.6 + float(p.phase)) * 0.04, 0)
		LaneGen.QUEEN:
			_tick_queen(delta)
	for f in _flames:
		var k := 0.8 + 0.25 * sin(_time * 23.0 + f.position.x * 5.0) + 0.15 * sin(_time * 41.0)
		f.scale = Vector3(1.0, k, 1.0)
	for col in coins:
		var n: Node3D = coins[col].node
		n.rotation.y = _time * 2.4 + col
		n.position.y = 0.42 + sin(_time * 3.0 + col) * 0.05
	if promo_node:
		promo_node.rotation.y = _time * 1.5
		promo_node.position.y = 0.55 + sin(_time * 2.0) * 0.06


func _tick_queen(delta: float) -> void:
	charge_timer -= delta
	match charge_state:
		"idle":
			if charge_timer <= 0.0:
				charge_state = "warn"
				charge_timer = WARN_TIME
				_set_lamps(true)
				tolled.emit(self)
		"warn":
			var flick := 0.5 + 0.5 * sin(_time * 30.0)
			for l in _lamp_lights:
				l.light_energy = 1.6 + flick * 1.4
			if charge_timer <= 0.0:
				charge_state = "charge"
				queen_x = -10.0 if dir > 0 else 18.0
				queen.position.x = Kit.file_x(queen_x)
				queen.visible = true
				charged.emit(self)
		"charge":
			queen_x += dir * CHARGE_SPEED * delta
			queen.position.x = Kit.file_x(queen_x)
			if (dir > 0 and queen_x > 19.0) or (dir < 0 and queen_x < -11.0):
				charge_state = "idle"
				queen.visible = false
				charge_timer = _rng.randf_range(float(_spec.gap_min), float(_spec.gap_max))
				_set_lamps(false)


func _set_lamps(on: bool) -> void:
	_lamp_mat.set_shader_parameter("albedo", Color(1.0, 0.22, 0.12) if on else Color(0.2, 0.07, 0.06))
	for l in _lamp_lights:
		l.light_energy = 2.4 if on else 0.0
		l.visible = on


# --- Building ------------------------------------------------------------------------

## Squares across the whole visible width: the nine files plus dark cobbles beyond.
## a1 is a dark square, as on a real board.
func _tiles(light: String, dark: String) -> void:
	var groups := {}
	for c in range(-7, 16):
		var on := c >= 0 and c < ChessMoves.FILES
		var m := "tile_off"
		if on:
			m = dark if posmod(c + row, 2) == 0 else light
		if not groups.has(m):
			groups[m] = []
		groups[m].append(Transform3D(Basis(), Vector3(Kit.file_x(c), 0.0 if on else -0.12, 0)))
	for m in groups:
		_multimesh("tile", m, groups[m])


func _multimesh(mesh_name: String, mat_name: String, transforms: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Kit.mesh(mesh_name)
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Kit.mat(mat_name)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _build_rank() -> void:
	_tiles("tile_bone", "tile_ebony")
	for o in _spec.obstacles:
		_obstacle(o)
	var promo: int = _spec.get("promo", -1)
	if promo >= 0:
		promo_col = promo
		promo_tile = Kit.make("quad", "gold", Vector3(Kit.file_x(promo), 0.006, 0))
		promo_tile.scale = Vector3(0.9, 1, 0.9)
		add_child(promo_tile)
		promo_node = Node3D.new()
		promo_node.position = Vector3(Kit.file_x(promo), 0.55, 0)
		var crown := PieceModel.new()
		crown.kind = "queen"
		crown.shadow = false
		crown.body_material = "gold"
		crown.scale = Vector3.ONE * 0.38
		promo_node.add_child(crown)
		add_child(promo_node)
	_decorate()


func _obstacle(o: Dictionary) -> void:
	var col: int = o.col
	blocked[col] = true
	var root := Node3D.new()
	root.position = Vector3(Kit.file_x(col), 0, 0)
	add_child(root)
	var v: int = o.var
	var rot: float = o.rot
	match o.kind:
		"column":
			var h: float = o.h
			var c := Kit.make("column", "rock")
			c.scale = Vector3(1, h, 1)
			c.rotation = Vector3(0, rot, (v - 2) * 0.03)
			root.add_child(c)
			if v % 2 == 0:
				var cap := Kit.make("cap", "rock", Vector3(0.18, 0, 0.22))
				cap.rotation = Vector3(0.25, rot, 0.1)
				cap.scale = Vector3.ONE * 0.7
				root.add_child(cap)
		"fallen":
			var holder := Node3D.new()
			holder.rotation.y = rot
			root.add_child(holder)
			var p := PieceModel.new()
			p.kind = ChessMoves.KINDS[v % ChessMoves.KINDS.size()]
			p.shadow = false
			p.body_material = "stone_piece"
			p.scale = Vector3.ONE * 0.8
			p.rotation.z = PI / 2
			p.position = Vector3(0.42, 0.26, 0)
			holder.add_child(p)
		"candles":
			root.add_child(Kit.make("candelabra", "iron"))
			for cx in [-0.28, 0.0, 0.28]:
				var base_y := 0.46 if cx == 0.0 else 0.51
				var candle := Kit.make("candle", "wax", Vector3(cx, base_y, 0))
				candle.scale = Vector3(1, 0.7 + absf(cx), 1)
				root.add_child(candle)
				var flame := Kit.make("flame", "flame", Vector3(cx, base_y + 0.28 * candle.scale.y, 0))
				root.add_child(flame)
				_flames.append(flame)
			root.rotation.y = rot
			if v < 2:
				var light := OmniLight3D.new()
				light.light_color = Color(1.0, 0.62, 0.32)
				light.light_energy = 0.9
				light.omni_range = 2.4
				light.position = Vector3(0, 0.95, 0)
				root.add_child(light)
		_:
			var t := Kit.make("tomb", "rock")
			t.rotation = Vector3(0, (v - 2) * 0.15, (v - 2) * 0.04)
			root.add_child(t)


func _build_patrol() -> void:
	_tiles("tile_blood_bone", "tile_blood_ebony")
	dir = _spec.dir
	speed = _spec.speed
	for m in _spec.movers:
		var p := PieceModel.new()
		p.kind = "rook" if m.kind == "rook" else "pawn"
		p.black = true
		p.scale = Vector3.ONE * (1.12 if m.kind == "rook" else 1.0)
		p.rotation.y = PI / 2 * dir
		var mx: float = m.x
		p.position = Vector3(Kit.file_x(mx), 0, 0)
		add_child(p)
		movers.append({"x": mx, "hw": 0.4 if m.kind == "rook" else 0.33, "node": p, "kind": m.kind, "bob": mx * 1.7})
	_decorate()


func _build_abyss() -> void:
	dir = _spec.dir
	speed = _spec.speed
	var floor_quad := Kit.make("quad", "abyss", Vector3(0, -3.4, 0))
	floor_quad.scale = Vector3(40, 1, 1.02)
	add_child(floor_quad)
	for p in _spec.platforms:
		var plen: int = p.len
		var px: float = p.x
		var node := Node3D.new()
		node.position = Vector3(Kit.file_x(px), 0, 0)
		for i in plen:
			var light := posmod(i + row, 2) == 1
			node.add_child(Kit.make("slab", "tile_bone" if light else "tile_ebony", Vector3(i - (plen - 1) * 0.5, 0, 0)))
		var rock := Kit.make("slab_rock", "rock")
		rock.scale = Vector3(plen * 0.95, 1.0, 0.95)
		node.add_child(rock)
		add_child(node)
		platforms.append({"x": px, "len": plen, "node": node, "phase": px * 2.3})


func _build_queen_line() -> void:
	_tiles("tile_stone", "tile_stone")
	dir = _spec.dir
	_rng.seed = int(_spec.seed)
	charge_timer = _spec.first
	var carpet := Kit.make("carpet", "carpet")
	carpet.scale = Vector3(23, 1, 1)
	add_child(carpet)
	_lamp_mat = (Kit.mat("lamp_off") as ShaderMaterial).duplicate()
	for side in [-1.0, 1.0]:
		var x := Kit.file_x(-1.3 if side < 0 else 9.3)
		add_child(Kit.make("post", "iron", Vector3(x, 0, 0.0)))
		var lamp := Kit.make("lamp", "iron", Vector3(x + side * -0.18, 1.55, 0))
		lamp.material_override = _lamp_mat
		add_child(lamp)
		_lamps.append(lamp)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.2, 0.12)
		light.omni_range = 5.0
		light.light_energy = 0.0
		light.visible = false
		light.position = Vector3(x + side * -0.3, 1.4, 0)
		add_child(light)
		_lamp_lights.append(light)
	queen = PieceModel.new()
	queen.kind = "queen"
	queen.black = true
	queen.scale = Vector3.ONE * 1.8
	queen.rotation = Vector3(0, PI / 2 * dir, 0)
	queen.visible = false
	add_child(queen)
	queen.body.rotation.x = 0.3   # leaning into the charge
	queen.body.material_override = Kit.mat("ebony_queen")   # red-hot lacquer: she must read in the dark
	# She carries a red glow so the threat reads even in the dark.
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.18, 0.1)
	glow.light_energy = 3.0
	glow.omni_range = 3.2
	glow.position = Vector3(0, 1.0, 0)
	queen.add_child(glow)
	_decorate()


## Scenery off the board: obelisks, giant statues, tall candles.
func _decorate() -> void:
	for d in _spec.get("deco", []):
		var dx: float = d.x
		var h: float = d.h
		var root := Node3D.new()
		root.position = Vector3(Kit.file_x(dx), -0.12, 0)
		root.rotation.y = d.rot
		add_child(root)
		match d.kind:
			"obelisk":
				var o := Kit.make("obelisk", "rock")
				o.scale = Vector3(1, h, 1)
				root.add_child(o)
			"giant":
				var g := PieceModel.new()
				g.kind = ChessMoves.KINDS[int(d.var) % ChessMoves.KINDS.size()]
				g.body_material = "stone_piece"
				g.scale = Vector3.ONE * (2.2 + h)
				root.add_child(g)
			_:
				var c := Kit.make("candelabra", "iron")
				c.scale = Vector3.ONE * 1.8
				root.add_child(c)
				for cx in [-0.5, 0.5]:
					var f := Kit.make("flame", "flame", Vector3(cx, 0.95, 0))
					f.scale = Vector3.ONE * 1.6
					root.add_child(f)
					_flames.append(f)


## Every tenth rank gets a gravestone at the edge with the rank carved on it.
func _milestone() -> void:
	var stone := Kit.make("tomb", "rock", Vector3(Kit.file_x(-1.6), -0.12, 0))
	stone.scale = Vector3(1.5, 1.5, 1.5)
	add_child(stone)
	var label := Label3D.new()
	label.text = str(row)
	label.font = load("res://assets/fonts/m6x11.ttf")
	label.font_size = 32
	label.outline_size = 0
	label.pixel_size = 0.014
	label.modulate = Color(0.82, 0.76, 0.6)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.position = Vector3(Kit.file_x(-1.6), 0.52, 0.13)
	add_child(label)
