@tool
class_name PieceModel
extends Node3D
## One chess piece: the lathe-turned mesh in the equipped set's carved style,
## its blob shadow, two red eyes that glow through the fog for the black pieces,
## and the set's sparks for your own piece. Every PieceModel is in the
## "piece_models" group, so Looks can restyle them all with refresh().

## Eye height and how far out from the centre they sit, per piece.
const EYES := {
	"pawn": Vector2(0.62, 0.165), "knight": Vector2(0.72, 0.13), "bishop": Vector2(0.7, 0.16),
	"rook": Vector2(0.52, 0.19), "queen": Vector2(0.52, 0.145), "king": Vector2(0.55, 0.15),
}

@export_enum("pawn", "knight", "bishop", "rook", "queen", "king") var kind := "pawn":
	set(v):
		kind = v
		_rebuild()
@export var black := false:
	set(v):
		black = v
		_rebuild()
@export var shadow := true:
	set(v):
		shadow = v
		_rebuild()
## Material override for the body (e.g. "stone_piece" for statues).
@export var body_material := "":
	set(v):
		body_material = v
		_rebuild()

## Your own piece (only it gets the piece set's sparks).
@export var player := false:
	set(v):
		player = v
		_rebuild()

var body: MeshInstance3D
var _live := false


func _ready() -> void:
	_live = true
	add_to_group("piece_models")
	_rebuild()


## Rebuilds in the current set's style (called by Looks when the set changes).
func refresh() -> void:
	_rebuild()


func _rebuild() -> void:
	if not _live:
		return   # built once in _ready; setters before that only store the value
	for c in get_children():
		if c.has_meta("piece_part"):
			c.queue_free()
			remove_child(c)
	var mat := body_material
	if mat == "":
		mat = "ebony" if black else "ivory"
	# Statues and the promotion crown keep the classic shape; pieces wear the set's.
	var carved := Looks.style if body_material == "" else ""
	body = Kit.make("piece_" + kind + carved, mat)
	body.set_meta("piece_part", true)
	add_child(body)
	if shadow:
		var s := Kit.make("quad", "blob", Vector3(0, 0.012, 0))
		s.scale = Vector3(0.95, 1, 0.95)
		s.set_meta("piece_part", true)
		add_child(s)
	if black and body_material == "":
		var e: Vector2 = EYES.get(kind, Vector2(0.6, 0.15))
		var k := Looks.style_scale()
		for side in [-1.0, 1.0]:
			var eye := Kit.make("eye", "eye", Vector3(side * 0.06 * k.x, e.x * k.y, e.y * k.x + 0.01))
			eye.set_meta("piece_part", true)
			body.add_child(eye)
	if player and Looks.sparks != "":
		var sp := Atmosphere.sparks(Looks.sparks)
		sp.set_meta("piece_part", true)
		add_child(sp)
