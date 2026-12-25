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
	return 5 - r.player.bumps


func _init() -> void:
	for m in 5:
		var idle := Race.new(1, 0, 0, m)
		idle.go()
		for n in 60 * 200:
			idle.step(1.0 / 60.0)
			idle.events.clear()
		check(idle.player.bumps > 0, "peta %d: diam saja tidak bisa lolos begitu saja (tabrakan %d, cabang %d)" % [m, idle.player.bumps, Race.forks.size()])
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
		check(run.phase == Race.Phase.DONE, "peta %d bisa ditamatkan (tabrakan %d, %.0f detik)" % [m, run.player.bumps, run.time])
	var good := play(true)
	check(good.phase == Race.Phase.DONE, "pemain yang mengejar panah kuning tamat (tabrakan %d, posisi %d, %.0f detik, tetesan %d)" % [good.player.bumps, good.rank, good.time, good.drops])
	var lazy := play(false)
	check(lazy.player.bumps > 0, "tanpa mengejar panah, ada risiko (tabrakan %d)" % lazy.player.bumps)

	var edge := Race.new(1, 0, 0, 1)
	edge.go()
	edge.rocks = []
	Race.forks = []
	edge.player.x = 13.0
	edge.player.target = 13.0
	for n in 60 * 8:
		edge.step(1.0 / 60.0)
	check(edge.player.bumps == 0, "menempel di pinggir tidak dihitung tabrakan (tabrakan %d)" % edge.player.bumps)
	var line := Race.new(1, 0, 0, 0)
	line.go()
	line.rocks = []
	line.player.d = 100.0
	var world_x: float = line.player.x + Race.bend(line.player.d)
	var drift := 0.0
	for n in 60 * 4:
		line.step(1.0 / 60.0)
		if absf(line.player.x) < 12.9:
			drift = maxf(drift, absf(line.player.x + Race.bend(line.player.d) - world_x))
		else:
			break
	check(drift < 0.05, "tanpa dibelokkan, jalurnya lurus (geser %.2f m)" % drift)
	var fell := Race.new(1, 1, 0, 0)
	fell.go()
	fell.player.d = Race.GAPS[0] + 10.0
	fell._fall(0)
	check(fell.player.falling > 2.0 and fell.player.d < Race.GAPS[0] + Race.GAP_LEN, "kecebur: jatuh dulu, belum pindah")
	var lowest := 0.0
	for n in int(60 * Race.FALL_TIME) + 2:
		fell.step(1.0 / 60.0)
		lowest = minf(lowest, fell.player.h)
	check(lowest < -18.0, "jatuhnya kelihatan sampai dasar (%.0f m)" % lowest)
	check(fell.player.d > Race.GAPS[0] + Race.GAP_LEN and fell.player.ghost > 2.8 and fell.player.speed < 20.0, "lalu muncul di seberang, pelan, kedip 3 detik")
	fell._hit(0, "petir")
	check(fell.player.stun == 0.0, "saat kedip tidak bisa diserang")
	var close := 0
	for seed_ in 10:
		Race.layout = seed_ + 500
		for m in 5:
			var b: Array = Race.new(1, 0, 0, m).boosts.duplicate()
			b.sort_custom(func(a, c): return a[0] < c[0])
			for i in range(1, b.size()):
				if b[i][0] - b[i - 1][0] <= 80.0 and b[i][0] > b[i - 1][0] - 1000.0:
					close += 1
	Race.layout = 1
	check(close == 0, "tidak ada panah turbo berurutan dekat (%d)" % close)
	var btn := Race.new(1, 0, 0, 0)
	btn.go()
	btn.player.push = 10.0
	for n in 30:
		btn.step(1.0 / 60.0)
	check(absf(btn.player.x - 5.0) < 0.3, "tombol panah menggeser sesuai lama ditekan (%.1f m)" % btn.player.x)
	var four := Race.new(1, 4)
	check(four.racers.size() == 5, "bisa lawan 4 komputer")

	var finish := []
	for lv in 3:
		var race_ := Race.new(1, 3, 0, 0)
		race_.level = lv
		race_.go()
		for n in 60 * 200:
			race_.player.d = minf(race_.player.d, Race.LENGTH - 20.0)
			race_.step(1.0 / 60.0)
			if race_.racers.slice(1).any(func(b): return b.finish > 0.0):
				break
		finish.append(race_.time)
	check(finish[0] > finish[1] and finish[1] > finish[2], "musuh mudah > sedang > sulit (finis %.0f / %.0f / %.0f detik)" % finish)

	var helped := Race.new(1, 0, 0, 0)
	helped.go()
	helped.rocks = []
	Race.forks = []
	helped.player.assist = 1.0
	helped.player.d = 100.0
	for n in 60 * 5:
		helped.step(1.0 / 60.0)
	check(absf(helped.player.x) < 0.05, "bantuan penuh: ikut jalan sendiri (%.2f m)" % helped.player.x)
	var stuck := []
	var Maps_ = load("res://maps.gd")
	for map in Maps_.LIST.size():
		for track in 3:
			var run := Race.new(1, 2, 0, map, 0, track)
			run.go()
			var gaps: Array = Race.GAPS
			for i in gaps.size() - 1:
				if gaps[i + 1] - gaps[i] < 180.0:
					stuck.append("jurang rapat %d/%d" % [map, track])
			for n in 60 * 220:
				run.player.d = minf(run.player.d, Race.LENGTH - 20.0)
				run.step(1.0 / 60.0)
				if run.racers[1].finish > 0.0 and run.racers[2].finish > 0.0:
					break
			if run.racers[1].finish <= 0.0 or run.racers[2].finish <= 0.0:
				stuck.append("musuh tidak finis %d/%d" % [map, track])
	check(stuck.is_empty(), "30 jalur bisa ditamatkan %s" % [stuck])
	var moves := true
	var seen := {}
	for n in 30:
		var st: Dictionary = Maps_.stage(n)
		seen["%d-%d" % [st["map"], st["track"]]] = true
		moves = moves and st["map"] != Maps_.stage(n + 1)["map"]
	check(moves and seen.size() == 30 and Maps_.TRACKS.size() == Maps_.LIST.size(), "petualangan: arena selalu berpindah, 30 babak beda semua")
	var Save = load("res://save.gd")
	var s = Save.new()
	var keep := FileAccess.get_file_as_string(Save.PATH)
	s.coins = 1000
	check(s.buy("s_turbo") and s.buy("s_turbo") and s.stock["s_turbo"] == 2 and s.coins == 900, "toko: barang sekali pakai bisa dibeli berkali-kali")
	check(s.take_stock() == ["s_turbo"] and s.stock["s_turbo"] == 1, "toko: terpakai satu per balapan")
	check(s.buy("mahkota") == false and s.buy("topi_pesta") and not s.buy("topi_pesta") and s.look["topi"] == "topi_pesta", "toko: topi dibeli sekali dan langsung dipakai")
	s.equip("topi_pesta")
	check(s.look["topi"] == "", "toko: topi bisa dilepas")
	if keep != "":
		FileAccess.open(Save.PATH, FileAccess.WRITE).store_string(keep)

	var acro := Race.new(1, 0, 0, 0)
	acro.go()
	acro.player.d = 100.0
	acro.player.air = true
	acro.player.h = 8.0
	acro.player.vy = 8.0
	acro.player.speed = 27.0
	check(acro.flip(), "salto bisa dimulai saat melayang")
	for n in int(60 * Race.FLIP_TIME) + 2:
		acro.step(1.0 / 60.0)
	check(acro.player.speed >= 40.0 and acro.player.boost > 0.0, "salto berhasil dapat turbo (laju %.0f)" % acro.player.speed)

	var soft := Race.new(1, 0, 0, 0)
	soft.go()
	soft.player.speed = 30.0
	soft.player.bubble = 1.0
	soft._crash(0, 1.0)
	check(soft.player.speed == 30.0 and soft.player.bubble == 0.0, "gelembung pecah, laju tidak turun")
	soft.player.safe = 0.0
	soft._crash(0, 1.0)
	check(soft.player.speed < 20.0 and not soft.player.stopped(), "tanpa gelembung jadi pelan, tapi tetap lanjut (tidak ada nyawa)")

	for kind_ in [1, 2, 3]:
		for m in 5:
			var g := Race.new(1, 3, 0, m, kind_)
			g.go()
			var t := 0.0
			while g.phase == Race.Phase.RIDE and t < 400.0:
				for b in g.boosts:
					if b[0] - g.player.d > 0.0 and b[0] - g.player.d < 45.0:
						g.player.target = b[1]
				g.step(1.0 / 60.0)
				g.events.clear()
				t += 1.0 / 60.0
			var info := "%.0f detik, urutan %d, jarak %.0f" % [g.time, g.rank, g.player.d]
			if kind_ == 1:
				var total := 0.0
				for o in g.racers:
					total += o.held
				check(g.phase == Race.Phase.DONE and total > 30.0, "mahkota peta %d selesai, total dipegang %.0f detik (%s)" % [m, total, info])
			elif kind_ == 2:
				var gone: int = g.racers.filter(func(o): return o.out).size()
				check(g.phase == Race.Phase.DONE and gone >= 1, "gugur peta %d selesai, tersingkir %d (%s)" % [m, gone, info])
			else:
				check(g.phase == Race.Phase.DONE and g.player.out and g.player.d < Race.LENGTH and g.time > 30.0, "ombak peta %d: akhirnya tersusul (%s)" % [m, info])
	var king := Race.new(1, 1, 0, 0, 1)
	king.go()
	king._take_crown(0)
	king.player.speed = 30.0
	king._hit(0, "petir")
	check(king.crown == -1 and king.crown_d > king.player.d, "kena serangan: mahkota terlempar ke depan")
	var guest := Race.new(1, 1, 0, 0, 1)
	guest.unpack(king.pack())
	check(guest.crown == king.crown and absf(guest.crown_d - king.crown_d) < 0.1, "keadaan mahkota ikut terkirim ke HP tamu")
	Race.new()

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
	foe.shield = 0.0
	foe.stun = 0.0
	foe.d = me.d + 10.0
	me.item = Race.Item.BEKU
	w.use(0)
	check(foe.frozen > 0.0 and foe.speed < 15.0, "es beku membekukan lawan di depan")
	var was: float = foe.d
	var mine_d: float = me.d
	foe.shield = 0.0
	me.item = Race.Item.TUKAR
	w.use(0)
	check(absf(me.d - was) < 0.1 and absf(foe.d - mine_d) < 0.1, "tukar tempat dengan lawan di depan")
	me.item = Race.Item.RAKSASA
	w.use(0)
	w._hit(0, "petir")
	check(me.giant > 0.0 and me.stun == 0.0, "jadi raksasa: kebal serangan")
	for k in range(1, 13):
		me.item = k
		w.use(0)
	check(me.item == 0, "semua 12 senjata bisa dipakai")

	var two := Race.new(2, 1, 1)
	two.phase = Race.Phase.RIDE
	two.racers[0].item = Race.Item.TINTA
	two.use(0)
	for n in 50:
		two.step(1.0 / 60.0)
	var copy := Race.new(2, 1, 1)
	copy.unpack(two.pack())
	check(copy.racers[1].ink > 0.0, "tinta dan keadaan lain sampai ke HP tamu")
	var besar := []
	var gagal_jurang := 0
	var tingkat := {}
	for map in 10:
		for trk in 3:
			var hop := Race.new(1, 0, 0, map, 0, trk)
			for rp in hop.ramps:
				tingkat[rp[3]] = true
				if rp[3] < 2:
					continue
				hop = Race.new(1, 0, 0, map, 0, trk)
				hop.go()
				var hp := hop.player
				hp.d = rp[0] + Race.RAMP_LENS[rp[3]] - 0.2
				hp.x = rp[1]
				hp.target = rp[1]
				hp.speed = 30.0
				var before := hp.flips
				for n in 600:
					var pd := hp.d
					hop.step(1.0 / 60.0)
					if hp.falling > 0.0:
						if not (Race.in_gap(pd) or Race.in_gap(pd + 2.5)):
							gagal_jurang += 1
						break
					if not hp.air:
						break
					var left := (hp.vy + sqrt(maxf(0.0, hp.vy * hp.vy + 2.0 * Race.GRAV * hp.h))) / Race.GRAV
					if hp.flip < 0.0 and left > Race.FLIP_TIME + 0.05:
						hop.flip(0)
				if rp[3] == 3:
					besar.append(hp.flips - before)
	check(tingkat.size() == 4, "tanjakan ada 4 ukuran")
	check(not besar.is_empty() and besar.min() >= 5 and besar.max() <= 7, "tanjakan raksasa cukup untuk 5-7 salto (%d sampai %d)" % [besar.min(), besar.max()])
	check(gagal_jurang == 0, "loncatan tinggi tidak pernah tercebur (%d)" % gagal_jurang)

	var lemot := 0
	var dicoba := 0
	for step_dt in [1.0 / 30.0, 0.05]:
		for map in [0, 1, 3, 5, 8]:
			var base2 := Race.new(1, 0, 0, map, 0, 0)
			for rp in base2.ramps:
				if rp[3] < 2:
					continue
				var h2 := Race.new(1, 0, 0, map, 0, 0)
				h2.go()
				var p2 := h2.player
				p2.d = rp[0] + Race.RAMP_LENS[rp[3]] - 0.2
				p2.x = rp[1]
				p2.target = rp[1]
				p2.speed = 40.0
				dicoba += 1
				for n in 400:
					var pd2 := p2.d
					h2.step(step_dt)
					p2.target = rp[1]
					if p2.falling > 0.0:
						if not (Race.in_gap(pd2) or Race.in_gap(pd2 + 4.0)):
							lemot += 1
						break
					if not p2.air:
						break
	check(dicoba > 0 and lemot == 0, "mendarat dari loncatan tinggi aman walau HP lemot (%d dari %d tercebur)" % [lemot, dicoba])
	for lv in 3:
		var bt := Race.new(1, 3, 0, 1)
		bt.level = lv
		bt.go()
		var jatuh := 0
		for n in 60 * 90:
			bt.player.d = minf(bt.player.d, Race.LENGTH - 30.0)
			bt.step(1.0 / 60.0)
			for e in bt.events:
				if e[0] > 0 and e[1] == "tumble":
					jatuh += 1
			bt.events.clear()
		var salto := 0
		for b in bt.racers.slice(1):
			salto += b.flips
		check(salto > 0, "lawan tingkat %d bisa salto (%d kali, gedubrak %d)" % [lv, salto, jatuh])
	# --- tombol elak
	for jenis in [Race.Item.PETIR, Race.Item.BOM, Race.Item.BEKU, Race.Item.TINTA, Race.Item.TUKAR]:
		for pakai_elak in [false, true]:
			var dd := Race.new(2, 0, 0, 1)
			dd.go()
			dd.racers[0].d = 100.0
			dd.racers[1].d = 112.0
			dd.racers[0].x = 0.0
			dd.racers[1].x = 0.0
			dd.racers[0].item = jenis
			dd.use(0)
			var dari := dd.racers[1].d
			var peringatan: bool = dd.racers[1].alert > 0.0
			var kena := false
			var selamat := false
			for n in 80:
				if n == 15 and pakai_elak:
					dd.dodge(1)
				dd.step(1.0 / 60.0)
				for e in dd.events:
					if e[0] == 1 and e[1] == "selamat":
						selamat = true
				dd.events.clear()
			var r1 = dd.racers[1]
			kena = r1.stun > 0.0 or r1.frozen > 0.0 or r1.ink > 0.0 or absf(dd.racers[0].d - 112.0) > 20.0 and jenis == Race.Item.TUKAR
			if jenis == Race.Item.TUKAR:
				kena = dd.racers[0].d > dd.racers[1].d - 4.0 and dd.racers[0].d > 105.0 + 0.0 and dd.racers[1].d < 140.0 and dd.racers[0].d >= dari - 3.0
			check(peringatan, "%s: korban manusia diberi peringatan dulu (%s)" % [Race.NAMES[jenis], "elak" if pakai_elak else "diam"])
			if pakai_elak:
				check(selamat and not (jenis != Race.Item.TUKAR and kena), "%s: berhasil dihindari" % Race.NAMES[jenis])
			else:
				check(not selamat, "%s: tanpa elak tetap kena" % Race.NAMES[jenis])
	var ela := Race.new(2, 0, 0, 1)
	ela.go()
	check(not ela.dodge(1), "elak tidak jalan kalau tidak ada serangan")
	var tem := Race.new(2, 0, 0, 1)
	tem.go()
	tem.racers[0].d = 100.0
	tem.racers[1].d = 120.0
	tem.racers[1].x = 0.0
	tem.racers[0].x = 0.0
	tem._shot(Race.Item.RUDAL, 106.0, 0.0, 0, 1, 5.0)
	tem.step(1.0 / 60.0)
	check(tem.racers[1].alert > 0.0, "tembakan yang mendekat menyalakan tombol elak")
	var ok_elak := tem.dodge(1)
	for n in 60:
		tem.step(1.0 / 60.0)
	check(ok_elak and tem.racers[1].stun == 0.0 and tem.shots.is_empty(), "rudal luput kalau sempat elak")
	# --- toko dan mode baru
	var sv = load("res://save.gd").new()
	for id in ["papan_emas", "jejak_api", "nada_ceria", "arena_5", "arena_9"]:
		check(not sv.item(id).is_empty(), "barang toko ada: " + id)
	var dp: Array = load("res://save.gd").daily_pick()
	check(dp[0] >= 0 and dp[0] < 10 and dp[1] >= 0 and dp[1] < 3, "tantangan harian memilih arena dan jalur sah")
	var bs := Race.new(1, 1, 0, 0, 0, 0)
	bs.boss = 1
	bs.go()
	bs.racers[0].d = 80.0
	for n in 400:
		bs.step(1.0 / 60.0)
	check(bs.racers[1].giant > 0.0, "boss selalu raksasa")
	var boss_act := bs.traps.size() > 0 or bs.shots.size() > 0
	check(boss_act or bs.racers[1].d > bs.racers[0].d, "boss menaruh jebakan atau menembak")
	# --- turun dari lompatan lain tepat di atas tanjakan: mendarat di permukaannya
	var tembus := 0
	var ujiran := 0
	for map in [0, 1, 3, 5, 8]:
		var rb := Race.new(1, 0, 0, map, 0, 0)
		for rp in rb.ramps:
			var mid := Race.new(1, 0, 0, map, 0, 0)
			mid.go()
			var pm := mid.player
			pm.d = rp[0] + Race.RAMP_LENS[rp[3]] * 0.5
			pm.x = rp[1]
			pm.target = rp[1]
			pm.speed = 8.0
			pm.air = true
			pm.h = mid.ramp_height(pm.d, pm.x) + 5.0
			pm.vy = -20.0
			ujiran += 1
			for n in 200:
				mid.step(1.0 / 60.0)
				if not pm.air:
					break
			if pm.air or pm.falling > 0.0 or pm.h < 0.2:
				tembus += 1
	check(ujiran > 0 and tembus == 0, "turun di atas tanjakan mendarat di permukaannya (%d dari %d tembus)" % [tembus, ujiran])
	# --- rem
	var rm := Race.new(1, 0, 0, 0, 0, 0)
	rm.go()
	rm.racers[0].speed = 50.0
	rm.brake(true)
	for n in 60:
		rm.step(1.0 / 60.0)
	check(rm.racers[0].skid and rm.racers[0].speed < 24.0 and rm.racers[0].speed >= Race.BRAKE_MIN, "rem menurunkan laju tapi tidak sampai berhenti (%.1f)" % rm.racers[0].speed)
	check(rm.racers[0].brake_left < Race.BRAKE_FULL - 0.8, "rem memakai napas")
	for n in 130:
		rm.step(1.0 / 60.0)
	check(rm.racers[0].brake_left <= 0.05 and not rm.racers[0].skid and rm.racers[0].speed >= Race.BRAKE_MIN, "napas rem habis: rem berhenti bekerja")
	rm.brake(false)
	for n in 120:
		rm.step(1.0 / 60.0)
	check(rm.racers[0].brake_left > 1.0, "napas rem terisi lagi")
	var kop := Race.new(1, 0, 0, 0, 0, 0)
	kop.unpack(rm.pack())
	check(absf(kop.racers[0].brake_left - rm.racers[0].brake_left) < 0.01, "napas rem sampai ke HP tamu")
	var ud := Race.new(1, 0, 0, 0, 0, 0)
	ud.go()
	ud.racers[0].air = true
	ud.racers[0].speed = 40.0
	ud.brake(true)
	ud.step(1.0 / 60.0)
	check(not ud.racers[0].skid and ud.racers[0].speed > 39.0, "rem tidak bekerja di udara")
	# --- mode Tanpa Henti
	Race.zone = 1
	var tp := Race.new(1, 3, 0, 0, Race.Mode.TANPA, 0)
	check(tp.racers.size() == 1 and tp.boxes.is_empty(), "Tanpa Henti: sendirian dan tanpa kotak senjata")
	tp.go()
	tp.racers[0].x = 12.0
	tp.racers[0].target = 12.0
	tp.energy = 5.0
	for n in 60 * 4:
		tp.step(1.0 / 60.0)
	check(tp.racers[0].out and tp.phase == Race.Phase.DONE, "Tanpa Henti: semangat habis, lari berhenti")
	var tz := Race.new(1, 0, 0, 0, Race.Mode.TANPA, 0)
	tz.go()
	tz.racers[0].x = 12.0
	tz.racers[0].target = 12.0
	tz.racers[0].d = Race.LENGTH - 60.0
	for n in 60:
		tz.step(1.0 / 60.0)
		if tz.zone_done:
			break
	check(tz.zone_done and tz.racers[0].finish == 0.0 and tz.phase == Race.Phase.RIDE, "Tanpa Henti: ujung zona tidak dianggap finis")
	var te := Race.new(1, 0, 0, 0, Race.Mode.TANPA, 0)
	te.go()
	te.racers[0].x = 12.0
	te.racers[0].target = 12.0
	var e0: float = te.energy
	te._lose(0, "fall")
	check(absf(te.energy - (e0 - Race.ENERGY_FALL)) < 0.01, "Tanpa Henti: jatuh ke jurang memotong semangat")
	te.energy = 50.0
	te.racers[0].drops = 3
	te.racers[0].flips = 1
	te.step(1.0 / 60.0)
	check(te.energy > 50.0 + 3.0 * Race.ENERGY_DROP + Race.ENERGY_FLIP - 1.0, "Tanpa Henti: tetesan dan salto mengisi semangat")
	te.carry_d = 100.0
	te.racers[0].d = 50.0
	te.racers[0].drops = 2
	te.racers[0].flips = 1
	check(te.score() == 200, "Tanpa Henti: skor = jarak + tetesan + salto (%d)" % te.score())
	Race.zone = 4
	var t4 := Race.new(1, 0, 0, 0, Race.Mode.TANPA, 0)
	var t1: int = t4.rocks.size()
	Race.zone = 1
	var t0 := Race.new(1, 0, 0, 0, Race.Mode.TANPA, 0)
	check(t1 > t0.rocks.size(), "Tanpa Henti: zona jauh lebih banyak batu (%d lawan %d)" % [t1, t0.rocks.size()])
	quit(1 if fails > 0 else 0)
