class_name Cosmetics
extends RefCounted
## Every unlockable look: piece sets, boards and skies, and the challenge that
## earns each one. The first item of each list is the default and is always yours.
##
## Every look but the defaults can also be bought in Customize for its "price" in coins.
## A challenge is [stat, target, text]. Stats come from SaveData (see stat_value):
##   best                 best rank with any piece
##   best_<piece>         best rank with that piece (e.g. best_knight)
##   runs                 runs played
##   ranks                ranks climbed over all runs
##   promotions           times promoted on a gold square
##   crossed_patrol / crossed_abyss / crossed_queen   ranks of that kind left behind you
##   deaths_captured / deaths_queen / deaths_void / deaths_edge / deaths_hand   how runs ended
##   coins                coins collected over all runs

const PIECES := "pieces"
const BOARDS := "boards"
const SKIES := "skies"
const CATEGORIES: Array[String] = [PIECES, BOARDS, SKIES]

## Visual effects carried by psx_piece (see shaders/psx_piece.gdshader).
const FX_NONE := 0
const FX_SHEEN := 1
const FX_PULSE := 2
const FX_GHOST := 3
const FX_LAVA := 4
const FX_STARS := 5
const FX_FROST := 6

const STAT_KEYS: Array[String] = [
	"promotions", "crossed_patrol", "crossed_abyss", "crossed_queen",
	"deaths_captured", "deaths_queen", "deaths_void", "deaths_edge", "deaths_hand",
	"coins",
]

## Piece sets. `style` picks the carved meshes ("" classic, "_gothic", "_rune").
## `player` / `enemy` set the psx_piece material of your piece / the black pieces.
## `sparks` adds particles around your piece.
const PIECE_SETS := [
	{
		"id": "ivory_ebony", "name": "IVORY & EBONY", "style": "",
		"desc": "Yellowed ivory against black lacquer. The set the board was cursed with.",
		"player": {"tex": "ivory.png", "albedo": Color(1, 1, 1), "emission": Color(0.07, 0.055, 0.04)},
		"enemy": {"tex": "ebony.png", "albedo": Color(1.35, 1.35, 1.5), "emission": Color(0.045, 0.045, 0.07), "rim": Color(0.75, 0.2, 0.13)},
		"sparks": "", "challenge": [],
	},
	{
		"id": "bone_blood", "price": 60, "name": "BONE & BLOOD", "style": "",
		"desc": "Bleached bone, and a black army stained deep red.",
		"player": {"tex": "ivory.png", "albedo": Color(1.12, 1.1, 1.04), "emission": Color(0.09, 0.08, 0.07)},
		"enemy": {"tex": "ebony.png", "albedo": Color(3.2, 0.7, 0.65), "emission": Color(0.1, 0.0, 0.0), "rim": Color(0.85, 0.75, 0.6)},
		"sparks": "", "challenge": ["runs", 10, "Play 10 runs"],
	},
	{
		"id": "marble_rust", "price": 120, "name": "MARBLE & RUST", "style": "_rune",
		"desc": "Runestone pieces: a chipped marble idol against rusted iron.",
		"player": {"tex": "tile_bone.png", "albedo": Color(1.3, 1.28, 1.25), "emission": Color(0.05, 0.05, 0.05)},
		"enemy": {"tex": "iron.png", "albedo": Color(1.8, 1.15, 0.95), "emission": Color(0.05, 0.02, 0.01), "rim": Color(0.8, 0.4, 0.15)},
		"sparks": "", "challenge": ["crossed_abyss", 30, "Cross 30 ranks of the abyss"],
	},
	{
		"id": "jade_onyx", "price": 150, "name": "JADE & ONYX", "style": "_gothic",
		"desc": "Gothic jade with a light breathing inside it.",
		"player": {"tex": "ivory.png", "albedo": Color(0.5, 1.0, 0.62), "emission": Color(0.0, 0.05, 0.02),
			"effect": FX_PULSE, "effect_color": Color(0.1, 0.5, 0.22), "effect_speed": 1.0, "effect_strength": 0.8},
		"enemy": {"tex": "ebony.png", "albedo": Color(1.2, 1.45, 1.35), "emission": Color(0.02, 0.05, 0.04), "rim": Color(0.2, 0.7, 0.4)},
		"sparks": "", "challenge": ["promotions", 5, "Be promoted 5 times"],
	},
	{
		"id": "gold_obsidian", "price": 250, "name": "GOLD & OBSIDIAN", "style": "_gothic",
		"desc": "Gothic gold with light sweeping over it. The obsidian glints violet.",
		"player": {"tex": "gold.png", "albedo": Color(1.15, 1.05, 0.9), "emission": Color(0.06, 0.04, 0.0),
			"effect": FX_SHEEN, "effect_color": Color(1.0, 0.85, 0.45), "effect_speed": 1.0, "effect_strength": 0.9},
		"enemy": {"tex": "ebony.png", "albedo": Color(1.1, 0.95, 1.55), "emission": Color(0.05, 0.02, 0.09),
			"effect": FX_SHEEN, "effect_color": Color(0.55, 0.3, 0.9), "effect_speed": 0.7, "effect_strength": 0.45, "rim": Color(0.55, 0.3, 0.95)},
		"sparks": "", "challenge": ["best", 75, "Reach rank 75"],
	},
	{
		"id": "frost_shadow", "price": 200, "name": "FROST & SHADOW", "style": "_rune",
		"desc": "Runestone ice that glints and sheds frost as it moves.",
		"player": {"tex": "ivory.png", "albedo": Color(0.72, 0.9, 1.3), "emission": Color(0.04, 0.07, 0.12),
			"effect": FX_FROST, "effect_color": Color(0.85, 0.95, 1.0), "effect_speed": 1.0, "effect_strength": 1.0},
		"enemy": {"tex": "ebony.png", "albedo": Color(0.9, 0.95, 1.3), "emission": Color(0.02, 0.03, 0.06), "rim": Color(0.4, 0.6, 1.0)},
		"sparks": "frost", "challenge": ["crossed_queen", 15, "Cross 15 Queen's Lines"],
	},
	{
		"id": "grave_ghost", "price": 220, "name": "GRAVE & GHOST", "style": "",
		"desc": "A ghost of a piece, flickering in and out of being, against gravestone soldiers.",
		"player": {"tex": "ivory.png", "albedo": Color(0.75, 0.92, 0.86), "emission": Color(0.06, 0.12, 0.1),
			"effect": FX_GHOST, "effect_color": Color(0.25, 0.55, 0.45), "effect_speed": 1.0, "effect_strength": 0.6},
		"enemy": {"tex": "rock.png", "albedo": Color(1.5, 1.5, 1.5), "emission": Color(0.02, 0.02, 0.02), "rim": Color(0.35, 0.75, 0.6)},
		"sparks": "wisps", "challenge": ["deaths_hand", 5, "Be taken by the Hand 5 times"],
	},
	{
		"id": "infernal", "price": 350, "name": "INFERNAL", "style": "_gothic",
		"desc": "Gothic lava rock. The cracks glow and flow; embers rise as it moves.",
		"player": {"tex": "lava.png", "albedo": Color(1.2, 1.1, 1.0), "emission": Color(0.02, 0.01, 0.0),
			"effect": FX_LAVA, "effect_color": Color(1.0, 0.45, 0.1), "effect_speed": 1.0, "effect_strength": 1.6},
		"enemy": {"tex": "ebony.png", "albedo": Color(1.3, 1.0, 0.9), "emission": Color(0.08, 0.02, 0.0), "rim": Color(1.0, 0.45, 0.1)},
		"sparks": "embers", "challenge": ["best", 150, "Reach rank 150"],
	},
	{
		"id": "starlight", "price": 300, "name": "STARLIGHT", "style": "_rune",
		"desc": "A piece cut from the night sky. Look into it: the stars stay still.",
		"player": {"tex": "ivory.png", "albedo": Color(1, 1, 1), "emission": Color(0, 0, 0),
			"effect": FX_STARS, "effect_color": Color(1.0, 0.95, 0.85), "effect_speed": 1.0, "effect_strength": 1.2},
		"enemy": {"tex": "ebony.png", "albedo": Color(1.0, 1.0, 1.45), "emission": Color(0.03, 0.03, 0.08), "rim": Color(0.6, 0.55, 1.0)},
		"sparks": "stars", "challenge": ["best_knight", 60, "Reach rank 60 as the knight"],
	},
]

## Boards: textures for the light and dark squares of plain and patrol ranks.
const BOARD_THEMES := [
	{"id": "crypt", "name": "CRYPT MARBLE", "desc": "Bone and ebony marble, worn by centuries of moves.",
		"tiles": ["tile_bone", "tile_ebony", "tile_blood_bone", "tile_blood_ebony"], "challenge": []},
	{"id": "ashen", "price": 60, "name": "ASHEN SLATE", "desc": "Grey slate flags, cracked and cold.",
		"tiles": ["tile_ashen_light", "tile_ashen_dark", "tile_ashen_blood_light", "tile_ashen_blood_dark"], "challenge": ["best_pawn", 20, "Reach rank 20 as the pawn"]},
	{"id": "overgrown", "price": 80, "name": "OVERGROWN", "desc": "Slate the moss has started to swallow.",
		"tiles": ["tile_overgrown_light", "tile_overgrown_dark", "tile_overgrown_blood_light", "tile_overgrown_blood_dark"], "challenge": ["runs", 25, "Play 25 runs"]},
	{"id": "frozen", "price": 150, "name": "FROZEN LAKE", "desc": "A board of ice, fractured where pieces have landed.",
		"tiles": ["tile_frozen_light", "tile_frozen_dark", "tile_frozen_blood_light", "tile_frozen_blood_dark"], "challenge": ["best", 50, "Reach rank 50"]},
	{"id": "walnut", "price": 120, "name": "OLD WALNUT", "desc": "Dark planks, knots and nail heads. A board someone loved once.",
		"tiles": ["tile_walnut_light", "tile_walnut_dark", "tile_walnut_blood_light", "tile_walnut_blood_dark"], "challenge": ["ranks", 500, "Climb 500 ranks in total"]},
	{"id": "bloodstone", "price": 180, "name": "BLOODSTONE", "desc": "Red marble and black. It doesn't show the stains.",
		"tiles": ["tile_bloodstone_light", "tile_bloodstone_dark", "tile_bloodstone_blood_light", "tile_bloodstone_blood_dark"], "challenge": ["crossed_patrol", 100, "Cross 100 patrol ranks"]},
	{"id": "gilded", "price": 300, "name": "GILDED", "desc": "Marble veined with gold leaf. A board fit for a king.",
		"tiles": ["tile_gilded_light", "tile_gilded_dark", "tile_gilded_blood_light", "tile_gilded_blood_dark"], "challenge": ["best_king", 50, "Reach rank 50 as the king"]},
]

## Skies: the world around the board. Fog, ambient light, moonlight, drifting particles.
const BACKGROUNDS := [
	{"id": "crypt", "name": "THE CRYPT", "desc": "Cold blue dark and a pale moon. Where it all began.",
		"fog": Color(0.035, 0.035, 0.05), "density": 0.055, "ambient": Color(0.36, 0.38, 0.5), "moon": Color(0.62, 0.66, 0.88), "moon_energy": 0.8,
		"particles": "", "challenge": []},
	{"id": "snowfall", "price": 50, "name": "SNOWFALL", "desc": "Grey winter light. Snow drifts down over the board.",
		"fog": Color(0.13, 0.15, 0.19), "density": 0.05, "ambient": Color(0.55, 0.6, 0.72), "moon": Color(0.8, 0.88, 1.0), "moon_energy": 0.9,
		"particles": "snow", "challenge": ["runs", 5, "Play 5 runs"]},
	{"id": "blood_moon", "price": 120, "name": "BLOOD MOON", "desc": "A red moon, a red fog, and embers on the wind.",
		"fog": Color(0.1, 0.015, 0.02), "density": 0.05, "ambient": Color(0.6, 0.26, 0.26), "moon": Color(1.0, 0.35, 0.3), "moon_energy": 0.9,
		"particles": "embers", "challenge": ["deaths_queen", 3, "Be struck by the black queen 3 times"]},
	{"id": "wisps", "price": 150, "name": "WILL-O'-WISPS", "desc": "A green marsh-light haze. Wisps drift between the ranks.",
		"fog": Color(0.015, 0.05, 0.045), "density": 0.055, "ambient": Color(0.3, 0.46, 0.42), "moon": Color(0.5, 0.9, 0.75), "moon_energy": 0.6,
		"particles": "wisps", "challenge": ["deaths_void", 10, "Fall into the abyss 10 times"]},
	{"id": "ashfall", "price": 200, "name": "ASHFALL", "desc": "Something is burning beyond the board. Ash falls like snow.",
		"fog": Color(0.11, 0.085, 0.065), "density": 0.06, "ambient": Color(0.55, 0.45, 0.38), "moon": Color(1.0, 0.62, 0.38), "moon_energy": 0.7,
		"particles": "ash", "challenge": ["ranks", 1000, "Climb 1000 ranks in total"]},
	{"id": "void", "price": 300, "name": "THE VOID", "desc": "No fog, no sky. The board floats among the stars.",
		"fog": Color(0.005, 0.0, 0.015), "density": 0.028, "ambient": Color(0.36, 0.3, 0.55), "moon": Color(0.65, 0.5, 1.0), "moon_energy": 0.7,
		"particles": "stars", "challenge": ["crossed_abyss", 75, "Cross 75 ranks of the abyss"]},
]

const LABELS := {PIECES: "SET", BOARDS: "BOARD", SKIES: "SKY"}


static func items(category: String) -> Array:
	match category:
		PIECES:
			return PIECE_SETS
		BOARDS:
			return BOARD_THEMES
		SKIES:
			return BACKGROUNDS
	return []


static func default_id(category: String) -> String:
	return items(category)[0].id


static func find(category: String, id: String) -> Dictionary:
	for it in items(category):
		if it.id == id:
			return it
	return {}


## The current value of a challenge stat, read from the given SaveData (the
## game's own when null). Passing it lets a save that is being loaded be judged
## on its own progress.
static func stat_value(stat: String, data: Node = null) -> int:
	var d: Node = data if data else SaveData
	match stat:
		"best":
			return d.best_overall
		"runs":
			return d.runs
		"ranks":
			return d.total_ranks
	if stat.begins_with("best_"):
		return d.best_for(stat.trim_prefix("best_"))
	return int(d.stats.get(stat, 0))


static func is_unlocked(item: Dictionary, data: Node = null) -> bool:
	var d: Node = data if data else SaveData
	if d.unlock_all or d.bought.has(buy_key(item)):
		return true
	var c: Array = item.get("challenge", [])
	return c.is_empty() or stat_value(c[0], d) >= int(c[1])


## Which category a catalog item belongs to.
static func category_of(item: Dictionary) -> String:
	for cat in CATEGORIES:
		for it in items(cat):
			if it.id == item.get("id", "") and it.name == item.get("name", ""):
				return cat
	return ""


## The key a bought look is saved under ("skies:void"; ids repeat across categories).
static func buy_key(item: Dictionary) -> String:
	return "%s:%s" % [category_of(item), item.get("id", "")]


## "Play 10 runs (4/10)" for a locked item, "" for one you have.
static func progress_text(item: Dictionary) -> String:
	var c: Array = item.get("challenge", [])
	if c.is_empty():
		return ""
	return "%s (%d/%d)" % [c[2], mini(stat_value(c[0]), int(c[1])), int(c[1])]


## Display names of everything (pieces and looks) unlocked right now, for
## spotting what a run has just earned.
static func unlocked_names() -> Array[String]:
	var out: Array[String] = []
	for k in ChessMoves.KINDS:
		if SaveData.is_unlocked(k):
			out.append(ChessMoves.NAMES[k])
	for cat in CATEGORIES:
		for it in items(cat):
			if is_unlocked(it):
				out.append("%s %s" % [it.name, LABELS[cat]])
	return out
