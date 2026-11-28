class_name Board
extends Node3D
## The endless board: spawns lanes ahead of the player from a seeded LaneGen,
## frees them once they are far behind, and answers the rule queries that
## ChessMoves asks (has_row / is_void / is_blocked).

signal tolled(lane: Lane)
signal charged(lane: Lane)

## Scenery ranks drawn behind the start line.
const FIRST_ROW := -8

var lanes := {}   # row -> Lane
var gen: LaneGen
var next_row := FIRST_ROW


func reset(seed_value: int) -> void:
	for l in lanes.values():
		(l as Lane).queue_free()
	lanes.clear()
	gen = LaneGen.new(seed_value)
	next_row = FIRST_ROW


## Builds lanes up to `ahead` and frees those below `behind`.
func ensure(ahead: int, behind: int) -> void:
	while next_row <= ahead:
		_spawn(next_row, gen.spec_for(next_row))
		next_row += 1
	for r in lanes.keys():
		if r < behind:
			(lanes[r] as Lane).queue_free()
			lanes.erase(r)


## Replaces one rank with a hand-written spec (tests and set pieces).
func set_lane(row: int, spec: Dictionary) -> Lane:
	if lanes.has(row):
		var old: Lane = lanes[row]
		lanes.erase(row)
		old.queue_free()
	spec = spec.duplicate(true)
	spec["row"] = row
	return _spawn(row, spec)


func _spawn(row: int, spec: Dictionary) -> Lane:
	var lane := Lane.new()
	lane.name = "Rank%d" % row
	add_child(lane)
	lane.setup(spec)
	lane.tolled.connect(func(l: Lane) -> void: tolled.emit(l))
	lane.charged.connect(func(l: Lane) -> void: charged.emit(l))
	lanes[row] = lane
	return lane


func tick(delta: float) -> void:
	for l in lanes.values():
		(l as Lane).tick(delta)


func lane(row: int) -> Lane:
	return lanes.get(row)


# --- ChessMoves board interface -----------------------------------------------------

func has_row(row: int) -> bool:
	return lanes.has(row) and row >= 0


func is_void(row: int) -> bool:
	return lanes.has(row) and (lanes[row] as Lane).is_void()


func is_blocked(row: int, col: int) -> bool:
	return lanes.has(row) and (lanes[row] as Lane).is_blocked(col)
