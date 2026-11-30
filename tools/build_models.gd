extends SceneTree
## Builds Ready Chess Go's low-poly meshes and PSX materials.
##   godot --headless --path <project> --script tools/build_models.gd
## (run tools/build_art.ps1 and `godot --headless --import` first, so the
## textures exist; tools/build_all.ps1 does all of it in order).
##
## Meshes are saved to assets/models/*.res, materials to resources/materials/*.tres.
## Chess pieces are lathe-turned from a radius/height profile, exactly how real
## pieces are made, at PS1 polygon counts (10 sides) with flat facets.
## Every face keeps a full 0..1 UV so the 32 x 32 pixel textures tile cleanly.

const MODELS := "res://assets/models/"
const MATS := "res://resources/materials/"
const TEX := "res://assets/textures/"
const PIECE_SIDES := 10


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(MODELS)
	DirAccess.make_dir_recursive_absolute(MATS)
	_build_meshes()
	_build_materials()
	print("models and materials built")
	quit()


# --- Mesh builder -----------------------------------------------------------------

class MB:
	var st := SurfaceTool.new()

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	## Adds a flat-shaded triangle facing `outward`. Godot treats clockwise
	## triangles as front faces, so the winding is fixed up here from the hint.
	func tri(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, outward: Vector3) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-12:
			return
		var nn: Vector3
		if n.dot(outward) > 0.0:
			var t := b
			b = c
			c = t
			var tu := ub
			ub = uc
			uc = tu
			nn = n.normalized()
		else:
			nn = -n.normalized()
		for p in [[a, ua], [b, ub], [c, uc]]:
			st.set_normal(nn)
			st.set_uv(p[1])
			st.add_vertex(p[0])

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, outward: Vector3) -> void:
		tri(a, b, c, ua, ub, uc, outward)
		tri(a, c, d, ua, uc, ud, outward)

	## Axis-aligned box; every face gets the whole texture.
	func box(center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
		var h := size * 0.5
		var faces := [
			[Vector3.RIGHT, Vector3.BACK, Vector3.UP],
			[Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
			[Vector3.UP, Vector3.RIGHT, Vector3.BACK],
			[Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
			[Vector3.BACK, Vector3.LEFT, Vector3.UP],
			[Vector3.FORWARD, Vector3.RIGHT, Vector3.UP],
		]
		for f in faces:
			var n: Vector3 = f[0]
			var u: Vector3 = f[1]
			var v: Vector3 = f[2]
			var hn := absf(n.dot(h))
			var hu := absf(u.dot(h))
			var hv := absf(v.dot(h))
			var c0 := center + basis * (n * hn - u * hu - v * hv)
			var c1 := center + basis * (n * hn + u * hu - v * hv)
			var c2 := center + basis * (n * hn + u * hu + v * hv)
			var c3 := center + basis * (n * hn - u * hu + v * hv)
			quad(c0, c1, c2, c3, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), basis * n)

	## Lathe: `profile` is (radius, height) points from the bottom centre up the
	## outside of the silhouette to the top centre. U runs around, V down it.
	func lathe(profile: PackedVector2Array, segs: int, offset := Vector3.ZERO, a0 := 0.0) -> void:
		var lens := PackedFloat32Array([0.0])
		for i in range(1, profile.size()):
			lens.append(lens[i - 1] + profile[i].distance_to(profile[i - 1]))
		var total := maxf(lens[lens.size() - 1], 0.0001)
		for s in segs:
			var a_0 := a0 + TAU * s / segs
			var a_1 := a0 + TAU * (s + 1) / segs
			var am := (a_0 + a_1) * 0.5
			for i in profile.size() - 1:
				var p0 := profile[i]
				var p1 := profile[i + 1]
				var d := p1 - p0
				var outward := Vector3(cos(am) * d.y, -d.x, sin(am) * d.y)
				var v00 := offset + Vector3(cos(a_0) * p0.x, p0.y, sin(a_0) * p0.x)
				var v10 := offset + Vector3(cos(a_1) * p0.x, p0.y, sin(a_1) * p0.x)
				var v11 := offset + Vector3(cos(a_1) * p1.x, p1.y, sin(a_1) * p1.x)
				var v01 := offset + Vector3(cos(a_0) * p1.x, p1.y, sin(a_0) * p1.x)
				var u0 := float(s) / segs
				var u1 := float(s + 1) / segs
				var t0 := 1.0 - lens[i] / total
				var t1 := 1.0 - lens[i + 1] / total
				quad(v00, v10, v11, v01, Vector2(u0, t0), Vector2(u1, t0), Vector2(u1, t1), Vector2(u0, t1), outward)

	func ball(center: Vector3, r: float, segs := 6) -> void:
		lathe(PackedVector2Array([Vector2(0, -r), Vector2(r * 0.72, -r * 0.7), Vector2(r, 0), Vector2(r * 0.72, r * 0.7), Vector2(0, r)]), segs, center)

	## Extrudes a 2D polygon (x = forward, y = up) sideways by `width`.
	## Forward maps to world -Z (the way the player travels), width to world X.
	func extrude(poly: PackedVector2Array, width: float, lift: float) -> void:
		var area := 0.0
		for i in poly.size():
			var p := poly[i]
			var q := poly[(i + 1) % poly.size()]
			area += p.x * q.y - q.x * p.y
		var ccw := area > 0.0
		var to3 := func(p: Vector2, e: float) -> Vector3: return Vector3(e, p.y + lift, -p.x)
		var uvp := func(p: Vector2) -> Vector2: return Vector2((p.x + 0.4) / 0.8, 1.0 - p.y / 0.85)
		var idx := Geometry2D.triangulate_polygon(poly)
		var hw := width * 0.5
		for side in [-1.0, 1.0]:
			for t in range(0, idx.size(), 3):
				var a: Vector2 = poly[idx[t]]
				var b: Vector2 = poly[idx[t + 1]]
				var c: Vector2 = poly[idx[t + 2]]
				tri(to3.call(a, hw * side), to3.call(b, hw * side), to3.call(c, hw * side), uvp.call(a), uvp.call(b), uvp.call(c), Vector3(side, 0, 0))
		var per := 0.0
		for i in poly.size():
			per += poly[i].distance_to(poly[(i + 1) % poly.size()])
		var run := 0.0
		for i in poly.size():
			var p := poly[i]
			var q := poly[(i + 1) % poly.size()]
			var d := q - p
			var n2 := Vector2(d.y, -d.x) if ccw else Vector2(-d.y, d.x)
			var outward := Vector3(0, n2.y, -n2.x)
			var u0 := run / per
			run += d.length()
			var u1 := run / per
			quad(to3.call(p, -hw), to3.call(q, -hw), to3.call(q, hw), to3.call(p, hw), Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0), outward)

	func commit() -> ArrayMesh:
		return st.commit()


func _save(mesh: ArrayMesh, name: String) -> void:
	var err := ResourceSaver.save(mesh, MODELS + name + ".res")
	if err != OK:
		push_error("could not save mesh %s (%d)" % [name, err])


func _p(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(Vector2(p[0], p[1]))
	return out


# --- Meshes -----------------------------------------------------------------------

func _build_meshes() -> void:
	var m: MB

	# Board squares: top face at y = 0.
	m = MB.new()
	m.box(Vector3(0, -0.2, 0), Vector3(0.96, 0.4, 0.96))
	_save(m.commit(), "tile")

	# A square of a broken rank, floating over the abyss, and the rock under it.
	m = MB.new()
	m.box(Vector3(0, -0.09, 0), Vector3(0.96, 0.18, 0.9))
	_save(m.commit(), "slab")
	m = MB.new()
	m.lathe(_p([[0, -1.0], [0.3, -0.55], [0.5, -0.24], [0.5, -0.17], [0, -0.17]]), 5, Vector3.ZERO, 0.4)
	_save(m.commit(), "slab_rock")

	# Flat quad lying on the board, 1 x 1, for shadows, markers and the abyss floor.
	m = MB.new()
	m.quad(Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector3.UP)
	_save(m.commit(), "quad")

	# Queen's Line: the runner (1 unit long, scaled across the board) and the lamp posts.
	m = MB.new()
	m.box(Vector3(0, 0.015, 0), Vector3(1.0, 0.03, 0.62))
	_save(m.commit(), "carpet")
	m = MB.new()
	m.lathe(_p([[0, 0], [0.13, 0], [0.13, 0.08], [0.06, 0.13], [0.045, 1.75], [0.08, 1.8], [0, 1.8]]), 5)
	m.box(Vector3(0, 1.72, 0), Vector3(0.36, 0.04, 0.04))
	_save(m.commit(), "post")
	m = MB.new()
	m.box(Vector3(0, 0, 0), Vector3(0.2, 0.24, 0.2))
	m.box(Vector3(0, 0.14, 0), Vector3(0.26, 0.04, 0.26))
	_save(m.commit(), "lamp")

	# Obstacles on the ranks.
	m = MB.new()
	m.lathe(_p([[0, 0], [0.34, 0], [0.34, 0.1], [0.26, 0.15], [0.24, 0.97], [0.18, 1.0], [0, 1.0]]), 6)
	_save(m.commit(), "column")
	m = MB.new()
	m.box(Vector3(0, 0.07, 0), Vector3(0.6, 0.14, 0.6))
	_save(m.commit(), "cap")
	m = MB.new()
	m.box(Vector3(0, 0.3, 0), Vector3(0.52, 0.6, 0.16))
	m.lathe(_p([[0, 0], [0.26, 0], [0.22, 0.12], [0.12, 0.2], [0, 0.22]]), 6, Vector3(0, 0.6, 0))
	m.box(Vector3(0, 0.03, 0), Vector3(0.66, 0.06, 0.3))
	_save(m.commit(), "tomb")
	m = MB.new()
	m.lathe(_p([[0, 0], [0.2, 0], [0.2, 0.05], [0.07, 0.1], [0.05, 0.42], [0.08, 0.46], [0, 0.46]]), 6)
	m.box(Vector3(0, 0.44, 0), Vector3(0.62, 0.04, 0.05))
	for x in [-0.28, 0.28]:
		m.lathe(_p([[0, 0], [0.05, 0], [0.06, 0.05], [0, 0.05]]), 5, Vector3(x, 0.46, 0))
	_save(m.commit(), "candelabra")
	m = MB.new()
	m.lathe(_p([[0, 0], [0.042, 0], [0.042, 0.26], [0.03, 0.28], [0, 0.28]]), 5)
	_save(m.commit(), "candle")
	m = MB.new()
	m.lathe(_p([[0, 0], [0.05, 0.06], [0.03, 0.12], [0, 0.18]]), 4)
	_save(m.commit(), "flame")
	m = MB.new()
	m.lathe(_p([[0, 0], [0.55, 0], [0.55, 0.22], [0.4, 0.28], [0.24, 3.5], [0, 3.95]]), 4, Vector3.ZERO, PI / 4)
	_save(m.commit(), "obelisk")

	# Atmosphere particles and piece-set sparks: a unit cube (reads from any angle).
	m = MB.new()
	m.box(Vector3.ZERO, Vector3.ONE)
	_save(m.commit(), "mote")

	# Coins (a thick gold disc, stood upright and spun by the lane) and the rarer red gem.
	m = MB.new()
	m.lathe(_p([[0, -0.035], [0.17, -0.035], [0.2, -0.015], [0.2, 0.015], [0.17, 0.035], [0, 0.035]]), 10)
	m.lathe(_p([[0, 0.035], [0.07, 0.035], [0.05, 0.05], [0, 0.05]]), 5)
	_save(m.commit(), "coin")
	m = MB.new()
	m.lathe(_p([[0, -0.17], [0.13, 0.0], [0.1, 0.05], [0, 0.08]]), 6)
	_save(m.commit(), "gem")

	# The black pieces' eyes.
	m = MB.new()
	m.box(Vector3.ZERO, Vector3(0.09, 0.05, 0.03))
	_save(m.commit(), "eye")

	# The Hand: palm, finger segments, thumb and forearm.
	m = MB.new()
	m.box(Vector3(0, 0, 0), Vector3(0.95, 0.26, 1.0))
	m.box(Vector3(0, 0.02, 0.5), Vector3(0.8, 0.24, 0.3))
	_save(m.commit(), "hand_palm")
	m = MB.new()
	m.box(Vector3(0, 0, -0.2), Vector3(0.18, 0.18, 0.42))
	_save(m.commit(), "hand_finger")
	m = MB.new()
	m.box(Vector3(0, 0, -0.16), Vector3(0.16, 0.16, 0.34))
	m.box(Vector3(0, -0.02, -0.33), Vector3(0.13, 0.12, 0.06))
	_save(m.commit(), "hand_tip")
	m = MB.new()
	m.lathe(_p([[0, 0], [0.34, 0], [0.32, 1.4], [0.27, 3.6], [0, 3.6]]), 7)
	_save(m.commit(), "hand_arm")

	_build_pieces()


## Carved styles for the piece sets: [file suffix, sides, radius scale, height scale, spires]
##   classic    10-sided, as turned on a lathe
##   gothic     8-sided, slimmer and taller, a spire on every crown
##   runestone  5-sided, squat and heavy, like pieces chipped from rock
const STYLES := [["", 10, 1.0, 1.0, false], ["_gothic", 8, 0.84, 1.16, true], ["_rune", 5, 1.12, 0.9, false]]
const TOPS := {"pawn": 0.76, "rook": 0.91, "bishop": 1.04, "queen": 1.1, "king": 1.28, "knight": 0.98}


func _build_pieces() -> void:
	for style in STYLES:
		for kind in TOPS:
			_save(_scaled(_piece(kind, style[1], style[4]), style[2], style[3]), "piece_%s%s" % [kind, style[0]])


func _piece(kind: String, sides: int, spire: bool) -> ArrayMesh:
	var m := MB.new()
	match kind:
		"pawn":
			m.lathe(_p([[0, 0], [0.3, 0], [0.3, 0.07], [0.25, 0.11], [0.18, 0.15], [0.12, 0.32], [0.1, 0.42], [0.18, 0.45], [0.18, 0.49], [0.1, 0.51], [0.14, 0.55], [0.17, 0.62], [0.15, 0.69], [0.09, 0.74], [0, 0.76]]), sides)
		"rook":
			# A tower with a hollow top and four merlons.
			m.lathe(_p([[0, 0], [0.33, 0], [0.33, 0.08], [0.27, 0.13], [0.2, 0.2], [0.17, 0.6], [0.25, 0.64], [0.25, 0.82], [0.19, 0.82], [0.19, 0.76], [0, 0.76]]), sides)
			for k in 4:
				var a := PI / 4 + k * PI / 2
				m.box(Vector3(cos(a) * 0.2, 0.865, sin(a) * 0.2), Vector3(0.12, 0.09, 0.12), Basis(Vector3.UP, -a))
		"bishop":
			# Mitre with a ball on top and the slit cut across it.
			m.lathe(_p([[0, 0], [0.31, 0], [0.31, 0.08], [0.25, 0.12], [0.18, 0.17], [0.11, 0.48], [0.19, 0.52], [0.19, 0.55], [0.1, 0.58], [0.15, 0.66], [0.17, 0.76], [0.13, 0.86], [0.06, 0.93], [0, 0.95]]), sides)
			m.ball(Vector3(0, 0.99, 0), 0.05)
			m.box(Vector3(0.0, 0.8, 0.0), Vector3(0.36, 0.035, 0.05), Basis(Vector3.FORWARD, 0.7))
		"queen":
			# Flared crown ringed with eight points and an orb.
			m.lathe(_p([[0, 0], [0.33, 0], [0.33, 0.08], [0.27, 0.12], [0.19, 0.18], [0.11, 0.62], [0.21, 0.66], [0.21, 0.69], [0.12, 0.72], [0.15, 0.8], [0.24, 0.94], [0.17, 0.95], [0.1, 0.97], [0, 1.0]]), sides)
			for k in 8:
				var a := TAU * k / 8.0
				m.ball(Vector3(cos(a) * 0.22, 0.97, sin(a) * 0.22), 0.04, 4)
			m.ball(Vector3(0, 1.05, 0), 0.055)
		"king":
			# Tall crown and a cross.
			m.lathe(_p([[0, 0], [0.34, 0], [0.34, 0.08], [0.28, 0.12], [0.2, 0.18], [0.12, 0.66], [0.22, 0.7], [0.22, 0.73], [0.13, 0.76], [0.17, 0.86], [0.21, 0.98], [0, 1.0]]), sides)
			m.box(Vector3(0, 1.12, 0), Vector3(0.07, 0.26, 0.07))
			m.box(Vector3(0, 1.15, 0), Vector3(0.22, 0.07, 0.07))
		"knight":
			# Turned base and a carved horse head facing forward (-Z).
			m.lathe(_p([[0, 0], [0.32, 0], [0.32, 0.08], [0.26, 0.12], [0.22, 0.18], [0.22, 0.22], [0, 0.22]]), sides)
			var head := _p([[-0.2, 0], [0.2, 0], [0.13, 0.18], [0.12, 0.28], [0.3, 0.36], [0.36, 0.46], [0.3, 0.55], [0.1, 0.66], [0.04, 0.78], [-0.02, 0.7], [-0.08, 0.76], [-0.12, 0.64], [-0.24, 0.46], [-0.25, 0.2]])
			m.extrude(head, 0.24, 0.2)
	if spire:
		var top: float = TOPS[kind]
		m.lathe(_p([[0, 0], [0.04, 0], [0.014, 0.2], [0, 0.26]]), 4, Vector3(0, top - 0.03, 0))
		# a thorned collar round the waist
		for k in 4:
			var a := TAU * k / 4.0 + PI / 4
			m.box(Vector3(cos(a) * 0.2, 0.17, sin(a) * 0.2), Vector3(0.05, 0.12, 0.05), Basis(Vector3.UP, -a))
	return m.commit()


## Stretches a flat-shaded mesh and re-derives each face's normal.
func _scaled(mesh: ArrayMesh, rs: float, ys: float) -> ArrayMesh:
	if is_equal_approx(rs, 1.0) and is_equal_approx(ys, 1.0):
		return mesh
	var arrays := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] = Vector3(v[i].x * rs, v[i].y * ys, v[i].z * rs)
	for t in range(0, v.size(), 3):
		var c := -(v[t + 1] - v[t]).cross(v[t + 2] - v[t])
		if c.length_squared() > 1e-12:
			c = c.normalized()
			n[t] = c
			n[t + 1] = c
			n[t + 2] = c
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


# --- Materials --------------------------------------------------------------------

func _mat(name: String, shader: String, params: Dictionary) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/%s.gdshader" % shader)
	for k in params:
		var v: Variant = params[k]
		if v is String and (v as String).ends_with(".png"):
			v = load(TEX + v)
		mat.set_shader_parameter(k, v)
	var err := ResourceSaver.save(mat, MATS + name + ".tres")
	if err != OK:
		push_error("could not save material %s (%d)" % [name, err])


func _build_materials() -> void:
	for t in ["tile_bone", "tile_ebony", "tile_blood_bone", "tile_blood_ebony", "tile_stone", "tile_off", "rock", "iron", "wax"]:
		_mat(t, "psx_lit", {"albedo_tex": t + ".png"})
	_mat("carpet", "psx_lit", {"albedo_tex": "carpet.png", "uv_scale": Vector2(24, 1)})
	# Your piece and the black pieces use psx_piece, which carries the piece-set effects.
	# Looks swaps their textures, colours and effects at runtime for the chosen set.
	_mat("ivory", "psx_piece", {"albedo_tex": "ivory.png", "emission_color": Color(0.07, 0.055, 0.04)})
	_mat("ebony", "psx_piece", {"albedo_tex": "ebony.png", "albedo": Color(1.35, 1.35, 1.5), "emission_color": Color(0.045, 0.045, 0.07)})
	_mat("mote", "psx_unlit", {"albedo_tex": "white.png", "affine": 0.0})
	_mat("ebony_queen", "psx_lit", {"albedo_tex": "ebony.png", "albedo": Color(1.6, 1.2, 1.2), "emission_color": Color(0.32, 0.03, 0.02)})
	_mat("stone_piece", "psx_lit", {"albedo_tex": "rock.png", "albedo": Color(1.35, 1.3, 1.35)})
	_mat("skin", "psx_lit", {"albedo_tex": "skin.png", "emission_color": Color(0.05, 0.045, 0.045)})
	_mat("gold", "psx_unlit", {"albedo_tex": "gold.png", "pulse": 0.22, "pulse_speed": 4.0})
	_mat("flame", "psx_unlit", {"albedo_tex": "white.png", "albedo": Color(1.0, 0.68, 0.32), "pulse": 0.18, "pulse_speed": 19.0})
	_mat("lamp_off", "psx_unlit", {"albedo_tex": "white.png", "albedo": Color(0.2, 0.07, 0.06)})
	_mat("abyss", "psx_unlit", {"albedo_tex": "abyss.png", "uv_scale": Vector2(10, 0.5), "uv_scroll": Vector2(0.015, 0.0), "affine": 0.0})
	_mat("gem", "psx_unlit", {"albedo_tex": "white.png", "albedo": Color(1.0, 0.18, 0.24), "pulse": 0.3, "pulse_speed": 6.0})
	_mat("eye", "psx_glow", {"albedo": Color(1.0, 0.16, 0.08)})
	_mat("blob", "psx_decal", {"albedo_tex": "blob.png", "color": Color(0, 0, 0, 0.8)})
	_mat("hand_shadow", "psx_decal", {"albedo_tex": "hand_shadow.png", "color": Color(0, 0, 0, 0.0)})
	_mat("marker", "psx_decal", {"albedo_tex": "marker.png", "color": Color(0.85, 0.8, 0.68, 0.55)})
	_mat("marker_cursor", "psx_decal", {"albedo_tex": "marker_cursor.png", "color": Color(1.0, 0.78, 0.36, 1.0), "pulse": 0.35})
	_mat("marker_danger", "psx_decal", {"albedo_tex": "marker.png", "color": Color(0.75, 0.12, 0.08, 0.6)})
