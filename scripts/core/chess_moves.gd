class_name ChessMoves
extends RefCounted
## How each piece is allowed to move, and which of those moves are legal on
## the board right now. Pure rules: no nodes, so tests can drive it directly.
##
## Coordinates: files (columns) run 0..8 left to right (a..i), ranks (rows) run
## forward from 0. A piece riding a floating slab has a fractional file.
##
## The board passed in must answer:
##   has_row(row) -> bool         is_void(row) -> bool
##   is_blocked(row, col) -> bool (a statue/column/candles stands there)

const KINDS: Array[String] = ["pawn", "knight", "bishop", "rook", "queen", "king"]
const FILES := 9
const FILE_NAMES := "abcdefghi"
## Sliding pieces (bishop, rook, queen) may travel at most this many squares.
## A whole-board slide would make crossing trivial.
const MAX_SLIDE := 3

const ORTHO: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]
const DIAG: Array[Vector2i] = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const KNIGHT: Array[Vector2i] = [
	Vector2i(1, 2), Vector2i(-1, 2), Vector2i(2, 1), Vector2i(-2, 1),
	Vector2i(1, -2), Vector2i(-1, -2), Vector2i(2, -1), Vector2i(-2, -1),
]
## Pawns march forward one, step diagonally forward (their capture move),
## or make the double step. They can never go sideways or back.
const PAWN: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(0, 2)]

const NAMES := {
	"pawn": "PAWN", "knight": "KNIGHT", "bishop": "BISHOP",
	"rook": "ROOK", "queen": "QUEEN", "king": "KING",
}
const RULES := {
	"pawn": "Marches forward. Steps diagonally forward. Double step. Never back.",
	"knight": "Leaps in an L. Jumps over anything in the way.",
	"bishop": "Slides diagonally, up to 3 squares. Walls stop it.",
	"rook": "Slides straight, up to 3 squares. Walls stop it.",
	"queen": "Slides any direction, up to 3 squares. Walls stop it.",
	"king": "One step in any direction.",
}


static func vectors(kind: String) -> Array[Vector2i]:
	match kind:
		"pawn":
			return PAWN
		"knight":
			return KNIGHT
		"bishop":
			return DIAG
		"rook":
			return ORTHO
		"queen", "king":
			var all: Array[Vector2i] = []
			all.append_array(ORTHO)
			all.append_array(DIAG)
			return all
	return []


static func slides(kind: String) -> bool:
	return kind == "bishop" or kind == "rook" or kind == "queen"


static func square_name(col: int, row: int) -> String:
	if col < 0 or col >= FILES:
		return "?%d" % (row + 1)
	return "%s%d" % [FILE_NAMES[col], row + 1]


## Every legal move for `kind` standing at file `x` (may be fractional while
## riding a slab), rank `row`. Moves never go below `min_row`.
## Each move: {dx: int, dz: int, x: float, row: int, dist: int}
##   x is the landing file: whole on solid ranks, x + dx over the abyss
##   (you land wherever that is, slab or not).
static func legal_moves(kind: String, x: float, row: int, board: Object, min_row: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var reach := MAX_SLIDE if slides(kind) else 1
	for v in vectors(kind):
		for k in range(1, reach + 1):
			var dx := v.x * k
			var dz := v.y * k
			var tz := row + dz
			if tz < min_row or not board.has_row(tz):
				break
			var tx := x + dx
			if board.is_void(tz):
				if tx < -0.45 or tx > FILES - 0.55:
					break
			else:
				var col := roundi(tx)
				if col < 0 or col >= FILES or board.is_blocked(tz, col):
					break
				tx = float(col)
			# The pawn's double step needs the square in front to be open too.
			if kind == "pawn" and v == Vector2i(0, 2):
				var mid := row + 1
				if not board.has_row(mid):
					break
				if not board.is_void(mid) and board.is_blocked(mid, roundi(x)):
					break
			out.append({"dx": dx, "dz": dz, "x": tx, "row": tz, "dist": maxi(absi(dx), absi(dz))})
	return out


## The move the "advance" key takes when you have not aimed: one rank forward
## (two for the knight's long L), preferring the middle of the board.
static func default_move(moves: Array[Dictionary], x: float, kind: String = "") -> int:
	var want := 2 if kind == "knight" else 1
	var best := -1
	var best_score := INF
	for i in moves.size():
		var m: Dictionary = moves[i]
		var dz: int = m.dz
		if dz <= 0:
			continue
		var tx: float = m.x
		var score: float = absi(dz - want) * 10.0 + absf(tx - 4.0) * 0.5 + absf(tx - x) * 0.3
		if score < best_score:
			best_score = score
			best = i
	return best


## From the aimed move (or the piece itself when `from` is (0, 0)), the move
## that lies furthest along direction `dir` with the least sideways drift.
static func step_cursor(moves: Array[Dictionary], from: Vector2i, dir: Vector2i) -> int:
	var best := -1
	var best_score := INF
	for i in moves.size():
		var m: Dictionary = moves[i]
		var off := Vector2i(m.dx, m.dz) - from
		if off == Vector2i.ZERO:
			continue
		var along := off.x * dir.x + off.y * dir.y
		if along <= 0:
			continue
		var side := absi(off.x * dir.y - off.y * dir.x)
		var score := along + side * 2.5
		if score < best_score:
			best_score = score
			best = i
	return best
