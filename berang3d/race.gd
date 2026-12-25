extends RefCounted
## Aturan balapan tanpa urusan gambar. Bisa 1 pemain, atau 2 pemain lewat jaringan.
## d = jarak di lintasan, x = posisi samping, h = tinggi di atas salju.

enum Phase { AIM, RIDE, DONE, OVER }
enum Mode { KLASIK, MAHKOTA, GUGUR, OMBAK, TANPA }
enum Item { NONE, RUDAL, BATU, PISANG, LUMPUR, BOM, PETIR, PERISAI, TURBO, TINTA, BEKU, TUKAR, RAKSASA }

const NAMES := ["", "Rudal", "Batu", "Pisang", "Lumpur", "Bom Salju", "Petir", "Perisai", "Turbo", "Tinta", "Es Beku", "Tukar Tempat", "Jadi Raksasa"]
const Maps := preload("res://maps.gd")
const LENGTHS := [2600.0, 3600.0, 2600.0, 6000.0, 2600.0]   # panjang lintasan tiap mode
const CROWN_TIME := 80.0    # lama rebutan mahkota
const OUT_EVERY := 20.0     # sistem gugur: tiap sekian detik yang paling belakang tersingkir
static var LENGTH := 2600.0
const HALF := 13.0          # setengah lebar arena
static var map_no := 0
static var trek := 0      # jalur di dalam tema: 0, 1, 2
static var curve := PackedFloat32Array()   # geseran jalan ke samping tiap 1 m
static var forks: Array = []               # [d awal, d akhir] pulau di tengah jalan
const ISLAND := 3.5                        # setengah lebar pulau
const FORK_LEN := 90.0
# per peta: [besar tikungan, panjang tikungan, lurusan di antaranya, jumlah cabang]
const ROADS := [[15.0, 115.0, 60.0, 3], [17.0, 110.0, 45.0, 3], [19.0, 105.0, 35.0, 4],
		[21.0, 100.0, 22.0, 4], [23.0, 100.0, 12.0, 5],
		[16.0, 130.0, 55.0, 3], [18.0, 100.0, 40.0, 4], [20.0, 95.0, 30.0, 4], [13.0, 75.0, 70.0, 5], [24.0, 140.0, 15.0, 4]]
static var layout := 1       # acakan bentuk tanjakan; sama di kedua HP
var gap_lanes: Array = []    # [d jurang, jalur panah]
static var GAPS: Array = Maps.LIST[0]["gaps"]
const GAP_LEN := 32.0
const RAMP_LEN := 7.0
const RAMP_H := 2.4
const GRAV := 22.0
const BRAKE_RATE := 30.0     # laju yang hilang tiap detik saat rem ditahan
const BRAKE_MIN := 12.0      # rem tidak bisa menghentikan total
const BRAKE_FULL := 2.5      # napas rem penuh (detik)
const DODGE_WARN := 0.7      # jeda sejak serangan "diumumkan" sampai kena; di sinilah tombol elak muncul
const DODGE_EVADE := 0.8     # lama gerakan elak melindungi
const DODGE_COOLDOWN := 2.5
const BOT_DODGE := [0.10, 0.30, 0.50]   # peluang lawan komputer berhasil menghindar
const MAX_SPEED := 60.0    # batas laju turbo; turbo beruntun menumpuk laju dan lama api
const INK_RANGE := 70.0    # tinta hanya mengenai yang dekat (depan atau belakang)
# empat ukuran tanjakan: rendah, sedang, tinggi, raksasa
const RAMP_LENS := [7.0, 7.0, 10.0, 14.0]
const RAMP_HS := [1.2, 2.4, 4.5, 7.5]
const RAMP_UP := [6.0, 0.0, 23.0, 45.0]    # dorongan ke atas; 0 = menurut laju
const RAMP_PATTERN := [1, 2, 0, 3, 1, 0, 2, 1, 3]
const FLIP_TIME := 0.6
const FALL_TIME := 2.6     # lama proses jatuh sebelum muncul di seberang
const BOT_SPEED := [23.0, 26.0, 28.5]   # tingkat musuh: mudah, sedang, sulit
const BOT_SLOW := [-6.0, -4.0, -2.0]    # seberapa mau menunggu pemain
const BOT_CHASE := [1.0, 6.0, 8.0]      # seberapa keras mengejar kalau tertinggal
const BOT_THINK := [2.5, 1.0, 0.45]     # lama mikir sebelum pakai senjata
const WAIT_LAST := 20.0     # sisa waktu untuk pemain kedua setelah yang pertama finis


class Racer:
	var d := 0.0
	var x := 0.0
	var h := 0.0
	var vy := 0.0
	var speed := 0.0
	var bump_wait := 0.0    # jeda sebelum bisa memantul lagi
	var knock := 0.0        # dorongan samping akibat senggolan
	var target := 0.0
	var bubble := 0.0
	var air := false
	var boost := 0.0        # lama semburan api
	var flip := -1.0
	var safe := 0.0
	var vx := 0.0
	var push := 0.0         # tombol panah ditekan: laju ke samping
	var ghost := 0.0        # habis kecebur: kedip-kedip, tidak bisa diserang
	var assist := 0.0       # bantuan belok: 0 = tidak ikut jalan, 1 = ikut penuh
	var flip_rate := 1.0    # pakai "Salto Kilat" dari toko
	var head_start := false # pakai "Turbo Start" dari toko
	var falling := 0.0      # sedang jatuh ke jurang
	var human := false
	var bumps := 0         # berapa kali kena tabrak/kecebur (hanya catatan, tidak ada nyawa)
	var drops := 0
	var flips := 0
	var alert := 0.0       # ada serangan yang akan kena: tombol elak menyala
	var evade := 0.0       # sedang menghindar: serangan berikutnya tidak kena
	var dodge_cd := 0.0
	var braking := false     # tombol rem sedang ditahan
	var skid := false        # rem benar-benar bekerja
	var brake_left := 2.5   # sisa napas rem
	var high_jump := false    # loncatan tinggi: tidak bisa tercebur saat mendarat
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
	var frozen := 0.0       # dibekukan: tidak bisa disetir
	var giant := 0.0        # jadi raksasa: kebal dan dorongannya kuat
	var out := false        # tersingkir (gugur) atau kesapu ombak
	var out_time := 0.0
	var held := 0.0         # lama memegang mahkota

	func stopped() -> bool:
		return finish > 0.0 or out


var kind := Mode.KLASIK
var crown := -1             # pemegang mahkota, -1 = tergeletak di jalan
var crown_d := 90.0
var crown_x := 0.0
var crown_safe := 0.0       # jeda sebelum mahkota bisa direbut lagi
var wave_d := -45.0         # posisi ombak air bah
var out_clock := OUT_EVERY
var level := 1              # tingkat musuh 0..2
var phase := Phase.AIM    # AIM = masih hitung mundur
var count := 3.0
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
var incoming: Array = []    # serangan langsung yang tertunda: [korban, jenis, pemilik, sisa waktu]
var boss := -1                 # nomor pembalap raksasa penjaga (mode Boss), -1 = tidak ada
var boss_clock := 3.0
# mode Tanpa Henti: zona disambung terus, "semangat" yang menentukan kapan berhenti
const ENERGY_MAX := 100.0
const ENERGY_DROP := 4.0      # tiap tetesan
const ENERGY_FLIP := 14.0     # tiap salto sukses
const ENERGY_FALL := 30.0     # jatuh ke jurang
const ENERGY_HIT := 12.0      # menabrak batu
const ENERGY_ZONE := 30.0     # masuk zona baru
const DRAIN_BASE := 3.0       # berkurang tiap detik, makin cepat tiap zona
const DRAIN_ZONE := 0.6
const DRAIN_MAX := 8.0
static var zone := 1
var energy := ENERGY_MAX
var carry_d := 0.0            # jarak dari zona-zona sebelumnya
var zone_done := false
var seen_drops := 0
var seen_flips := 0
var shots: Array = []       # [nomor, jenis, d, x, pemilik, sasaran, sisa umur]
var traps: Array = []       # [nomor, jenis, d, x, pemilik]
var events: Array = []      # [nomor pembalap, kejadian]
var taken: Array[int] = []  # tetesan yang baru diambil pada langkah ini
var wait := 0.0
var next_id := 1
var rng := RandomNumberGenerator.new()

# jalan pintas ke data pemain di HP ini
var drops: int:
	get: return player.drops
var flips: int:
	get: return player.flips
var rank: int:
	get: return position_of(local)


func _init(human_count := 1, bots := 3, mine := 0, map := 0, mode_kind := 0, track := 0) -> void:
	map_no = map
	trek = track
	kind = mode_kind
	LENGTH = LENGTHS[kind]
	# lintasan yang lebih panjang: pola jurang peta diulang
	var gaps: Array = []
	var off := 0.0
	while off < LENGTH:
		for g in Maps.gaps(map, track):
			if off == 0.0 or g + off < LENGTH - 150.0:
				gaps.append(g + off)
		off += 2600.0
	GAPS = gaps
	if kind == Mode.TANPA:
		bots = 0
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
	var bot_places: Array = [-8.0, 8.0, -12.0] if humans == 2 else [-5.0, 5.0, -10.0, 10.0]
	for i in bots:
		var r := Racer.new()
		r.x = bot_places[i]
		r.target = r.x
		r.d = 2.0 + i
		racers.append(r)
	player = racers[local]
	_build()


## Tanjakan di depan jurang: bolong di tengah, hilang di pinggir, atau keduanya.
## Jalur panah kuning selalu ada tanjakannya.
func _gap_ramp(mix: RandomNumberGenerator, g: float, lane: float) -> void:
	var style := mix.randi_range(0, 2)
	var edge := HALF if style == 0 else 9.0
	var spans: Array = [[-edge, edge]]
	if style != 1:
		var holes: Array = [-7.0, 0.0, 7.0]
		holes.erase(lane)
		var hole: float = holes[mix.randi_range(0, 1)]
		spans = [[-edge, hole - 3.5], [hole + 3.5, edge]]
	var size := 2 if GAPS.find(g) % 3 == 2 else 1
	for s in spans:
		if s[1] - s[0] >= 2.0:
			ramps.append([g - RAMP_LENS[size], (s[0] + s[1]) * 0.5, (s[1] - s[0]) * 0.5, size])


static func bend(d: float) -> float:
	if curve.is_empty():
		return 0.0
	var at := clampf(d, 0.0, curve.size() - 2.0)
	var i := int(at)
	return lerpf(curve[i], curve[i + 1], at - i)


static func island(d: float) -> float:
	for f in forks:
		if d > f[0] and d < f[1]:
			return ISLAND * minf(smoothstep(0.0, 18.0, d - f[0]), smoothstep(0.0, 18.0, f[1] - d))
	return 0.0


## Seberapa boleh jalan menikung di titik ini (0 di start, jurang, dan finis).
func _open(d: float) -> float:
	var w := smoothstep(70.0, 100.0, d) * (1.0 - smoothstep(LENGTH - 110.0, LENGTH - 70.0, d))
	for g in GAPS:
		var away := maxf(maxf(g - 70.0 - d, d - (g + GAP_LEN + 15.0)), 0.0)
		w *= smoothstep(0.0, 25.0, away)
	return w


func _make_road() -> void:
	var mix := RandomNumberGenerator.new()
	mix.seed = layout + 7
	var road: Array = ROADS[map_no]
	if trek == 1:    # tikungan lebih tajam dan rapat, lebih banyak cabang
		road = [road[0] * 1.25, road[1] * 0.85, road[2] * 0.4, road[3] + 1]
	curve = PackedFloat32Array()
	var c := 0.0
	var turn := 1.0 if mix.randf() < 0.5 else -1.0
	var left := 0.0        # sisa panjang tikungan yang sedang berjalan
	var rest := 0.0        # sisa lurusan
	for i in int(LENGTH) + 700:
		var open := _open(float(i))
		if left > 0.0:
			var u: float = 1.0 - left / road[1]
			c += turn * road[0] * 6.0 * u * (1.0 - u) / road[1] * open
			left -= 1.0
			if left <= 0.0:
				rest = road[2]
				if mix.randf() < 0.75:
					turn = -turn
				if absf(c) > 45.0:
					turn = -signf(c)
		elif rest > 0.0:
			rest -= 1.0
		elif open >= 1.0:
			left = road[1]
		curve.append(c)
	# cabang: pulau di tengah, jauh dari jurang
	forks = []
	var d := 160.0 + mix.randf_range(0.0, 60.0)
	while d < LENGTH - FORK_LEN - 100.0 and forks.size() < int(road[3] * LENGTH / 2600.0):
		var free := true
		for g in GAPS:
			if d + FORK_LEN > g - 110.0 and d < g + GAP_LEN + 40.0:
				free = false
		if free:
			forks.append([d, d + FORK_LEN])
			d += FORK_LEN + 180.0
		else:
			d += 20.0


## Bersihkan benda yang tertimpa pulau, lalu beri hadiah di tiap cabang.
func _clear_forks() -> void:
	var hit := func(at_d: float, x: float, size: float) -> bool:
		return (island(at_d) > 0.0 or island(at_d + 8.0) > 0.0) and absf(x) < ISLAND + size
	rocks = rocks.filter(func(k): return not hit.call(k[0], k[1], k[2] + 1.0))
	boosts = boosts.filter(func(b): return not hit.call(b[0], b[1], 2.0))
	drop_list = drop_list.filter(func(it): return not hit.call(it[0], it[1], 1.0))
	ramps = ramps.filter(func(r): return not hit.call(r[0], r[1], r[2]))
	boxes = boxes.filter(func(b): return not hit.call(b[0], b[1], 1.5))
	var mix := RandomNumberGenerator.new()
	mix.seed = layout + 19
	for f in forks:
		var side := 1.0 if mix.randf() < 0.5 else -1.0
		boosts.append([f[0] + 40.0, side * 8.5])
		for i in 8:
			drop_list.append([f[0] + 25.0 + i * 5.0, -side * 8.5, 0.0, false])


## Menabrak tepi jalan atau pulau.
func _crash(i: int, away: float) -> void:
	var r := racers[i]
	if r.safe > 0.0:
		return
	r.safe = 1.3
	r.knock += away * 8.0
	if r.shield <= 0.0 and r.giant <= 0.0:
		if r.human and r.bubble >= 0.35:
			r.bubble = 0.0
			events.append([i, "pop"])
		else:
			r.speed *= 0.55
			_drop_crown(i)
			if r.human:
				_lose(i, "hit")


func _walls(i: int, before: float) -> void:
	var r := racers[i]
	if r.h > 1.5:
		return
	# yang dihitung tabrakan hanya ujung pulau dari depan; menempel di pinggir aman
	for f in forks:
		var post: float = f[0] + 2.0
		if before < post and r.d >= post and absf(r.x) < 2.0:
			_crash(i, 1.0 if r.x >= 0.0 else -1.0)
	var w := island(r.d)
	if w > 0.3 and absf(r.x) < w + 0.7:
		var side := 1.0 if r.x >= 0.0 else -1.0
		r.x = side * (w + 0.7)
		r.target = r.x


func _build() -> void:
	_make_road()
	var map := RandomNumberGenerator.new()
	map.seed = 21 + map_no * 17 + trek * 101
	var mix := RandomNumberGenerator.new()
	mix.seed = layout
	for g in GAPS:
		var lane: float = [-7.0, 0.0, 7.0][mix.randi_range(0, 2)]
		_gap_ramp(mix, g, lane)
		gap_lanes.append([g, lane])
		boosts.append([g - 34.0, lane])
		for i in 4:
			drop_list.append([g + 4.0 + i * 5.0, lane, 3.6, false])
	var d := 45.0
	var n := 0
	var jumps := trek    # urutan ukuran tanjakan
	while d < LENGTH - 60.0:
		var near := false
		for g in GAPS:
			if d > g - 55.0 and d < g + GAP_LEN + 30.0:
				near = true
		if near:
			d += 12.0
			continue
		var x := map.randf_range(-10.0, 10.0)
		# peta sulit: lebih sering ada rintangan
		if (Maps.LIST[map_no]["rocks"] > 1 or trek == 2) and n % 6 == 2:
			rocks.append([d + 13.0, map.randf_range(-12.0, 12.0), 1.2])
		match n % 6:
			0, 3:
				for i in 6:
					drop_list.append([d + i * 3.0, x, 0.0, false])
			1, 4:
				rocks.append([d, x, map.randf_range(1.0, 1.7)])
				rocks.append([d + 6.0, clampf(-x + map.randf_range(-3, 3), -11, 11), 1.2])
			2:
				boosts.append([d, x])
			5:
				var size: int = RAMP_PATTERN[jumps % RAMP_PATTERN.size()]
				jumps += 1
				if d > LENGTH - 300.0:    # dekat garis akhir: jangan sampai finis selagi melayang
					size = mini(size, 1)
				ramps.append([d, x, 3.2, size])
				var lip: float = d + RAMP_LENS[size]
				if size < 2:
					for i in 3:
						drop_list.append([lip + 5.0 + i * 5.0, x, 3.0 if size == 1 else 1.5, false])
				else:    # tetesan mengikuti lengkung loncatan
					for i in 5:
						var at_t := 0.25 + i * 0.3 * (size - 1)
						drop_list.append([lip + 38.0 * at_t, x, RAMP_HS[size] + RAMP_UP[size] * at_t - 0.5 * GRAV * at_t * at_t, false])
		if kind == Mode.TANPA and n % 6 == 3 and map.randf() < minf(0.85, 0.2 * zone):
			rocks.append([d + 10.0, map.randf_range(-11.0, 11.0), 1.3])
		d += 26.0
		n += 1
	# barisan kotak misteri
	var at_d := 110.0
	while at_d < LENGTH - 60.0:
		var blocked := false
		for g in GAPS:
			if at_d > g - 30.0 and at_d < g + GAP_LEN + 20.0:
				blocked = true
		if not blocked:
			for x in [-8.0, 0.0, 8.0]:
				boxes.append([at_d, x, 0.0])
		at_d += 135.0
	_clear_forks()
	_space_boosts()
	if kind == Mode.TANPA:    # tanpa senjata: tidak ada kotak misteri
		boxes.clear()


## Panah turbo tidak boleh berurutan dekat; panah jurang diutamakan.
func _space_boosts() -> void:
	var keep: Array = []
	for gl in gap_lanes:
		keep.append([gl[0] - 34.0, gl[1]])
	boosts.sort_custom(func(a, b): return a[0] < b[0])
	for b in boosts:
		if keep.all(func(k): return absf(k[0] - b[0]) > 80.0):
			keep.append(b)
	boosts = keep


static func in_gap(d: float) -> bool:
	for g in GAPS:
		if d > g and d < g + GAP_LEN:
			return true
	return false


## Tinggi permukaan tanjakan di titik ini.
func ramp_height(d: float, x: float) -> float:
	for r in ramps:
		var length: float = RAMP_LENS[r[3]]
		if d >= r[0] and d < r[0] + length and absf(x - r[1]) <= r[2]:
			return RAMP_HS[r[3]] * (d - r[0]) / length
	return 0.0


## Hitungan habis: semua pembalap meluncur bersamaan.
func go() -> void:
	for k in racers.size():
		var other := racers[k]
		other.speed = 34.0 if other.human else BOT_SPEED[level] + k - humans
	for other in racers:
		if other.head_start:
			other.speed = 50.0
			other.boost = 3.0
	count = 0.0
	phase = Phase.RIDE

func steer(dx: float, i := -1) -> void:
	var r: Racer = player if i < 0 else racers[i]
	r.target = clampf(clampf(r.target + dx, r.x - 2.0, r.x + 2.0), -HALF, HALF)


func flip(i := -1) -> bool:
	var r: Racer = player if i < 0 else racers[i]
	if phase != Phase.RIDE or not r.air or r.falling > 0.0 or r.flip >= 0.0 or r.stopped():
		return false
	r.flip = 0.0
	return true


## Nilai urutan: yang finis duluan, lalu yang paling jauh; sisanya menurut jarak.
func _score(r: Racer) -> float:
	if kind == Mode.MAHKOTA:
		return r.held * 100000.0 + r.d * 0.001
	if kind == Mode.GUGUR and r.out:
		return -100000.0 + r.out_time
	if r.finish > 0.0:
		return 100000.0 - r.finish
	return r.d


## Skor mode Tanpa Henti: jarak + tetesan + salto.
func score() -> int:
	var me := racers[0]
	return int(carry_d + me.d) + me.drops * 5 + me.flips * 40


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
	if phase != Phase.RIDE or r.item == Item.NONE or r.stopped() or r.falling > 0.0:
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
					_incoming(k, "bom", who)
		Item.PETIR:
			for k in racers.size():
				if k != who and racers[k].d > r.d:
					_incoming(k, "petir", who)
		Item.PERISAI:
			r.shield = 7.0
		Item.TURBO:
			r.speed = minf(MAX_SPEED, r.speed + 18.0)
			r.boost = minf(r.boost + 2.2, 5.0)
		Item.BEKU:
			var ahead := _ahead_of(who)
			if ahead >= 0:
				_incoming(ahead, "beku", who)
		Item.TUKAR:
			_swap(who)
		Item.RAKSASA:
			r.giant = 6.0
		Item.TINTA:
			for k in racers.size():
				if k != who and absf(racers[k].d - r.d) < INK_RANGE and not racers[k].stopped() and racers[k].shield <= 0.0 and racers[k].ghost <= 0.0:
					_incoming(k, "tinta", who)
	events.append([who, "pakai"])
	return true


## Tukar tempat dengan pembalap terdekat di depan; kalau tidak ada, jadi turbo.
func _swap(who: int) -> void:
	var me := racers[who]
	var k := _ahead_of(who)
	if k < 0 or racers[k].falling > 0.0:
		me.speed = minf(MAX_SPEED, me.speed + 18.0)
		me.boost = minf(me.boost + 2.2, 5.0)
		return
	var other := racers[k]
	if other.shield > 0.0 or other.giant > 0.0:
		events.append([k, "tahan"])
		return
	_incoming(k, "tukar", who)


## Tukar tempat benar-benar terjadi (setelah jeda untuk menghindar).
func _swap_do(who: int, k: int) -> void:
	var me := racers[who]
	var other := racers[k]
	if other.stopped() or other.falling > 0.0 or me.stopped():
		return
	var d := me.d
	var x := me.x
	me.d = other.d
	me.x = other.x
	other.d = d
	other.x = x
	for r in [me, other]:
		r.target = r.x
		r.h = 0.0
		r.vy = 0.0
		r.air = false
		r.flip = -1.0
		r.safe = 1.0
	events.append([who, "tukar_pakai"])
	events.append([k, "tukar"])


## Kalau senjata dipencet sekarang: "" = manjur, selain itu alasan singkat kenapa tidak kena.
func weapon_block(who: int) -> String:
	var me := racers[who]
	var k := _ahead_of(who)
	match me.item:
		Item.TUKAR:
			if k < 0 or racers[k].falling > 0.0:
				return "Jadi turbo"    # tidak ada yang bisa ditukar
			if racers[k].giant > 0.0:
				return "Raksasa!"
			if racers[k].shield > 0.0:
				return "Perisai!"
		Item.RUDAL:
			if k < 0:
				return "Tidak ada"
			if racers[k].d - me.d > 180.0:
				return "Kejauhan"
			return _guard(k)
		Item.BEKU:
			return "Tidak ada" if k < 0 else _guard(k)
		Item.BATU:    # meluncur lurus: harus ada lawan di depan yang sejalur
			return _any_hit(who, 2.0, 55.0, 2.0, "Belum pas")
		Item.BOM:
			return _any_hit(who, -6.0, 40.0, 99.0, "Kejauhan")
		Item.PETIR:
			return _any_hit(who, 0.0, 1.0e6, 99.0, "Tidak ada")
		Item.PISANG, Item.LUMPUR:    # ditaruh di belakang
			for i in racers.size():
				var gap := me.d - racers[i].d
				if i != who and not racers[i].stopped() and gap > 0.0 and gap < 60.0:
					return ""
			return "Belakang sepi"
		Item.TINTA:
			return _any_hit(who, -INK_RANGE, INK_RANGE, 99.0, "Kejauhan")
	return ""


## Alasan serangan ke pembalap k tidak mempan.
func _guard(k: int) -> String:
	var r := racers[k]
	if r.giant > 0.0:
		return "Raksasa!"
	if r.shield > 0.0:
		return "Perisai!"
	if r.ghost > 0.0:
		return "Tembus"
	if r.bubble >= 0.35:
		return "Gelembung!"
	return ""


## Cukup satu lawan dalam jangkauan yang mempan.
func _any_hit(who: int, near: float, far: float, lane: float, none: String) -> String:
	var why := none
	for i in racers.size():
		var gap := racers[i].d - racers[who].d
		if i == who or racers[i].stopped() or gap <= near or gap >= far or absf(racers[i].x - racers[who].x) >= lane:
			continue
		why = _guard(i)
		if why == "":
			break
	return why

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


## Serangan langsung ke pemain manusia diumumkan dulu; komputer langsung kena (kadang menghindar).
func _incoming(k: int, why: String, by: int) -> void:
	if racers[k].human:
		incoming.append([k, why, by, DODGE_WARN])
		racers[k].alert = maxf(racers[k].alert, DODGE_WARN)
	else:
		_strike(k, why, by)


## Serangan mendarat: bisa luput kalau korban sedang menghindar.
func _strike(k: int, why: String, by: int) -> void:
	var r := racers[k]
	if r.stopped() or r.ghost > 0.0:
		return
	if why == "tukar":
		if _dodged(k, by):
			return
		_swap_do(by, k)
	elif why == "tinta":
		if r.shield > 0.0 or r.giant > 0.0 or _dodged(k, by):
			return
		events.append([by, "kena:%d:tinta" % k])
		if r.human:
			r.ink = 3.5
			events.append([k, "tinta"])
		else:
			r.slip = 1.2
	elif not _dodged(k, by):
		_hit(k, why, by)


## True kalau korban berhasil menghindar (pemain: lagi dalam gerakan elak; komputer: acak).
func _dodged(k: int, by: int) -> bool:
	var r := racers[k]
	if r.evade > 0.0:
		r.evade = 0.0
		events.append([k, "selamat"])
		events.append([by, "luput"])
		return true
	if not r.human and r.stun <= 0.0 and rng.randf() < BOT_DODGE[level]:
		events.append([k, "elak"])
		events.append([k, "selamat"])
		events.append([by, "luput"])
		r.knock += 6.0 if r.x < 0.0 else -6.0
		return true
	return false


## Tahan atau lepas rem.
func brake(on: bool, i := -1) -> void:
	var who := local if i < 0 else i
	racers[who].braking = on


## Tombol elak: hanya jalan kalau ada serangan yang akan kena.
func dodge(i := -1) -> bool:
	var who := local if i < 0 else i
	var r := racers[who]
	if phase != Phase.RIDE or r.alert <= 0.0 or r.dodge_cd > 0.0 or r.stopped() or r.falling > 0.0:
		return false
	r.evade = DODGE_EVADE
	r.dodge_cd = DODGE_COOLDOWN
	r.alert = 0.0
	r.knock += 7.0 if r.x < 0.0 else -7.0
	events.append([who, "elak"])
	return true


func _shot(what: int, d: float, x: float, who: int, target: int, life: float) -> void:
	shots.append([next_id, what, d, x, who, target, life])
	next_id += 1


## Kena serangan: perisai menahan, gelembung pecah, selain itu melambat.
func _hit(k: int, why: String, by := -1) -> void:
	var r := racers[k]
	if r.stopped() or r.ghost > 0.0:
		return
	if r.shield > 0.0 or r.giant > 0.0:
		events.append([k, "tahan"])
		return
	if r.bubble >= 0.35:
		r.bubble = 0.0
		events.append([k, "pop"])
		return
	r.hurt = 7.0
	_drop_crown(k)
	if why == "beku":
		r.frozen = 2.0
		r.stun = 2.0
		r.speed *= 0.3
	elif why == "pisang":
		r.slip = 1.3
		r.speed *= 0.7
	else:
		r.stun = 1.4
		r.speed *= 0.4 if why != "lumpur" else 0.5
	events.append([k, why])
	if by >= 0 and by != k:    # pemasang boleh mengintip korbannya
		events.append([by, "kena:%d:%s" % [k, why]])


func _weapons(dt: float) -> void:
	for inc in incoming.duplicate():
		inc[3] -= dt
		var victim: Racer = racers[inc[0]]
		victim.alert = maxf(victim.alert, maxf(inc[3], 0.0))
		if inc[3] <= 0.0:
			incoming.erase(inc)
			_strike(inc[0], inc[1], inc[2])
	for s in shots:
		for k in racers.size():
			var rv := racers[k]
			if not rv.human:
				continue
			var gap: float = rv.d - s[2]
			var closing: float = (75.0 if s[1] == Item.RUDAL else 62.0) - rv.speed
			if k != s[4] and gap > 0.0 and closing > 1.0 and gap / closing < 0.9 and absf(rv.x - s[3]) < 4.0 and not rv.stopped():
				rv.alert = maxf(rv.alert, 0.15)
	for b in boxes:
		b[2] = maxf(0.0, b[2] - dt)
		if b[2] > 0.0:
			continue
		for k in racers.size():
			var r := racers[k]
			if r.stopped() or r.falling > 0.0 or absf(b[0] - r.d) > 1.8 or absf(b[1] - r.x) > 2.0 or r.h > 3.0:
				continue
			b[2] = 3.0
			if r.item == Item.NONE:
				r.item = _lucky(k)
				r.think = rng.randf_range(0.8, 3.0) * BOT_THINK[level]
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
			if k == s[4] or r.stopped() or r.ghost > 0.0:
				continue
			if absf(r.d - s[2]) < 2.2 and absf(r.x - s[3]) < 1.9:
				if _dodged(k, s[4]):
					gone = true
					break
				_hit(k, "rudal" if s[1] == Item.RUDAL else "batu", s[4])
				r.knock += 7.0 if r.x >= s[3] else -7.0
				gone = true
				break
		if gone:
			shots.erase(s)
	for p in traps.duplicate():
		for k in racers.size():
			var r := racers[k]
			if r.stopped() or r.air or r.ghost > 0.0 or absf(r.d - p[2]) > 1.5 or absf(r.x - p[3]) > 1.8:
				continue
			_hit(k, "pisang" if p[1] == Item.PISANG else "lumpur", p[4])
			traps.erase(p)
			break


## Yang tertinggal dapat senjata lebih galak, yang di depan lebih banyak pertahanan.
func _lucky(k: int) -> int:
	var front := [Item.PISANG, Item.LUMPUR, Item.PERISAI, Item.BATU, Item.TINTA, Item.TURBO, Item.RAKSASA]
	var back := [Item.RUDAL, Item.RUDAL, Item.BOM, Item.PETIR, Item.TURBO, Item.BATU, Item.TINTA, Item.PERISAI,
			Item.BEKU, Item.BEKU, Item.TUKAR, Item.TUKAR, Item.RAKSASA]
	var pool: Array = front if position_of(k) == 1 else back
	return pool[rng.randi_range(0, pool.size() - 1)]


# ---------- jalannya balapan ----------

func step(dt: float) -> void:
	# pemakaian senjata di sela langkah ikut terkirim pada langkah ini
	taken.clear()
	if phase != Phase.RIDE:
		events.clear()
		if phase == Phase.AIM:
			count -= dt
			if count <= 0.0:
				go()
		return
	time += dt
	_boss_think(dt)
	for i in racers.size():
		var r := racers[i]
		if r.stopped():
			continue
		_move(i, dt)
		if kind == Mode.TANPA:
			if r.d >= LENGTH - 40.0 and r.human and not r.stopped():
				zone_done = true
		elif r.d >= LENGTH and not r.stopped():
			r.finish = time
			if r.human:
				events.append([i, "win"])
	_rules(dt)
	_bump()
	_collect()
	_weapons(dt)
	_check_end(dt)


## Raksasa penjaga: selalu kebal; menaruh jebakan kalau pemain di depannya, menembak kalau di belakangnya.
func _boss_think(dt: float) -> void:
	if boss < 0 or boss >= racers.size():
		return
	var b := racers[boss]
	b.giant = maxf(b.giant, 2.0)
	boss_clock -= dt
	if boss_clock > 0.0 or b.stopped():
		return
	boss_clock = 3.5
	var p := racers[local]
	if p.d > b.d + 6.0:
		traps.append([next_id, Item.PISANG if rng.randf() < 0.5 else Item.LUMPUR, b.d - 3.0, b.x, boss])
		next_id += 1
	elif b.d > p.d + 6.0 and not p.stopped():
		_shot(Item.RUDAL, b.d, b.x, boss, local, 4.0)


## Mahkota direbut oleh pembalap k.
func _take_crown(k: int) -> void:
	if crown >= 0 and racers[crown].human:
		events.append([crown, "lepas"])
	crown = k
	crown_safe = 1.5
	if racers[k].human:
		events.append([k, "mahkota"])


## Pemegang kena masalah: mahkota terlempar ke depan, siapa saja boleh memungut.
func _drop_crown(i: int) -> void:
	if kind != Mode.MAHKOTA or crown != i:
		return
	if racers[i].human:
		events.append([i, "lepas"])
	crown = -1
	crown_safe = 0.8
	_place_crown(racers[i].d + 30.0)


func _place_crown(d: float) -> void:
	crown_d = d
	for g in GAPS:
		if crown_d > g - 12.0 and crown_d < g + GAP_LEN + 8.0:
			crown_d = g + GAP_LEN + 14.0
	crown_x = rng.randf_range(-6.0, 6.0)
	if island(crown_d) > 0.0:
		crown_x = 8.5 if crown_x >= 0.0 else -8.5


## Kelangsungan mode khusus: mahkota, gugur, ombak.
func _rules(dt: float) -> void:
	match kind:
		Mode.MAHKOTA:
			crown_safe = maxf(0.0, crown_safe - dt)
			if crown >= 0:
				if racers[crown].stopped():
					crown = -1
					_place_crown(racers[0].d + 30.0)
				else:
					racers[crown].held += dt
					return
			var back := INF
			var front := 0.0
			for k in racers.size():
				var r := racers[k]
				if r.stopped():
					continue
				back = minf(back, r.d)
				front = maxf(front, r.d)
				if crown_safe <= 0.0 and r.falling <= 0.0 and r.h < 3.0 and absf(r.d - crown_d) < 2.5 and absf(r.x - crown_x) < 2.6:
					_take_crown(k)
					return
			if back != INF and crown_d < back - 6.0:    # terlewat semua: pindah ke depan
				_place_crown(front + 35.0)
		Mode.GUGUR:
			out_clock -= dt
			var alive: Array = []
			for k in racers.size():
				if not racers[k].stopped():
					alive.append(k)
			if out_clock <= 0.0 and alive.size() > 1:
				out_clock = OUT_EVERY
				var last: int = alive[0]
				for k in alive:
					if racers[k].d < racers[last].d:
						last = k
				_eliminate(last)
				alive.erase(last)
			var finisher := racers.any(func(r): return r.finish > 0.0)
			if alive.size() == 1 and not finisher:
				racers[alive[0]].finish = time        # tinggal satu: dia pemenangnya
				if racers[alive[0]].human:
					events.append([alive[0], "win"])
		Mode.TANPA:
			var me := racers[0]
			if not me.stopped():
				energy += (me.drops - seen_drops) * ENERGY_DROP + (me.flips - seen_flips) * ENERGY_FLIP
				seen_drops = me.drops
				seen_flips = me.flips
				var drain := 0.0 if me.falling > 0.0 else minf(DRAIN_MAX, DRAIN_BASE + DRAIN_ZONE * (zone - 1))
				energy = minf(ENERGY_MAX, energy) - drain * dt
				if energy <= 0.0:
					energy = 0.0
					_eliminate(0)
		Mode.OMBAK:
			var speed := minf(44.0, 18.0 + time * 0.12)
			wave_d += speed * dt
			var near := INF
			for k in humans:
				if not racers[k].stopped():
					near = minf(near, racers[k].d)
			if near != INF:        # ombak tidak pernah tertinggal jauh
				wave_d = maxf(wave_d, near - 85.0)
			for k in racers.size():
				var r := racers[k]
				if not r.stopped() and time > 3.0 and wave_d >= r.d:
					_eliminate(k)


func _eliminate(k: int) -> void:
	var r := racers[k]
	r.out = true
	r.out_time = time
	r.speed = 0.0
	r.item = Item.NONE
	events.append([k, "keluar"])


## Jarak ombak di belakang pembalap (meter).
func wave_gap(i: int) -> float:
	return maxf(0.0, racers[i].d - wave_d)


func _check_end(dt: float) -> void:
	var left := 0
	var finished := false
	for k in humans:
		if not racers[k].stopped():
			left += 1
		if racers[k].finish > 0.0:
			finished = true
	if kind == Mode.MAHKOTA:
		if time >= CROWN_TIME or left == 0:
			phase = Phase.DONE
		return
	if kind != Mode.KLASIK and left == 0:
		phase = Phase.DONE
		return
	if kind == Mode.OMBAK:
		return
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
	if n == 0 and level > 0:
		for k in humans:
			if absf(r.d - racers[k].d) < 8.0:
				want = racers[k].x
	if level == 2:    # musuh sulit ikut mengejar panah turbo
		for b in boosts:
			if b[0] - r.d > 0.0 and b[0] - r.d < 40.0 and absf(b[1] - r.x) < 9.0:
				want = b[1]
	if r.item == Item.NONE:
		for b in boxes:
			if b[2] <= 0.0 and b[0] - r.d > 0.0 and b[0] - r.d < 14.0 and absf(b[1] - r.x) < 6.0:
				want = b[1]
	for k in ([] if level == 0 and n % 2 == 0 else rocks):   # musuh mudah suka menabrak
		var ahead: float = k[0] - r.d
		if ahead > 0.0 and ahead < 18.0 and absf(k[1] - want) < k[2] + 1.6:
			want = k[1] + (4.0 if want >= k[1] else -4.0)
	for f in forks:
		if r.d > f[0] - 50.0 and r.d < f[1] and absf(want) < ISLAND + 3.0:
			want = (1.0 if r.x >= 0.0 else -1.0) * (ISLAND + 4.0)
	for gl in gap_lanes:
		if r.d > gl[0] - 100.0 and r.d < gl[0]:
			want = gl[1]
	if kind == Mode.MAHKOTA and crown != i:
		if crown < 0 and crown_d - r.d > 0.0 and crown_d - r.d < 45.0:
			want = crown_x
		elif crown >= 0 and absf(racers[crown].d - r.d) < 9.0 and level > 0:
			want = racers[crown].x
	r.target = clampf(want, -HALF + 1.0, HALF - 1.0)


## Gerak ke samping; dipakai juga oleh HP tamu supaya setirnya terasa langsung.
static func slide(r: Racer, dt: float) -> void:
	var old_x := r.x
	var reach := 16.0 if r.human else 8.0
	if r.push != 0.0:
		r.target = clampf(r.x + r.push / 9.0, -HALF, HALF)
	var steer_v := clampf((r.target - r.x) * (9.0 if r.human else 6.0), -reach, reach)
	if r.frozen > 0.0:    # beku: tidak bisa belok
		steer_v = 0.0
	if r.slip > 0.0:    # tergelincir: setir tidak menurut
		steer_v = sin(r.slip * 11.0) * 12.0
	r.x += (steer_v + r.knock) * dt
	r.target = clampf(r.target + r.knock * dt, -HALF, HALF)
	r.knock *= exp(-2.4 * dt)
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
	r.ghost = maxf(0.0, r.ghost - dt)
	r.bump_wait = maxf(0.0, r.bump_wait - dt)
	r.boost = maxf(0.0, r.boost - dt)
	r.hurt = maxf(0.0, r.hurt - dt)
	r.stun = maxf(0.0, r.stun - dt)
	r.slip = maxf(0.0, r.slip - dt)
	r.shield = maxf(0.0, r.shield - dt)
	r.ink = maxf(0.0, r.ink - dt)
	r.frozen = maxf(0.0, r.frozen - dt)
	r.giant = maxf(0.0, r.giant - dt)
	r.alert = maxf(0.0, r.alert - dt)
	r.evade = maxf(0.0, r.evade - dt)
	r.dodge_cd = maxf(0.0, r.dodge_cd - dt)
	if r.falling > 0.0:
		_sink(i, dt)
		return
	slide(r, dt)
	var cruise := 22.0 + 5.0 * r.bubble
	if kind == Mode.TANPA:
		cruise += minf(14.0, (zone - 1) * 2.5)    # makin jauh makin kencang
	if not r.human:
		# sedikit karet gelang supaya selalu ada lawan di dekat pemain
		cruise = BOT_SPEED[level] + clampf((_leader() - r.d) * 0.12, BOT_SLOW[level], BOT_CHASE[level])
	if kind == Mode.OMBAK and not r.human:
		cruise = BOT_SPEED[level]
	if kind == Mode.MAHKOTA and crown >= 0:
		if crown == i:
			cruise -= 1.5            # pemegang agak berat, supaya bisa dikejar
		else:
			var lead: float = racers[crown].d - r.d
			if r.human:
				cruise += clampf(lead * 0.15, 0.0, 6.0)
			else:
				cruise = racers[crown].speed + clampf(lead * 0.3, -6.0, 8.0)
	if r.stun > 0.0:
		cruise = 14.0
	if r.ghost > 0.0:
		cruise = 16.0
	r.skid = false
	if r.braking and not r.air and r.brake_left > 0.0 and r.stun <= 0.0 and r.frozen <= 0.0:
		r.skid = true
		r.brake_left = maxf(0.0, r.brake_left - dt)
		r.speed = minf(r.speed, maxf(BRAKE_MIN, r.speed - BRAKE_RATE * dt))
		r.boost = 0.0
	else:
		r.brake_left = minf(BRAKE_FULL, r.brake_left + dt * 0.8)
	if not r.air and not r.skid:
		r.speed += (cruise - r.speed) * minf(1.0, dt * 0.5)
	var before := r.d
	r.d += r.speed * dt
	if r.human:
		_drift(r, before)
	_walls(i, before)

	if r.flip >= 0.0:
		r.flip += dt * r.flip_rate
		if r.flip >= FLIP_TIME:
			r.flip = -1.0
			r.flips += 1
			r.speed = minf(MAX_SPEED, maxf(r.speed + 12.0, 40.0))   # hadiah salto: turbo
			r.boost = minf(r.boost + 1.6, 4.0)
			events.append([i, "flip"])

	if r.air:
		if not r.human:
			_bot_flip(r, dt)
		var h_before := r.h
		r.vy -= GRAV * dt
		r.h += r.vy * dt
		if r.vy < 0.0 and not in_gap(r.d):
			var top := ramp_height(r.d, r.x)
			if top > 0.0 and r.h <= top:
				# turun di atas tanjakan: mendarat di permukaannya, lalu lanjut menanjak
				_land(i)
				r.h = top
				return
		if r.h <= 0.0:
			if in_gap(r.d):
				if r.h < -5.0:
					_fall(i)
			elif r.h < -1.0 and h_before <= 0.0:    # menabrak dinding seberang
				_fall(i)
			else:
				_land(i)
		return

	# Di atas salju.
	for ramp in ramps:
		var size: int = ramp[3]
		var lip: float = ramp[0] + RAMP_LENS[size]
		if before < lip and r.d >= lip and absf(r.x - ramp[1]) <= ramp[2]:
			r.air = true
			r.h = RAMP_HS[size]
			r.high_jump = size >= 2
			if not r.human and in_gap(lip + 1.0):
				r.speed = maxf(r.speed, 40.0)
			r.vy = r.speed * 0.35 if RAMP_UP[size] == 0.0 else float(RAMP_UP[size])
			events.append([i, "jump"])
			return
	r.h = ramp_height(r.d, r.x)
	if in_gap(r.d):
		r.air = true
		r.vy = 0.0
		return
	for b in boosts:
		if before < b[0] and r.d >= b[0] and absf(r.x - b[1]) < 3.0:
			r.speed = minf(MAX_SPEED, maxf(r.speed + 14.0, 40.0))
			r.boost = minf(r.boost + 1.6, 4.0)
			events.append([i, "boost"])
	if r.safe > 0.0 or r.shield > 0.0 or r.giant > 0.0:
		return
	for k in rocks:
		if absf(r.d - k[0]) < k[2] + 0.4 and absf(r.x - k[1]) < k[2] + 0.5:
			r.safe = 1.2
			r.knock += 8.0 if r.x >= k[1] else -8.0
			if r.human and r.bubble >= 0.35:
				r.bubble = 0.0
				events.append([i, "pop"])
			else:
				r.speed *= 0.45
				_drop_crown(i)
				if r.human:
					_lose(i, "hit")


## Lawan komputer ikut salto kalau waktu melayangnya masih cukup untuk mendarat tegak.
func _bot_flip(r: Racer, dt: float) -> void:
	if r.flip >= 0.0 or r.falling > 0.0 or r.stopped() or r.frozen > 0.0:
		return
	var left := (r.vy + sqrt(maxf(0.0, r.vy * r.vy + 2.0 * GRAV * r.h))) / GRAV
	var spare: float = [0.5, 0.25, 0.12][level]
	var eager: float = [1.5, 4.0, 10.0][level]
	if left > FLIP_TIME / r.flip_rate + spare and rng.randf() < eager * dt:
		r.flip = 0.0


static func _drift(r: Racer, before: float) -> void:
	var shift := (bend(before) - bend(r.d)) * (1.0 - r.assist)
	r.x = clampf(r.x + shift, -HALF, HALF)
	r.target = clampf(r.target + shift, -HALF, HALF)


func _land(i: int) -> void:
	var r := racers[i]
	r.air = false
	r.high_jump = false
	r.h = 0.0
	r.vy = 0.0
	if r.flip >= 0.0:
		r.flip = -1.0
		r.speed *= 0.6
		events.append([i, "tumble"])
	else:
		events.append([i, "land"])


## Kecebur: jatuh dulu sampai dasar, baru muncul di seberang. Waktu yang terbuang bikin tertinggal.
func _fall(i: int) -> void:
	var r := racers[i]
	for g in GAPS:
		if r.d > g - 5.0 and r.d < g + GAP_LEN + 12.0:
			r.d = clampf(r.d, g + 3.0, g + GAP_LEN - 4.0)
			break
	r.falling = FALL_TIME
	r.high_jump = false
	r.air = true
	r.vy = minf(r.vy, -3.0)
	r.flip = -1.0
	r.speed = 3.0
	r.knock = 0.0
	r.safe = FALL_TIME + 3.0
	r.ghost = FALL_TIME + 3.0
	r.bubble = 0.0
	_drop_crown(i)
	if r.human:
		_lose(i, "fall")


func _sink(i: int, dt: float) -> void:
	var r := racers[i]
	var before := r.h
	_drop_down(r, dt)
	if before > -19.0 and r.h <= -19.0:
		events.append([i, "byur"])
	r.falling -= dt
	if r.falling <= 0.0:
		_climb_out(r)


static func _drop_down(r: Racer, dt: float) -> void:
	r.vy -= GRAV * 0.7 * dt
	r.h = maxf(r.h + r.vy * dt, -20.0)
	r.d += r.speed * dt


func _climb_out(r: Racer) -> void:
	for g in GAPS:
		if r.d > g and r.d < g + GAP_LEN:
			r.d = g + GAP_LEN + 4.0
			break
	r.falling = 0.0
	r.h = 0.0
	r.vy = 0.0
	r.air = false
	r.speed = 16.0
	r.x = clampf(r.x, -9.0, 9.0)
	r.target = r.x

func _lose(i: int, why: String) -> void:
	var r := racers[i]
	r.bumps += 1
	if kind == Mode.TANPA and r.human:
		energy = maxf(0.0, energy - (ENERGY_FALL if why == "fall" else ENERGY_HIT))
	events.append([i, why])


## Senggolan: yang lebih kencang dan bergelembung besar mendorong lebih kuat.
func _bump() -> void:
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a := racers[i]
			var b := racers[j]
			if a.stopped() or b.stopped() or a.ghost > 0.0 or b.ghost > 0.0:
				continue
			var dx := b.x - a.x
			var dd := b.d - a.d
			var reach := 2.9 if a.giant > 0.0 or b.giant > 0.0 else 1.7
			if absf(dx) > reach or absf(dd) > reach + 0.1 or absf(a.h - b.h) > 1.5:
				continue
			var side := signf(dx) if dx != 0.0 else 1.0
			# dipisahkan sedikit demi sedikit supaya tidak meloncat
			var soft := maxf(0.0, 1.7 - absf(dx)) * 0.12
			a.x = clampf(a.x - side * soft, -HALF, HALF)
			b.x = clampf(b.x + side * soft, -HALF, HALF)
			if a.bump_wait > 0.0 or b.bump_wait > 0.0:
				continue
			a.bump_wait = 0.3
			b.bump_wait = 0.3
			var pa := a.speed * (1.0 + a.bubble) + absf(a.vx)
			var pb := b.speed * (1.0 + b.bubble) + absf(b.vx)
			# makin kencang saling mendekat, makin jauh pantulannya
			var force := 18.0 + maxf(0.0, (a.vx - b.vx) * side) * 1.2
			var ka := force * pb / (pa + pb)
			var kb := force * pa / (pa + pb)
			if kind == Mode.MAHKOTA and crown_safe <= 0.0 and (crown == i or crown == j):
				_take_crown(j if crown == i else i)
			if a.giant > 0.0 and b.giant <= 0.0:
				ka = 0.0
				kb = force * 1.8
			elif b.giant > 0.0 and a.giant <= 0.0:
				kb = 0.0
				ka = force * 1.8
			a.knock -= side * ka
			b.knock += side * kb
			if absf(dd) > 0.6:    # tabrak dari belakang: yang depan terdorong maju
				var front := b if dd > 0.0 else a
				var rear := a if dd > 0.0 else b
				front.speed += 3.0
				rear.speed -= 3.0
			for pair in [[i, a], [j, b]]:
				if pair[1].human:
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
				0, r.drops, r.flips, r.finish, r.ready, r.knock, r.target,
				r.item, r.stun, r.slip, r.shield, r.ink, r.ghost, r.falling, r.assist, r.out, r.out_time, r.held, r.frozen, r.giant, r.alert, r.brake_left, r.skid])
	var waits := PackedFloat32Array()
	for b in boxes:
		waits.append(b[2])
	return [phase, time, out, waits, shots, traps, count, [wave_d, crown, crown_d, crown_x, out_clock]]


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
		r.ghost = v[22]
		r.falling = v[23]
		if not mine:
			r.assist = v[24]
		r.out = v[25]
		r.out_time = v[26]
		r.held = v[27]
		r.frozen = v[28]
		r.giant = v[29]
		r.alert = v[30]
		r.brake_left = v[31]
		r.skid = v[32]
	for i in mini(data[3].size(), boxes.size()):
		boxes[i][2] = data[3][i]
	shots = data[4]
	traps = data[5]
	count = data[6]
	wave_d = data[7][0]
	crown = data[7][1]
	crown_d = data[7][2]
	crown_x = data[7][3]
	out_clock = data[7][4]


## Di HP tamu: gerakkan perkiraan di antara kiriman supaya tetap mulus.
func predict(dt: float) -> void:
	if phase == Phase.AIM:
		count = maxf(0.0, count - dt)
	if phase != Phase.RIDE:
		return
	if kind == Mode.OMBAK:
		wave_d += minf(44.0, 18.0 + time * 0.12) * dt
	for s in shots:
		s[2] += (75.0 if s[1] == Item.RUDAL else 62.0) * dt
	for i in racers.size():
		var r := racers[i]
		if r.stopped():
			continue
		if r.falling > 0.0:
			_drop_down(r, dt)
			continue
		var before := r.d
		r.d += r.speed * dt
		if i == local:
			slide(r, dt)
			_drift(r, before)
		else:
			r.x = clampf(r.x + r.vx * dt, -HALF, HALF)
		if r.air:
			r.vy -= GRAV * dt
			r.h += r.vy * dt
		else:
			r.h = ramp_height(r.d, r.x)
