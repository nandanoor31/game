extends RefCounted
## Pembuat bentuk 3D: salju, jurang, pemandangan, dan berang-berang.

const Race := preload("res://race.gd")
const SLOPE := 0.14

static var _mats := {}


static func mat(c: Color, unshaded := false) -> StandardMaterial3D:
	var key := "%s%s" % [c.to_html(), unshaded]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[key] = m
	return _mats[key]


static func surf(d: float, x: float) -> float:
	var bank := pow(maxf(0.0, absf(x) - 15.0), 2.0) * 0.09
	bank = minf(bank, 9.0 + sin(d * 0.07) * 2.0)
	var bump := sin(d * 0.09 + x * 0.31) * 0.12 * clampf((absf(x) - 6.0) / 8.0, 0.0, 1.0)
	return -d * SLOPE + bank + bump


static func at(d: float, x: float, up := 0.0) -> Vector3:
	return Vector3(x, surf(d, x) + up, -d)


static func add(parent: Node3D, mesh: Mesh, c: Color, pos := Vector3.ZERO,
		scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat(c)
	n.position = pos
	n.scale = scale
	n.rotation = rot
	parent.add_child(n)
	return n


static func ball(r := 0.5, seg := 16) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = seg / 2
	return m


static func cone(bottom: float, top: float, h: float, seg := 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


static func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for v in [a, b, c]:
		st.set_color(col)
		st.add_vertex(v)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_tri(st, a, b, c, col)
	_tri(st, a, c, d, col)


static func _finish(parent: Node3D, st: SurfaceTool) -> void:
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)


static func terrain(parent: Node3D) -> void:
	var d0 := -40.0
	while d0 < Race.LENGTH + 140.0:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var d := d0
		while d < d0 + 100.0:
			if not Race.in_gap(d + 1.0):
				var x := -60.0
				while x < 60.0:
					var shade := 0.5 + 0.5 * sin(x * 0.23 + d * 0.11) * sin(d * 0.037 - x * 0.09)
					var col := Color(0.60, 0.74, 0.93).lerp(Color(0.86, 0.91, 0.99), shade)
					if absf(x + 1.5) < 14.0:
						col = col.lerp(Color(0.42, 0.70, 0.95), 0.3 if int(floor(d / 6.0)) % 2 == 0 else 0.18)
					# urutan titik menghadap ke atas
					_quad(st, at(d, x), at(d + 2.0, x), at(d + 2.0, x + 3.0), at(d, x + 3.0), col)
					x += 3.0
			d += 2.0
		_finish(parent, st)
		d0 += 100.0


static func cliffs(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for g in Race.GAPS:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for edge in [g, g + Race.GAP_LEN]:
			var inward := 1.0 if edge == g else -1.0
			var x := -60.0
			while x < 60.0:
				var top_a := at(edge, x)
				var top_b := at(edge, x + 3.0)
				var mid_a := top_a + Vector3(0, -6.0 - rng.randf() * 3.0, -inward * rng.randf_range(0.5, 2.5))
				var mid_b := top_b + Vector3(0, -6.0 - rng.randf() * 3.0, -inward * rng.randf_range(0.5, 2.5))
				var low_a := Vector3(x, top_a.y - 24.0, -(edge + inward * 3.0))
				var low_b := Vector3(x + 3.0, top_b.y - 24.0, -(edge + inward * 3.0))
				var tone := rng.randf_range(-0.06, 0.06)
				var rock := Color(0.55 + tone, 0.45 + tone, 0.40 + tone)
				# bibir salju, lalu batu berlapis
				var lip_a := top_a + Vector3(0, -1.0, 0)
				var lip_b := top_b + Vector3(0, -1.0, 0)
				_quad(st, top_a, top_b, lip_b, lip_a, Color(0.93, 0.96, 1.0))
				_quad(st, lip_a, lip_b, mid_b, mid_a, rock)
				_quad(st, mid_a, mid_b, low_b, low_a, rock.darkened(0.25))
				x += 3.0
		_finish(parent, st)
		# sungai dan kabut di dasar jurang
		var mid: float = g + Race.GAP_LEN * 0.5
		var y: float = surf(mid, 0.0) - 21.0
		add(parent, box(120, 0.4, Race.GAP_LEN + 8.0), Color(0.16, 0.62, 0.85), Vector3(0, y, -mid))
		for i in 18:
			add(parent, box(rng.randf_range(2, 7), 0.1, 0.5), Color(0.85, 0.97, 1.0),
					Vector3(rng.randf_range(-40, 40), y + 0.3, -(mid + rng.randf_range(-10, 10))))
		for i in 3:
			var mist := add(parent, box(120, 0.05, Race.GAP_LEN - 2.0), Color(0.9, 0.96, 1.0, 0.16),
					Vector3(0, y + 4.0 + i * 3.0, -mid))
			mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _pine_mesh() -> ArrayMesh:
	var out := ArrayMesh.new()
	var parts := [
		[cone(0.45, 0.35, 2.0, 7), 1.0, Color(0.45, 0.30, 0.20)],
		[cone(2.4, 0.0, 3.2, 8), 3.2, Color(0.15, 0.48, 0.36)],
		[cone(1.9, 0.0, 2.8, 8), 4.8, Color(0.19, 0.56, 0.40)],
		[cone(1.3, 0.0, 2.4, 8), 6.3, Color(0.93, 0.97, 1.0)],
	]
	for p in parts:
		var st := SurfaceTool.new()
		st.append_from(p[0], 0, Transform3D(Basis(), Vector3(0, p[1], 0)))
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mat(p[2]))
	return out


static func scenery(parent: Node3D) -> Array[Node3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var pine := _pine_mesh()
	# pohon dikelompokkan per 100 m supaya yang jauh tidak digambar
	var d0 := -20.0
	while d0 < Race.LENGTH + 100.0:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pine
		mm.instance_count = 34
		for i in mm.instance_count:
			var side := 1.0 if i % 2 == 0 else -1.0
			var x := side * rng.randf_range(20.0, 46.0)
			var d := d0 + rng.randf() * 100.0
			if Race.in_gap(d):
				d += 30.0
			var k := rng.randf_range(0.7, 1.35)
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(k, k, k)), at(d, x, -0.3)))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.visibility_range_end = 280.0
		parent.add_child(n)
		d0 += 100.0

	for i in 260:
		var d2 := rng.randf() * Race.LENGTH
		if Race.in_gap(d2) or Race.in_gap(d2 + 4.0):
			continue
		var x2 := (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(16.5, 21.0)
		var k2 := rng.randf_range(0.6, 1.5)
		if i % 3 == 0:
			add(parent, ball(k2 * 0.8, 8), Color(0.20, 0.55, 0.42), at(d2, x2, 0.4))
			add(parent, ball(k2 * 0.5, 8), Color(0.95, 0.97, 1.0), at(d2, x2, 0.4 + k2 * 0.55), Vector3(1.1, 0.5, 1.1))
		else:
			add(parent, ball(k2 * 1.4, 10), Color(0.86, 0.91, 0.99), at(d2, x2, -0.2), Vector3(1.4, 0.6, 1.6))
	var blades: Array[Node3D] = []
	var d := 90.0
	var i := 0
	while d < Race.LENGTH + 100.0:
		var side := 1.0 if i % 2 == 0 else -1.0
		if i % 3 == 1:
			blades.append(_windmill(parent, at(d, side * 30.0, -0.5)))
		else:
			_house(parent, at(d, side * 25.0, -0.4), -side * 0.5)
			_house(parent, at(d + 12.0, side * 31.0, -0.4), -side * 0.2)
		d += 95.0
		i += 1

	# gunung di kejauhan
	d = 60.0
	while d < Race.LENGTH + 500.0:
		for side in [-1.0, 1.0]:
			var h := rng.randf_range(40.0, 75.0)
			var base := Vector3(side * rng.randf_range(85.0, 130.0), -d * SLOPE, -d)
			add(parent, cone(h * 0.75, 0.0, h, 7), Color(0.66, 0.62, 0.68), base + Vector3(0, h * 0.5 - 6.0, 0))
			add(parent, cone(h * 0.28, 0.0, h * 0.37, 7), Color(0.95, 0.97, 1.0), base + Vector3(0, h * 0.815 - 5.8, 0))
		d += 85.0
	return blades


static func _house(parent: Node3D, pos: Vector3, turn: float) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = turn
	parent.add_child(h)
	add(h, box(6, 4, 5), Color(0.60, 0.38, 0.24), Vector3(0, 2, 0))
	var roof := PrismMesh.new()
	roof.size = Vector3(7.2, 2.8, 5.8)
	add(h, roof, Color(0.96, 0.98, 1.0), Vector3(0, 5.4, 0))
	add(h, box(0.8, 2.2, 0.8), Color(0.55, 0.30, 0.25), Vector3(1.8, 6, 0))
	for x in [-1.7, 1.7]:
		add(h, box(1.2, 1.2, 0.2), Color(1.0, 0.85, 0.4), Vector3(x, 2.3, 2.55))
	add(h, box(1.2, 2.2, 0.2), Color(0.35, 0.2, 0.12), Vector3(0, 1.1, 2.55))


static func _windmill(parent: Node3D, pos: Vector3) -> Node3D:
	var w := Node3D.new()
	w.position = pos
	parent.add_child(w)
	add(w, cone(3.4, 2.2, 13, 10), Color(0.95, 0.72, 0.50), Vector3(0, 6.5, 0))
	add(w, cone(2.8, 0.0, 3.6, 10), Color(0.80, 0.38, 0.22), Vector3(0, 14.8, 0))
	add(w, box(1.6, 2.8, 0.4), Color(0.25, 0.15, 0.12), Vector3(0, 1.4, 3.2))
	var hub := Node3D.new()
	hub.position = Vector3(0, 12, 3.2)
	w.add_child(hub)
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.z = k * PI / 2.0
		hub.add_child(arm)
		add(arm, box(0.25, 8.5, 0.25), Color(0.55, 0.33, 0.20), Vector3(0, 4.2, 0))
		add(arm, box(1.7, 6.0, 0.12), Color(0.88, 0.60, 0.40), Vector3(0.95, 5.2, 0))
	add(hub, ball(0.7), Color(0.55, 0.33, 0.20))
	return hub


static func boost_arrow(parent: Node3D, d: float, x: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yellow := Color(1.0, 0.80, 0.05)
	for n in 3:
		var a := d + n * 2.0 - 2.0
		var tip := at(a + 2.0, x, 0.18)
		var mid := at(a + 0.8, x, 0.18)
		for side in [-2.2, 2.2]:
			_quad(st, at(a, x + side, 0.18), tip, mid, at(a - 1.1, x + side, 0.18), yellow)
	_finish(parent, st)


static func ramp(parent: Node3D, d: float, x: float, half: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var end: float = d + Race.RAMP_LEN
	var w := minf(half, 15.0)
	var a := at(d, x - w, 0.05)
	var b := at(d, x + w, 0.05)
	var c := at(end, x + w, Race.RAMP_H)
	var e := at(end, x - w, Race.RAMP_H)
	_quad(st, a, b, c, e, Color(1.0, 0.72, 0.12))
	_quad(st, e, c, at(end, x + w), at(end, x - w), Color(0.72, 0.42, 0.06))
	_tri(st, a, e, at(end, x - w), Color(0.82, 0.50, 0.08))
	_tri(st, b, at(end, x + w), c, Color(0.82, 0.50, 0.08))
	for n in [0.3, 0.6]:
		var z: float = d + Race.RAMP_LEN * n
		var lift: float = Race.RAMP_H * n + 0.12
		var step := 1.4
		var up: float = Race.RAMP_H * step / Race.RAMP_LEN
		for side in [-w * 0.6, w * 0.6]:
			_quad(st, at(z, x + side, lift), at(z + step, x, lift + up),
					at(z + step + 0.7, x, lift + up * 1.5), at(z + 0.7, x + side, lift + up * 0.5),
					Color(0.55, 0.30, 0.02))
	_finish(parent, st)


static func rock(parent: Node3D, d: float, x: float, r: float) -> void:
	add(parent, ball(r, 8), Color(0.42, 0.45, 0.54), at(d, x, r * 0.35), Vector3(1.15, 0.85, 1.0))
	add(parent, ball(r * 0.62, 8), Color(0.95, 0.97, 1.0), at(d, x, r * 0.95), Vector3(1.15, 0.45, 1.0))


static func drop(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	add(n, ball(0.45, 10), Color(0.10, 0.55, 1.0))
	add(n, cone(0.42, 0.0, 0.7, 10), Color(0.10, 0.55, 1.0), Vector3(0, 0.55, 0))
	add(n, ball(0.13, 8), Color(1, 1, 1), Vector3(-0.18, 0.12, 0.36))
	for c in n.get_children():
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func otter(parent: Node3D, fur: Color, sled: Color) -> Dictionary:
	var root := Node3D.new()
	parent.add_child(root)
	var spin := Node3D.new()      # untuk salto
	spin.position.y = 0.8
	root.add_child(spin)
	var body := Node3D.new()
	body.position.y = -0.8
	spin.add_child(body)
	var dark := fur.darkened(0.35)
	var belly := Color(0.93, 0.80, 0.62)
	var tube := TorusMesh.new()
	tube.inner_radius = 0.55
	tube.outer_radius = 1.15
	tube.rings = 24
	tube.ring_segments = 10
	add(body, tube, sled, Vector3(0, 0.32, 0))
	add(body, ball(0.62), fur, Vector3(0, 0.95, 0), Vector3(1.0, 1.15, 0.95))
	add(body, ball(0.5), fur, Vector3(0, 1.85, -0.15))
	add(body, ball(0.3), belly, Vector3(0, 1.72, -0.52))
	add(body, ball(0.09, 8), Color(0.1, 0.07, 0.06), Vector3(0, 1.8, -0.8))
	for s in [-1.0, 1.0]:
		add(body, ball(0.13, 10), Color.WHITE, Vector3(s * 0.19, 1.98, -0.56))
		add(body, ball(0.08, 8), Color(0.08, 0.05, 0.05), Vector3(s * 0.19, 1.98, -0.66))
		add(body, ball(0.16, 10), dark, Vector3(s * 0.34, 2.28, -0.1))
		add(body, ball(0.08, 8), belly, Vector3(s * 0.34, 2.28, 0.03))
		add(body, ball(0.2, 10), dark, Vector3(s * 0.6, 1.0, -0.15), Vector3(1, 1.8, 1))
		add(body, ball(0.22, 10), dark, Vector3(s * 0.42, 0.6, -0.75), Vector3(1, 0.6, 1.5))
	add(body, ball(0.3, 10), dark, Vector3(0, 0.62, 0.95), Vector3(0.9, 0.45, 2.3), Vector3(0.25, 0, 0))
	var scarf := TorusMesh.new()
	scarf.inner_radius = 0.3
	scarf.outer_radius = 0.55
	add(body, scarf, sled.lightened(0.15), Vector3(0, 1.48, -0.08))
	var bubble := add(body, ball(1.0), Color(0.4, 0.85, 1.0, 0.38), Vector3(0, 1.15, 0.75))
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.visible = false
	return {"root": root, "spin": spin, "bubble": bubble}
