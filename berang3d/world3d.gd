extends RefCounted
## Pembuat bentuk 3D: salju, jurang, pemandangan, dan berang-berang.

const Race := preload("res://race.gd")
const Maps := preload("res://maps.gd")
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
	var bank := pow(maxf(0.0, absf(x) - 13.5), 2.0) * 0.09
	bank = minf(bank, 9.0 + sin(d * 0.07) * 2.0)
	var bump := sin(d * 0.09 + x * 0.31) * 0.12 * clampf((absf(x) - 6.0) / 8.0, 0.0, 1.0)
	return -d * SLOPE + bank + bump


static func at(d: float, x: float, up := 0.0) -> Vector3:
	return Vector3(x + Race.bend(d), surf(d, x) + up, -d)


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


## Tanah dibuat dari kisi titik yang dihitung sekali saja, supaya ganti peta tidak macet.
## sampai < 0 berarti seluruh lintasan; layar menu cukup bagian depannya.
static func terrain(parent: Node3D, sampai := -1.0) -> void:
	var th: Dictionary = Maps.theme(Race.map_no, Race.trek)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ujung := Race.LENGTH + 140.0 if sampai < 0.0 else sampai
	const KOLOM := 41          # titik dari x = -60 sampai 60, tiap 3 m
	const BARIS := 51          # tiap 2 m sepanjang 100 m
	var d0 := -40.0
	while d0 < ujung:
		var titik := PackedVector3Array()
		titik.resize(KOLOM * BARIS)
		for b in BARIS:
			var d := d0 + b * 2.0
			var geser := Race.bend(d)
			for k in KOLOM:
				var x := -60.0 + k * 3.0
				titik[b * KOLOM + k] = Vector3(x + geser, surf(d, x), -d)
		var arah := PackedVector3Array()
		arah.resize(KOLOM * BARIS)
		for b in BARIS:
			for k in KOLOM:
				var kiri := titik[b * KOLOM + maxi(k - 1, 0)]
				var kanan := titik[b * KOLOM + mini(k + 1, KOLOM - 1)]
				var dekat := titik[maxi(b - 1, 0) * KOLOM + k]
				var jauh := titik[mini(b + 1, BARIS - 1) * KOLOM + k]
				arah[b * KOLOM + k] = (kanan - kiri).cross(jauh - dekat).normalized()
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var isi := (BARIS - 1) * (KOLOM - 1) * 6
		v.resize(isi)
		n.resize(isi)
		c.resize(isi)
		var at_ := 0
		for b in BARIS - 1:
			var d := d0 + b * 2.0
			if Race.in_gap(d + 1.0):
				continue
			var belang := int(floor(d / 6.0)) % 2 == 0
			var jalur := (0.55 if belang else 0.38) if Race.map_no > 0 else (0.3 if belang else 0.18)
			for k in KOLOM - 1:
				var x := -60.0 + k * 3.0
				var shade := 0.5 + 0.5 * sin(x * 0.23 + d * 0.11) * sin(d * 0.037 - x * 0.09)
				var col: Color = th["ground_a"].lerp(th["ground_b"], shade)
				if absf(x + 1.5) < 13.0:
					col = col.lerp(th["lane"], jalur)
				var i := b * KOLOM + k
				for j in [i, i + KOLOM, i + KOLOM + 1, i, i + KOLOM + 1, i + 1]:
					v[at_] = titik[j]
					n[at_] = arah[j]
					c[at_] = col
					at_ += 1
		d0 += 100.0
		if at_ == 0:
			continue
		v.resize(at_)
		n.resize(at_)
		c.resize(at_)
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = v
		data[Mesh.ARRAY_NORMAL] = n
		data[Mesh.ARRAY_COLOR] = c
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = m
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

static func cliffs(parent: Node3D, sampai := 1.0e9) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var th: Dictionary = Maps.theme(Race.map_no, Race.trek)
	for g in Race.GAPS:
		if g > sampai:
			continue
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
				var low_a := Vector3(x + Race.bend(edge), top_a.y - 24.0, -(edge + inward * 3.0))
				var low_b := Vector3(x + 3.0 + Race.bend(edge), top_b.y - 24.0, -(edge + inward * 3.0))
				var tone := rng.randf_range(-0.06, 0.06)
				var base: Color = th["cliff"]
				var rock := Color(base.r + tone, base.g + tone, base.b + tone)
				# bibir salju, lalu batu berlapis
				var lip_a := top_a + Vector3(0, -1.0, 0)
				var lip_b := top_b + Vector3(0, -1.0, 0)
				_quad(st, top_a, top_b, lip_b, lip_a, th["lip"])
				_quad(st, lip_a, lip_b, mid_b, mid_a, rock)
				_quad(st, mid_a, mid_b, low_b, low_a, rock.darkened(0.25))
				x += 3.0
		_finish(parent, st)
		# sungai dan kabut di dasar jurang
		var mid: float = g + Race.GAP_LEN * 0.5
		var y: float = surf(mid, 0.0) - 21.0
		var water := add(parent, box(120, 0.4, Race.GAP_LEN + 8.0), th["water"], Vector3(Race.bend(mid), y, -mid))
		water.material_override = mat(th["water"], th["glow"])
		for i in 18:
			add(parent, box(rng.randf_range(2, 7), 0.1, 0.5), Color(th["water"]).lightened(0.6),
					Vector3(rng.randf_range(-40, 40) + Race.bend(mid), y + 0.3, -(mid + rng.randf_range(-10, 10))))
		# satu lapis kabut saja: lapisan bertumpuk membuat HP tersendat saat melayang di atas jurang
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(120, Race.GAP_LEN - 2.0)
		var mist := add(parent, sheet, Color(th["fog"], 0.3), Vector3(Race.bend(mid), y + 7.0, -mid))
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Pulau pemisah dua cabang jalan.
static func island(parent: Node3D, d0: float, d1: float) -> void:
	var th: Dictionary = Maps.theme(Race.map_no, Race.trek)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var d := d0
	while d < d1:
		var e := minf(d + 2.0, d1)
		var a := Race.island(d + 0.01)
		var b := Race.island(e - 0.01)
		for s in [-1.0, 1.0]:
			_quad(st, at(d, s * a), at(e, s * b), at(e, s * b * 0.8, 1.6), at(d, s * a * 0.8, 1.6), th["cliff"])
		_quad(st, at(d, -a * 0.8, 1.6), at(e, -b * 0.8, 1.6), at(e, b * 0.8, 1.6), at(d, a * 0.8, 1.6), th["lip"])
		d = e
	_finish(parent, st)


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


static func ramp(parent: Node3D, d: float, x: float, half: float, size := 1) -> void:
	var length: float = Race.RAMP_LENS[size]
	var high: float = Race.RAMP_HS[size]
	# makin tinggi makin merah, raksasa ungu
	var face: Color = [Color(1.0, 0.86, 0.25), Color(1.0, 0.72, 0.12), Color(1.0, 0.36, 0.18), Color(0.70, 0.30, 0.95)][size]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var end: float = d + length
	var w := minf(half, 15.0)
	var a := at(d, x - w, 0.05)
	var b := at(d, x + w, 0.05)
	var c := at(end, x + w, high)
	var e := at(end, x - w, high)
	_quad(st, a, b, c, e, face)
	_quad(st, e, c, at(end, x + w), at(end, x - w), face.darkened(0.35))
	_tri(st, a, e, at(end, x - w), face.darkened(0.2))
	_tri(st, b, at(end, x + w), c, face.darkened(0.2))
	for n in ([0.3, 0.6] if size < 2 else [0.2, 0.4, 0.6, 0.8]):
		var z: float = d + length * n
		var lift: float = high * n + 0.12
		var step := 1.4
		var up: float = high * step / length
		for side in [-w * 0.6, w * 0.6]:
			_quad(st, at(z, x + side, lift), at(z + step, x, lift + up),
					at(z + step + 0.7, x, lift + up * 1.5), at(z + 0.7, x + side, lift + up * 0.5),
					face.darkened(0.55))
	_finish(parent, st)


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


static func _node(parent: Node3D, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## Berang-berang dengan sendi: badan, leher, tangan, kaki, ekor, semua terpisah.
## Semua bagian di dalam "fig" dan "face" memakai koordinat badan biasa.
static func otter(parent: Node3D, fur: Color, sled: Color) -> Dictionary:
	var root := _node(parent)
	var spin := _node(root, Vector3(0, 0.8, 0))      # untuk salto
	var body := _node(spin, Vector3(0, -0.8, 0))
	var dark := fur.darkened(0.35)
	var belly := Color(0.93, 0.80, 0.62)
	var hip := _node(body, Vector3(0, 0.95, 0))
	var fig := _node(hip, Vector3(0, -0.95, 0))
	add(fig, ball(0.62), fur, Vector3(0, 0.95, 0), Vector3(1.0, 1.15, 0.95))
	add(fig, ball(0.45), belly, Vector3(0, 0.92, -0.24), Vector3(0.95, 1.2, 0.85))
	var neck := _node(fig, Vector3(0, 1.55, -0.1))
	var face := _node(neck, Vector3(0, -1.55, 0.1))
	add(face, ball(0.5), fur, Vector3(0, 1.85, -0.15))
	add(face, ball(0.3), belly, Vector3(0, 1.72, -0.52))
	add(face, ball(0.09, 8), Color(0.1, 0.07, 0.06), Vector3(0, 1.8, -0.8))
	var arms: Array = []
	var legs: Array = []
	for s in [-1.0, 1.0]:
		add(face, ball(0.13, 10), Color.WHITE, Vector3(s * 0.19, 1.98, -0.56))
		add(face, ball(0.08, 8), Color(0.08, 0.05, 0.05), Vector3(s * 0.19, 1.98, -0.66))
		add(face, ball(0.16, 10), dark, Vector3(s * 0.34, 2.28, -0.1))
		add(face, ball(0.08, 8), belly, Vector3(s * 0.34, 2.28, 0.03))
		var arm := _node(fig, Vector3(s * 0.54, 1.3, -0.05))
		add(arm, ball(0.2, 10), dark, Vector3(s * 0.08, -0.32, -0.04), Vector3(1, 1.9, 1))
		arms.append(arm)
		var leg := _node(fig, Vector3(s * 0.3, 0.55, 0.0))
		add(leg, ball(0.21, 10), dark, Vector3(0, -0.38, 0), Vector3(1, 2.0, 1))
		add(leg, ball(0.22, 10), dark, Vector3(0, -0.82, -0.14), Vector3(1.05, 0.6, 1.5))
		legs.append(leg)
	var tail := _node(fig, Vector3(0, 0.6, 0.35))
	add(tail, ball(0.3, 10), dark, Vector3(0, 0.0, 0.6), Vector3(0.9, 0.45, 2.3), Vector3(0.2, 0, 0))
	var scarf := TorusMesh.new()
	scarf.inner_radius = 0.3
	scarf.outer_radius = 0.55
	add(fig, scarf, sled.lightened(0.15), Vector3(0, 1.48, -0.08))
	var bubble := add(body, ball(1.0), Color(0.4, 0.85, 1.0, 0.38), Vector3(0, 1.15, 0.75))
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.visible = false
	var o := {"root": root, "spin": spin, "bubble": bubble, "face": face, "fig": fig,
			"hip": hip, "neck": neck, "arms": arms, "legs": legs, "tail": tail, "lie": 0.0, "step": 0.0}
	pose(o, 0, 0.0, 1.0)
	return o


## Gaya: 0 berdiri, 1 jalan, 2 lari, 3 meluncur pakai perut.
static func pose(o: Dictionary, gait: int, speed: float, dt: float) -> void:
	var lie: float = lerpf(o["lie"], 1.0 if gait == 3 else 0.0, minf(1.0, dt * 9.0))
	o["lie"] = lie
	var swing: float = [0.0, 0.65, 1.05, 0.0][gait]
	if gait == 1 or gait == 2:
		o["step"] += dt * clampf(speed * (0.75 if gait == 1 else 0.6), 6.0, 17.0)
	var w: float = sin(o["step"]) * swing * (1.0 - lie)
	var lean: float = [0.0, -0.12, -0.38, 0.0][gait]
	var bob: float = absf(cos(o["step"])) * swing * 0.12
	var hip: Node3D = o["hip"]
	hip.position = Vector3(0, lerpf(1.42 + bob, 0.66, lie), 0)
	hip.rotation.x = lerpf(lean, -PI / 2.0, lie)
	o["neck"].rotation.x = lerpf(-lean * 0.7, PI * 0.47, lie)
	o["tail"].rotation.x = lerpf(0.0, PI * 0.45, lie)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		o["legs"][i].rotation.x = w * side
		o["arms"][i].rotation.x = lerpf(-w * side * 0.9, PI * 0.93, lie)
		o["arms"][i].rotation.z = (i * 2 - 1) * lerpf(0.35, 0.05, lie)

const FUR := {"bulu_salju": Color(0.93, 0.94, 0.97), "bulu_malam": Color(0.17, 0.17, 0.27),
		"bulu_stroberi": Color(0.95, 0.55, 0.68), "bulu_emas": Color(0.98, 0.76, 0.15),
		"bulu_hijau": Color(0.36, 0.62, 0.30), "bulu_biru": Color(0.22, 0.55, 0.85),
		"bulu_ungu": Color(0.52, 0.32, 0.70), "bulu_merah": Color(0.85, 0.20, 0.18)}


## Pasang topi atau gaya yang dibeli di toko.
static func dress(o: Dictionary, hat: String) -> void:
	var body: Node3D = o["face"]
	match hat:
		"topi_pesta":
			add(body, cone(0.28, 0.0, 0.65), Color(0.95, 0.35, 0.65), Vector3(0, 2.62, -0.15))
			add(body, ball(0.1, 8), Color(1.0, 0.9, 0.2), Vector3(0, 2.98, -0.15))
		"topi_jerami":
			add(body, cone(0.72, 0.72, 0.08, 16), Color(0.93, 0.78, 0.38), Vector3(0, 2.32, -0.15))
			add(body, cone(0.38, 0.33, 0.32, 14), Color(0.93, 0.78, 0.38), Vector3(0, 2.5, -0.15))
			add(body, cone(0.39, 0.38, 0.09, 14), Color(0.85, 0.25, 0.22), Vector3(0, 2.4, -0.15))
		"topi_santa":
			add(body, cone(0.42, 0.0, 0.8), Color(0.87, 0.14, 0.16), Vector3(0, 2.68, -0.02), Vector3.ONE, Vector3(0.4, 0, 0))
			add(body, cone(0.47, 0.45, 0.16), Color.WHITE, Vector3(0, 2.33, -0.15))
			add(body, ball(0.13, 8), Color.WHITE, Vector3(0, 3.03, 0.15))
		"mahkota":
			var gold := Color(1.0, 0.80, 0.10)
			add(body, cone(0.34, 0.38, 0.22, 12), gold, Vector3(0, 2.4, -0.15))
			for i in 6:
				var a := i * TAU / 6.0
				add(body, cone(0.1, 0.0, 0.28, 6), gold, Vector3(cos(a) * 0.33, 2.64, -0.15 + sin(a) * 0.33))
			add(body, ball(0.08, 8), Color(0.9, 0.15, 0.25), Vector3(0, 2.42, 0.24))
		"topi_koki":
			add(body, cone(0.32, 0.32, 0.34, 14), Color.WHITE, Vector3(0, 2.46, -0.15))
			add(body, ball(0.42, 12), Color.WHITE, Vector3(0, 2.76, -0.15), Vector3(1, 0.7, 1))
		"topi_penyihir":
			var purple := Color(0.36, 0.18, 0.55)
			add(body, cone(0.72, 0.72, 0.07, 16), purple, Vector3(0, 2.32, -0.15))
			add(body, cone(0.42, 0.0, 1.05, 12), purple, Vector3(0, 2.86, -0.1), Vector3.ONE, Vector3(0.18, 0, 0))
			add(body, ball(0.1, 8), Color(1.0, 0.85, 0.2), Vector3(0, 2.58, -0.5))
		"helm":
			add(body, ball(0.55, 14), Color(0.90, 0.18, 0.15), Vector3(0, 2.2, -0.1), Vector3(1, 0.68, 1))
			add(body, box(0.14, 0.08, 0.8), Color.WHITE, Vector3(0, 2.57, -0.1))
		"topi_bajak":
			var black := Color(0.09, 0.08, 0.10)
			add(body, cone(0.66, 0.42, 0.18, 14), black, Vector3(0, 2.36, -0.15))
			add(body, cone(0.42, 0.28, 0.28, 14), black, Vector3(0, 2.55, -0.15))
			add(body, ball(0.11, 8), Color.WHITE, Vector3(0, 2.52, -0.52))
		"kacamata":
			var frame := Color(0.04, 0.04, 0.06)
			for s in [-1.0, 1.0]:
				add(body, box(0.27, 0.18, 0.06), frame, Vector3(s * 0.2, 1.99, -0.76))
				add(body, box(0.05, 0.05, 0.6), frame, Vector3(s * 0.4, 2.02, -0.45))
			add(body, box(0.15, 0.05, 0.05), frame, Vector3(0, 2.02, -0.77))
		"pita":
			var red := Color(0.95, 0.20, 0.35)
			for s in [-1.0, 1.0]:
				add(body, cone(0.19, 0.03, 0.3, 10), red, Vector3(0.3 + s * 0.17, 2.36, -0.25), Vector3.ONE, Vector3(0, 0, s * PI / 2.0))
			add(body, ball(0.09, 8), red.darkened(0.25), Vector3(0.3, 2.36, -0.25))
		"headphone":
			var band := TorusMesh.new()
			band.inner_radius = 0.51
			band.outer_radius = 0.59
			add(body, band, Color(0.12, 0.12, 0.14), Vector3(0, 1.88, -0.12), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
			for s in [-1.0, 1.0]:
				add(body, ball(0.22, 10), Color(0.95, 0.30, 0.25), Vector3(s * 0.54, 1.88, -0.12), Vector3(0.65, 1, 1))
		"ransel":
			var fig: Node3D = o["fig"]
			var canvas := Color(0.62, 0.36, 0.16)
			add(fig, box(0.66, 0.72, 0.34), canvas, Vector3(0, 1.05, 0.68))
			add(fig, box(0.70, 0.24, 0.38), canvas.darkened(0.3), Vector3(0, 1.38, 0.69))
			add(fig, box(0.36, 0.26, 0.10), Color(0.95, 0.75, 0.25), Vector3(0, 0.90, 0.89))
		"jubah":
			var cloth := Color(0.86, 0.10, 0.16)
			var back: Node3D = o["fig"]
			add(back, box(0.66, 0.55, 0.07), cloth, Vector3(0, 1.2, 0.62), Vector3.ONE, Vector3(-0.12, 0, 0))
			add(back, box(1.05, 0.72, 0.07), cloth, Vector3(0, 0.62, 0.76), Vector3.ONE, Vector3(-0.28, 0, 0))

