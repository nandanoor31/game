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


func write_file() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"coins": coins, "best": best, "races": races,
				"owned": owned, "sound": sound, "music": music, "vibrate": vibrate, "map": map}))


func buy(id: String) -> bool:
	for it in ITEMS:
		if it[0] == id and not owned.has(id) and coins >= it[3]:
			coins -= it[3]
			owned[id] = true
			write_file()
			return true
	return false
