extends SceneTree
## Uji aturan: godot --headless -s test.gd

const Race := preload("res://race.gd")
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("LULUS " if ok else "GAGAL ") + what)
	if not ok:
		fails += 1


func play(boost_hunter: bool, map := 0) -> RefCounted:
	var r := Race.new(1, 3, 0, map)
	r.go()
	for n in 60 * 200:
		if r.phase != Race.Phase.RIDE:
			break
		if boost_hunter:
			var want: float = r.player.x
			var near := 45.0
			for p in r.boosts:
				var a: float = p[0] - r.player.d
				if a > 0 and a < near:
					near = a
					want = p[1]
			for f in r.forks:
				if r.player.d > f[0] - 40.0 and r.player.d < f[1] and absf(want) < r.ISLAND + 3.0:
					want = (1.0 if r.player.x >= 0.0 else -1.0) * (r.ISLAND + 4.0)
			for off in [0.0, 4.0, -4.0, 8.0, -8.0, 12.0, -12.0]:
				var try_: float = clampf(want + off, -11.5, 11.5)
				var clear := true
				for k in r.rocks:
					var a: float = k[0] - r.player.d
					if a > -1.0 and a < 26 and absf(k[1] - try_) < k[2] + 1.4:
						clear = false
				if clear:
					want = try_
					break
			for f in r.forks:
				if r.player.d > f[0] - 30.0 and r.player.d < f[1]:
					var s: float = 1.0 if r.player.x >= 0.0 else -1.0
					want = s * clampf(want * s, r.ISLAND + 3.5, 10.5)
			r.player.target = want
		r.step(1.0 / 60.0)
	return r


func jump(map: int, with_arrow: bool) -> int:
	var r := Race.new(1, 0, 0, map)
	r.go()
	var g: float = Race.GAPS[0]
	r.player.d = g - 45.0
	r.player.speed = 27.0
	for p in r.boosts:
		if absf(p[0] - (g - 34.0)) < 0.1:
			r.player.x = p[1] if with_arrow else (12.0 if p[1] < 0.0 else -12.0)
	r.player.target = r.player.x
	for n in 200:
		r.step(1.0 / 60.0)
	return r.lives


func _init() -> void:
	for m in 5:
		var idle := Race.new(1, 0, 0, m)
		idle.go()
		for n in 60 * 200:
			idle.step(1.0 / 60.0)
			idle.events.clear()
		check(idle.player.lives <= 2, "peta %d: diam saja akan menabrak (nyawa %d, cabang %d)" % [m, idle.player.lives, Race.forks.size()])
	var bad := 0
	for seed_ in 40:
		Race.layout = seed_ + 100
		for m in 5:
			if jump(m, false) != 4 or jump(m, true) != 5:
				bad += 1
	check(bad == 0, "40 acakan tanjakan x 5 peta: panah lolos, tanpa panah kecebur (salah %d)" % bad)
	Race.layout = 1
	for m in 5:
		check(jump(m, false) == 4, "peta %d: tanpa panah kuning kecebur" % m)
		check(jump(m, true) == 5, "peta %d: dengan panah kuning lolos" % m)
	for m in 5:
		var run := play(true, m)
		check(run.phase == Race.Phase.DONE, "peta %d bisa ditamatkan (nyawa %d, %.0f detik)" % [m, run.lives, run.time])
	var good := play(true)
	check(good.phase == Race.Phase.DONE, "pemain yang mengejar panah kuning tamat (nyawa %d, posisi %d, %.0f detik, tetesan %d)" % [good.lives, good.rank, good.time, good.drops])
	var lazy := play(false)
	check(lazy.lives < 5, "tanpa mengejar panah, ada risiko (nyawa %d)" % lazy.lives)

	var r := Race.new()
	r.phase = Race.Phase.RIDE
	r.player.speed = 40.0
	r.player.bubble = 1.0
	r.racers[1].speed = 24.0
	r.player.d = 100.0
	r.racers[1].d = 100.0
	r.player.x = 0.0
	r.racers[1].x = 1.0
	r._bump()
	check(absf(r.racers[1].knock) > absf(r.player.knock), "yang lebih kuat mendorong lebih jauh")
	# senjata: rudal mengenai lawan di depan, perisai menahan, petir hanya ke depan
	var w := Race.new(1, 1)
	w.phase = Race.Phase.RIDE
	var me = w.racers[0]
	var foe = w.racers[1]
	me.d = 50.0
	foe.d = 70.0
	me.speed = 25.0
	foe.speed = 25.0
	foe.x = 3.0
	me.item = Race.Item.RUDAL
	w.use(0)
	var got := false
	for n in 120:
		w.step(1.0 / 60.0)
		for e in w.events:
			if e[0] == 1 and e[1] == "rudal":
				got = true
		w.events.clear()
	check(got, "rudal mengejar dan mengenai lawan")
	foe.shield = 5.0
	foe.stun = 0.0
	foe.d = me.d + 10.0
	me.item = Race.Item.PETIR
	w.use(0)
	check(foe.stun == 0.0, "perisai menahan petir")
	for k in range(1, 10):
		me.item = k
		w.use(0)
	check(me.item == 0, "semua 9 senjata bisa dipakai")

	var two := Race.new(2, 1, 1)
	two.phase = Race.Phase.RIDE
	two.racers[0].item = Race.Item.TINTA
	two.use(0)
	var copy := Race.new(2, 1, 1)
	copy.unpack(two.pack())
	check(copy.racers[1].ink > 0.0, "tinta dan keadaan lain sampai ke HP tamu")
	quit(1 if fails > 0 else 0)
