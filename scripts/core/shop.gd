class_name Shop
extends RefCounted
## What coins buy, apart from looks (whose prices live in Cosmetics):
##   power-ups   one-run boosts; each one owned is used up on your next run
##   pieces      any piece but the pawn, without reaching its rank first

const POWERUPS := [
	{"id": "second_chance", "name": "SECOND CHANCE", "icon": "icon_life", "price": 40,
		"desc": "The first time you're taken, you rise again a little way back."},
	{"id": "hourglass", "name": "HOURGLASS", "icon": "icon_hourglass", "price": 25,
		"desc": "The Hand creeps 40% slower for the whole run."},
	{"id": "lucky", "name": "LUCKY COIN", "icon": "icon_lucky", "price": 20,
		"desc": "Every coin and gem is worth double for the run."},
]

## Buying a piece outright (instead of reaching its rank). Steep on purpose:
## pieces are meant to be earned.
const PIECE_PRICES := {"king": 250, "knight": 500, "bishop": 800, "rook": 1200, "queen": 1800}

## How much slower the Hand creeps with an Hourglass.
const HOURGLASS_CREEP := 0.6


static func powerup(id: String) -> Dictionary:
	for p in POWERUPS:
		if p.id == id:
			return p
	return {}


static func powerup_ids() -> Array[String]:
	var out: Array[String] = []
	for p in POWERUPS:
		out.append(p.id)
	return out
