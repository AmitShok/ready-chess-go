class_name MoveMarkers
extends Node3D
## Outlines every square the piece may move to. The aimed move gets gold
## corner brackets; a landing over open abyss (no slab under it right now)
## is drawn in dim red.

const POOL := 32

var _marks: Array[MeshInstance3D] = []


func _ready() -> void:
	for i in POOL:
		var m := Kit.make("quad", "marker")
		m.scale = Vector3(0.92, 1, 0.92)
		m.visible = false
		add_child(m)
		_marks.append(m)


func clear() -> void:
	for m in _marks:
		m.visible = false


## Hard mode: only the square being aimed at, with no hint of whether it's legal.
func show_aim(x: float, row: int, board: Board) -> void:
	clear()
	if x < -0.5 or x > ChessMoves.FILES - 0.5 or row < 0:
		return
	var y := 0.025
	var lane := board.lane(row)
	if lane and lane.is_void():
		var p := lane.platform_at(x)
		y = Lane.platform_y(p) + 0.025 if not p.is_empty() else -0.05
	var mark := _marks[0]
	mark.material_override = Kit.mat("marker_cursor")
	mark.position = Vector3(Kit.file_x(x), y, -row)
	mark.visible = true


func show_moves(moves: Array[Dictionary], cursor: int, board: Board) -> void:
	for i in POOL:
		var mark := _marks[i]
		if i >= moves.size():
			mark.visible = false
			continue
		var mv: Dictionary = moves[i]
		var r: int = mv.row
		var x: float = mv.x
		var y := 0.02
		var mat := "marker"
		var lane := board.lane(r)
		if lane and lane.is_void():
			var p := lane.platform_at(x)
			if p.is_empty():
				mat = "marker_danger"
				y = -0.05
			else:
				y = Lane.platform_y(p) + 0.02
		if i == cursor:
			mat = "marker_cursor"
			y += 0.005
		mark.material_override = Kit.mat(mat)
		mark.position = Vector3(Kit.file_x(x), y, -r)
		mark.visible = true
