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
		"fall": "Yah, kecebur!"},
	{"name": "Gunung Lava", "gaps": [400.0, 900.0, 1350.0, 1850.0, 2300.0], "rocks": 2,
		"sky_top": Color(0.10, 0.02, 0.05), "sky": Color(0.62, 0.16, 0.06), "fog": Color(0.45, 0.12, 0.06),
		"ambient": Color(1.0, 0.65, 0.55), "energy": 0.48, "sun": Color(1.0, 0.60, 0.35), "sun_energy": 0.70,
		"ground_a": Color(0.20, 0.12, 0.12), "ground_b": Color(0.36, 0.22, 0.20), "lane": Color(0.75, 0.32, 0.12),
		"lip": Color(1.0, 0.45, 0.05), "cliff": Color(0.22, 0.13, 0.12), "water": Color(1.0, 0.35, 0.02), "glow": true,
		"trail": Color(1.0, 0.70, 0.30, 0.55), "bits": Color(1.0, 0.55, 0.10), "bit_size": 0.08, "bit_speed": 2.0,
		"fall": "Aduh, gosong!"},
]

# tiga jalur tiap tema: 0 = asli, 1 = banyak tikungan, 2 = banyak jurang dan rintangan
const TRACKS := [
	["Turunan Utama", "Kelok Cemara", "Jurang Beruntun"],
	["Aliran Utama", "Kelok Akar", "Air Terjun"],
	["Pesisir Utama", "Tikungan Karang", "Tebing Ombak"],
	["Lorong Utama", "Labirin Kristal", "Retakan Dalam"],
	["Lereng Utama", "Sungai Magma", "Kawah Maut"],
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
