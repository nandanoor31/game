extends RefCounted
## Pemandangan arena 5-9 dan hiasan khas tiap jalur.

const Race := preload("res://race.gd")
const W := preload("res://world3d.gd")


static func _glow(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3, scale := Vector3.ONE,
		rot := Vector3.ZERO) -> MeshInstance3D:
	var n := W.add(parent, mesh, c, pos, scale, rot)
	n.material_override = W.mat(c, true)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func _part(out: ArrayMesh, mesh: Mesh, c: Color, pos: Vector3, basis := Basis(), shine := false) -> void:
	var st := SurfaceTool.new()
	st.append_from(mesh, 0, Transform3D(basis, pos))
	st.commit(out)
	out.surface_set_material(out.get_surface_count() - 1, W.mat(c, shine))


static func _ring(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t


static func _pick(list: Array, i: int) -> Color:
	return list[posmod(i, list.size())]


static func tree(map: int) -> ArrayMesh:
	var out := ArrayMesh.new()
	match map:
		5:    # kaktus
			var green := Color(0.22, 0.55, 0.28)
			_part(out, W.cone(0.55, 0.50, 4.6, 9), green, Vector3(0, 2.3, 0))
			_part(out, W.ball(0.55, 9), green, Vector3(0, 4.6, 0))
			for s in [-1.0, 1.0]:
				var h := 2.2 if s < 0 else 3.0
				_part(out, W.box(1.3, 0.55, 0.55), green, Vector3(s * 0.9, h, 0))
				_part(out, W.cone(0.32, 0.30, 1.6, 8), green, Vector3(s * 1.45, h + 0.7, 0))
				_part(out, W.ball(0.31, 8), green, Vector3(s * 1.45, h + 1.5, 0))
			_part(out, W.ball(0.22, 6), Color(1.0, 0.35, 0.55), Vector3(0, 5.15, 0))
		6:    # sakura
			_part(out, W.cone(0.5, 0.3, 3.4, 7), Color(0.36, 0.22, 0.18), Vector3(0, 1.7, 0))
			_part(out, W.ball(2.3, 10), Color(1.0, 0.68, 0.80), Vector3(0, 4.6, 0))
			_part(out, W.ball(1.6, 9), Color(1.0, 0.80, 0.88), Vector3(1.6, 4.0, 0.4))
			_part(out, W.ball(1.5, 9), Color(0.96, 0.55, 0.72), Vector3(-1.5, 4.3, -0.3))
			_part(out, W.ball(1.2, 8), Color(1.0, 0.86, 0.92), Vector3(0.2, 6.3, 0.2))
		7:    # permen loli
			_part(out, W.cone(0.22, 0.22, 4.4, 8), Color.WHITE, Vector3(0, 2.2, 0))
			var flat := Basis(Vector3.RIGHT, PI / 2.0)
			_part(out, W.cone(2.0, 2.0, 0.5, 20), Color(0.98, 0.35, 0.55), Vector3(0, 5.8, 0), flat)
			_part(out, W.cone(1.35, 1.35, 0.6, 20), Color(1.0, 0.92, 0.35), Vector3(0, 5.8, 0), flat)
			_part(out, W.cone(0.65, 0.65, 0.7, 16), Color(0.35, 0.80, 0.95), Vector3(0, 5.8, 0), flat)
		8:    # tiang neon
			_part(out, W.cone(0.18, 0.14, 6.0, 6), Color(0.20, 0.20, 0.28), Vector3(0, 3.0, 0))
			_part(out, _ring(0.7, 0.95), Color(0.15, 0.95, 1.0), Vector3(0, 6.6, 0), Basis(Vector3.RIGHT, PI / 2.0), true)
			_part(out, W.ball(0.4, 8), Color(1.0, 0.25, 0.75), Vector3(0, 6.6, 0), Basis(), true)
		_:    # jamur kristal angkasa
			_part(out, W.cone(0.45, 0.25, 3.0, 7), Color(0.55, 0.50, 0.70), Vector3(0, 1.5, 0))
			_part(out, W.ball(1.8, 10), Color(0.55, 0.20, 0.90), Vector3(0, 3.3, 0), Basis().scaled(Vector3(1, 0.45, 1)))
			for k in 5:
				var a := k * TAU / 5.0
				_part(out, W.ball(0.26, 6), Color(0.45, 1.0, 0.75), Vector3(cos(a) * 1.3, 3.75, sin(a) * 1.3), Basis(), true)
	return out


static func verge(parent: Node3D, map: int, rng: RandomNumberGenerator, i: int, d: float, x: float, k: float) -> void:
	match map:
		5:
			if i % 5 == 0:    # tulang belulang
				W.add(parent, W.cone(0.12, 0.12, 2.0, 6), Color(0.95, 0.92, 0.82), W.at(d, x, 0.2), Vector3.ONE, Vector3(0, 0, PI / 2.0))
				for s in [-1.0, 1.0]:
					W.add(parent, W.ball(0.25, 6), Color(0.95, 0.92, 0.82), W.at(d, x + s, 0.2))
			elif i % 3 == 0:
				W.add(parent, W.cone(0.25, 0.2, k * 1.8, 7), Color(0.25, 0.58, 0.30), W.at(d, x, k * 0.9))
				W.add(parent, W.ball(0.2, 6), Color(1.0, 0.75, 0.2), W.at(d, x, k * 1.85))
			else:
				W.add(parent, W.ball(k * 1.2, 9), Color(0.92, 0.70, 0.38), W.at(d, x, -0.3), Vector3(1.8, 0.45, 1.6))
		6:
			if i % 4 == 0:    # lampion
				W.add(parent, W.cone(0.09, 0.09, 2.2, 6), Color(0.30, 0.18, 0.14), W.at(d, x, 1.1))
				_glow(parent, W.ball(0.45, 8), Color(1.0, 0.40, 0.22), W.at(d, x, 2.5), Vector3(1, 1.2, 1))
			else:
				W.add(parent, W.ball(k * 0.8, 8), _pick([Color(1.0, 0.65, 0.78), Color(0.42, 0.66, 0.32), Color(1.0, 0.85, 0.90)], i), W.at(d, x, 0.15), Vector3(1.3, 0.7, 1.3))
		7:
			var gum := _pick([Color(0.98, 0.32, 0.45), Color(0.35, 0.80, 0.50), Color(1.0, 0.75, 0.20), Color(0.60, 0.45, 0.95)], i)
			W.add(parent, W.ball(k * 0.95, 10), gum, W.at(d, x, 0.1), Vector3(1, 1.15, 1))
			if i % 3 == 0:
				W.add(parent, W.ball(0.22, 6), Color.WHITE, W.at(d, x, k * 1.25))
		8:
			var neon := _pick([Color(0.15, 0.95, 1.0), Color(1.0, 0.25, 0.75), Color(1.0, 0.90, 0.20)], i)
			W.add(parent, W.box(0.4, 1.2, 0.4), Color(0.14, 0.14, 0.20), W.at(d, x, 0.6))
			_glow(parent, W.box(0.55, 0.25, 0.55), neon, W.at(d, x, 1.3))
		_:
			if i % 3 == 0:    # kawah
				W.add(parent, _ring(k * 0.9, k * 1.6), Color(0.22, 0.20, 0.30), W.at(d, x, 0.05), Vector3(1, 0.5, 1))
			else:
				_glow(parent, W.cone(k * 0.4, 0.0, k * 1.8, 5), _pick([Color(0.45, 1.0, 0.75), Color(0.75, 0.45, 1.0)], i),
						W.at(d, x, k * 0.7), Vector3.ONE, Vector3(0, 0, rng.randf_range(-0.5, 0.5)))


static func landmark(parent: Node3D, map: int, rng: RandomNumberGenerator, d: float, side: float, i: int) -> void:
	match map:
		5:
			if i % 2 == 0:    # piramida
				var h := rng.randf_range(12.0, 19.0)
				W.add(parent, W.cone(h * 0.85, 0.0, h, 4), Color(0.90, 0.66, 0.30), W.at(d, side * 36.0, h * 0.45),
						Vector3.ONE, Vector3(0, PI / 4.0, 0))
			else:             # oase
				_glow(parent, W.cone(7.0, 7.0, 0.2, 16), Color(0.20, 0.70, 0.85), W.at(d, side * 27.0, 0.6))
				for k in 3:
					var at := W.at(d + k * 4.0 - 4.0, side * (22.0 + k * 3.0), 0.0)
					W.add(parent, W.cone(0.35, 0.22, 7.0, 7), Color(0.55, 0.36, 0.20), at + Vector3(0, 3.5, 0))
					for j in 6:
						W.add(parent, W.box(0.7, 0.1, 3.0), Color(0.20, 0.58, 0.30),
								at + Vector3(0, 7.0, 0) + Basis(Vector3.UP, j) * Vector3(0, 0, 1.3), Vector3.ONE, Vector3(0.3, j, 0))
		6:
			if i % 2 == 0:    # pagoda
				var at := W.at(d, side * 28.0, -0.4)
				for k in 4:
					var wide := 6.0 - k * 1.1
					W.add(parent, W.box(wide, 2.4, wide), Color(0.95, 0.92, 0.85), at + Vector3(0, 1.2 + k * 3.6, 0))
					W.add(parent, W.cone(wide * 1.05, wide * 0.35, 1.3, 4), Color(0.75, 0.18, 0.20),
							at + Vector3(0, 3.0 + k * 3.6, 0), Vector3.ONE, Vector3(0, PI / 4.0, 0))
				W.add(parent, W.cone(0.25, 0.0, 3.0, 6), Color(1.0, 0.80, 0.15), at + Vector3(0, 15.8, 0))
			else:             # gerbang merah di kejauhan
				var red := Color(0.90, 0.22, 0.15)
				var base := W.at(d, side * 24.0, -0.3)
				for s in [-1.0, 1.0]:
					W.add(parent, W.cone(0.5, 0.45, 9.0, 8), red, base + Vector3(s * 4.0, 4.5, 0))
				W.add(parent, W.box(12.5, 0.8, 1.2), red, base + Vector3(0, 9.3, 0))
				W.add(parent, W.box(9.5, 0.5, 0.8), red, base + Vector3(0, 7.6, 0))
		7:
			if i % 2 == 0:    # kue bertingkat
				var at := W.at(d, side * 30.0, -0.4)
				for k in 3:
					var r := 6.5 - k * 1.8
					W.add(parent, W.cone(r, r, 3.0, 18), _pick([Color(1.0, 0.72, 0.80), Color(0.55, 0.32, 0.20), Color(1.0, 0.92, 0.70)], k), at + Vector3(0, 1.5 + k * 3.0, 0))
					W.add(parent, _ring(r - 0.5, r + 0.25), Color.WHITE, at + Vector3(0, 3.0 + k * 3.0, 0))
				W.add(parent, W.ball(1.2, 10), Color(0.92, 0.12, 0.20), at + Vector3(0, 10.0, 0))
			else:             # tongkat permen raksasa
				for k in 8:
					W.add(parent, W.cone(0.8, 0.8, 1.6, 10), Color(0.95, 0.15, 0.20) if k % 2 == 0 else Color.WHITE,
							W.at(d, side * 22.0, 0.8 + k * 1.6))
				W.add(parent, _ring(1.4, 3.0), Color(0.95, 0.15, 0.20), W.at(d, side * 19.8, 13.2), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		8:    # gedung berjendela terang
			for n in 3:
				var h := rng.randf_range(14.0, 32.0)
				var at := W.at(d + n * 22.0, side * rng.randf_range(27.0, 38.0), -1.0)
				W.add(parent, W.box(8.0, h, 8.0), Color(0.09, 0.09, 0.16), at + Vector3(0, h * 0.5, 0))
				var lit := _pick([Color(1.0, 0.85, 0.35), Color(0.20, 0.95, 1.0), Color(1.0, 0.30, 0.75)], n + i)
				var y := 3.0
				while y < h - 1.5:
					_glow(parent, W.box(8.2, 0.7, 6.5), lit, at + Vector3(0, y, 0))
					y += 3.6
		_:
			var at := W.at(d, side * 30.0, 0.0)
			if i % 2 == 0:    # roket
				W.add(parent, W.cone(2.2, 2.2, 10.0, 12), Color(0.93, 0.93, 0.97), at + Vector3(0, 7.0, 0))
				W.add(parent, W.cone(2.2, 0.0, 4.0, 12), Color(0.95, 0.25, 0.25), at + Vector3(0, 14.0, 0))
				for k in 3:
					var a := k * TAU / 3.0
					W.add(parent, W.box(0.4, 4.0, 2.4), Color(0.95, 0.25, 0.25), at + Vector3(cos(a) * 2.6, 3.0, sin(a) * 2.6), Vector3.ONE, Vector3(0, -a + PI / 2.0, 0))
				_glow(parent, W.cone(1.5, 0.0, 3.5, 10), Color(1.0, 0.60, 0.10), at + Vector3(0, 0.5, 0), Vector3(1, -1, 1))
			else:             # piring terbang
				var up := at + Vector3(0, 14.0, 0)
				W.add(parent, W.ball(5.0, 16), Color(0.65, 0.68, 0.78), up, Vector3(1, 0.25, 1))
				_glow(parent, W.ball(2.0, 12), Color(0.45, 1.0, 0.75), up + Vector3(0, 1.2, 0))
				_glow(parent, W.cone(3.2, 0.6, 11.0, 12), Color(0.55, 1.0, 0.8, 0.22), up + Vector3(0, -6.5, 0))


static func far(parent: Node3D, map: int, rng: RandomNumberGenerator, d: float, side: float, h: float, base: Vector3) -> void:
	match map:
		5:    # bukit batu rata
			W.add(parent, W.cone(h * 0.55, h * 0.4, h * 0.6, 9), Color(0.72, 0.42, 0.24), base + Vector3(0, h * 0.3 - 6.0, 0))
			W.add(parent, W.cone(h * 0.41, h * 0.38, h * 0.08, 9), Color(0.90, 0.62, 0.34), base + Vector3(0, h * 0.64 - 6.0, 0))
		6:
			W.add(parent, W.cone(h * 0.9, h * 0.12, h * 0.9, 12), Color(0.52, 0.55, 0.78), base + Vector3(0, h * 0.45 - 6.0, 0))
			W.add(parent, W.cone(h * 0.36, h * 0.12, h * 0.28, 12), Color(1.0, 0.95, 0.97), base + Vector3(0, h * 0.76 - 5.8, 0))
		7:    # gunung es krim
			W.add(parent, W.cone(0.0, h * 0.35, h * 0.7, 10), Color(0.85, 0.62, 0.34), base + Vector3(0, h * 0.3 - 4.0, 0))
			W.add(parent, W.ball(h * 0.36, 14), _pick([Color(1.0, 0.65, 0.75), Color(0.65, 0.90, 0.75), Color(1.0, 0.90, 0.55)], int(d)), base + Vector3(0, h * 0.8 - 4.0, 0))
		8:
			var tall := h * rng.randf_range(0.8, 1.5)
			W.add(parent, W.box(16.0, tall, 16.0), Color(0.06, 0.05, 0.13), base + Vector3(0, tall * 0.5 - 8.0, 0))
			_glow(parent, W.box(16.4, 1.2, 16.4), _pick([Color(1.0, 0.25, 0.75), Color(0.20, 0.95, 1.0)], int(d) / 85), base + Vector3(0, tall - 8.0, 0))
		_:    # planet
			var up := base + Vector3(0, rng.randf_range(10.0, 55.0), 0)
			var r := h * 0.16
			W.add(parent, W.ball(r, 16), _pick([Color(0.95, 0.55, 0.25), Color(0.30, 0.65, 0.95), Color(0.80, 0.35, 0.55)], int(d) / 85 + int(side)), up)
			if int(d) / 85 % 2 == 0:
				_glow(parent, _ring(r * 1.35, r * 1.8), Color(0.95, 0.85, 0.60, 0.8), up, Vector3(1, 0.1, 1), Vector3(0.35, 0, 0.3))


static func obstacle(parent: Node3D, map: int, d: float, x: float, r: float, n: int) -> void:
	match map:
		5:    # kaktus bulat
			var green := Color(0.20, 0.52, 0.26)
			W.add(parent, W.ball(r * 0.85, 10), green, W.at(d, x, r * 0.7))
			for s in [-1.0, 1.0]:
				W.add(parent, W.ball(r * 0.45, 8), green.lightened(0.12), W.at(d, x + s * r * 0.85, r * 1.0))
			for k in 6:
				var a := k * TAU / 6.0
				W.add(parent, W.cone(r * 0.09, 0.0, r * 0.5, 5), Color(0.98, 0.95, 0.80),
						W.at(d, x + cos(a) * r * 0.6, r * 1.2) + Vector3(0, 0, sin(a) * r * 0.6), Vector3.ONE, Vector3(sin(a), 0, -cos(a)))
			W.add(parent, W.ball(r * 0.22, 6), Color(1.0, 0.35, 0.55), W.at(d, x, r * 1.6))
		6:    # lentera batu
			var stone := Color(0.55, 0.55, 0.58)
			W.add(parent, W.cone(r * 0.75, r * 0.55, r * 0.6, 8), stone, W.at(d, x, r * 0.3))
			W.add(parent, W.cone(r * 0.3, r * 0.3, r * 0.8, 8), stone, W.at(d, x, r * 0.95))
			_glow(parent, W.box(r * 0.8, r * 0.6, r * 0.8), Color(1.0, 0.80, 0.35), W.at(d, x, r * 1.6))
			W.add(parent, W.cone(r * 0.95, 0.0, r * 0.7, 4), stone.darkened(0.25), W.at(d, x, r * 2.25), Vector3.ONE, Vector3(0, PI / 4.0, 0))
		7:    # donat
			var icing := _pick([Color(1.0, 0.45, 0.65), Color(0.50, 0.30, 0.20), Color(0.45, 0.80, 0.95)], n)
			W.add(parent, _ring(r * 0.35, r * 1.15), Color(0.87, 0.62, 0.32), W.at(d, x, r * 0.4), Vector3(1, 1.3, 1))
			W.add(parent, _ring(r * 0.40, r * 1.08), icing, W.at(d, x, r * 0.62))
			for k in 5:
				var a := k * TAU / 5.0
				W.add(parent, W.box(r * 0.22, r * 0.1, r * 0.1), Color.WHITE,
						W.at(d, x + cos(a) * r * 0.72, r * 1.02) + Vector3(0, 0, sin(a) * r * 0.72), Vector3.ONE, Vector3(0, a, 0))
		8:    # palang jalan
			for s in [-1.0, 1.0]:
				W.add(parent, W.box(r * 0.18, r * 1.3, r * 0.18), Color(0.55, 0.55, 0.62), W.at(d, x + s * r * 0.85, r * 0.65))
			for k in 6:
				_glow(parent, W.box(r * 0.36, r * 0.7, r * 0.16), Color(1.0, 0.80, 0.05) if k % 2 == 0 else Color(0.95, 0.15, 0.30),
						W.at(d, x + (k - 2.5) * r * 0.36, r * 1.15))
		_:    # meteor
			W.add(parent, W.ball(r, 7), Color(0.38, 0.28, 0.26), W.at(d, x, r * 0.55), Vector3(1.15, 0.95, 1.0))
			for s in [-1.0, 1.0]:
				_glow(parent, W.ball(r * 0.28, 6), Color(0.45, 1.0, 0.75), W.at(d, x + s * r * 0.5, r * 1.2), Vector3(1.4, 0.5, 1.0))


# ---------- hiasan khas jalur ----------

const ACCENT := [Color(0.35, 0.75, 1.0), Color(0.45, 0.85, 0.30), Color(1.0, 0.55, 0.20), Color(0.55, 0.65, 1.0),
		Color(1.0, 0.35, 0.10), Color(0.95, 0.75, 0.30), Color(1.0, 0.45, 0.62), Color(0.95, 0.35, 0.75),
		Color(0.10, 0.95, 1.0), Color(0.60, 0.45, 1.0)]
const POST := [Color(0.55, 0.36, 0.22), Color(0.42, 0.28, 0.16), Color(0.60, 0.42, 0.26), Color(0.35, 0.45, 0.70),
		Color(0.24, 0.14, 0.12), Color(0.70, 0.45, 0.22), Color(0.85, 0.20, 0.15), Color(0.98, 0.98, 0.98),
		Color(0.20, 0.20, 0.30), Color(0.40, 0.40, 0.52)]


static func _near_gap(d: float) -> bool:
	for g in Race.GAPS:
		if d > g - 40.0 and d < g + Race.GAP_LEN + 15.0:
			return true
	return false


static func _inst(parent: Node3D, mesh: Mesh, pos: Vector3, range_end: float) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.visibility_range_end = range_end
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)


## Jalur 2: gerbang berhias melintang jalan. Jalur 3: lampu di tepi dan terowongan gelang.
static func overhead(parent: Node3D, map: int, track: int, sampai: float) -> void:
	if track == 0:
		return
	var accent: Color = ACCENT[map]
	var post: Color = POST[map]
	if track == 1:
		var arch := ArrayMesh.new()
		for s in [-1.0, 1.0]:
			_part(arch, W.cone(0.7, 0.55, 14.0, 8), post, Vector3(s * 15.0, 7.0, 0))
			_part(arch, W.ball(0.9, 8), accent, Vector3(s * 15.0, 14.6, 0), Basis(), true)
		_part(arch, W.box(31.0, 1.0, 1.0), post, Vector3(0, 13.8, 0))
		for k in 11:
			var x := -12.5 + k * 2.5
			var shade := accent if k % 2 == 0 else Color(1.0, 0.95, 0.75)
			if map in [6, 8]:    # lampion bergantung
				_part(arch, W.ball(0.65, 8), shade, Vector3(x, 12.4, 0), Basis(), true)
			else:                # umbul-umbul segitiga
				_part(arch, W.cone(0.0, 0.85, 1.8, 3), shade, Vector3(x, 12.4, 0), Basis(), true)
		var d := 70.0
		while d < sampai:
			if not _near_gap(d):
				_inst(parent, arch, W.at(d, 0.0, -0.3), 330.0)
			d += 85.0
		return
	var lamp := ArrayMesh.new()
	_part(lamp, W.cone(0.2, 0.15, 4.2, 6), post, Vector3(0, 2.1, 0))
	_part(lamp, W.ball(0.6, 8), accent, Vector3(0, 4.5, 0), Basis(), true)
	var d := 30.0
	while d < sampai:
		if not Race.in_gap(d):
			for s in [-1.0, 1.0]:
				_inst(parent, lamp, W.at(d, s * 14.8, 0.2), 260.0)
		d += 28.0
	var hoop := ArrayMesh.new()
	_part(hoop, _ring(15.6, 17.0), accent, Vector3.ZERO, Basis(Vector3.RIGHT, PI / 2.0), true)
	var hoop2 := ArrayMesh.new()
	_part(hoop2, _ring(15.6, 17.0), post, Vector3.ZERO, Basis(Vector3.RIGHT, PI / 2.0))
	var at := 190.0
	while at < sampai - 80.0:
		for k in 12:
			var here := at + k * 6.0
			if not _near_gap(here):
				_inst(parent, hoop if k % 2 == 0 else hoop2, W.at(here, 0.0, -0.5), 320.0)
		at += 420.0
