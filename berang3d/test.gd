extends SceneTree
## Uji aturan: godot --headless -s test.gd

const Race := preload("res://race.gd")
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("LULUS " if ok else "GAGAL ") + what)
	if not ok:
		fails += 1


func play(boost_hunter: bool) -> RefCounted:
	var r := Race.new()
	r.pull = 1.0
	r.launch()
	for n in 60 * 200:
		if r.phase != Race.Phase.RIDE:
			break
		if boost_hunter:
			var want: float = r.player.x
			for k in r.rocks:
				var a: float = k[0] - r.player.d
				if a > 0 and a < 22 and absf(k[1] - want) < k[2] + 1.5:
					want = k[1] + (5.0 if k[1] < 0 else -5.0)
			for b in r.boosts:
				var a: float = b[0] - r.player.d
				if a > 0 and a < 45:
					want = b[1]
			r.player.target = want
		r.step(1.0 / 60.0)
	return r


func _init() -> void:
	var good := play(true)
	check(good.phase == Race.Phase.DONE, "pemain yang mengejar panah kuning tamat (nyawa %d, posisi %d, %.0f detik, tetesan %d)" % [good.lives, good.rank, good.time, good.drops])
	var lazy := play(false)
	check(lazy.lives < 3, "tanpa mengejar panah, ada risiko (nyawa %d)" % lazy.lives)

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
