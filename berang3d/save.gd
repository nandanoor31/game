extends RefCounted
## Data pemain yang disimpan di HP: koin, barang, pengaturan.

const PATH := "user://simpanan.json"
# [kode, kelompok, nama, keterangan, harga]
# kelompok: alat = sekali beli, sekali = habis dipakai, warna/topi/muka = tampilan
const ITEMS := [
	["magnet", "alat", "Magnet Air", "Tetesan lebih gampang kesedot", 220],
	["gelembung", "alat", "Gelembung Awal", "Tabrakan pertama tidak bikin pelan", 160],
	["dompet", "alat", "Dompet Tebal", "Koin balapan tambah seperempat", 400],
	["salto_kilat", "alat", "Salto Kilat", "Salto berputar lebih cepat", 350],
	["s_raksasa", "sekali", "Raksasa Start", "Mulai dengan badan raksasa", 80],
	["s_ganda", "sekali", "Koin Dobel", "Koin balapan ini dobel", 70],
	["s_perisai", "sekali", "Perisai Start", "Kebal 8 detik di awal", 40],
	["s_turbo", "sekali", "Turbo Start", "Langsung ngebut saat mulai", 50],
	["s_senjata", "sekali", "Senjata Start", "Mulai sudah pegang senjata", 60],
	["bulu_salju", "warna", "Bulu Salju", "Putih bersih", 200],
	["bulu_malam", "warna", "Bulu Malam", "Hitam kebiruan", 200],
	["bulu_stroberi", "warna", "Bulu Stroberi", "Merah muda", 300],
	["bulu_emas", "warna", "Bulu Sultan", "Emas mengilap", 900],
	["bulu_hijau", "warna", "Bulu Lumut", "Hijau daun", 250],
	["bulu_biru", "warna", "Bulu Laut", "Biru segar", 250],
	["bulu_ungu", "warna", "Bulu Terong", "Ungu", 350],
	["bulu_merah", "warna", "Bulu Cabai", "Merah menyala", 400],
	["topi_pesta", "topi", "Topi Pesta", "Ulang tahun tiap hari", 150],
	["topi_jerami", "topi", "Topi Jerami", "Santai di sungai", 250],
	["topi_santa", "topi", "Topi Santa", "Cocok di salju", 350],
	["mahkota", "topi", "Mahkota", "Raja perosotan", 1200],
	["topi_koki", "topi", "Topi Koki", "Jago masak ikan", 200],
	["helm", "topi", "Helm", "Aman dari benjol", 300],
	["topi_penyihir", "topi", "Topi Penyihir", "Sim salabim", 450],
	["topi_bajak", "topi", "Topi Bajak Laut", "Penguasa sungai", 600],
	["papan_semangka", "papan", "Papan Semangka", "Papan hijau segar", 200],
	["papan_api", "papan", "Papan Api", "Papan oranye menyala", 350],
	["papan_awan", "papan", "Papan Awan", "Papan putih empuk", 450],
	["papan_emas", "papan", "Papan Sultan", "Papan emas berkilau", 900],
	["papan_pelangi", "papan", "Papan Permen", "Papan merah muda manis", 600],
	["jejak_hati", "jejak", "Jejak Hati", "Bekas luncuran merah muda", 150],
	["jejak_api", "jejak", "Jejak Api", "Bekas luncuran oranye", 250],
	["jejak_bintang", "jejak", "Jejak Bintang", "Bekas luncuran emas", 300],
	["jejak_neon", "jejak", "Jejak Neon", "Bekas luncuran hijau neon", 400],
	["nada_ceria", "nada", "Nada Ceria", "Nada jebakan kena jadi tinggi", 100],
	["nada_dalam", "nada", "Nada Dalam", "Nada jebakan kena jadi berat", 100],
	["nada_kilat", "nada", "Nada Kilat", "Nada jebakan kena super tinggi", 150],
	["arena_5", "arena", "Buka Arena 6", "Arena nomor 6 bisa dipilih bebas", 300],
	["arena_6", "arena", "Buka Arena 7", "Arena nomor 7 bisa dipilih bebas", 350],
	["arena_7", "arena", "Buka Arena 8", "Arena nomor 8 bisa dipilih bebas", 400],
	["arena_8", "arena", "Buka Arena 9", "Arena nomor 9 bisa dipilih bebas", 450],
	["arena_9", "arena", "Buka Arena 10", "Arena nomor 10 bisa dipilih bebas", 500],
	["kacamata", "muka", "Kacamata Hitam", "Sok keren", 150],
	["pita", "muka", "Pita Merah", "Manis", 150],
	["ransel", "muka", "Ransel", "Bekal di punggung", 250],
	["headphone", "muka", "Headphone", "Meluncur sambil dengar lagu", 300],
	["jubah", "muka", "Jubah", "Pahlawan perosotan", 700],
]

var coins := 0
var best := 0
var races := 0
var owned := {}
var stock := {}        # barang sekali pakai -> jumlah
var look := {"warna": "", "topi": "", "muka": "", "papan": "", "jejak": "", "nada": ""}
var assist := 2        # bantuan belok: 0 mati, 1 sebagian, 2 penuh
var sound := true
var music := true
var vibrate := true
var map := 0
var track := 0         # jalur di dalam tema
var stage := 0         # babak petualangan yang sedang dijalani
var ctrl := 0          # 0 = geser jari, 1 = tombol panah
var sens := 3          # 1..5, untuk setir geser
var sens_btn := 3      # 1..5, untuk tombol panah
var cam_dist := 3      # 1..5
var cam_follow := 3    # 1..5
var level := 1         # tingkat musuh: 0 mudah, 1 sedang, 2 sulit
var kind := 0          # mode balapan
var flood_best := 0
var endless_best := 0      # skor tertinggi mode Tanpa Henti
var endless_top: Array = []   # lima skor terbaik
var endless_zone := 0      # zona terjauh
var times := {}        # rekor waktu per arena (mode Lomba Waktu)
var daily := ""        # tanggal bonus tantangan harian terakhir diambil
var boss_wins := 0
var layout := {}       # tata letak tombol: kode -> [x, y, ukuran, opasitas]    # rekor meter di mode Dikejar Ombak
var bots := 3          # lawan komputer saat main sendiri


func load_file() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary:
		return
	coins = int(d.get("coins", 0))
	best = int(d.get("best", 0))
	races = int(d.get("races", 0))
	owned = d.get("owned", {})
	if owned.has("nyawa"):     # nyawa sudah dihapus: koinnya dikembalikan (tersimpan saat data ditulis)
		owned.erase("nyawa")
		coins += 300
	for ban in {"ban_emas": 100, "ban_semangka": 250, "ban_donat": 400, "ban_pelangi": 700}.keys():
		if owned.has(ban):     # ban sudah dihapus: koinnya dikembalikan
			owned.erase(ban)
			coins += {"ban_emas": 100, "ban_semangka": 250, "ban_donat": 400, "ban_pelangi": 700}[ban]
	stock = d.get("stock", {})
	var saved: Dictionary = d.get("look", {"ban": "ban_emas" if owned.has("ban_emas") else ""})
	for k in look:
		look[k] = str(saved.get(k, ""))
	assist = clampi(int(d.get("assist", 2)), 0, 2)
	sound = bool(d.get("sound", true))
	music = bool(d.get("music", true))
	vibrate = bool(d.get("vibrate", true))
	map = clampi(int(d.get("map", 0)), 0, 9)
	stage = maxi(0, int(d.get("stage", 0)))
	ctrl = clampi(int(d.get("ctrl", 0)), 0, 1)
	sens = clampi(int(d.get("sens", 3)), 1, 5)
	sens_btn = clampi(int(d.get("sens_btn", 3)), 1, 5)
	cam_dist = clampi(int(d.get("cam_dist", 3)), 1, 5)
	cam_follow = clampi(int(d.get("cam_follow", 3)), 1, 5)
	level = clampi(int(d.get("level", 1)), 0, 2)
	bots = clampi(int(d.get("bots", 3)), 0, 4)
	kind = clampi(int(d.get("kind", 0)), 0, 9)
	times = d.get("times", {})
	daily = str(d.get("daily", ""))
	boss_wins = int(d.get("boss_wins", 0))
	layout = d.get("layout", {})
	track = clampi(int(d.get("track", 0)), 0, 2)
	flood_best = int(d.get("flood_best", 0))
	endless_best = int(d.get("endless_best", 0))
	endless_zone = int(d.get("endless_zone", 0))
	endless_top = []
	for v in d.get("endless_top", []):
		endless_top.append(int(v))


func write_file() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"coins": coins, "best": best, "races": races,
				"owned": owned, "sound": sound, "music": music, "vibrate": vibrate, "map": map,
				"ctrl": ctrl, "sens": sens, "sens_btn": sens_btn, "cam_dist": cam_dist, "cam_follow": cam_follow, "bots": bots, "level": level,
				"stock": stock, "look": look, "assist": assist, "kind": kind, "track": track, "stage": stage, "flood_best": flood_best, "times": times, "daily": daily, "boss_wins": boss_wins, "layout": layout, "endless_best": endless_best, "endless_top": endless_top, "endless_zone": endless_zone}))


## Tantangan harian: [arena, jalur, tingkat musuh], sama untuk semua pemain di hari yang sama.
static func daily_pick() -> Array:
	var d := Time.get_date_dict_from_system()
	var n: int = d.year * 372 + d.month * 31 + d.day
	return [n % 10, (n / 10) % 3, 1 + n % 2]


func item(id: String) -> Array:
	for it in ITEMS:
		if it[0] == id:
			return it
	return []


## Barang sekali pakai menambah jumlah; barang lain cukup dibeli sekali (tampilan langsung dipakai).
func buy(id: String) -> bool:
	var it := item(id)
	if it.is_empty() or coins < it[4] or (it[1] != "sekali" and owned.has(id)):
		return false
	coins -= it[4]
	if it[1] == "sekali":
		stock[id] = int(stock.get(id, 0)) + 1
	else:
		owned[id] = true
		if look.has(it[1]):
			look[it[1]] = id
	write_file()
	return true


## Pakai atau lepas tampilan yang sudah dimiliki.
func equip(id: String) -> void:
	var it := item(id)
	if it.is_empty() or not owned.has(id) or not look.has(it[1]):
		return
	look[it[1]] = "" if look[it[1]] == id else id
	write_file()


## Ambil satu dari tiap bantuan sekali pakai yang ada stoknya.
func take_stock() -> Array:
	var used := []
	for id in stock:
		if int(stock[id]) > 0:
			stock[id] = int(stock[id]) - 1
			used.append(id)
	if not used.is_empty():
		write_file()
	return used


func my_look() -> Array:
	return [look["warna"], look["topi"], look["muka"]]
