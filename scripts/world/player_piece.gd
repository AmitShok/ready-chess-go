class_name PlayerPiece
extends Node3D
## Your piece: where it stands (file + rank), the hop between squares, riding
## a slab over the abyss, its lantern, and how it dies.

const HOP_BASE := 0.13
const HOP_PER_SQUARE := 0.035
const KNIGHT_HOP := 0.24

var kind := "pawn"
## File, fractional while riding a slab; rank.
var cx := 4.0
var row := 0
var alive := true
var moving := false
## The slab being ridden ({} on solid ground) and where on it the piece stands.
var ride: Dictionary = {}
var ride_offset := 0.0
var death := ""
var death_t := 0.0

var model: PieceModel
var lantern: OmniLight3D

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _t := 0.0
var _dur := 0.2
var _arc := 0.5
var _facing := 0.0
var _squash := 0.0
var _vel := Vector3.ZERO
var _spin := Vector3.ZERO


func _ready() -> void:
	lantern = OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.72, 0.42)
	lantern.light_energy = 1.5
	lantern.omni_range = 4.2
	lantern.omni_attenuation = 1.3
	lantern.position = Vector3(0, 1.4, 0.4)
	add_child(lantern)
	set_kind(kind)


func set_kind(k: String) -> void:
	kind = k
	if model:
		model.queue_free()
	model = PieceModel.new()
	model.kind = k
	model.player = true
	add_child(model)
	if k == "knight" and absf(absf(_facing) - PI / 2) > 0.01:
		_facing = _profile(1.0)
	model.rotation.y = _facing


## Puts the piece on a square, alive and still.
func place(file: float, rank: int) -> void:
	cx = file
	row = rank
	alive = true
	moving = false
	ride = {}
	death = ""
	death_t = 0.0
	_facing = _profile(1.0)
	_squash = 0.0
	if model:
		model.position = Vector3.ZERO
		model.rotation = Vector3(0, _facing, 0)
		model.visible = true
	lantern.visible = true
	_sync()


func begin_move(m: Dictionary) -> void:
	_from = Vector2(cx, row)
	_to = Vector2(float(m.x), float(m.row))
	var dist: int = m.dist
	_dur = KNIGHT_HOP if kind == "knight" else HOP_BASE + HOP_PER_SQUARE * dist
	_arc = 0.95 if kind == "knight" else 0.36 + 0.13 * dist
	_t = 0.0
	moving = true
	ride = {}
	var dx := _to.x - _from.x
	var dz := _to.y - _from.y
	if kind == "knight":
		if absf(dx) > 0.01:
			_facing = _profile(dx)
	elif absf(dx) > 0.01 or absf(dz) > 0.01:
		_facing = atan2(-dx, dz)
	model.rotation.y = _facing


## The knight is only readable in profile (like the piece on a real board),
## so it always faces left or right: whichever way it last moved.
func _profile(dx: float) -> float:
	if kind != "knight":
		return 0.0
	return -PI / 2 if dx >= 0.0 else PI / 2


## Advances the hop. Returns true on the frame the piece lands.
func step(delta: float) -> bool:
	_squash = maxf(0.0, _squash - delta * 6.0)
	if not moving:
		if not ride.is_empty():
			cx = float(ride.x) + ride_offset
		_sync()
		return false
	_t += delta / _dur
	var k := minf(_t, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	cx = lerpf(_from.x, _to.x, e)
	var z := lerpf(_from.y, _to.y, e)
	position = Vector3(Kit.file_x(cx), sin(PI * k) * _arc, -z)
	model.scale = Vector3.ONE
	if k >= 1.0:
		moving = false
		cx = _to.x
		row = int(_to.y)
		_squash = 1.0
		_sync()
		return true
	return false


## Where the piece is drawn, in ranks (between squares mid-hop).
func visual_row() -> float:
	return -position.z


func mount(p: Dictionary) -> void:
	ride = p
	cx = Lane.snap_on(p, cx)
	ride_offset = cx - float(p.x)
	_sync()


func _sync() -> void:
	var y := 0.0
	if not ride.is_empty():
		y = Lane.platform_y(ride)
	position = Vector3(Kit.file_x(cx), y, -row)
	var s := _squash * 0.18
	model.scale = Vector3(1.0 + s * 0.6, 1.0 - s, 1.0 + s * 0.6)


# --- Dying -------------------------------------------------------------------------

## cause: captured / queen (knocked flying), void / edge (falls), hand (taken).
func kill(cause: String, push_dir: int = 1) -> void:
	alive = false
	moving = false
	death = cause
	death_t = 0.0
	ride = {}
	match cause:
		"captured", "queen":
			var power := 9.0 if cause == "queen" else 5.5
			_vel = Vector3(push_dir * power, 5.0, -1.2)
			_spin = Vector3(randf_range(-9, 9), randf_range(-6, 6), push_dir * -11.0)
		"void", "edge":
			_vel = Vector3.ZERO
			_spin = Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))


func step_death(delta: float) -> void:
	death_t += delta
	match death:
		"captured", "queen":
			_vel.y -= 18.0 * delta
			position += _vel * delta
			model.rotation += _spin * delta
			if position.y < -8.0:
				model.visible = false
		"void", "edge":
			_vel.y -= 9.0 * delta
			position += _vel * delta
			model.rotation += _spin * delta
			lantern.light_energy = maxf(0.0, 1.5 - death_t)
			if position.y < -9.0:
				model.visible = false
		# "hand" is driven by TheHand, which carries the piece away.
