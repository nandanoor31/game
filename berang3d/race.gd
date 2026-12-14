extends RefCounted
## Aturan balapan tanpa urusan gambar. Bisa 1 pemain, atau 2 pemain lewat jaringan.
## d = jarak di lintasan, x = posisi samping, h = tinggi di atas salju.

enum Phase { AIM, RIDE, DONE, OVER }
enum Item { NONE, RUDAL, BATU, PISANG, LUMPUR, BOM, PETIR, PERISAI, TURBO, TINTA }

const NAMES := ["", "Rudal", "Batu", "Pisang", "Lumpur", "Bom Salju", "Petir", "Perisai", "Turbo", "Tinta"]
const LENGTH := 1300.0
const HALF := 17.0          # setengah lebar arena
const GAPS := [430.0, 880.0]
const GAP_LEN := 24.0
const RAMP_LEN := 7.0
const RAMP_H := 2.4
const GRAV := 22.0
const FLIP_TIME := 0.6
const WAIT_LAST := 20.0     # sisa waktu untuk pemain kedua setelah yang pertama finis


class Racer:
	var d := 0.0
	var x := 0.0
	var h := 0.0
	var vy := 0.0
	var speed := 0.0
	var knock := 0.0        # dorongan samping akibat senggolan
	var target := 0.0
	var bubble := 0.0
	var air := false
	var boost := 0.0        # lama semburan api
	var flip := -1.0
	var safe := 0.0
	var vx := 0.0
	var human := false
	var lives := 3
	var drops := 0
	var flips := 0
	var magnet := 0.0
	var pull := 0.0
	var ready := false
	var finish := 0.0       # waktu finis, 0 = belum
	var item := 0           # senjata yang dipegang
	var stun := 0.0         # lama melambat karena kena serangan
	var slip := 0.0         # lama tergelincir
	var shield := 0.0
	var ink := 0.0          # layar kena tinta
	var think := 0.0        # jeda komputer sebelum memakai senjata
	var hurt := 0.0         # baru saja kena serangan

	func stopped() -> bool:
		return finish > 0.0 or (human and lives <= 0)


var phase := Phase.AIM
var time := 0.0
var humans := 1
var local := 0              # nomor pembalap milik HP ini
var player: Racer
var racers: Array[Racer] = []
var drop_list: Array = []   # [d, x, tinggi, sudah_diambil]
var rocks: Array = []       # [d, x, jari-jari]
var boosts: Array = []      # [d, x]
var ramps: Array = []       # [d awal, x tengah, setengah lebar]
var boxes: Array = []       # [d, x, waktu muncul lagi]
var shots: Array = []       # [nomor, jenis, d, x, pemilik, sasaran, sisa umur]
var traps: Array = []       # [nomor, jenis, d, x, pemilik]
var events: Array = []      # [nomor pembalap, kejadian]
var taken: Array[int] = []  # tetesan yang baru diambil pada langkah ini
var wait := 0.0
var next_id := 1
var rng := RandomNumberGenerator.new()

# jalan pintas ke data pemain di HP ini
var pull: float:
	get: return player.pull
	set(v): player.pull = v
var lives: int:
	get: return player.lives
	set(v): player.lives = v
var drops: int:
	get: return player.drops
var flips: int:
	get: return player.flips
var rank: int:
	get: return position_of(local)


func _init(human_count := 1, bots := 3, mine := 0) -> void:
	humans = human_count
	local = mine
	rng.seed = 99
	var places: Array = [0.0] if humans == 1 else [-3.0, 3.0]
	for i in humans:
		var h := Racer.new()
		h.human = true
		h.x = places[i]
		h.target = h.x
		racers.append(h)
	var bot_places: Array = [-8.0, 8.0, -12.0] if humans == 2 else [-5.0, 5.0, -10.0]
	for i in bots:
		var r := Racer.new()
		r.x = bot_places[i]
		r.target = r.x
		r.d = 2.0 + i
		racers.append(r)
	player = racers[local]
	_build()


func _build() -> void:
	var map := RandomNumberGenerator.new()
	map.seed = 21
	for g in GAPS:
		ramps.append([g - RAMP_LEN, 0.0, HALF])
		var lane: float = [-7.0, 0.0, 7.0][map.randi_range(0, 2)]
		boosts.append([g - 34.0, lane])
		for i in 4:
			drop_list.append([g + 4.0 + i * 5.0, lane, 3.6, false])
	var d := 45.0
	var n := 0
	while d < LENGTH - 60.0:
		var near := false
		for g in GAPS:
			if d > g - 55.0 and d < g + GAP_LEN + 30.0:
				near = true
		if near:
			d += 12.0
			continue
		var x := map.randf_range(-12.0, 12.0)
		match n % 6:
			0, 3:
				for i in 6:
					drop_list.append([d + i * 3.0, x, 0.0, false])
			1, 4:
				rocks.append([d, x, map.randf_range(1.0, 1.7)])
				rocks.append([d + 6.0, clampf(-x + map.randf_range(-3, 3), -13, 13), 1.2])
			2:
				boosts.append([d, x])
			5:
				ramps.append([d, x, 3.2])
				for i in 3:
					drop_list.append([d + RAMP_LEN + 5.0 + i * 5.0, x, 3.0, false])
		d += 26.0
		n += 1
	# barisan kotak misteri
	for at_d in [110.0, 260.0, 360.0, 520.0, 650.0, 780.0, 990.0, 1100.0, 1200.0]:
		for x in [-8.0, 0.0, 8.0]:
			boxes.append([at_d, x, 0.0])


static func in_gap(d: float) -> bool:
	for g in GAPS:
		if d > g and d < g + GAP_LEN:
			return true
	return false


## Tinggi permukaan tanjakan di titik ini.
func ramp_height(d: float, x: float) -> float:
	for r in ramps:
		if d >= r[0] and d < r[0] + RAMP_LEN and absf(x - r[1]) <= r[2]:
			return RAMP_H * (d - r[0]) / RAMP_LEN
	return 0.0


## Pemain siap meluncur. Balapan mulai setelah semua pemain siap.
func launch(i := -1) -> bool:
	var r: Racer = player if i < 0 else racers[i]
	if phase != Phase.AIM or r.ready or r.pull < 0.15:
		if not r.ready:
			r.pull = 0.0
		return false
	r.ready = true
	for k in humans:
		if not racers[k].ready:
			return true
	for k in racers.size():
		var other := racers[k]
		other.speed = 18.0 + 18.0 * other.pull if other.human else 26.0 + k - humans
	phase = Phase.RIDE
	return true


func steer(dx: float, i := -1) -> void:
	var r: Racer = player if i < 0 else racers[i]
	r.target = clampf(r.target + dx, -HALF, HALF)


func flip(i := -1) -> bool:
	var r: Racer = player if i < 0 else racers[i]
	if phase != Phase.RIDE or not r.air or r.flip >= 0.0 or r.stopped():
		return false
	r.flip = 0.0
	return true


## Nilai urutan: yang finis duluan, lalu yang paling jauh; yang kehabisan nyawa paling belakang.
func _score(r: Racer) -> float:
	if r.finish > 0.0:
		return 100000.0 - r.finish
	if r.human and r.lives <= 0:
		return r.d - 100000.0
	return r.d


func position_of(i: int) -> int:
	var p := 1
	var mine := _score(racers[i])
	for k in racers.size():
		if k != i and _score(racers[k]) > mine:
			p += 1
	return p


func position_now() -> int:
	return position_of(local)


# ---------- senjata ----------

func use(i := -1) -> bool:
	var who := local if i < 0 else i
	var r := racers[who]
	if phase != Phase.RIDE or r.item == Item.NONE or r.stopped():
		return false
	var what := r.item
	r.item = Item.NONE
	match what:
		Item.RUDAL:
			_shot(what, r.d + 2.0, r.x, who, _ahead_of(who), 5.0)
		Item.BATU:
			_shot(what, r.d + 2.0, r.x, who, -1, 1.6)
		Item.PISANG, Item.LUMPUR:
			traps.append([next_id, what, r.d - 3.0, r.x, who])
			next_id += 1
		Item.BOM:
			for k in racers.size():
				var gap := racers[k].d - r.d
				if k != who and gap > -6.0 and gap < 40.0:
					_hit(k, "bom")
		Item.PETIR:
			for k in racers.size():
				if k != who and racers[k].d > r.d:
					_hit(k, "petir")
		Item.PERISAI:
			r.shield = 7.0
		Item.TURBO:
			r.speed = minf(52.0, r.speed + 18.0)
			r.boost = 2.2
		Item.TINTA:
			for k in racers.size():
				if k != who and not racers[k].stopped() and racers[k].shield <= 0.0:
					if racers[k].human:
						racers[k].ink = 3.5
						events.append([k, "tinta"])
					else:
						racers[k].slip = 1.2
	events.append([who, "pakai"])
	return true


## Pembalap terdekat di depan; -1 kalau tidak ada.
func _ahead_of(who: int) -> int:
	var best := -1
	var gap := INF
	for k in racers.size():
		var g := racers[k].d - racers[who].d
		if k != who and not racers[k].stopped() and g > 0.0 and g < gap:
			best = k
			gap = g
	return best


func _shot(what: int, d: float, x: float, who: int, target: int, life: float) -> void:
	shots.append([next_id, what, d, x, who, target, life])
	next_id += 1


## Kena serangan: perisai menahan, gelembung pecah, selain itu melambat.
func _hit(k: int, why: String) -> void:
	var r := racers[k]
	if r.stopped():
		return
	if r.shield > 0.0:
		events.append([k, "tahan"])
		return
	if r.bubble >= 0.35:
		r.bubble = 0.0
		events.append([k, "pop"])
		return
	r.hurt = 7.0
	if why == "pisang":
		r.slip = 1.3
		r.speed *= 0.7
	else:
		r.stun = 1.4
		r.speed *= 0.4 if why != "lumpur" else 0.5
	events.append([k, why])


func _weapons(dt: float) -> void:
	for b in boxes:
		b[2] = maxf(0.0, b[2] - dt)
		if b[2] > 0.0:
			continue
		for k in racers.size():
			var r := racers[k]
			if r.stopped() or absf(b[0] - r.d) > 1.8 or absf(b[1] - r.x) > 2.0 or r.h > 3.0:
				continue
			b[2] = 3.0
			if r.item == Item.NONE:
				r.item = _lucky(k)
				r.think = rng.randf_range(0.8, 3.0)
				events.append([k, "dapat"])
			break
	for k in range(humans, racers.size()):
		var bot := racers[k]
		if bot.item != Item.NONE:
			bot.think -= dt
			if bot.think <= 0.0:
				use(k)
	for s in shots.duplicate():
		s[6] -= dt
		var target: int = s[5]
		s[2] += (75.0 if s[1] == Item.RUDAL else 62.0) * dt
		if target >= 0:
			s[3] = move_toward(s[3], racers[target].x, 22.0 * dt)
		var gone: bool = s[6] <= 0.0
		for k in racers.size():
			var r := racers[k]
			if k == s[4] or r.stopped():
				continue
			if absf(r.d - s[2]) < 2.2 and absf(r.x - s[3]) < 1.9:
				_hit(k, "rudal" if s[1] == Item.RUDAL else "batu")
				r.knock += 7.0 if r.x >= s[3] else -7.0
				gone = true
				break
		if gone:
			shots.erase(s)
	for p in traps.duplicate():
		for k in racers.size():
			var r := racers[k]
			if r.stopped() or r.air or absf(r.d - p[2]) > 1.5 or absf(r.x - p[3]) > 1.8:
				continue
			_hit(k, "pisang" if p[1] == Item.PISANG else "lumpur")
			traps.erase(p)
			break


## Yang tertinggal dapat senjata lebih galak, yang di depan lebih banyak pertahanan.
func _lucky(k: int) -> int:
	var front := [Item.PISANG, Item.LUMPUR, Item.PERISAI, Item.BATU, Item.TINTA, Item.TURBO]
	var back := [Item.RUDAL, Item.RUDAL, Item.BOM, Item.PETIR, Item.TURBO, Item.BATU, Item.TINTA, Item.PERISAI]
	var pool: Array = front if position_of(k) == 1 else back
	return pool[rng.randi_range(0, pool.size() - 1)]


# ---------- jalannya balapan ----------

func step(dt: float) -> void:
	# pemakaian senjata di sela langkah ikut terkirim pada langkah ini
	taken.clear()
	if phase != Phase.RIDE:
		events.clear()
		return
	time += dt
	for i in racers.size():
		var r := racers[i]
		if r.stopped():
			continue
		_move(i, dt)
		if r.d >= LENGTH and not r.stopped():
			r.finish = time
			if r.human:
				events.append([i, "win"])
	_bump()
	_collect()
	_weapons(dt)
	_check_end(dt)


func _check_end(dt: float) -> void:
	var left := 0
	var finished := false
	for k in humans:
		if not racers[k].stopped():
			left += 1
		if racers[k].finish > 0.0:
			finished = true
	if finished and left > 0:
		wait += dt
	if left == 0 or wait > WAIT_LAST:
		phase = Phase.DONE if finished else Phase.OVER


func _leader() -> float:
	var best := 0.0
	for k in humans:
		best = maxf(best, racers[k].d)
	return best


func _think(i: int) -> void:
	# Lawan berkelok, sesekali menyenggol pemain, mengincar kotak, dan menghindari batu.
	var r := racers[i]
	var n := i - humans
	var want := sin(time * 0.6 + n * 2.1) * 8.0
	if n == 0:
		for k in humans:
			if absf(r.d - racers[k].d) < 8.0:
				want = racers[k].x
	if r.item == Item.NONE:
		for b in boxes:
			if b[2] <= 0.0 and b[0] - r.d > 0.0 and b[0] - r.d < 14.0 and absf(b[1] - r.x) < 6.0:
				want = b[1]
	for k in rocks:
		var ahead: float = k[0] - r.d
		if ahead > 0.0 and ahead < 18.0 and absf(k[1] - want) < k[2] + 1.6:
			want = k[1] + (4.0 if want >= k[1] else -4.0)
	r.target = clampf(want, -HALF + 1.0, HALF - 1.0)


## Gerak ke samping; dipakai juga oleh HP tamu supaya setirnya terasa langsung.
static func slide(r: Racer, dt: float) -> void:
	var old_x := r.x
	var reach := 17.0 if r.human else 8.0
	var steer_v := clampf((r.target - r.x) * 6.0, -reach, reach)
	if r.slip > 0.0:    # tergelincir: setir tidak menurut
		steer_v = sin(r.slip * 11.0) * 12.0
	r.x += (steer_v + r.knock) * dt
	r.knock *= exp(-3.0 * dt)
	if absf(r.x) > HALF:    # gundukan salju di tepi
		r.x = clampf(r.x, -HALF, HALF)
		r.knock *= -0.3
		r.speed *= 1.0 - 0.4 * dt
	r.vx = (r.x - old_x) / maxf(dt, 0.001)


func _move(i: int, dt: float) -> void:
	var r := racers[i]
	if not r.human:
		_think(i)
	r.safe = maxf(0.0, r.safe - dt)
	r.boost = maxf(0.0, r.boost - dt)
	r.hurt = maxf(0.0, r.hurt - dt)
	r.stun = maxf(0.0, r.stun - dt)
	r.slip = maxf(0.0, r.slip - dt)
	r.shield = maxf(0.0, r.shield - dt)
	r.ink = maxf(0.0, r.ink - dt)
	slide(r, dt)
	var cruise := 22.0 + 5.0 * r.bubble
	if not r.human:
		# sedikit karet gelang supaya selalu ada lawan di dekat pemain
		cruise = 26.0 + clampf((_leader() - r.d) * 0.12, -4.0, 6.0)
	if r.stun > 0.0:
		cruise = 14.0
	if not r.air:
		r.speed += (cruise - r.speed) * minf(1.0, dt * 0.5)
	var before := r.d
	r.d += r.speed * dt

	if r.flip >= 0.0:
		r.flip += dt
		if r.flip >= FLIP_TIME:
			r.flip = -1.0
			r.flips += 1
			events.append([i, "flip"])

	if r.air:
		r.vy -= GRAV * dt
		r.h += r.vy * dt
		if r.h <= 0.0:
			if in_gap(r.d):
				if r.h < -5.0:
					_fall(i)
			else:
				_land(i)
		return

	# Di atas salju.
	for ramp in ramps:
		var lip: float = ramp[0] + RAMP_LEN
		if before < lip and r.d >= lip and absf(r.x - ramp[1]) <= ramp[2]:
			r.air = true
			r.h = RAMP_H
			if (not r.human or r.hurt > 0.0) and in_gap(lip + 1.0):
				r.speed = maxf(r.speed, 44.0 if r.human else 38.0)
			r.vy = r.speed * 0.35
			events.append([i, "jump"])
			return
	r.h = ramp_height(r.d, r.x)
	if in_gap(r.d):
		r.air = true
		r.vy = 0.0
		return
	for b in boosts:
		if before < b[0] and r.d >= b[0] and absf(r.x - b[1]) < 3.0:
			r.speed = minf(52.0, maxf(r.speed + 14.0, 40.0))
			r.boost = 1.6
			events.append([i, "boost"])
	if r.safe > 0.0 or r.shield > 0.0:
		return
	for k in rocks:
		if absf(r.d - k[0]) < k[2] + 0.4 and absf(r.x - k[1]) < k[2] + 0.5:
			r.safe = 1.2
			r.speed *= 0.45
			r.knock += 8.0 if r.x >= k[1] else -8.0
			if r.human:
				if r.bubble >= 0.35:
					r.bubble = 0.0
					events.append([i, "pop"])
				else:
					_lose(i, "hit")


func _land(i: int) -> void:
	var r := racers[i]
	r.air = false
	r.h = 0.0
	r.vy = 0.0
	if r.flip >= 0.0:
		r.flip = -1.0
		r.speed *= 0.6
		events.append([i, "tumble"])
	else:
		events.append([i, "land"])


func _fall(i: int) -> void:
	var r := racers[i]
	for g in GAPS:
		if r.d > g - 5.0 and r.d < g + GAP_LEN + 12.0:
			r.d = g - 62.0
			break
	r.h = 0.0
	r.vy = 0.0
	r.air = false
	r.flip = -1.0
	r.speed = 26.0
	r.safe = 1.5
	r.bubble = 0.0
	if r.human:
		_lose(i, "fall")


func _lose(i: int, why: String) -> void:
	var r := racers[i]
	r.lives = maxi(0, r.lives - 1)
	events.append([i, why])


## Senggolan: yang lebih kencang dan bergelembung besar mendorong lebih kuat.
func _bump() -> void:
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a := racers[i]
			var b := racers[j]
			if a.stopped() or b.stopped():
				continue
			var dx := b.x - a.x
			var dd := b.d - a.d
			if absf(dx) > 1.9 or absf(dd) > 2.0 or absf(a.h - b.h) > 1.5:
				continue
			var side := signf(dx) if dx != 0.0 else 1.0
			var pa := a.speed * (1.0 + a.bubble) + absf(a.vx)
			var pb := b.speed * (1.0 + b.bubble) + absf(b.vx)
			var force := 16.0 + absf(a.vx - b.vx) * 0.5
			var ka := force * pb / (pa + pb)
			var kb := force * pa / (pa + pb)
			var fresh := absf(a.knock) < 3.0 and absf(b.knock) < 3.0
			a.knock -= side * ka
			b.knock += side * kb
			var overlap := (1.9 - absf(dx)) * 0.5
			a.x -= side * overlap
			b.x += side * overlap
			for pair in [[i, a, -side * ka], [j, b, side * kb]]:
				var r: Racer = pair[1]
				if r.human:
					r.target = clampf(r.target + pair[2] * 0.18, -HALF, HALF)
					if fresh:
						events.append([pair[0], "bump"])


func _collect() -> void:
	for k in humans:
		var p := racers[k]
		if p.stopped():
			continue
		for n in drop_list.size():
			var it: Array = drop_list[n]
			if it[3] or absf(it[0] - p.d) > 1.6 or absf(it[1] - p.x) > 1.6 + p.bubble + p.magnet:
				continue
			if absf(it[2] - p.h) > 2.6:
				continue
			it[3] = true
			taken.append(n)
			p.drops += 1
			p.bubble = minf(1.0, p.bubble + 0.1)
			events.append([k, "drop"])


# ---------- kiriman jaringan ----------

## Keadaan balapan untuk dikirim ke HP tamu.
func pack() -> Array:
	var out := []
	for r in racers:
		out.append([r.d, r.x, r.h, r.vy, r.vx, r.speed, r.bubble, r.air, r.boost, r.flip,
				r.lives, r.drops, r.flips, r.finish, r.ready, r.knock, r.target,
				r.item, r.stun, r.slip, r.shield, r.ink])
	var waits := PackedFloat32Array()
	for b in boxes:
		waits.append(b[2])
	return [phase, time, out, waits, shots, traps]


func unpack(data: Array) -> void:
	phase = data[0]
	time = data[1]
	var list: Array = data[2]
	for i in mini(list.size(), racers.size()):
		var r := racers[i]
		var v: Array = list[i]
		var mine := i == local and phase == Phase.RIDE
		r.d = v[0] if absf(r.d - v[0]) > 4.0 else lerpf(r.d, v[0], 0.5)
		r.x = lerpf(r.x, v[1], 0.25 if mine else 0.6)
		r.h = v[2]
		r.vy = v[3]
		if not mine:
			r.vx = v[4]
		r.speed = v[5]
		r.bubble = v[6]
		r.air = v[7]
		r.boost = v[8]
		r.flip = v[9]
		r.lives = v[10]
		r.drops = v[11]
		r.flips = v[12]
		r.finish = v[13]
		r.ready = v[14]
		r.knock = v[15]
		# setir milik sendiri tidak ditimpa, kecuali didorong lawan
		if not mine or absf(r.knock) > 3.0:
			r.target = v[16]
		r.item = v[17]
		r.stun = v[18]
		r.slip = v[19]
		r.shield = v[20]
		r.ink = v[21]
	for i in mini(data[3].size(), boxes.size()):
		boxes[i][2] = data[3][i]
	shots = data[4]
	traps = data[5]


## Di HP tamu: gerakkan perkiraan di antara kiriman supaya tetap mulus.
func predict(dt: float) -> void:
	if phase != Phase.RIDE:
		return
	for s in shots:
		s[2] += (75.0 if s[1] == Item.RUDAL else 62.0) * dt
	for i in racers.size():
		var r := racers[i]
		if r.stopped():
			continue
		r.d += r.speed * dt
		if i == local:
			slide(r, dt)
		else:
			r.x = clampf(r.x + r.vx * dt, -HALF, HALF)
		if r.air:
			r.vy -= GRAV * dt
			r.h += r.vy * dt
		else:
			r.h = ramp_height(r.d, r.x)
