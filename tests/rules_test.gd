extends Node
## The chess rules and the board generator, without any scene.
##   godot --headless --path . res://tests/rules_test.tscn -- --save-profile=rules

var passed := 0
var failed := 0


func check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("  ok   ", name)
	else:
		failed += 1
		print("  FAIL ", name, "  ", detail)


## A tiny stand-in board: rows 0..20, any of them void or with blocked files.
class FakeBoard:
	var voids := {}
	var walls := {}   # Vector2i(col, row) -> true
	var top := 20

	func has_row(r: int) -> bool:
		return r >= 0 and r <= top

	func is_void(r: int) -> bool:
		return voids.has(r)

	func is_blocked(r: int, c: int) -> bool:
		return walls.has(Vector2i(c, r))


func _offsets(moves: Array[Dictionary]) -> Array:
	var out := []
	for m in moves:
		out.append(Vector2i(int(m.dx), int(m.dz)))
	out.sort()
	return out


func _ready() -> void:
	print("Pieces on an open board")
	var b := FakeBoard.new()
	var pawn := ChessMoves.legal_moves("pawn", 4.0, 5, b)
	check("pawn: forward, both forward diagonals, double step", _offsets(pawn) == [Vector2i(-1, 1), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 1)], str(_offsets(pawn)))
	check("knight: all 8 L-moves", ChessMoves.legal_moves("knight", 4.0, 5, b).size() == 8)
	check("king: all 8 neighbours", ChessMoves.legal_moves("king", 4.0, 5, b).size() == 8)
	check("rook: 4 directions x 3 squares", ChessMoves.legal_moves("rook", 4.0, 5, b).size() == 12)
	check("bishop: 4 diagonals x 3 squares", ChessMoves.legal_moves("bishop", 4.0, 5, b).size() == 12)
	check("queen: 8 directions x 3 squares", ChessMoves.legal_moves("queen", 4.0, 5, b).size() == 24)
	check("no move ever lands on its own square", ChessMoves.legal_moves("queen", 4.0, 5, b).all(func(m: Dictionary) -> bool: return m.dx != 0 or m.dz != 0))

	print("Edges and the start line")
	check("king in the a-file corner of rank 0: 3 moves", ChessMoves.legal_moves("king", 0.0, 0, b).size() == 3)
	check("bishop on the a-file only goes right", ChessMoves.legal_moves("bishop", 0.0, 5, b).all(func(m: Dictionary) -> bool: return m.dx > 0))
	check("min_row stops retreats", ChessMoves.legal_moves("king", 4.0, 5, b, 5).all(func(m: Dictionary) -> bool: return m.row >= 5))
	check("nothing past the last generated rank", ChessMoves.legal_moves("rook", 4.0, 19, b).all(func(m: Dictionary) -> bool: return m.row <= 20))

	print("Blocking")
	var w := FakeBoard.new()
	w.walls[Vector2i(4, 6)] = true
	var pawn_b := ChessMoves.legal_moves("pawn", 4.0, 5, w)
	check("pawn: a wall in front blocks the step and the double step", _offsets(pawn_b) == [Vector2i(-1, 1), Vector2i(1, 1)], str(_offsets(pawn_b)))
	check("rook: a wall stops the slide", ChessMoves.legal_moves("rook", 4.0, 5, w).filter(func(m: Dictionary) -> bool: return m.dx == 0 and m.dz > 0).is_empty())
	w.walls[Vector2i(4, 8)] = true
	var rook2 := ChessMoves.legal_moves("rook", 4.0, 6, FakeBoard.new())
	check("rook from an open square reaches 3 up", rook2.filter(func(m: Dictionary) -> bool: return m.dx == 0 and m.dz > 0).size() == 3)
	var ring := FakeBoard.new()
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if dx != 0 or dz != 0:
				ring.walls[Vector2i(4 + dx, 5 + dz)] = true
	check("knight jumps clean over a ring of walls", ChessMoves.legal_moves("knight", 4.0, 5, ring).size() == 8)
	check("king walled in has no moves", ChessMoves.legal_moves("king", 4.0, 5, ring).is_empty())
	var land := FakeBoard.new()
	land.walls[Vector2i(5, 7)] = true
	check("knight can't land on a wall", ChessMoves.legal_moves("knight", 4.0, 5, land).size() == 7)

	print("The abyss and floating slabs")
	var v := FakeBoard.new()
	v.voids[6] = true
	var over := ChessMoves.legal_moves("king", 4.0, 5, v).filter(func(m: Dictionary) -> bool: return m.row == 6)
	check("you may step out over the abyss (you land wherever that is)", over.size() == 3)
	var riding := ChessMoves.legal_moves("king", 4.4, 6, v)
	var onto_rank := riding.filter(func(m: Dictionary) -> bool: return m.row == 7 and m.dx == 0)
	check("from a drifting slab, landing on solid ground snaps to a square", onto_rank.size() == 1 and is_equal_approx(float(onto_rank[0].x), 4.0), str(onto_rank))
	var along := riding.filter(func(m: Dictionary) -> bool: return m.row == 6 and m.dx == 1)
	check("moving along the abyss keeps the fractional file", along.size() == 1 and is_equal_approx(float(along[0].x), 5.4))
	check("no landing off the side of the abyss", ChessMoves.legal_moves("rook", 8.3, 6, v).all(func(m: Dictionary) -> bool: return float(m.x) <= 8.45))

	print("Aiming")
	var kmoves := ChessMoves.legal_moves("knight", 4.0, 5, b)
	var d := ChessMoves.default_move(kmoves, 4.0, "knight")
	check("knight's default advance is a long forward L", d >= 0 and int(kmoves[d].dz) == 2)
	var kg := ChessMoves.legal_moves("king", 4.0, 5, b)
	var dk := ChessMoves.default_move(kg, 4.0, "king")
	check("king's default advance is straight ahead", dk >= 0 and int(kg[dk].dx) == 0 and int(kg[dk].dz) == 1)
	var right := ChessMoves.step_cursor(kg, Vector2i(0, 1), Vector2i(1, 0))
	check("aiming right from straight ahead picks the forward-right square", right >= 0 and Vector2i(int(kg[right].dx), int(kg[right].dz)) == Vector2i(1, 1))
	var back := ChessMoves.step_cursor(kg, Vector2i.ZERO, Vector2i(0, -1))
	check("aiming down from the piece picks the square behind", back >= 0 and Vector2i(int(kg[back].dx), int(kg[back].dz)) == Vector2i(0, -1))
	check("square names use chess notation", ChessMoves.square_name(4, 0) == "e1" and ChessMoves.square_name(8, 11) == "i12")

	print("Board generator")
	var g1 := LaneGen.new(77)
	var g2 := LaneGen.new(77)
	var same := true
	var counts := {}
	var max_obstacles := 0
	var patrols_ok := true
	var abyss_ok := true
	var first_ranks_plain := true
	for r in range(0, 400):
		var s1 := g1.spec_for(r)
		var s2 := g2.spec_for(r)
		if var_to_str(s1) != var_to_str(s2):
			same = false
		counts[s1.type] = int(counts.get(s1.type, 0)) + 1
		if r < 4 and s1.type != LaneGen.RANK:
			first_ranks_plain = false
		if s1.type == LaneGen.RANK:
			max_obstacles = maxi(max_obstacles, (s1.obstacles as Array).size())
		if s1.type == LaneGen.PATROL and (s1.movers as Array).is_empty():
			patrols_ok = false
		if s1.type == LaneGen.ABYSS and (s1.platforms as Array).size() < 2:
			abyss_ok = false
	check("the same seed builds the same board", same)
	check("the first four ranks are plain", first_ranks_plain)
	check("rank 0 has nothing standing on it", (LaneGen.new(5).spec_for(0).obstacles as Array).is_empty())
	check("every lane type turns up", counts.size() == 4, str(counts))
	check("a rank never has more than 4 obstacles (always a way through)", max_obstacles <= 4, str(max_obstacles))
	check("every patrol has pieces in it", patrols_ok)
	check("every abyss has at least two slabs", abyss_ok)
	check("difficulty climbs from 0 to 1", LaneGen.difficulty(0) == 0.0 and LaneGen.difficulty(1000) == 1.0)

	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)
