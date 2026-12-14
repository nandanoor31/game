extends RefCounted
## Data pemain yang disimpan di HP: koin, barang, pengaturan.

const PATH := "user://simpanan.json"
const ITEMS := [
	["nyawa", "Nyawa Cadangan", "Mulai dengan 6 nyawa", 300],
	["magnet", "Magnet Air", "Tetesan lebih gampang kesedot", 220],
	["gelembung", "Gelembung Awal", "Start sudah pakai pelindung", 160],
	["ban_emas", "Ban Emas", "Biar paling kece di arena", 100],
]

var coins := 0
var best := 0
var races := 0
var owned := {}
var sound := true
var music := true
var vibrate := true
var map := 0
var ctrl := 0          # 0 = geser jari, 1 = tombol panah
var sens := 3          # 1..5, untuk setir geser
var sens_btn := 3      # 1..5, untuk tombol panah
var cam_dist := 3      # 1..5
var cam_follow := 3    # 1..5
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
	sound = bool(d.get("sound", true))
	music = bool(d.get("music", true))
	vibrate = bool(d.get("vibrate", true))
	map = clampi(int(d.get("map", 0)), 0, 4)
	ctrl = clampi(int(d.get("ctrl", 0)), 0, 1)
	sens = clampi(int(d.get("sens", 3)), 1, 5)
	sens_btn = clampi(int(d.get("sens_btn", 3)), 1, 5)
	cam_dist = clampi(int(d.get("cam_dist", 3)), 1, 5)
	cam_follow = clampi(int(d.get("cam_follow", 3)), 1, 5)
	bots = clampi(int(d.get("bots", 3)), 0, 4)


func write_file() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"coins": coins, "best": best, "races": races,
				"owned": owned, "sound": sound, "music": music, "vibrate": vibrate, "map": map,
				"ctrl": ctrl, "sens": sens, "sens_btn": sens_btn, "cam_dist": cam_dist, "cam_follow": cam_follow, "bots": bots}))


func buy(id: String) -> bool:
	for it in ITEMS:
		if it[0] == id and not owned.has(id) and coins >= it[3]:
			coins -= it[3]
			owned[id] = true
			write_file()
			return true
	return false
