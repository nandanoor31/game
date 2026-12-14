extends Control
## Gambar datar buatan kode: logo berang-berang, hati, tetesan, koin.

var kind := "logo"
var splash_seed := 0


static func make(what: String, side: float) -> Control:
	var c = load("res://art.gd").new()
	c.kind = what
	c.custom_minimum_size = Vector2(side, side)
	c.size = Vector2(side, side)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _circle(p: Vector2, r: float, c: Color, sx := 1.0, sy := 1.0) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(p + Vector2(cos(a) * r * sx, sin(a) * r * sy))
	draw_colored_polygon(pts, c)


## Satu gumpalan tinta bertepi bergelombang, dengan percikan membulat dan lelehan.
func _blob(rng: RandomNumberGenerator, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	var k1 := rng.randi_range(3, 4)
	var k2 := rng.randi_range(6, 9)
	for i in 64:
		var a := TAU * i / 64.0
		var far := 1.0 + 0.14 * sin(a * k1 + p1) + 0.09 * sin(a * k2 + p2)
		pts.append(c + Vector2.from_angle(a) * r * far)
	draw_colored_polygon(pts, col)
	# juluran: makin keluar makin kecil, ujungnya bulat
	for i in rng.randi_range(3, 6):
		var away := Vector2.from_angle(rng.randf() * TAU)
		var reach := r * rng.randf_range(1.25, 1.9)
		var w := r * rng.randf_range(0.12, 0.22)
		draw_line(c + away * r * 0.6, c + away * reach, col, w, true)
		_circle(c + away * reach, w * rng.randf_range(0.7, 1.2), col)
	for i in rng.randi_range(3, 8):    # titik-titik di sekitarnya
		var away := Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(1.5, 2.8)
		_circle(c + away, r * rng.randf_range(0.06, 0.2), col)
	if rng.randf() < 0.45:    # lelehan ke bawah
		var w := r * rng.randf_range(0.18, 0.32)
		var long := r * rng.randf_range(1.2, 3.0)
		var at := c + Vector2(rng.randf_range(-0.4, 0.4) * r, 0.0)
		draw_rect(Rect2(at - Vector2(w * 0.5, 0.0), Vector2(w, long)), col)
		_circle(at + Vector2(0, long), w * 0.75, col)

func _ink() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = splash_seed
	# layar dibagi kotak supaya cipratan menyebar, lalu posisinya digeser acak
	var cols := 4
	var rows := 6
	for y in rows:
		for x in cols:
			if rng.randf() < 0.07:
				continue
			var c := Vector2((x + rng.randf()) / cols * size.x, (y + rng.randf()) / rows * size.y)
			var r := size.x * rng.randf_range(0.09, 0.19)
			var shade := rng.randf_range(0.0, 0.06)
			_blob(rng, c, r, Color(0.05 + shade, 0.03, 0.12 + shade, rng.randf_range(0.95, 1.0)))


func _draw() -> void:
	var s := minf(size.x, size.y)
	var m := size * 0.5
	match kind:
		"heart":
			var red := Color(1.0, 0.28, 0.38)
			_circle(m + Vector2(-s * 0.2, -s * 0.12), s * 0.26, red)
			_circle(m + Vector2(s * 0.2, -s * 0.12), s * 0.26, red)
			draw_colored_polygon(PackedVector2Array([m + Vector2(-s * 0.44, 0),
					m + Vector2(s * 0.44, 0), m + Vector2(0, s * 0.44)]), red)
		"drop":
			var blue := Color(0.1, 0.6, 1.0)
			_circle(m + Vector2(0, s * 0.13), s * 0.3, blue)
			draw_colored_polygon(PackedVector2Array([m + Vector2(-s * 0.27, 0),
					m + Vector2(0, -s * 0.46), m + Vector2(s * 0.27, 0)]), blue)
			_circle(m + Vector2(-s * 0.1, s * 0.1), s * 0.07, Color.WHITE)
		"coin":
			_circle(m, s * 0.46, Color(0.86, 0.55, 0.02))
			_circle(m, s * 0.38, Color(1.0, 0.80, 0.12))
			_circle(m, s * 0.22, Color(1.0, 0.90, 0.45))
		"ink":
			_ink()
		"w1":
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -s * 0.48), m + Vector2(s * 0.17, -s * 0.2),
					m + Vector2(-s * 0.17, -s * 0.2)]), Color.WHITE)
			draw_rect(Rect2(m + Vector2(-s * 0.17, -s * 0.2), Vector2(s * 0.34, s * 0.45)), Color(0.95, 0.25, 0.25))
			for side in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([m + Vector2(side * s * 0.17, s * 0.05),
						m + Vector2(side * s * 0.34, s * 0.3), m + Vector2(side * s * 0.17, s * 0.25)]), Color.WHITE)
			_circle(m + Vector2(0, s * 0.35), s * 0.11, Color(1.0, 0.65, 0.05), 1.0, 1.4)
		"w2":
			_circle(m, s * 0.38, Color(0.5, 0.52, 0.6), 1.1, 0.95)
			_circle(m + Vector2(-s * 0.12, -s * 0.12), s * 0.12, Color(0.72, 0.74, 0.82))
		"w3":
			draw_arc(m + Vector2(0, -s * 0.18), s * 0.4, 0.35, PI - 0.35, 24, Color(1.0, 0.86, 0.1), s * 0.2, true)
		"w4":
			_circle(m + Vector2(0, s * 0.14), s * 0.44, Color(0.5, 0.31, 0.16), 1.0, 0.55)
			_circle(m + Vector2(-s * 0.1, -s * 0.05), s * 0.18, Color(0.62, 0.4, 0.22))
		"w5":
			_circle(m + Vector2(0, s * 0.06), s * 0.36, Color.WHITE)
			draw_line(m + Vector2(s * 0.2, -s * 0.22), m + Vector2(s * 0.36, -s * 0.42), Color(0.1, 0.1, 0.2), s * 0.07, true)
			_circle(m + Vector2(s * 0.38, -s * 0.44), s * 0.09, Color(1.0, 0.6, 0.05))
		"w6":
			draw_colored_polygon(PackedVector2Array([m + Vector2(s * 0.12, -s * 0.48), m + Vector2(-s * 0.28, s * 0.06),
					m + Vector2(-s * 0.02, s * 0.06), m + Vector2(-s * 0.14, s * 0.48), m + Vector2(s * 0.3, -s * 0.1),
					m + Vector2(s * 0.03, -s * 0.1)]), Color(1.0, 0.9, 0.15))
		"w7":
			draw_colored_polygon(PackedVector2Array([m + Vector2(-s * 0.36, -s * 0.36), m + Vector2(s * 0.36, -s * 0.36),
					m + Vector2(s * 0.32, s * 0.1), m + Vector2(0, s * 0.46), m + Vector2(-s * 0.32, s * 0.1)]), Color(1.0, 0.8, 0.15))
			_circle(m + Vector2(0, -s * 0.08), s * 0.14, Color.WHITE)
		"w8":
			for k in 2:
				var y := -s * 0.3 + k * s * 0.32
				draw_polyline(PackedVector2Array([m + Vector2(-s * 0.32, y + s * 0.26), m + Vector2(0, y),
						m + Vector2(s * 0.32, y + s * 0.26)]), Color(1.0, 0.82, 0.1), s * 0.14, true)
		"w9":
			_circle(m, s * 0.3, Color(0.1, 0.06, 0.2))
			for k in 6:
				_circle(m + Vector2.from_angle(k * 1.05) * s * 0.34, s * 0.11, Color(0.1, 0.06, 0.2))
		"w10":
			var ice := Color(0.62, 0.9, 1.0)
			for k in 3:
				var v := Vector2.from_angle(k * PI / 3.0) * s * 0.42
				draw_line(m - v, m + v, ice, s * 0.11, true)
				for e in [-1.0, 1.0]:
					_circle(m + v * e, s * 0.08, Color.WHITE)
			_circle(m, s * 0.13, Color.WHITE)
		"w11":
			for e in [1.0, -1.0]:
				var y: float = -e * s * 0.19
				draw_line(m + Vector2(-e * s * 0.34, y), m + Vector2(e * s * 0.16, y), Color.WHITE, s * 0.14, true)
				draw_colored_polygon(PackedVector2Array([m + Vector2(e * s * 0.46, y), m + Vector2(e * s * 0.12, y - s * 0.2),
						m + Vector2(e * s * 0.12, y + s * 0.2)]), Color.WHITE)
		"w12":
			var gold := Color(1.0, 0.82, 0.12)
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -s * 0.48), m + Vector2(s * 0.42, -s * 0.02),
					m + Vector2(s * 0.18, -s * 0.02), m + Vector2(s * 0.18, s * 0.46), m + Vector2(-s * 0.18, s * 0.46),
					m + Vector2(-s * 0.18, -s * 0.02), m + Vector2(-s * 0.42, -s * 0.02)]), gold)
		_:
			_logo(m, s)


func _logo(m: Vector2, s: float) -> void:
	var fur := Color(0.66, 0.40, 0.21)
	var dark := Color(0.40, 0.23, 0.12)
	var cream := Color(0.98, 0.86, 0.66)
	var black := Color(0.10, 0.07, 0.06)
	_circle(m, s * 0.49, Color.WHITE)
	_circle(m, s * 0.45, Color(0.16, 0.66, 0.96))
	for side in [-1.0, 1.0]:
		_circle(m + Vector2(side * s * 0.23, -s * 0.21), s * 0.10, dark)
		_circle(m + Vector2(side * s * 0.23, -s * 0.21), s * 0.05, cream)
	_circle(m + Vector2(0, -s * 0.01), s * 0.29, fur, 1.08, 1.0)
	_circle(m + Vector2(0, s * 0.11), s * 0.18, cream, 1.25, 0.85)
	for side in [-1.0, 1.0]:
		var eye := m + Vector2(side * s * 0.12, -s * 0.07)
		_circle(eye, s * 0.055, black)
		_circle(eye + Vector2(-s * 0.017, -s * 0.02), s * 0.02, Color.WHITE)
		_circle(m + Vector2(side * s * 0.20, s * 0.04), s * 0.035, Color(1.0, 0.55, 0.5, 0.7))
		for k in [-1.0, 0.0, 1.0]:
			draw_line(m + Vector2(side * s * 0.12, s * 0.11 + k * s * 0.025),
					m + Vector2(side * s * 0.34, s * 0.09 + k * s * 0.06), dark, s * 0.008, true)
	_circle(m + Vector2(0, s * 0.055), s * 0.055, black, 1.35, 0.9)
	draw_arc(m + Vector2(-s * 0.035, s * 0.12), s * 0.037, 0.1, PI - 0.1, 12, black, s * 0.012, true)
	draw_arc(m + Vector2(s * 0.035, s * 0.12), s * 0.037, 0.1, PI - 0.1, 12, black, s * 0.012, true)
	# ban luncur di bawah dagu
	draw_arc(m + Vector2(0, -s * 0.03), s * 0.37, 0.55, PI - 0.55, 30, Color(1.0, 0.58, 0.08), s * 0.11, true)
	draw_arc(m + Vector2(0, -s * 0.03), s * 0.37, 1.2, 1.45, 8, Color.WHITE, s * 0.11, true)
	draw_arc(m + Vector2(0, -s * 0.03), s * 0.37, 1.72, 1.97, 8, Color.WHITE, s * 0.11, true)
