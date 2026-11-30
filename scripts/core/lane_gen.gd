class_name LaneGen
extends RefCounted
## Decides what every rank of the endless board is. Seeded, so a seed always
## gives the same board. Specs are plain dictionaries; Lane builds the visuals.
##
## Lane types:
##   rank        plain squares with statues, columns and candles standing on some
##   patrol      black rooks slide across, or files of black pawns march across
##   abyss       the rank has fallen away; broken slabs drift over the void
##   queen_line  a crimson runner; a bell tolls, then the black queen charges across
## Coins lie on some squares (more often on plain ranks, sometimes in the danger
## of a patrol or the Queen's Line); now and then a red gem worth 5.

const RANK := "rank"
const PATROL := "patrol"
const ABYSS := "abyss"
const QUEEN := "queen_line"

## Movers live on a loop wider than the view so they enter and leave off-screen.
const WRAP_MIN := -9.0
const WRAP_MAX := 17.0
const WRAP_LEN := 26.0

## Rank where the difficulty curve tops out.
const FULL_DIFFICULTY_ROW := 220.0
## Chance of a coin on a rank, by lane type, and of it being a gem instead.
const COIN_CHANCE := {"rank": 0.32, "patrol": 0.2, "queen_line": 0.14}
const GEM_CHANCE := 0.08
const GEM_VALUE := 5

var rng := RandomNumberGenerator.new()
var _queue: Array[String] = []
var _last := RANK
var _abyss_dir := 1


func _init(seed_value: int = 0) -> void:
	rng.seed = seed_value


static func difficulty(row: int) -> float:
	return clampf(row / FULL_DIFFICULTY_ROW, 0.0, 1.0)


## Call with consecutive rows (the Board does). Rows below 0 are scenery.
func spec_for(row: int) -> Dictionary:
	if row < 0:
		return {"type": RANK, "obstacles": [], "promo": -1, "deco": _deco(), "row": row}
	var t := _next_type(row)
	var spec: Dictionary
	match t:
		PATROL:
			spec = _patrol(row)
		ABYSS:
			spec = _abyss(row)
		QUEEN:
			spec = _queen(row)
		_:
			spec = _rank(row)
	spec["row"] = row
	spec["coins"] = _coins(spec, row)
	return spec


## At most one coin per rank, on a free square.
func _coins(spec: Dictionary, row: int) -> Array:
	if row < 2 or not COIN_CHANCE.has(spec.type) or rng.randf() >= float(COIN_CHANCE[spec.type]):
		return []
	var taken := {}
	for o in spec.get("obstacles", []):
		taken[int(o.col)] = true
	taken[int(spec.get("promo", -1))] = true
	var free: Array = []
	for c in ChessMoves.FILES:
		if not taken.has(c):
			free.append(c)
	if free.is_empty():
		return []
	var value := GEM_VALUE if rng.randf() < GEM_CHANCE else 1
	return [{"col": free[rng.randi_range(0, free.size() - 1)], "value": value}]


func _next_type(row: int) -> String:
	if row < 4:
		return RANK
	if _queue.is_empty():
		var d := difficulty(row)
		var t := RANK
		if _last == RANK or rng.randf() >= 0.55:
			var r := rng.randf()
			var wq := 0.16 if row > 14 else 0.0
			var wa := 0.3 if row > 8 else 0.0
			if r < wq:
				t = QUEEN
			elif r < wq + wa:
				t = ABYSS
			else:
				t = PATROL
		var n := 1
		match t:
			RANK:
				n = rng.randi_range(1, 2)
			PATROL:
				n = rng.randi_range(1, 2 + roundi(d * 3.0))
			ABYSS:
				n = rng.randi_range(1, 2 + roundi(d * 2.0))
			QUEEN:
				n = 2 if d > 0.5 and rng.randf() < 0.3 else 1
		for i in n:
			_queue.append(t)
		_last = t
	return _queue.pop_front()


func _rank(row: int) -> Dictionary:
	var d := difficulty(row)
	var obstacles: Array = []
	var promo := -1
	if row > 0:
		var n := mini(4, int(rng.randf_range(0.0, 1.8 + d * 3.0)))
		var cols := range(ChessMoves.FILES)
		_shuffle(cols)
		for i in n:
			var r := rng.randf()
			var kind := "column"
			if r < 0.3:
				kind = "fallen"
			elif r < 0.5:
				kind = "candles"
			elif r < 0.7:
				kind = "tomb"
			obstacles.append({
				"col": cols[i], "kind": kind, "var": rng.randi_range(0, 4),
				"rot": rng.randf() * TAU, "h": rng.randf_range(0.45, 1.15),
			})
		if row > 8 and rng.randf() < 0.06:
			promo = cols[n] if n < cols.size() else -1
	return {"type": RANK, "obstacles": obstacles, "promo": promo, "deco": _deco()}


func _patrol(row: int) -> Dictionary:
	var d := difficulty(row)
	var kind := "pawns" if rng.randf() < 0.35 else "rooks"
	var dir := 1 if rng.randf() < 0.5 else -1
	var speed: float
	var movers: Array = []
	var x := WRAP_MIN + rng.randf_range(0.0, 3.0)
	if kind == "rooks":
		speed = rng.randf_range(1.5, 2.8) * (1.0 + d * 1.2)
		while x < WRAP_MAX - 2.5:
			movers.append({"x": x, "kind": "rook"})
			x += maxf(3.2, rng.randf_range(4.0, 8.5) - d * 2.0)
	else:
		speed = rng.randf_range(0.8, 1.3) * (1.0 + d)
		while x < WRAP_MAX - 4.0:
			var n := rng.randi_range(2, 3)
			for i in n:
				movers.append({"x": x + i * 1.05, "kind": "pawn"})
			x += n * 1.05 + maxf(2.6, rng.randf_range(4.0, 7.0) - d * 1.5)
	return {"type": PATROL, "dir": dir, "speed": speed, "movers": movers, "deco": _deco()}


func _abyss(row: int) -> Dictionary:
	var d := difficulty(row)
	_abyss_dir = -_abyss_dir
	var speed := rng.randf_range(0.7, 1.5) + d * 0.9
	var platforms: Array = []
	var x := WRAP_MIN + rng.randf_range(0.0, 2.0)
	var max_len := 3 if d > 0.6 else 4
	while true:
		var length := rng.randi_range(2, max_len)
		if x + length > WRAP_MAX - 1.5:
			break
		platforms.append({"x": x + length * 0.5, "len": length})
		x += length + rng.randf_range(1.3, 2.6) + d * 1.2
	return {"type": ABYSS, "dir": _abyss_dir, "speed": speed, "platforms": platforms}


func _queen(row: int) -> Dictionary:
	var d := difficulty(row)
	return {
		"type": QUEEN, "dir": 1 if rng.randf() < 0.5 else -1,
		"first": rng.randf_range(1.5, 4.5), "gap_min": maxf(1.6, 2.6 - d * 1.2), "gap_max": maxf(3.0, 6.0 - d * 2.0),
		"seed": rng.randi(), "deco": _deco(),
	}


## Scenery beyond the a- and i-files: obelisks, giant pieces, lone candles.
func _deco() -> Array:
	var out: Array = []
	for side in [-1, 1]:
		if rng.randf() < 0.38:
			var x := rng.randf_range(-5.0, -1.8) if side < 0 else rng.randf_range(9.8, 13.0)
			var r := rng.randf()
			var kind := "obelisk"
			if r < 0.3:
				kind = "giant"
			elif r < 0.55:
				kind = "candles"
			out.append({"x": x, "kind": kind, "h": rng.randf_range(0.7, 1.4), "rot": rng.randf() * TAU, "var": rng.randi_range(0, 5)})
	return out


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
