class_name Looks
extends RefCounted
## Puts a piece set, board theme or sky (from Cosmetics) on the live world.
## Pieces and squares share a handful of materials (Kit), so changing those
## materials restyles everything on the board at once, with no rebuilding.

const TEX := "res://assets/textures/"
## Radius and height scale of each carved style (matches tools/build_models.gd).
const STYLE_SCALE := {"": Vector2(1.0, 1.0), "_gothic": Vector2(0.84, 1.16), "_rune": Vector2(1.12, 0.9)}

## The carved style and the sparks of the set on show right now.
static var style := ""
static var sparks := ""
static var shown := {}   # category -> id currently on show (equipped or being previewed)


static func show(category: String, id: String, tree: SceneTree = null, env: Environment = null, moon: DirectionalLight3D = null, atmosphere: Node = null) -> void:
	var it := Cosmetics.find(category, id)
	if it.is_empty():
		it = Cosmetics.items(category)[0]
	shown[category] = it.id
	match category:
		Cosmetics.PIECES:
			_pieces(it, tree)
		Cosmetics.BOARDS:
			_board(it)
		Cosmetics.SKIES:
			_sky(it, env, moon, atmosphere)


static func _pieces(it: Dictionary, tree: SceneTree) -> void:
	style = it.style
	sparks = it.sparks
	_paint(Kit.mat("ivory") as ShaderMaterial, it.player)
	_paint(Kit.mat("ebony") as ShaderMaterial, it.enemy)
	if tree:
		tree.call_group("piece_models", "refresh")


static func _paint(mat: ShaderMaterial, look: Dictionary) -> void:
	mat.set_shader_parameter("albedo_tex", load(TEX + look.tex))
	mat.set_shader_parameter("albedo", look.get("albedo", Color.WHITE))
	mat.set_shader_parameter("emission_color", look.get("emission", Color.BLACK))
	mat.set_shader_parameter("effect", int(look.get("effect", Cosmetics.FX_NONE)))
	mat.set_shader_parameter("effect_color", look.get("effect_color", Color.WHITE))
	mat.set_shader_parameter("effect_speed", float(look.get("effect_speed", 1.0)))
	mat.set_shader_parameter("effect_strength", float(look.get("effect_strength", 1.0)))
	mat.set_shader_parameter("rim_color", look.get("rim", Color.BLACK))


static func _board(it: Dictionary) -> void:
	var targets := ["tile_bone", "tile_ebony", "tile_blood_bone", "tile_blood_ebony"]
	for i in 4:
		(Kit.mat(targets[i]) as ShaderMaterial).set_shader_parameter("albedo_tex", load(TEX + it.tiles[i] + ".png"))


static func _sky(it: Dictionary, env: Environment, moon: DirectionalLight3D, atmosphere: Node) -> void:
	if env:
		env.background_color = it.fog
		env.fog_light_color = it.fog
		env.fog_density = it.density
		env.ambient_light_color = it.ambient
	if moon:
		moon.light_color = it.moon
		moon.light_energy = it.moon_energy
	if atmosphere:
		atmosphere.set_kind(it.particles)


static func style_scale() -> Vector2:
	return STYLE_SCALE.get(style, Vector2.ONE)
