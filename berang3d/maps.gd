extends RefCounted
## Daftar peta: nama, posisi jurang, dan warnanya.

const LIST := [
	{"name": "Lembah Salju", "gaps": [430.0, 880.0, 1500.0, 2100.0], "rocks": 1,
		"sky_top": Color(0.02, 0.48, 0.86), "sky": Color(0.72, 0.90, 1.0), "fog": Color(0.75, 0.89, 1.0),
		"ambient": Color(0.70, 0.80, 0.98), "energy": 0.34, "sun": Color(1.0, 0.95, 0.86), "sun_energy": 0.62,
		"ground_a": Color(0.60, 0.74, 0.93), "ground_b": Color(0.86, 0.91, 0.99), "lane": Color(0.42, 0.70, 0.95),
		"lip": Color(0.93, 0.96, 1.0), "cliff": Color(0.55, 0.45, 0.40), "water": Color(0.16, 0.62, 0.85), "glow": false,
		"trail": Color(0.30, 0.62, 0.86, 0.55), "bits": Color(1, 1, 1, 0.9), "bit_size": 0.07, "bit_speed": -3.0,
		"fall": "Yah, kecebur!"},
	{"name": "Hutan Sungai", "gaps": [520.0, 1250.0, 1950.0], "rocks": 1,
		"sky_top": Color(0.10, 0.55, 0.80), "sky": Color(0.80, 0.95, 0.85), "fog": Color(0.70, 0.88, 0.75),
		"ambient": Color(0.75, 0.90, 0.75), "energy": 0.36, "sun": Color(1.0, 0.96, 0.80), "sun_energy": 0.68,
		"ground_a": Color(0.20, 0.50, 0.22), "ground_b": Color(0.36, 0.66, 0.28), "lane": Color(0.20, 0.68, 0.85),
		"lip": Color(0.45, 0.72, 0.30), "cliff": Color(0.45, 0.32, 0.20), "water": Color(0.14, 0.55, 0.75), "glow": false,
		"trail": Color(0.85, 0.97, 1.0, 0.55), "bits": Color(0.55, 0.80, 0.25), "bit_size": 0.11, "bit_speed": -2.0,
		"fall": "Yah, kecebur!"},
	{"name": "Pantai Senja", "gaps": [600.0, 1400.0, 2200.0], "rocks": 1,
		"sky_top": Color(0.30, 0.25, 0.60), "sky": Color(1.0, 0.62, 0.36), "fog": Color(1.0, 0.70, 0.50),
		"ambient": Color(1.0, 0.78, 0.68), "energy": 0.36, "sun": Color(1.0, 0.68, 0.40), "sun_energy": 0.72,
		"ground_a": Color(0.86, 0.66, 0.40), "ground_b": Color(0.97, 0.82, 0.55), "lane": Color(0.35, 0.72, 0.80),
		"lip": Color(1.0, 0.86, 0.60), "cliff": Color(0.60, 0.40, 0.30), "water": Color(0.15, 0.45, 0.70), "glow": false,
		"trail": Color(1.0, 0.98, 0.92, 0.55), "bits": Color(1.0, 0.9, 0.7), "bit_size": 0.0, "bit_speed": 0.0,
		"fall": "Yah, kecebur!"},
	{"name": "Gua Es", "gaps": [350.0, 750.0, 1150.0, 1650.0, 2150.0], "rocks": 1,
		"sky_top": Color(0.02, 0.03, 0.12), "sky": Color(0.10, 0.18, 0.38), "fog": Color(0.10, 0.20, 0.42),
		"ambient": Color(0.55, 0.70, 1.0), "energy": 0.55, "sun": Color(0.65, 0.80, 1.0), "sun_energy": 0.55,
		"ground_a": Color(0.20, 0.34, 0.62), "ground_b": Color(0.40, 0.62, 0.85), "lane": Color(0.55, 0.90, 1.0),
		"lip": Color(0.75, 0.92, 1.0), "cliff": Color(0.16, 0.20, 0.38), "water": Color(0.10, 0.85, 0.95), "glow": true,
		"trail": Color(0.90, 1.0, 1.0, 0.55), "bits": Color(0.6, 0.95, 1.0), "bit_size": 0.06, "bit_speed": -1.0,
		"fall": "Yah, kecebur!", "dark": true},
	{"name": "Gunung Lava", "gaps": [400.0, 900.0, 1350.0, 1850.0, 2300.0], "rocks": 2,
		"sky_top": Color(0.10, 0.02, 0.05), "sky": Color(0.62, 0.16, 0.06), "fog": Color(0.45, 0.12, 0.06),
		"ambient": Color(1.0, 0.65, 0.55), "energy": 0.48, "sun": Color(1.0, 0.60, 0.35), "sun_energy": 0.70,
		"ground_a": Color(0.20, 0.12, 0.12), "ground_b": Color(0.36, 0.22, 0.20), "lane": Color(0.75, 0.32, 0.12),
		"lip": Color(1.0, 0.45, 0.05), "cliff": Color(0.22, 0.13, 0.12), "water": Color(1.0, 0.35, 0.02), "glow": true,
		"trail": Color(1.0, 0.70, 0.30, 0.55), "bits": Color(1.0, 0.55, 0.10), "bit_size": 0.08, "bit_speed": 2.0,
		"fall": "Aduh, gosong!"},
	{"name": "Gurun Pasir", "gaps": [480.0, 1050.0, 1600.0, 2200.0], "rocks": 1,
		"sky_top": Color(0.15, 0.50, 0.85), "sky": Color(0.98, 0.85, 0.60), "fog": Color(0.97, 0.83, 0.58),
		"ambient": Color(1.0, 0.90, 0.75), "energy": 0.35, "sun": Color(1.0, 0.92, 0.70), "sun_energy": 0.70,
		"ground_a": Color(0.90, 0.68, 0.36), "ground_b": Color(0.98, 0.80, 0.48), "lane": Color(0.70, 0.50, 0.30),
		"lip": Color(1.0, 0.85, 0.55), "cliff": Color(0.62, 0.38, 0.22), "water": Color(0.45, 0.25, 0.15), "glow": false,
		"trail": Color(0.62, 0.42, 0.22, 0.55), "bits": Color(0.95, 0.80, 0.50), "bit_size": 0.05, "bit_speed": -0.5,
		"fall": "Aduh, jatuh ke ngarai!"},
	{"name": "Taman Sakura", "gaps": [550.0, 1100.0, 1750.0, 2250.0], "rocks": 1,
		"sky_top": Color(0.35, 0.60, 0.95), "sky": Color(1.0, 0.86, 0.92), "fog": Color(0.98, 0.85, 0.90),
		"ambient": Color(1.0, 0.88, 0.92), "energy": 0.36, "sun": Color(1.0, 0.94, 0.90), "sun_energy": 0.62,
		"ground_a": Color(0.45, 0.68, 0.35), "ground_b": Color(0.65, 0.80, 0.45), "lane": Color(0.98, 0.68, 0.78),
		"lip": Color(0.95, 0.75, 0.82), "cliff": Color(0.50, 0.38, 0.36), "water": Color(0.35, 0.65, 0.85), "glow": false,
		"trail": Color(1.0, 0.92, 0.96, 0.55), "bits": Color(1.0, 0.65, 0.80), "bit_size": 0.10, "bit_speed": -1.5,
		"fall": "Yah, kecebur!"},
	{"name": "Negeri Permen", "gaps": [400.0, 950.0, 1500.0, 2100.0], "rocks": 1,
		"sky_top": Color(0.55, 0.45, 0.95), "sky": Color(1.0, 0.80, 0.95), "fog": Color(0.98, 0.82, 0.95),
		"ambient": Color(0.98, 0.88, 1.0), "energy": 0.36, "sun": Color(1.0, 0.94, 0.92), "sun_energy": 0.60,
		"ground_a": Color(0.50, 0.85, 0.78), "ground_b": Color(0.72, 0.94, 0.85), "lane": Color(1.0, 0.60, 0.78),
		"lip": Color(1.0, 1.0, 1.0), "cliff": Color(0.45, 0.25, 0.15), "water": Color(0.95, 0.45, 0.65), "glow": false,
		"trail": Color(1.0, 1.0, 1.0, 0.6), "bits": Color(1.0, 0.95, 0.45), "bit_size": 0.08, "bit_speed": -1.0,
		"fall": "Kecemplung sirup!"},
	{"name": "Kota Neon", "gaps": [500.0, 1000.0, 1550.0, 2150.0], "rocks": 1,
		"sky_top": Color(0.01, 0.01, 0.05), "sky": Color(0.18, 0.06, 0.30), "fog": Color(0.12, 0.05, 0.22),
		"ambient": Color(0.70, 0.65, 1.0), "energy": 0.62, "sun": Color(0.70, 0.70, 1.0), "sun_energy": 0.50,
		"ground_a": Color(0.11, 0.11, 0.16), "ground_b": Color(0.19, 0.18, 0.27), "lane": Color(0.34, 0.30, 0.55),
		"lip": Color(0.20, 0.90, 1.0), "cliff": Color(0.08, 0.08, 0.14), "water": Color(0.90, 0.10, 0.80), "glow": true,
		"trail": Color(0.30, 1.0, 1.0, 0.5), "bits": Color(0.4, 1.0, 1.0), "bit_size": 0.0, "bit_speed": 0.0, "dark": true,
		"fall": "Nyemplung got neon!"},
	{"name": "Luar Angkasa", "gaps": [380.0, 800.0, 1300.0, 1800.0, 2250.0], "rocks": 1,
		"sky_top": Color(0.0, 0.0, 0.03), "sky": Color(0.07, 0.03, 0.16), "fog": Color(0.05, 0.03, 0.12),
		"ambient": Color(0.75, 0.70, 1.0), "energy": 0.65, "sun": Color(0.85, 0.85, 1.0), "sun_energy": 0.60,
		"ground_a": Color(0.30, 0.28, 0.36), "ground_b": Color(0.44, 0.42, 0.52), "lane": Color(0.50, 0.36, 0.80),
		"lip": Color(0.70, 0.60, 1.0), "cliff": Color(0.18, 0.15, 0.25), "water": Color(0.35, 0.10, 0.80), "glow": true,
		"trail": Color(0.75, 0.65, 1.0, 0.55), "bits": Color(1, 1, 1, 0.9), "bit_size": 0.05, "bit_speed": 0.3, "dark": true,
		"fall": "Melayang ke lubang hitam!"},
]

# tiga jalur tiap tema: 0 = asli, 1 = banyak tikungan, 2 = banyak jurang dan rintangan
const TRACKS := [
	["Turunan Utama", "Kelok Cemara", "Jurang Beruntun"],
	["Aliran Utama", "Kelok Akar", "Air Terjun"],
	["Pesisir Utama", "Tikungan Karang", "Tebing Ombak"],
	["Lorong Utama", "Labirin Kristal", "Retakan Dalam"],
	["Lereng Utama", "Sungai Magma", "Kawah Maut"],
	["Jalan Kafilah", "Lembah Piramida", "Badai Malam"],
	["Taman Utama", "Festival Lampion", "Terowongan Merah"],
	["Jalan Gula", "Pesta Permen", "Lorong Cokelat"],
	["Jalan Raya", "Pawai Kota", "Terowongan Laser"],
	["Permukaan Bulan", "Sabuk Planet", "Gerbang Bintang"],
]


static func gaps(map: int, track: int) -> Array:
	var base: Array = LIST[map]["gaps"]
	var out: Array = []
	if track == 1:
		for g in base:
			if g + 130.0 < 2400.0:
				out.append(g + 130.0)
		return out
	out = base.duplicate()
	if track == 2:
		for i in base.size() - 1:
			if base[i + 1] - base[i] >= 400.0:
				out.append((base[i] + base[i + 1]) * 0.5)
		out.sort()
	return out

## Warna arena untuk tiap jalur: asli, senja (atau aurora di tempat gelap), dan malam.
static func theme(map: int, track: int) -> Dictionary:
	var t: Dictionary = LIST[map].duplicate()
	if track == 0:
		return t
	if t.get("dark", false):
		var sky := Color(0.04, 0.32, 0.28) if track == 1 else Color(0.34, 0.05, 0.30)
		t["sky"] = sky
		t["fog"] = sky.darkened(0.25)
		for k in ["ground_a", "ground_b", "lane"]:
			t[k] = t[k].lerp(sky.lightened(0.2), 0.35)
		return t
	if track == 1:
		t["sky_top"] = Color(0.30, 0.18, 0.52)
		t["sky"] = Color(1.0, 0.56, 0.30).lerp(t["sky"], 0.4)
		t["fog"] = t["fog"].lerp(Color(1.0, 0.60, 0.42), 0.35)
		t["ambient"] = Color(1.0, 0.88, 0.84)
		t["sun"] = Color(1.0, 0.80, 0.60)
		t["sun_energy"] = 0.62
		for k in ["ground_a", "ground_b", "lane", "lip"]:
			t[k] = t[k] * Color(1.02, 0.95, 0.90)
		return t
	t["sky_top"] = Color(0.01, 0.02, 0.08)
	t["sky"] = Color(0.10, 0.14, 0.36)
	t["fog"] = Color(0.08, 0.11, 0.28)
	t["ambient"] = Color(0.55, 0.65, 1.0)
	t["energy"] = 0.55
	t["sun"] = Color(0.60, 0.72, 1.0)
	t["sun_energy"] = 0.42
	for k in ["ground_a", "ground_b", "lane", "lip"]:
		t[k] = t[k] * Color(0.50, 0.56, 0.86)
	return t


## Babak petualangan ke-n (mulai 0): arena selalu berpindah, makin lama makin sulit.
static func stage(n: int) -> Dictionary:
	var kind := 0
	if n % 10 == 4:
		kind = 2    # babak gugur
	elif n % 10 == 9:
		kind = 1    # babak mahkota
	return {"map": n % LIST.size(), "track": (n / LIST.size()) % 3, "kind": kind,
			"level": 0 if n < 6 else (1 if n < 18 else 2), "bots": 2 if n < 2 else 3}

