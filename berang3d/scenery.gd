extends RefCounted
## Pemandangan pinggir lintasan dan bentuk rintangan untuk tiap peta.

const Race := preload("res://race.gd")
const W := preload("res://world3d.gd")
const Extra := preload("res://scenery2.gd")


static func glow(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3, scale := Vector3.ONE,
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


## Satu "pohon" khas peta, dipakai berulang kali.
static func _tree(map: int) -> ArrayMesh:
	if map >= 5:
		return Extra.tree(map)
	var out := ArrayMesh.new()
	match map:
		0:
			_part(out, W.cone(0.45, 0.35, 2.0, 7), Color(0.45, 0.30, 0.20), Vector3(0, 1.0, 0))
			_part(out, W.cone(2.4, 0.0, 3.2, 8), Color(0.15, 0.48, 0.36), Vector3(0, 3.2, 0))
			_part(out, W.cone(1.9, 0.0, 2.8, 8), Color(0.19, 0.56, 0.40), Vector3(0, 4.8, 0))
			_part(out, W.cone(1.3, 0.0, 2.4, 8), Color(0.93, 0.97, 1.0), Vector3(0, 6.3, 0))
		1:
			_part(out, W.cone(0.6, 0.4, 4.0, 7), Color(0.42, 0.26, 0.14), Vector3(0, 2.0, 0))
			_part(out, W.ball(2.4, 9), Color(0.14, 0.45, 0.18), Vector3(0, 5.0, 0))
			_part(out, W.ball(1.7, 8), Color(0.24, 0.60, 0.22), Vector3(1.2, 6.2, 0.3))
			_part(out, W.ball(1.5, 8), Color(0.34, 0.70, 0.24), Vector3(-1.1, 6.5, -0.2))
		2:
			_part(out, W.cone(0.45, 0.30, 6.0, 7), Color(0.55, 0.36, 0.20), Vector3(0, 3.0, 0))
			for k in 6:
				var turn := Basis(Vector3.UP, k * TAU / 6.0)
				_part(out, W.box(0.9, 0.12, 3.2), Color(0.18, 0.55, 0.30),
						Vector3(0, 5.8, 0) + turn * Vector3(0, 0, 1.4), turn * Basis(Vector3.RIGHT, 0.35))
			_part(out, W.ball(0.4, 8), Color(0.40, 0.24, 0.12), Vector3(0.3, 5.7, 0.2))
		3:
			_part(out, W.cone(1.1, 0.0, 6.5, 6), Color(0.45, 0.80, 1.0), Vector3(0, 3.0, 0))
			_part(out, W.cone(0.7, 0.0, 4.0, 6), Color(0.65, 0.55, 1.0), Vector3(1.1, 1.7, 0),
					Basis(Vector3.BACK, -0.45))
			_part(out, W.cone(0.6, 0.0, 3.4, 6), Color(0.60, 0.95, 1.0), Vector3(-1.0, 1.4, 0.3),
					Basis(Vector3.BACK, 0.5))
		_:
			_part(out, W.cone(1.8, 0.2, 4.5, 6), Color(0.16, 0.09, 0.09), Vector3(0, 2.0, 0))
			_part(out, W.cone(0.9, 0.0, 6.0, 5), Color(0.24, 0.13, 0.11), Vector3(1.3, 2.6, 0.4),
					Basis(Vector3.BACK, -0.2))
			_part(out, W.ball(0.45, 6), Color(1.0, 0.40, 0.02), Vector3(-1.2, 0.5, 0.6), Basis(), true)
	return out


static func build(parent: Node3D, map: int, sampai := Race.LENGTH) -> Array[Node3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + map
	var tree := _tree(map)
	# pohon dikelompokkan per 100 m supaya yang jauh tidak digambar
	var d0 := -20.0
	while d0 < sampai + 100.0:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tree
		mm.instance_count = 22 if map >= 3 else 34
		var center := W.at(d0 + 50.0, 0.0)
		for i in mm.instance_count:
			var side := 1.0 if i % 2 == 0 else -1.0
			var x := side * rng.randf_range(18.0, 44.0)
			var d := d0 + rng.randf() * 100.0
			if Race.in_gap(d):
				d += 30.0
			var k := rng.randf_range(0.7, 1.35)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k, k)),
					W.at(d, x, -0.3) - center))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.position = center
		n.visibility_range_end = 330.0
		parent.add_child(n)
		d0 += 100.0

	Extra.overhead(parent, map, Race.trek, sampai)
	_verge(parent, map, rng, sampai)
	var blades := _landmarks(parent, map, rng, sampai)
	_far(parent, map, rng, sampai)
	return blades


## Gundukan kecil di tepi lintasan.
static func _verge(parent: Node3D, map: int, rng: RandomNumberGenerator, sampai: float) -> void:
	for i in int(sampai / 6.0):
		var d := rng.randf() * sampai
		if Race.in_gap(d) or Race.in_gap(d + 4.0):
			continue
		var x := (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(15.5, 19.0)
		var k := rng.randf_range(0.6, 1.5)
		if map >= 5:
			Extra.verge(parent, map, rng, i, d, x, k)
			continue
		match map:
			0:
				if i % 3 == 0:
					W.add(parent, W.ball(k * 0.8, 8), Color(0.20, 0.55, 0.42), W.at(d, x, 0.4))
					W.add(parent, W.ball(k * 0.5, 8), Color(0.95, 0.97, 1.0), W.at(d, x, 0.4 + k * 0.55), Vector3(1.1, 0.5, 1.1))
				else:
					W.add(parent, W.ball(k * 1.4, 10), Color(0.86, 0.91, 0.99), W.at(d, x, -0.2), Vector3(1.4, 0.6, 1.6))
			1:
				W.add(parent, W.ball(k * 0.8, 8), Color(0.22, 0.56, 0.20), W.at(d, x, 0.2), Vector3(1.3, 0.8, 1.3))
				if i % 3 == 0:
					var flower: Color = [Color(1.0, 0.4, 0.5), Color(1.0, 0.85, 0.2), Color(0.7, 0.5, 1.0)][i % 9 / 3]
					W.add(parent, W.ball(0.25, 6), flower, W.at(d, x, k * 0.85))
			2:
				if i % 4 == 0:
					W.add(parent, W.cone(0.08, 0.08, 2.4), Color(0.9, 0.9, 0.9), W.at(d, x, 1.2))
					var shade: Color = [Color(0.95, 0.30, 0.30), Color(0.20, 0.65, 0.90)][i / 4 % 2]
					W.add(parent, W.cone(1.7, 0.0, 0.8, 10), shade, W.at(d, x, 2.7))
				else:
					W.add(parent, W.ball(k * 1.1, 8), Color(0.95, 0.80, 0.55), W.at(d, x, -0.3), Vector3(1.6, 0.55, 1.6))
			3:
				glow(parent, W.cone(k * 0.45, 0.0, k * 2.0, 5), Color(0.40, 0.85, 1.0), W.at(d, x, k * 0.8),
						Vector3.ONE, Vector3(0, 0, rng.randf_range(-0.4, 0.4)))
			_:
				W.add(parent, W.ball(k, 7), Color(0.22, 0.13, 0.12), W.at(d, x, 0.0), Vector3(1.3, 0.8, 1.3))
				if i % 4 == 0:
					glow(parent, W.ball(k * 0.7, 8), Color(1.0, 0.42, 0.02), W.at(d, x, 0.1), Vector3(2.0, 0.12, 2.4))


## Bangunan atau benda besar tiap 95 m.
static func _landmarks(parent: Node3D, map: int, rng: RandomNumberGenerator, sampai: float) -> Array[Node3D]:
	var blades: Array[Node3D] = []
	var d := 90.0
	var i := 0
	while d < sampai + 100.0:
		var side := 1.0 if i % 2 == 0 else -1.0
		if map >= 5:
			Extra.landmark(parent, map, rng, d, side, i)
		match mini(map, 5):
			5:
				pass
			0, 1:
				if i % 3 == 1:
					blades.append(_windmill(parent, W.at(d, side * 30.0, -0.5)))
				else:
					var roof := Color(0.96, 0.98, 1.0) if map == 0 else Color(0.75, 0.30, 0.18)
					_house(parent, W.at(d, side * 25.0, -0.4), -side * 0.5, roof)
					_house(parent, W.at(d + 12.0, side * 31.0, -0.4), -side * 0.2, roof)
			2:
				if i % 3 == 1:
					_lighthouse(parent, W.at(d, side * 30.0, -0.5))
				else:
					_house(parent, W.at(d, side * 26.0, -0.4), -side * 0.5, Color(0.85, 0.62, 0.25))
			3:
				for k in 5:
					var h := rng.randf_range(5.0, 12.0)
					glow(parent, W.cone(h * 0.16, 0.0, h, 6), Color(0.55, 0.50, 1.0) if k % 2 else Color(0.35, 0.85, 0.95),
							W.at(d + k * 1.5, side * (24.0 + k), h * 0.35), Vector3.ONE,
							Vector3(0, 0, rng.randf_range(-0.35, 0.35)))
				# stalaktit menggantung di kedua sisi
				for k in 8:
					var len_ := rng.randf_range(5.0, 11.0)
					var sx := (-1.0 if k % 2 == 0 else 1.0) * rng.randf_range(13.0, 30.0)
					W.add(parent, W.cone(0.0, len_ * 0.14, len_, 6), Color(0.62, 0.82, 1.0),
							W.at(d + k * 11.0, sx, 19.0 - len_ * 0.5))
			_:
				_volcano(parent, W.at(d, side * 34.0, -1.0), rng.randf_range(10.0, 17.0))
		d += 95.0
		i += 1
	return blades


## Latar di kejauhan.
static func _far(parent: Node3D, map: int, rng: RandomNumberGenerator, sampai: float) -> void:
	var d := 60.0
	while d < sampai + 320.0:
		for side in [-1.0, 1.0]:
			var h := rng.randf_range(40.0, 75.0)
			var base := Vector3(side * rng.randf_range(85.0, 130.0) + Race.bend(d), -d * W.SLOPE, -d)
			if map >= 5:
				Extra.far(parent, map, rng, d, side, h, base)
				continue
			match map:
				0:
					W.add(parent, W.cone(h * 0.75, 0.0, h, 7), Color(0.66, 0.62, 0.68), base + Vector3(0, h * 0.5 - 6.0, 0))
					W.add(parent, W.cone(h * 0.28, 0.0, h * 0.37, 7), Color(0.95, 0.97, 1.0), base + Vector3(0, h * 0.815 - 5.8, 0))
				1:
					W.add(parent, W.cone(h * 0.8, 0.0, h * 0.8, 9), Color(0.18, 0.42, 0.26), base + Vector3(0, h * 0.4 - 6.0, 0))
				2:
					glow(parent, W.box(150, 0.4, 86), Color(0.20, 0.42, 0.68), Vector3(side * 135.0 + Race.bend(d), -d * W.SLOPE - 3.0, -d))
					W.add(parent, W.ball(h * 0.22, 9), Color(0.30, 0.25, 0.40), base + Vector3(0, -2.0, 0), Vector3(1.5, 0.45, 1.0))
				3:
					W.add(parent, W.cone(h * 0.45, h * 0.2, h * 1.2, 7), Color(0.12, 0.17, 0.36),
							Vector3(side * rng.randf_range(58.0, 75.0) + Race.bend(d), base.y + h * 0.4, -d))
				_:
					W.add(parent, W.cone(h * 0.8, h * 0.12, h, 8), Color(0.18, 0.09, 0.09), base + Vector3(0, h * 0.5 - 6.0, 0))
					glow(parent, W.ball(h * 0.11, 8), Color(1.0, 0.45, 0.02), base + Vector3(0, h - 6.0, 0))
		d += 85.0


static func _house(parent: Node3D, pos: Vector3, turn: float, roof_color: Color) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = turn
	parent.add_child(h)
	W.add(h, W.box(6, 4, 5), Color(0.60, 0.38, 0.24), Vector3(0, 2, 0))
	var roof := PrismMesh.new()
	roof.size = Vector3(7.2, 2.8, 5.8)
	W.add(h, roof, roof_color, Vector3(0, 5.4, 0))
	W.add(h, W.box(0.8, 2.2, 0.8), Color(0.55, 0.30, 0.25), Vector3(1.8, 6, 0))
	for x in [-1.7, 1.7]:
		W.add(h, W.box(1.2, 1.2, 0.2), Color(1.0, 0.85, 0.4), Vector3(x, 2.3, 2.55))
	W.add(h, W.box(1.2, 2.2, 0.2), Color(0.35, 0.2, 0.12), Vector3(0, 1.1, 2.55))


static func _windmill(parent: Node3D, pos: Vector3) -> Node3D:
	var w := Node3D.new()
	w.position = pos
	parent.add_child(w)
	W.add(w, W.cone(3.4, 2.2, 13, 10), Color(0.95, 0.72, 0.50), Vector3(0, 6.5, 0))
	W.add(w, W.cone(2.8, 0.0, 3.6, 10), Color(0.80, 0.38, 0.22), Vector3(0, 14.8, 0))
	W.add(w, W.box(1.6, 2.8, 0.4), Color(0.25, 0.15, 0.12), Vector3(0, 1.4, 3.2))
	var hub := Node3D.new()
	hub.position = Vector3(0, 12, 3.2)
	w.add_child(hub)
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.z = k * PI / 2.0
		hub.add_child(arm)
		W.add(arm, W.box(0.25, 8.5, 0.25), Color(0.55, 0.33, 0.20), Vector3(0, 4.2, 0))
		W.add(arm, W.box(1.7, 6.0, 0.12), Color(0.88, 0.60, 0.40), Vector3(0.95, 5.2, 0))
	W.add(hub, W.ball(0.7), Color(0.55, 0.33, 0.20))
	return hub


static func _lighthouse(parent: Node3D, pos: Vector3) -> void:
	for k in 5:
		W.add(parent, W.cone(2.6 - k * 0.25, 2.35 - k * 0.25, 3.0, 10),
				Color(0.95, 0.95, 0.92) if k % 2 == 0 else Color(0.90, 0.28, 0.25), pos + Vector3(0, 1.5 + k * 3.0, 0))
	glow(parent, W.ball(1.2, 10), Color(1.0, 0.92, 0.45), pos + Vector3(0, 16.0, 0))
	W.add(parent, W.cone(1.9, 0.0, 1.8, 10), Color(0.45, 0.20, 0.22), pos + Vector3(0, 17.6, 0))


static func _volcano(parent: Node3D, pos: Vector3, h: float) -> void:
	W.add(parent, W.cone(h * 0.7, h * 0.22, h, 9), Color(0.20, 0.11, 0.10), pos + Vector3(0, h * 0.5, 0))
	glow(parent, W.ball(h * 0.21, 10), Color(1.0, 0.40, 0.02), pos + Vector3(0, h, 0), Vector3(1, 0.4, 1))
	for k in 3:
		glow(parent, W.ball(h * 0.06, 6), Color(1.0, 0.65, 0.10), pos + Vector3((k - 1) * h * 0.12, h * (1.25 + 0.12 * k), 0))


## Rintangan di lintasan. Mengembalikan bagian yang perlu dianimasikan (api), atau null.
static func obstacle(parent: Node3D, map: int, d: float, x: float, r: float, n: int) -> Node3D:
	if map >= 5:
		Extra.obstacle(parent, map, d, x, r, n)
		return null
	match map:
		1:    # batang kayu hanyut
			var side := Vector3(0, 0, PI / 2.0)
			W.add(parent, W.cone(r * 0.6, r * 0.6, r * 2.4, 10), Color(0.48, 0.30, 0.15), W.at(d, x, r * 0.5), Vector3.ONE, side)
			for s in [-1.0, 1.0]:
				W.add(parent, W.cone(r * 0.48, r * 0.48, 0.1, 10), Color(0.85, 0.66, 0.40),
						W.at(d, x, r * 0.5) + Vector3(s * r * 1.22, 0, 0), Vector3.ONE, side)
			W.add(parent, W.ball(r * 0.25, 6), Color(0.30, 0.62, 0.22), W.at(d, x, r * 1.15), Vector3(1.4, 0.7, 1))
		2:    # kepiting
			var shell := Color(0.92, 0.28, 0.20)
			W.add(parent, W.ball(r * 0.8, 10), shell, W.at(d, x, r * 0.55), Vector3(1.3, 0.75, 1.0))
			for s in [-1.0, 1.0]:
				W.add(parent, W.ball(r * 0.4, 8), shell.lightened(0.15), W.at(d, x + s * r * 1.1, r * 1.0))
				W.add(parent, W.ball(r * 0.18, 8), Color.WHITE, W.at(d, x + s * r * 0.35, r * 1.3))
				W.add(parent, W.ball(r * 0.09, 6), Color.BLACK, W.at(d, x + s * r * 0.35, r * 1.32) + Vector3(0, 0, r * 0.16))
				for k in 3:
					W.add(parent, W.box(r * 0.6, r * 0.14, r * 0.14), shell.darkened(0.2),
							W.at(d, x + s * r * 1.05, r * 0.25) + Vector3(0, 0, (k - 1) * r * 0.45), Vector3.ONE, Vector3(0, 0, -s * 0.5))
		3:    # paku es
			W.add(parent, W.cone(r * 0.65, 0.0, r * 2.6, 6), Color(0.70, 0.93, 1.0), W.at(d, x, r * 1.3))
			for s in [-1.0, 1.0]:
				W.add(parent, W.cone(r * 0.42, 0.0, r * 1.7, 6), Color(0.45, 0.75, 1.0), W.at(d, x + s * r * 0.65, r * 0.75),
						Vector3.ONE, Vector3(0, 0, -s * 0.4))
		4:
			if n % 2 == 0:    # batu panas
				W.add(parent, W.ball(r, 8), Color(0.24, 0.12, 0.10), W.at(d, x, r * 0.4), Vector3(1.15, 0.9, 1.0))
				for s in [-1.0, 1.0]:
					glow(parent, W.ball(r * 0.3, 6), Color(1.0, 0.45, 0.02), W.at(d, x + s * r * 0.45, r * 1.05), Vector3(1.6, 0.35, 0.8))
			else:             # semburan api
				glow(parent, W.ball(r, 8), Color(0.55, 0.10, 0.03), W.at(d, x, 0.1), Vector3(1.2, 0.2, 1.2))
				var fire := Node3D.new()
				fire.position = W.at(d, x, 0.2)
				parent.add_child(fire)
				glow(fire, W.cone(r * 0.8, 0.0, r * 2.8, 8), Color(1.0, 0.35, 0.02, 0.9), Vector3(0, r * 1.4, 0))
				glow(fire, W.cone(r * 0.45, 0.0, r * 2.0, 8), Color(1.0, 0.85, 0.15), Vector3(0, r * 1.1, r * 0.25))
				return fire
		_:    # batu bersalju
			W.add(parent, W.ball(r, 8), Color(0.42, 0.45, 0.54), W.at(d, x, r * 0.35), Vector3(1.15, 0.85, 1.0))
			W.add(parent, W.ball(r * 0.62, 8), Color(0.95, 0.97, 1.0), W.at(d, x, r * 0.95), Vector3(1.15, 0.45, 1.0))
	return null


## Cabang jalan: pulau dengan pohon khas peta dan tonggak peringatan di ujungnya.
static func forks(parent: Node3D, map: int) -> void:
	var tree := _tree(map)
	for f in Race.forks:
		W.island(parent, f[0], f[1])
		var d: float = f[0] + 16.0
		while d < f[1] - 12.0:
			var n := MeshInstance3D.new()
			n.mesh = tree
			n.position = W.at(d, 0.0, 1.3)
			n.scale = Vector3(0.55, 0.55, 0.55)
			n.visibility_range_end = 300.0
			parent.add_child(n)
			d += 11.0
		for k in 3:
			W.add(parent, W.cone(0.55 - k * 0.14, 0.41 - k * 0.14, 0.9, 8), Color(1.0, 0.82, 0.05) if k % 2 == 0 else Color(0.12, 0.10, 0.10),
					W.at(f[0] + 2.0, 0.0, 0.45 + k * 0.9))


## Benda kecil yang jauh tidak perlu digambar.
static func cull(node: Node) -> void:
	for c in node.get_children():
		if c is MeshInstance3D and c.mesh is PrimitiveMesh:
			var size: Vector3 = c.mesh.get_aabb().size * c.scale
			c.visibility_range_end = 620.0 if maxf(size.x, maxf(size.y, size.z)) > 12.0 else 300.0
		cull(c)
