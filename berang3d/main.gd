extends Node3D

const Race := preload("res://race.gd")
const W := preload("res://world3d.gd")
const Ui := preload("res://ui.gd")
const Save := preload("res://save.gd")
const Net := preload("res://net.gd")
const Maps := preload("res://maps.gd")
const Scenery := preload("res://scenery.gd")
const Gear := preload("res://gear.gd")
const Mode3d := preload("res://mode3d.gd")

var gear: Node3D
var extra: Node3D           # mahkota atau ombak
var kind_id := 0            # mode yang dikirim tuan rumah (dipakai HP tamu)
var fire_finger := -1
var arrow_fingers := {}      # nomor jari -> arah tombol panah yang ditekan
var hold_dir := 0
var hold_time := 0.0         # makin lama tombol ditahan, makin tajam
var stick_finger := -1       # setir geser: jari yang sedang menyetir
var stick_from := Vector2.ZERO
var stick_x := 0.0
const SENS := [0.55, 0.75, 1.0, 1.3, 1.6]
const CAM_DIST := [0.75, 0.87, 1.0, 1.2, 1.42]
const CAM_FOLLOW := [1.1, 1.7, 2.5, 4.5, 9.0]

var race: RefCounted
var world: Node3D
var otters: Array = []
var sprays: Array = []
var flames: Array = []
var trails: Array = []
var trail_points: Array = []
var drop_nodes: Array = []
var blades: Array[Node3D] = []
var cam: Camera3D
var layout := 1
var map_id := 0             # peta yang dikirim tuan rumah (dipakai HP tamu)
var track_id := 0           # jalur yang dikirim tuan rumah
var double_coins := false   # pakai "Koin Dobel"
const BOARDS := {"papan_semangka": Color(0.25, 0.80, 0.35), "papan_api": Color(1.0, 0.45, 0.10), "papan_awan": Color(0.96, 0.97, 1.0), "papan_emas": Color(1.0, 0.80, 0.15), "papan_pelangi": Color(1.0, 0.55, 0.80)}
const TRAILS := {"jejak_hati": Color(1.0, 0.35, 0.60, 0.7), "jejak_api": Color(1.0, 0.50, 0.10, 0.7), "jejak_bintang": Color(1.0, 0.85, 0.20, 0.7), "jejak_neon": Color(0.30, 1.0, 0.45, 0.7)}
const PITCHES := {"nada_ceria": 1.3, "nada_dalam": 0.75, "nada_kilat": 1.6}
const PETUALANGAN := 4      # pilihan mode di menu; aturannya memakai mode balapan biasa
const ENDLESS := 9          # pilihan mode "Tanpa Henti"
var carry := {}             # yang dibawa dari zona ke zona (mode Tanpa Henti)
var sky_ref: ProceduralSkyMaterial
var env_ref: Environment
var sun_ref: DirectionalLight3D
var flickers: Array = []
var cam_x := 0.0
var cam_h := 0.0
const SWAP_TIME := 0.9
var swaps := {}              # nomor pembalap -> data animasi tukar tempat
var shown_at := {}           # posisi yang terakhir digambar: (jarak, geser, tinggi)
const TUMBLE_TIME := 1.2
var dodging := {}            # nomor pembalap -> sisa waktu gerakan elak (berguling)
var tumbling := {}           # nomor pembalap -> sisa waktu gerakan gagal salto
var flip_angle := {}         # sudut badan terakhir saat salto (0 = tegak, positif = ke belakang)
var tumble_from := {}        # sudut badan saat mendarat gagal
var fall_view := 0.0         # kamera menengok ke bawah saat jatuh
var cam_turn := 0.0          # arah jalan yang sedang diikuti kamera
var snow: CPUParticles3D
var sounds := {}
var t := 0.0
var counted := 0             # angka hitung mundur yang sedang tampil
var lift := 0.0

var ui: CanvasLayer
var net: Node
var data: RefCounted
var playing := false      # false = layar menu
var loading := false      # lintasan sedang disiapkan
var away := false         # game sedang diminimize
var paused := false
var ended := false
var earned := 0
var mode := ""            # "" = sendirian, "tuan" = pembuat ruang, "tamu" = yang bergabung
var bots := 0             # jumlah lawan komputer saat main bareng
var looks: Array = [["", "", ""], ["", "", ""]]   # tampilan dua pemain saat main bareng
const ASSIST := [0.0, 0.5, 1.0]
var send_clock := 0.0


func _ready() -> void:
	_environment()
	data = Save.new()
	data.load_file()
	for n in ["drop", "pop", "hit", "boost", "jump", "land", "splash", "fall", "win", "kena", "rem", "music"]:
		var p := AudioStreamPlayer.new()
		var s: AudioStreamWAV = load("res://sfx/%s.wav" % n)
		if n == "music":
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
			p.volume_db = -9.0
		p.stream = s
		p.max_polyphony = 3
		add_child(p)
		sounds[n] = p
	net = Net.new()
	net.name = "Net"
	add_child(net)
	ui = Ui.new()
	add_child(ui)
	ui.setup(data)
	ui.play.connect(_solo)
	ui.map_step.connect(_pick_map)
	ui.replay.connect(_again)
	ui.to_menu.connect(_menu)
	ui.pause.connect(_pause)
	ui.settings_changed.connect(_music)
	ui.look_changed.connect(func():
		if not playing:
			_new_race())
	ui.host_room.connect(_host_room)
	ui.join_room.connect(_join_room)
	ui.connect_ip.connect(_connect_ip)
	ui.leave_room.connect(func():
		net.close()
		mode = ""
		ui.show_page("menu"))
	ui.start_match.connect(_host_start)
	net.room_found.connect(ui.add_room)
	net.friend_changed.connect(_friend)
	net.failed.connect(_failed)
	net.begin.connect(_guest_start)
	net.got_input.connect(_from_friend)
	net.got_state.connect(_from_host_state)
	net.got_events.connect(_from_host_events)
	_new_race()
	var args := OS.get_cmdline_user_args()
	if "--shot" in args:
		_shots()
	elif "--uji-tuan" in args or "--uji-tamu" in args:
		_test_net("--uji-tuan" in args)
	else:
		ui.start_splash()
		_music()


func _music() -> void:
	if data.music and not sounds["music"].playing:
		sounds["music"].play()
	elif not data.music:
		sounds["music"].stop()


func _sfx(n: String) -> void:
	if data.sound:
		sounds[n].play()


func _buzz(ms: int) -> void:
	if data.vibrate:
		Input.vibrate_handheld(ms)


func _pick_map(step: int) -> void:
	for n in Maps.LIST.size():
		data.map = posmod(data.map + step, Maps.LIST.size())
		if step == 0 or data.map < 5 or data.owned.has("arena_%d" % data.map):
			break
	data.write_file()
	ui.show_map()
	if not playing:
		_new_race()


func _solo() -> void:
	mode = ""
	_start()


func _start() -> void:
	if loading:
		return
	loading = true
	playing = false
	var was := mode
	ui.show_loading(true)
	# tunggu layar memuat tergambar dulu, baru kerja beratnya
	await get_tree().process_frame
	await get_tree().process_frame
	if mode != was:    # sambungan putus saat memuat
		loading = false
		ui.show_loading(false)
		return
	if mode == "":
		layout = randi()
	carry = {}
	_new_race(false)
	sounds["kena"].pitch_scale = PITCHES.get(str(data.look.get("nada", "")), 1.0)
	double_coins = false
	if mode == "":
		if data.owned.has("salto_kilat"):
			race.player.flip_rate = 1.35
		if data.kind != ENDLESS:
			_use_stock()
	playing = true
	ui.show_page("hud")
	await get_tree().process_frame    # gambar pertama lintasan baru
	loading = false
	ui.show_loading(false)
	if mode == "" and data.kind == PETUALANGAN:
		ui.say("Babak %d: %s" % [data.stage + 1, Maps.LIST[Race.map_no]["name"]])
	if away:    # diminimize saat masih memuat
		_auto_pause()


## Bantuan dari toko dipakai satu per balapan.
func _use_stock() -> void:
	var names := []
	for id in data.take_stock():
		names.append(data.item(id)[2])
		match id:
			"s_perisai":
				race.player.shield = 8.0
			"s_turbo":
				race.player.head_start = true
			"s_raksasa":
				race.player.giant = 6.0
			"s_ganda":
				double_coins = true
			"s_senjata":
				race.player.item = randi_range(1, 12)
	if not names.is_empty():
		ui.say.call_deferred("Bantuan dipakai!")


func _menu() -> void:
	net.close()
	mode = ""
	_new_race()
	playing = false
	ui.show_page("menu")


func _again() -> void:
	if mode == "":
		_start()
	elif mode == "tuan":
		_host_start(bots)


# ---------- ruang main bareng ----------

func _host_room() -> void:
	if net.host():
		mode = "tuan"
		ui.show_host(net.my_ips())
	else:
		ui.show_together("Ruang gagal dibuat. Coba lagi.")


func _join_room() -> void:
	mode = "tamu"
	net.set_meta("look", data.my_look())
	net.search()
	ui.show_join()


func _connect_ip(ip: String) -> void:
	net.set_meta("look", data.my_look())
	if ip.strip_edges() != "" and net.join(ip):
		ui.join_status("Menyambung...")
	else:
		ui.join_status("Alamatnya belum benar.")


func _friend(here: bool) -> void:
	if mode == "tuan":
		ui.friend_here(here)
		if not here and playing:
			_failed("Teman keluar dari permainan.")
	elif here:
		ui.join_status("Sudah masuk! Tunggu temanmu menekan Mulai.")


func _failed(reason: String) -> void:
	net.close()
	mode = ""
	_new_race()
	playing = false
	ui.show_together(reason)


func _host_start(count: int) -> void:
	if net.friend == 0:
		return
	bots = maxi(count, 2) if _plain_kind() == Race.Mode.GUGUR else count
	looks = [data.my_look(), net.friend_look]
	layout = randi()
	net.start_game(bots, looks, data.map + Maps.LIST.size() * data.track, layout, _plain_kind())
	_start()


func _guest_start(count: int, gold_list: Array, map: int, seed_: int, kind_: int) -> void:
	layout = seed_
	mode = "tamu"
	map_id = clampi(map % Maps.LIST.size(), 0, Maps.LIST.size() - 1)
	track_id = clampi(map / Maps.LIST.size(), 0, 2)
	bots = count
	kind_id = clampi(kind_, 0, 3)
	looks = gold_list
	_start()


func _from_friend(kind: String, value: float) -> void:
	if not playing or mode != "tuan":
		return
	var other: RefCounted = race.racers[1]
	match kind:
		"setir":
			other.target = clampf(value, -Race.HALF, Race.HALF)
		"tombol":
			other.push = clampf(value, -16.0, 16.0)
			if value == 0.0:
				other.target = other.x
		"bantu":
			other.assist = clampf(value, 0.0, 1.0)
		"salto":
			race.flip(1)
		"senjata":
			race.use(1)
		"elak":
			race.dodge(1)
		"rem":
			race.brake(value > 0.5, 1)


func _from_host_state(state: Array) -> void:
	if playing and mode == "tamu":
		race.unpack(state)


func _from_host_events(list: Array, taken: Array) -> void:
	if not playing or mode != "tamu":
		return
	for n in taken:
		race.drop_list[n][3] = true
	for e in list:
		_react_one(e[0], e[1])


func _auto_pause() -> void:
	if ui == null or not playing or ended or ui.current != "hud":
		return
	stick_finger = -1    # jari sudah tidak menempel lagi
	hold_dir = 0
	_pause(true)


func _pause(on: bool) -> void:
	# saat main bareng balapan tetap jalan, hanya menunya yang muncul
	paused = on and mode == ""
	ui.show_page("pause" if on else "hud")


func _finish() -> void:
	ended = true
	var me: RefCounted = race.player
	var place: int = race.position_of(race.local)
	var done: bool = me.finish > 0.0
	var meters := int(me.d)
	earned = me.drops * 2 + ([60, 40, 25, 10, 10][place - 1] if done or race.kind == Race.Mode.MAHKOTA or race.kind == Race.Mode.GUGUR else 0)
	if race.kind == Race.Mode.OMBAK:
		earned += meters / 30
	if mode == "":
		if data.owned.has("dompet"):
			earned += earned / 4
		if double_coins:
			earned *= 2
		if race.kind == Race.Mode.OMBAK:
			data.flood_best = maxi(data.flood_best, meters)
	var o_title := ""
	var o_detail := ""
	if mode == "":
		match data.kind:
			9:
				var sc: int = race.score()
				var far := int(race.carry_d + me.d)
				var old_best: int = data.endless_best
				earned = sc / 50 + me.drops
				if data.owned.has("dompet"):
					earned += earned / 4
				data.endless_top.append(sc)
				data.endless_top.sort()
				data.endless_top.reverse()
				data.endless_top.resize(mini(5, data.endless_top.size()))
				data.endless_zone = maxi(data.endless_zone, Race.zone)
				var spot: int = data.endless_top.find(sc) + 1
				if sc > old_best:
					data.endless_best = sc
					o_title = "Rekor baru!"
				else:
					o_title = "Semangat habis!"
				o_detail = "Skor %d  |  zona %d  |  %d meter\n%d tetesan  |  %d salto\nRekor %d" % [sc, Race.zone, far, me.drops, me.flips, data.endless_best]
				if spot > 0 and sc <= old_best:
					o_detail += "  |  masuk 5 besar (urutan %d)" % spot
			5:
				var today := Time.get_date_string_from_system()
				var good: bool = done and place <= 2
				o_title = "Tantangan hari ini beres!" if good else "Tantangan hari ini belum lolos"
				o_detail = "Urutan %d  |  %d tetesan" % [place, me.drops]
				if good and data.daily != today:
					data.daily = today
					earned += 100
					o_detail += "\nBonus harian +100 koin"
				elif good:
					o_detail += "\nBonus hari ini sudah diambil"
				else:
					o_detail += "\nMasuk 2 besar untuk bonus harian"
			6:
				var key := "%d_%d" % [data.map, data.track]
				if done:
					var old: float = float(data.times.get(key, 0.0))
					if old <= 0.0 or me.finish < old:
						data.times[key] = me.finish
						earned += 30
						o_title = "Rekor baru!"
						o_detail = "%.1f detik" % me.finish
						if old > 0.0:
							o_detail += "  (lebih cepat %.1f detik)" % (old - me.finish)
					else:
						o_title = "Belum pecah rekor"
						o_detail = "%.1f detik  |  rekor %.1f  |  telat %.1f" % [me.finish, old, me.finish - old]
				else:
					o_title = "Belum finis"
					o_detail = "Selesaikan lintasan untuk mencatat waktu"
			7:
				var rank := 1
				for rc in race.racers:
					if rc != me and rc.drops > me.drops:
						rank += 1
				place = rank
				earned = me.drops * 3 + [60, 40, 25, 10, 10][clampi(rank - 1, 0, 4)]
				o_title = ["Panen terbanyak!", "Panen kedua", "Panen ketiga", "Panen sedikit", "Panen sedikit"][clampi(rank - 1, 0, 4)]
				o_detail = "%d tetesan  |  urutan %d dari %d" % [me.drops, rank, race.racers.size()]
			8:
				var win: bool = place == 1 and done
				earned = me.drops + (200 if win and data.boss_wins == 0 else (100 if win else 20))
				if win:
					data.boss_wins += 1
				o_title = "Raksasa terkalahkan!" if win else "Raksasanya terlalu kuat"
				o_detail = "Finis lebih dulu dari raksasa" if win else "Finis di depan raksasa untuk menang"
	var adventure: bool = mode == "" and data.kind == PETUALANGAN
	var passed: bool = adventure and place <= 2 and (done or race.kind != Race.Mode.KLASIK)
	var number: int = data.stage + 1
	if passed:
		earned += 50
		data.stage += 1
	data.coins += earned
	data.best = maxi(data.best, me.drops)
	data.races += 1
	data.write_file()
	var title := "Waduh, kandas!"
	var detail := "Temanmu sudah finis duluan"
	if done:
		title = ["Juara 1, mantap!", "Juara 2, tipis!", "Juara 3, lumayan", "Finis juga!", "Finis juga!"][place - 1]
		detail = "%d tetesan  |  %d salto  |  %.0f detik" % [me.drops, me.flips, me.finish]
	match race.kind:
		Race.Mode.MAHKOTA:
			title = "Raja mahkota!" if place == 1 else "Mahkotanya kurang lama!"
			detail = "Kamu pegang %.0f detik  |  urutan %d" % [me.held, place]
		Race.Mode.GUGUR:
			title = "Kamu yang terakhir bertahan!" if place == 1 else "Tersingkir!"
			detail = "Urutan %d dari %d  |  %d tetesan" % [place, race.racers.size(), me.drops]
		Race.Mode.OMBAK:
			title = "Kesapu ombak!" if me.out else "Lolos dari ombak!"
			detail = "Bertahan %d meter  |  rekor %d meter" % [meters, data.flood_best]
	if o_title != "":
		title = o_title
		detail = o_detail
	var again := "Gas lagi!"
	if adventure:
		title = "Babak %d tamat!" % number if passed else "Babak %d belum lolos" % number
		if passed:
			detail += "\nBerikutnya: %s" % Maps.LIST[Maps.stage(data.stage)["map"]]["name"]
			again = "Lanjut babak %d" % (data.stage + 1)
		else:
			detail += "\nHarus masuk 2 besar untuk lanjut"
			again = "Coba lagi"
	if mode != "":
		var mine: int = race.position_of(race.local)
		var friend_place: int = race.position_of(1 - race.local)
		title = "Kamu menang!" if mine < friend_place else "Temanmu menang!"
		detail = "Kamu urutan %d, teman urutan %d\n%d tetesan lawan %d" % [mine, friend_place,
				me.drops, race.racers[1 - race.local].drops]
		if mode == "tamu":
			again = ""
	ui.result(title, detail, earned, again)


## Game diminimize (atau tertutup telepon, notifikasi): otomatis jeda.
func _notification(what: int) -> void:
	var phone := OS.has_feature("mobile")
	if what == NOTIFICATION_APPLICATION_PAUSED or (phone and what == NOTIFICATION_APPLICATION_FOCUS_OUT):
		away = true
		_auto_pause()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		away = false
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or ui == null:
		return
	match ui.current:
		"menu":
			get_tree().quit()
		"shop", "together":
			ui.show_page("menu")
		"settings":
			ui.show_page(ui.settings_from)
		"host", "join":
			net.close()
			mode = ""
			ui.show_page("together")
		"hud":
			_pause(true)
		"pause":
			_pause(false)


func _environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.02, 0.48, 0.86)
	sky_mat.sky_horizon_color = Color(0.72, 0.90, 1.0)
	sky_mat.ground_horizon_color = Color(0.85, 0.93, 1.0)
	sky_mat.ground_bottom_color = Color(0.75, 0.86, 0.95)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.70, 0.80, 0.98)
	env.ambient_light_energy = 0.34
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.75, 0.89, 1.0)
	env.fog_depth_begin = 140.0
	env.fog_depth_end = 520.0
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	sky_ref = sky_mat
	env_ref = env
	sun_ref = sun
	cam = Camera3D.new()
	cam.fov = 68.0
	cam.far = 600.0
	add_child(cam)
	snow = _particles(Color(1, 1, 1, 0.9), 0.07, 140, 3.0)
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(16, 1, 20)
	snow.direction = Vector3(0, -1, 0)
	snow.initial_velocity_min = 2.0
	snow.initial_velocity_max = 4.0
	snow.gravity = Vector3.ZERO
	add_child(snow)


func _particles(c: Color, r: float, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var m := W.ball(r, 6)
	m.material = W.mat(c, true)
	p.mesh = m
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.spread = 25.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _new_race(preview := true) -> void:
	if world:
		world.queue_free()
	var map: int = map_id if mode == "tamu" else data.map
	var track: int = track_id if mode == "tamu" else data.track
	Race.layout = layout
	Race.zone = int(carry.get("zone", 1)) if (mode == "" and data.kind == ENDLESS and not preview) else 1
	var kind: int = kind_id if mode == "tamu" else _plain_kind()
	var level: int = data.level
	var wanted: int = data.bots
	if mode == "" and map >= 5 and not data.owned.has("arena_%d" % map):    # arena terkunci
		map = 0
		data.map = 0
	if mode == "" and data.kind == 5:    # tantangan harian
		var dp := Save.daily_pick()
		map = dp[0]
		track = dp[1]
		level = dp[2]
		wanted = 3
	elif mode == "" and data.kind in [6, 8]:    # sendirian / lawan boss
		wanted = 0 if data.kind == 6 else 1
		level = 2 if data.kind == 8 else level
	elif mode == "" and data.kind == ENDLESS:    # jalan tanpa akhir: sendirian, pemandangan berganti tiap zona
		wanted = 0
		if Race.zone > 1:
			map = (map + Race.zone - 1) % 5
	if mode == "" and data.kind == PETUALANGAN:    # arena dan aturan ditentukan babaknya
		var st := Maps.stage(data.stage)
		map = st["map"]
		track = st["track"]
		kind = st["kind"]
		level = st["level"]
		wanted = st["bots"]
	if preview:
		kind = Race.Mode.KLASIK
	if mode == "":
		# sistem gugur butuh lawan
		var rivals: int = 3 if kind == Race.Mode.GUGUR and wanted == 0 else wanted
		race = Race.new(1, rivals, 0, map, kind, track)
	else:
		race = Race.new(2, bots, 0 if mode == "tuan" else 1, map, kind, track)
	_theme(map, track)
	race.level = level
	if mode == "" and data.kind == 8 and not preview:
		race.boss = 1
	if mode == "" and data.kind == ENDLESS and not preview and not carry.is_empty():
		_apply_carry()
	if preview:    # layar menu: tidak perlu benda permainan sepanjang lintasan
		for list in [race.drop_list, race.boxes, race.boosts, race.ramps, race.rocks]:
			list.clear()
		Race.forks = []
	if mode == "" and data.owned.has("magnet"):
		race.player.magnet = 1.6
	if mode == "" and data.owned.has("gelembung"):
		race.player.bubble = 0.5
	world = Node3D.new()
	add_child(world)
	W.terrain(world, 560.0 if preview else -1.0)
	W.cliffs(world, 560.0 if preview else 1.0e9)
	blades = Scenery.build(world, map, 260.0 if preview else Race.LENGTH)
	for b in race.boosts:
		W.boost_arrow(world, b[0], b[1])
	for r in race.ramps:
		W.ramp(world, r[0], r[1], r[2], r[3])
	flickers.clear()
	for n in race.rocks.size():
		var k: Array = race.rocks[n]
		var fire := Scenery.obstacle(world, map, k[0], k[1], k[2], n)
		if fire:
			flickers.append(fire)
	drop_nodes.clear()
	for it in race.drop_list:
		drop_nodes.append(W.drop(world, W.at(it[0], it[1], 1.0 + it[2])))
	Scenery.forks(world, map)
	if not preview and (race.kind == Race.Mode.KLASIK or race.kind == Race.Mode.GUGUR):
		_finish_gate()
	Scenery.cull(world)

	otters.clear()
	sprays.clear()
	flames.clear()
	trails.clear()
	trail_points.clear()
	var furs := [Color(0.62, 0.38, 0.20), Color(0.42, 0.47, 0.56), Color(0.90, 0.55, 0.18), Color(0.28, 0.26, 0.33), Color(0.70, 0.62, 0.55)]
	var sleds := [Color(0.10, 0.62, 0.95), Color(0.93, 0.25, 0.30), Color(0.25, 0.75, 0.40), Color(0.62, 0.35, 0.85), Color(0.95, 0.45, 0.70)]
	if mode == "":
		sleds[0] = BOARDS.get(str(data.look.get("papan", "")), sleds[0])
	for i in race.racers.size():
		var mine: Array = ["", "", ""]
		if mode == "" and i == 0:
			mine = data.my_look()
		elif mode != "" and i < 2 and i < looks.size():
			mine = looks[i]
		var o := W.otter(world, W.FUR.get(mine[0], furs[i]), sleds[i])
		W.dress(o, str(mine[1]))
		W.dress(o, str(mine[2]))
		otters.append(o)
		var sp := _particles(Color(1, 1, 1, 0.85), 0.14, 36, 0.55)
		sp.direction = Vector3(0, 0.8, 1)
		sp.initial_velocity_min = 3.0
		sp.initial_velocity_max = 8.0
		sp.gravity = Vector3(0, -14, 0)
		sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		sp.emission_box_extents = Vector3(0.9, 0.1, 0.2)
		o["root"].add_child(sp)
		sp.position = Vector3(0, 0.15, 0.9)
		sprays.append(sp)
		var pair: Array = []
		for s in [-1.0, 1.0]:
			var f := _particles(Color.WHITE, 0.2, 60, 0.22)
			f.material_override = null
			f.direction = Vector3(0, 0.1, 1)
			f.spread = 6.0
			var fm := StandardMaterial3D.new()
			fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fm.vertex_color_use_as_albedo = true
			var fire := W.ball(0.2, 6)
			fire.material = fm
			f.mesh = fire
			var ramp := Gradient.new()
			ramp.set_color(0, Color(1.0, 0.82, 0.05, 1.0))
			ramp.add_point(0.45, Color(1.0, 0.36, 0.0, 0.95))
			ramp.set_color(2, Color(0.8, 0.08, 0.0, 0.0))
			f.color_ramp = ramp
			f.initial_velocity_min = 9.0
			f.initial_velocity_max = 15.0
			f.gravity = Vector3.ZERO
			var curve := Curve.new()
			curve.add_point(Vector2(0, 1))
			curve.add_point(Vector2(1, 0.1))
			f.scale_amount_curve = curve
			f.position = Vector3(s * 0.85, 0.5, 1.0)
			f.emitting = false
			o["root"].add_child(f)
			pair.append(f)
		flames.append(pair)
		var trail := MeshInstance3D.new()
		trail.mesh = ImmediateMesh.new()
		var trail_color: Color = Maps.LIST[map]["trail"]
		if mode == "" and i == 0:
			trail_color = TRAILS.get(str(data.look.get("jejak", "")), trail_color)
		trail.material_override = W.mat(trail_color, true)
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(trail)
		trails.append(trail)
		trail_points.append([])

	arrow_fingers.clear()
	tumbling.clear()
	flip_angle.clear()
	swaps.clear()
	dodging.clear()
	shown_at.clear()
	_peek_stop()
	stick_finger = -1
	hold_dir = 0
	paused = false
	ended = false
	counted = 0
	ui.set_racers(race.racers.size(), race.local)
	gear = Gear.new()
	world.add_child(gear)
	gear.setup(race, otters)
	extra = Mode3d.new()
	world.add_child(extra)
	extra.setup(race)
	gear._puff(W.at(14.0, 0.0, 0.5), 0.02)
	_sync(0.0)


func _plain_kind() -> int:
	if data.kind == ENDLESS:
		return Race.Mode.TANPA
	return Race.Mode.KLASIK if data.kind >= PETUALANGAN else data.kind


## Zona berikutnya: lintasan baru, laju dan semangat dibawa.
func _apply_carry() -> void:
	var me: RefCounted = race.player
	race.energy = minf(Race.ENERGY_MAX, float(carry["energy"]) + Race.ENERGY_ZONE)
	race.carry_d = float(carry["carry_d"])
	me.drops = int(carry["drops"])
	me.flips = int(carry["flips"])
	race.seen_drops = me.drops
	race.seen_flips = me.flips
	me.brake_left = float(carry["brake"])
	race.go()
	me.speed = float(carry["speed"])
	race.time = float(carry["time"])


func _next_zone() -> void:
	var me: RefCounted = race.player
	carry = {"zone": Race.zone + 1, "energy": race.energy, "carry_d": race.carry_d + Race.LENGTH - 40.0,
			"drops": me.drops, "flips": me.flips, "brake": me.brake_left, "speed": me.speed, "time": race.time}
	loading = true
	playing = false
	ui.show_loading(true)
	await get_tree().process_frame
	await get_tree().process_frame
	layout = randi()
	_new_race(false)
	if data.owned.has("salto_kilat"):
		race.player.flip_rate = 1.35
	playing = true
	ui.show_page("hud")
	await get_tree().process_frame
	loading = false
	ui.show_loading(false)
	ui.say("Zona %d!  Semangat +%d" % [Race.zone, int(Race.ENERGY_ZONE)])
	_sfx("win")
	if away:
		_auto_pause()


func _theme(map: int, track: int) -> void:
	var th: Dictionary = Maps.theme(map, track)
	sky_ref.sky_top_color = th["sky_top"]
	sky_ref.sky_horizon_color = th["sky"]
	sky_ref.ground_horizon_color = th["sky"]
	sky_ref.ground_bottom_color = th["fog"]
	env_ref.fog_light_color = th["fog"]
	env_ref.ambient_light_color = th["ambient"]
	env_ref.ambient_light_energy = th["energy"]
	sun_ref.light_color = th["sun"]
	sun_ref.light_energy = th["sun_energy"]
	var bit: SphereMesh = snow.mesh
	bit.radius = maxf(th["bit_size"], 0.01)   # ukuran nol bikin macet (Pantai Senja)
	bit.height = bit.radius * 2.0
	bit.material = W.mat(th["bits"], true)
	snow.visible = th["bit_size"] > 0.0
	var fall: float = th["bit_speed"]
	snow.direction = Vector3(0, signf(fall), 0)
	snow.initial_velocity_min = absf(fall) * 0.7
	snow.initial_velocity_max = absf(fall) * 1.3
	snow.restart()


func _finish_gate() -> void:
	var d := Race.LENGTH
	for s in [-1.0, 1.0]:
		W.add(world, W.cone(0.35, 0.35, 8.0), Color(0.95, 0.3, 0.3), W.at(d, s * 12.0, 4.0))
	var y := W.surf(d, 0.0)
	for i in 24:
		for j in 2:
			W.add(world, W.box(1.0, 0.8, 0.2), Color.BLACK if (i + j) % 2 == 0 else Color.WHITE,
					Vector3(-11.5 + i + Race.bend(d), y + 7.6 - j * 0.8, -d))


func _fire() -> void:
	if not playing or race.player.item == 0:
		return
	if mode == "tamu":
		race.player.item = 0
		_sfx("jump")
		net.send_input("senjata", 0.0)
	else:
		race.use()


## Hitung laju belok dari tombol panah atau setir geser, lalu terapkan ke berang-berang sendiri.
## Tombol: ketuk = sedikit, ditahan = makin tajam. Setir: makin jauh digeser makin tajam.
func _steer_update(dt: float) -> void:
	var push := 0.0
	if data.ctrl == 1:
		var dir := 0
		for v in arrow_fingers.values():
			dir += v
		dir = clampi(dir, -1, 1)
		if dir != hold_dir:
			hold_dir = dir
			hold_time = 0.0
		if dir != 0:
			if race.phase == Race.Phase.RIDE:
				hold_time += dt
			push = dir * lerpf(3.5, 12.0, clampf(hold_time / 0.5, 0.0, 1.0)) * SENS[data.sens_btn - 1]
	elif stick_finger >= 0:
		var off: float = (stick_x - stick_from.x) / get_viewport().get_visible_rect().size.x
		var amount := clampf((absf(off) - 0.012) / 0.2, 0.0, 1.0)
		push = signf(off) * pow(amount, 1.3) * 12.0 * SENS[data.sens - 1]
	ui.set_stick(data.ctrl == 0 and stick_finger >= 0, stick_from, stick_x)
	push = snappedf(push, 0.5)
	if push == race.player.push:
		return
	race.player.push = push
	if push == 0.0:
		race.player.target = race.player.x
	if mode == "tamu":
		net.send_input("tombol", push)

var brake_finger := -1


func _brake(on: bool) -> void:
	if mode == "tamu":
		net.send_input("rem", 1.0 if on else 0.0)
	else:
		race.brake(on)
	if on and not race.player.air:
		_sfx("rem")


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and playing and not paused and ui.current == "hud" and ui.brake_hit(e.position):
			brake_finger = e.index
			_brake(true)
			get_viewport().set_input_as_handled()
			return
		if not e.pressed and e.index == brake_finger:
			brake_finger = -1
			_brake(false)
			get_viewport().set_input_as_handled()
			return
	if e is InputEventScreenTouch and e.pressed and playing and not paused and ui.current == "hud" and ui.dodge_hit(e.position):
		if mode == "tamu":
			net.send_input("elak", 0.0)
			_sfx("pop")
		else:
			race.dodge()
		get_viewport().set_input_as_handled()
		return
	# salto hanya lewat tombolnya, supaya tidak terpencet saat menyetir
	if e is InputEventScreenTouch and e.pressed and playing and not paused and ui.current == "hud" and ui.flip_hit(e.position):
		if race.flip():
			_sfx("jump")
			if mode == "tamu":
				net.send_input("salto", 0.0)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		if e.pressed and playing and not paused and ui.current == "hud" and ui.arrow_hit(e.position) != 0:
			arrow_fingers[e.index] = ui.arrow_hit(e.position)
			get_viewport().set_input_as_handled()
			return
		if not e.pressed and e.index == stick_finger:
			stick_finger = -1
		if not e.pressed and arrow_fingers.has(e.index):
			arrow_fingers.erase(e.index)
			get_viewport().set_input_as_handled()
			return
	elif e is InputEventScreenDrag and arrow_fingers.has(e.index):
		var dir: int = ui.arrow_hit(e.position)
		if dir != 0:
			arrow_fingers[e.index] = dir
		get_viewport().set_input_as_handled()
		return
	elif e is InputEventScreenDrag and e.index == stick_finger:
		stick_x = e.position.x
		# titik tengah ikut bergeser kalau jari lewat batas, supaya balik arah tetap cepat
		var limit := get_viewport().get_visible_rect().size.x * 0.212
		stick_from.x = clampf(stick_from.x, stick_x - limit, stick_x + limit)
	if e is InputEventScreenTouch:
		if e.pressed and playing and not paused and ui.current == "hud" and ui.weapon_hit(e.position):
			fire_finger = e.index
			_fire()
			get_viewport().set_input_as_handled()
		elif not e.pressed and e.index == fire_finger:
			fire_finger = -1
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and e.index == fire_finger:
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if not playing or paused or ui.current != "hud":
		return
	if e is InputEventScreenTouch and e.pressed:
		if data.ctrl == 0:
			stick_finger = e.index
			stick_from = e.position
			stick_x = e.position.x

func _process(delta: float) -> void:
	if paused or (mode == "" and ui.current in ["pause", "result"]):
		return
	var dt := minf(delta, 0.05)
	if playing:
		_steer_update(dt)
		if race.player.assist != ASSIST[data.assist]:
			race.player.assist = ASSIST[data.assist]
			if mode == "tamu":
				net.send_input("bantu", race.player.assist)
		if mode == "tamu":
			race.predict(dt)
		else:
			race.step(dt)
			for e in race.events:
				_react_one(e[0], e[1])
			if mode == "tuan":
				if not race.events.is_empty() or not race.taken.is_empty():
					net.send_events(race.events.duplicate(), race.taken.duplicate())
				send_clock -= delta
				if send_clock <= 0.0:
					send_clock = 1.0 / 30.0
					net.send_state(race.pack())
			race.events.clear()
	_sync(dt)
	_peek_update(dt)
	if playing and not ended and not loading and mode == "" and race.kind == Race.Mode.TANPA and race.zone_done and race.phase == Race.Phase.RIDE:
		_next_zone()
		return
	if playing and not ended and (race.phase == Race.Phase.DONE or race.phase == Race.Phase.OVER):
		if mode == "tuan":
			net.send_state(race.pack())
		_finish()


const PEEK_TIME := 2.4
const PEEK_NAMES := {"rudal": "Rudal", "batu": "Batu", "bom": "Bom salju", "petir": "Petir",
		"pisang": "Pisang", "lumpur": "Lumpur", "beku": "Es beku", "tinta": "Tinta"}
var peek_who := -1
var peek_left := 0.0

func _peek_start(victim: int, why: String) -> void:
	if victim >= otters.size():
		return
	# kena beberapa sekaligus: sorot yang paling dekat
	var me: float = race.racers[race.local].d
	if peek_left > PEEK_TIME - 0.1 and absf(race.racers[peek_who].d - me) <= absf(race.racers[victim].d - me):
		return
	peek_who = victim
	_sfx("kena")    # nada riang: jebakanmu kena
	peek_left = PEEK_TIME
	ui.show_peek(true, "%s kena!" % PEEK_NAMES.get(why, "Jebakan"))
	_peek_move()

func _peek_move() -> void:
	var r: RefCounted = race.racers[peek_who]
	var side := -1.6 if r.x > 0.0 else 1.6    # dari depan agak samping, ke arah tengah jalan
	ui.peek_cam.position = W.at(r.d + 4.6, r.x + side, r.h + 2.7)
	ui.peek_cam.look_at(W.at(r.d, r.x, r.h + 0.8))

func _peek_update(dt: float) -> void:
	if peek_left <= 0.0:
		return
	peek_left -= dt
	if peek_left <= 0.0 or not playing or peek_who >= otters.size():
		_peek_stop()
	else:
		_peek_move()

func _peek_stop() -> void:
	peek_left = 0.0
	peek_who = -1
	ui.show_peek(false)

func _react_one(who: int, e: String) -> void:
	if e == "fall" and who < trail_points.size():
		trail_points[who].clear()
	if e in ["rudal", "batu", "bom", "petir", "pisang", "lumpur", "beku"] and who < otters.size():
		gear.blast(who)
	if (e == "tukar" or e == "tukar_pakai") and who < otters.size() and shown_at.has(who):
		# yang memakai melompat lebih tinggi supaya keduanya tidak bertabrakan di udara
		gear._puff(otters[who]["root"].position + Vector3(0, 1, 0), 1.3)
		swaps[who] = {"t": 0.0, "from": shown_at[who], "up": 6.0 if e == "tukar_pakai" else 3.5}
	if e == "elak":
		dodging[who] = 0.6
		gear._puff(otters[who]["root"].position + Vector3(0, 0.8, 0), 0.9)
		if who == race.local:
			_sfx("pop")
	if e == "tumble":
		tumbling[who] = TUMBLE_TIME
		tumble_from[who] = flip_angle.get(who, PI)
		otters[who]["lie"] = 0.0
		gear._puff(W.at(race.racers[who].d, race.racers[who].x, 0.4), 1.8)
	if e == "keluar" and who != race.local:
		ui.say("Satu tersingkir!" if race.kind == Race.Mode.GUGUR else "Ada yang kesapu!")
	if who != race.local:
		return
	if e.begins_with("kena:"):
		var part := e.split(":")
		_peek_start(int(part[1]), part[2])
		return
	match e:
		"byur":
			_sfx("splash")
			_buzz(150)
		"drop":
			_sfx("drop")
		"boost":
			_sfx("boost")
			ui.say("Wuiiih, ngebut!")
		"jump":
			_sfx("jump")
		"land":
			_sfx("land")
		"bump":
			_sfx("hit")
			ui.say("Senggol dong!")
			_buzz(40)
		"pop":
			_sfx("pop")
			ui.say("Pelindung pecah!")
		"hit":
			_sfx("hit")
			ui.say("Aduh, kejedot!")
			_buzz(120)
		"tumble":
			_sfx("hit")
			ui.say("Gedubrak!")
		"flip":
			_sfx("boost")
			ui.say("Salto! Dapat turbo!")
		"fall":
			_sfx("fall")
			ui.say(Maps.LIST[Race.map_no]["fall"])
		"dapat":
			_sfx("drop")
			ui.say("Dapat %s!" % Race.NAMES[race.player.item] if race.player.item > 0 else "Dapat senjata!")
		"pakai":
			_sfx("boost")
		"rudal", "batu", "bom", "petir", "pisang", "lumpur", "beku", "tukar":
			_sfx("hit")
			_buzz(100)
			ui.say({"rudal": "Kena rudal!", "batu": "Ketimpuk batu!", "bom": "Kena bom salju!",
					"petir": "Kesamber petir!", "beku": "Kamu dibekukan!", "tukar": "Posisimu ditukar!", "pisang": "Kepeleset!", "lumpur": "Nyangkut lumpur!"}[e])
		"tinta":
			ui.say("Layarmu kena tinta!")
		"selamat":
			ui.say("Berhasil menghindar!")
		"tahan":
			ui.say("Perisai nahan!")
		"keluar":
			_sfx("fall")
			_buzz(200)
			ui.say("Semangat habis!" if race.kind == Race.Mode.TANPA else ("Kesapu ombak!" if race.kind == Race.Mode.OMBAK else "Tersingkir!"))
		"mahkota":
			_sfx("win")
			ui.say("Mahkota di tanganmu!")
		"lepas":
			_sfx("hit")
			ui.say("Mahkotamu lepas!")
		"win":
			_sfx("splash")
			_sfx("win")


func _texts() -> void:
	var hint := ""
	var me: RefCounted = race.player
	if race.phase == Race.Phase.AIM:
		hint = "Bersiap!\n" + ("Tahan tombol panah untuk belok" if data.ctrl == 1 else "Tempel jari, geser untuk belok")
	elif race.phase == Race.Phase.RIDE:
		if me.out:
			hint = "Tunggu temanmu..." if mode != "" else ""
		elif mode != "" and me.finish > 0.0:
			hint = "Kamu sudah finis!\nTunggu temanmu..."
		elif me.air and me.falling <= 0.0:
			hint = "Tekan tombol salto!" if me.flip < 0.0 else ""
		elif me.d < 120.0 and race.kind != Race.Mode.KLASIK:
			hint = ["", "Rebut mahkotanya,\npegang selama mungkin!", "Jangan jadi yang\npaling belakang!", "Jangan sampai\nkekejar ombak!", "Ambil tetesan dan salto\nsupaya semangat terisi!" if Race.zone == 1 else ""][race.kind]
		elif me.d < 120.0:
			hint = ("Tekan panah kiri-kanan,\n" if data.ctrl == 1 else "Geser jauh = belok tajam,\n") + "kejar panah kuning!"
	var number := 0
	if playing and race.phase == Race.Phase.AIM:
		number = clampi(ceili(race.count), 1, 3)
	if number != counted:
		ui.set_count(number)
		if number > 0:
			_sfx("pop")
		elif playing and race.phase == Race.Phase.RIDE:
			ui.say("Meluncur!")
			_sfx("boost")
		counted = number
	var arrows: bool = data.ctrl == 1 and playing and race.phase != Race.Phase.DONE and race.phase != Race.Phase.OVER
	# oranye = masih sempat berputar, abu-abu = terlalu mepet (bakal gedubrak)
	var up: bool = race.phase == Race.Phase.RIDE and me.air and me.falling <= 0.0 and me.flip < 0.0
	var left_air: float = (me.vy + sqrt(maxf(0.0, me.vy * me.vy + 2.0 * Race.GRAV * me.h))) / Race.GRAV
	ui.set_flip(playing and race.phase == Race.Phase.RIDE and me.finish <= 0.0, up, left_air > Race.FLIP_TIME / me.flip_rate)
	ui.set_arrows(arrows, int(signf(me.push)))
	ui.set_weapon(me.item if race.phase == Race.Phase.RIDE else 0, me.ink)
	ui.set_blocked(race.weapon_block(race.local))
	if brake_finger >= 0 and (not playing or paused):
		brake_finger = -1
		_brake(false)
	ui.set_brake(playing and race.phase == Race.Phase.RIDE and me.finish <= 0.0, me.brake_left / Race.BRAKE_FULL, me.skid, not me.air)
	ui.set_dodge(playing and race.phase == Race.Phase.RIDE and me.alert > 0.0 and (mode == "tamu" or me.dodge_cd <= 0.0))
	var rank := ""
	var status := ""
	var near := 0.0          # seberapa dekat ombak, 0..1
	if race.phase == Race.Phase.RIDE:
		rank = "#%d" % race.position_now()
		match race.kind:
			Race.Mode.MAHKOTA:
				status = "Sisa %d detik  |  mahkotamu %d detik" % [ceili(maxf(0.0, Race.CROWN_TIME - race.time)), int(me.held)]
			Race.Mode.GUGUR:
				if not me.stopped():
					var last: bool = not race.racers.any(func(o): return o != me and not o.stopped() and o.d < me.d)
					status = "Gugur dalam %d detik%s" % [ceili(maxf(0.0, race.out_clock)), "\nAWAS, kamu paling belakang!" if last else ""]
			Race.Mode.OMBAK:
				rank = "%d m" % int(me.d)
				if not me.out:
					var gap: float = race.wave_gap(race.local)
					status = "Ombak %d m di belakang" % int(gap)
					near = clampf(1.0 - gap / 40.0, 0.0, 1.0)
			Race.Mode.TANPA:
				rank = str(race.score())
				status = "Zona %d" % Race.zone
	ui.update_hud(me.drops, rank, hint)
	ui.set_status(status, near)
	ui.set_turbo(playing and race.phase == Race.Phase.RIDE and me.boost > 0.0)
	ui.set_energy(playing and race.phase == Race.Phase.RIDE and race.kind == Race.Mode.TANPA and not me.out, race.energy / Race.ENERGY_MAX)


## Uji dua salinan game di satu komputer.
func _test_net(as_host: bool) -> void:
	if as_host:
		_host_room()
		while net.friend == 0:
			await get_tree().process_frame
		_host_start(2)
	else:
		_join_room()
		var found := [""]
		net.room_found.connect(func(ip: String): found[0] = ip)
		var waited := 0.0
		while found[0] == "" and waited < 4.0:
			await get_tree().create_timer(0.2).timeout
			waited += 0.2
		print("UJI ruang ditemukan: ", found[0] if found[0] != "" else "tidak")
		_connect_ip(found[0] if found[0] != "" else "127.0.0.1")
		while not playing:
			await get_tree().process_frame
	var steer_clock := 0.0
	var shot := false
	while not ended and playing:
		await get_tree().process_frame
		for b in race.boosts:
			if b[0] - race.player.d > 0 and b[0] - race.player.d < 45:
				race.player.target = b[1]
		steer_clock -= get_process_delta_time()
		if not as_host and steer_clock <= 0.0:
			steer_clock = 0.1
			net.send_input("setir", race.player.target)
		if not as_host and not shot and race.player.d > 200.0:
			shot = true
			if DisplayServer.get_name() != "headless":
				_save("shot_tamu.png")
	var list := []
	for r in race.racers:
		list.append("%.0f/%.0f/%d" % [r.d, r.finish, r.drops])
	print("UJI %s selesai=%s pembalap(jarak/finis/tetesan)=%s" % ["tuan" if as_host else "tamu", ended, list])
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func _sync(dt: float) -> void:
	t += dt
	var p: RefCounted = race.player
	extra.update(t)
	for i in race.racers.size():
		var r: RefCounted = race.racers[i]
		var o: Dictionary = otters[i]
		var root: Node3D = o["root"]
		var at := Vector3(r.d, r.x, r.h)
		var swap_turn := 0.0
		if swaps.has(i):    # terbang dari tempat lama ke tempat baru
			var sw: Dictionary = swaps[i]
			sw["t"] += dt
			var k: float = sw["t"] / SWAP_TIME
			if k >= 1.0:
				swaps.erase(i)
				gear._puff(W.at(r.d, r.x, r.h + 1.0), 1.2)
			else:
				var from: Vector3 = sw["from"]
				var soft := smoothstep(0.0, 1.0, k)
				at.x = lerpf(from.x + r.speed * sw["t"], r.d, soft)
				at.y = lerpf(from.y, r.x, soft)
				at.z = lerpf(from.z, r.h, soft) + sin(k * PI) * float(sw["up"])
				swap_turn = soft * TAU * 2.0
		shown_at[i] = at
		var pos := W.at(at.x, at.y, at.z)
		root.position = pos
		if swaps.has(i) and not o.has("pindah"):
			var orb := W.add(root, W.ball(1.7), Color(0.72, 0.42, 1.0, 0.4), Vector3(0, 1.2, 0))
			orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			o["pindah"] = orb
		if o.has("pindah"):
			o["pindah"].visible = swaps.has(i)
		root.rotation = Vector3(-atan(W.SLOPE) if not r.air else clampf(r.vy * 0.02, -0.25, 0.25),
				clampf(-r.vx * 0.035, -0.45, 0.45), clampf(-r.vx * 0.02, -0.25, 0.25))
		var follow: float = 1.0 if not r.human else r.assist
		root.rotation.y -= atan((Race.bend(r.d + 3.0) - Race.bend(r.d - 3.0)) / 6.0) * follow
		root.rotation.y += swap_turn
		if r.skid:    # badan condong ke belakang saat mengerem
			root.rotation.x += 0.35
		if dodging.has(i):    # guling ke samping
			dodging[i] -= dt
			var roll: float = 1.0 - dodging[i] / 0.6
			root.rotation.z += smoothstep(0.0, 1.0, clampf(roll, 0.0, 1.0)) * TAU * (1.0 if r.x < 0.0 else -1.0)
			if dodging[i] <= 0.0:
				dodging.erase(i)
		var wobble: float = clampf(absf(r.knock) / 9.0, 0.0, 1.0) * sin(t * 24.0) * 0.16
		root.rotation.z += clampf(-r.knock * 0.03, -0.3, 0.3)
		o["spin"].scale = Vector3(1.0 - wobble, 1.0 + wobble, 1.0 - wobble)
		o["spin"].scale *= 1.0 + 0.7 * clampf(minf(r.giant * 3.0, (6.0 - r.giant) * 3.0), 0.0, 1.0)
		if r.frozen > 0.0 and not o.has("es"):
			var cube := W.add(root, W.box(2.9, 3.4, 2.9), Color(0.65, 0.9, 1.0, 0.45), Vector3(0, 1.5, 0))
			cube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			o["es"] = cube
		if o.has("es"):
			o["es"].visible = r.frozen > 0.0
		var gait := 3 if r.air or r.boost > 0.0 or r.flip >= 0.0 or r.speed > 28.0 else (2 if r.speed >= 17.0 else 1)
		if not playing or race.phase == Race.Phase.AIM or r.finish > 0.0:
			gait = 0
		elif r.falling > 0.0:
			gait = 2        # kaki menggapai-gapai
		elif r.frozen > 0.0:
			gait = 0
		if r.flip >= 0.0 or r.falling > 0.0:
			tumbling.erase(i)
		elif tumbling.get(i, 0.0) > 0.0:    # gagal salto: badan tegak, diputar di bawah
			gait = 0
		W.pose(o, gait, r.speed, dt)
		var riding: bool = race.phase == Race.Phase.RIDE and not r.air and not swaps.has(i)
		sprays[i].emitting = riding and (gait >= 2 or r.skid)
		if riding and gait > 0:
			var big: float = 1.0 + 0.7 * clampf(minf(r.giant * 3.0, (6.0 - r.giant) * 3.0), 0.0, 1.0)
			_trail(i, r, gait, big)
		elif (r.air or swaps.has(i)) and not trail_points[i].is_empty() and trail_points[i][-1] != null:
			trail_points[i].append(null)
		o["spin"].rotation.x = r.flip / Race.FLIP_TIME * TAU if r.flip >= 0.0 else 0.0
		o["spin"].position.y = 0.8
		if r.flip >= 0.0:    # badan sedang telungkup, jadi sudutnya tertinggal seperempat putaran
			flip_angle[i] = r.flip / Race.FLIP_TIME * TAU - PI / 2.0
		var bubble: MeshInstance3D = o["bubble"]
		bubble.visible = r.bubble > 0.0 or race.phase == Race.Phase.AIM
		var k: float = 0.45 + r.bubble * 0.55 if r.bubble > 0.0 else 0.02
		bubble.scale = Vector3(k, k, k)
		for f in flames[i]:
			f.emitting = r.boost > 0.0
		ui.set_progress(i, 0.0 if race.phase == Race.Phase.AIM else r.d / Race.LENGTH)
		if r.falling > 0.0:    # berguling selama jatuh
			root.rotation.x = t * 5.0
			root.rotation.z = sin(t * 4.0) * 0.6
		if tumbling.get(i, 0.0) > 0.0:
			tumbling[i] -= dt
			_tumble_pose(o, tumble_from[i], 1.0 - clampf(tumbling[i] / TUMBLE_TIME, 0.0, 1.0))
		root.visible = (playing or i == race.local) and not r.out and (r.ghost <= 0.0 or r.falling > 0.0 or fmod(t * 7.0, 1.0) < 0.55)
		if not playing:
			root.rotation = Vector3(0, PI + sin(t * 0.8) * 0.35, 0)

	for i in race.drop_list.size():
		var it: Array = race.drop_list[i]
		var n: Node3D = drop_nodes[i]
		n.visible = not it[3] and absf(it[0] - p.d - 60.0) < 90.0
		if n.visible:
			n.rotation.y = t * 2.0
	for i in flickers.size():
		flickers[i].scale.y = 0.8 + 0.35 * absf(sin(t * 7.0 + i))
	for hub in blades:
		hub.rotation.z = t * 0.9

	var view: Vector3 = shown_at.get(race.local, Vector3(p.d, p.x, p.h))
	# kamera mengikuti di belakang
	var base: float = -view.x * W.SLOPE
	var fast := clampf((p.speed - 26.0) / 22.0, 0.0, 1.0)
	var over_gap := 0.0
	for g in Race.GAPS:
		if view.x > g - 22.0 and view.x < g + Race.GAP_LEN + 8.0:
			over_gap = 1.0
	lift = lerpf(lift, over_gap, minf(1.0, dt * 3.0))
	var px: float = view.y + Race.bend(view.x)
	cam_x = lerpf(cam_x, px, 1.0 - exp(-CAM_FOLLOW[data.cam_follow - 1] * dt))
	cam_x = clampf(cam_x, px - 3.2, px + 3.2)    # jangan sampai keluar layar
	fall_view = lerpf(fall_view, 1.0 if p.falling > 0.0 else 0.0, 1.0 - exp(-4.0 * dt))
	cam_h = lerpf(cam_h, maxf(p.h, 0.0), 1.0 - exp(-(4.0 if p.h < 8.0 else 10.0) * dt))
	var soar := maxf(0.0, cam_h - 8.0)
	var far: float = CAM_DIST[data.cam_dist - 1]
	var turn: float = (Race.bend(view.x + 10.0) - Race.bend(view.x - 4.0)) / 14.0
	cam_turn = lerpf(cam_turn, turn, 1.0 - exp(-CAM_FOLLOW[data.cam_follow - 1] * 1.4 * dt))
	var back: float = 11.6 * far + fast * 0.6
	back *= 1.0 - 0.65 * fall_view
	cam.position = Vector3(cam_x - cam_turn * back, base + 6.8 * far + cam_h * 0.7 + soar * 0.3 + lift * 4.0 + fall_view * 4.0, -view.x + back)
	var aim := Vector3(cam_x + cam_turn * 9.0, base + 0.9 + cam_h * 0.6 + soar * 0.38 - lift * 4.0, -view.x - 9.0)
	cam.look_at(aim.lerp(Vector3(view.y + Race.bend(view.x), base + p.h + 1.0, -view.x), fall_view))
	cam.fov = lerpf(cam.fov, 63.0 + fast * 6.0, minf(1.0, dt * 4.0))
	snow.position = cam.position + Vector3(0, 6, -16)
	if not playing:
		cam_x = p.x + Race.bend(p.d)
		cam_h = 0.0
		cam_turn = 0.0
		fall_view = 0.0
		var seat := W.at(0.0, 0.0)
		cam.position = seat + Vector3(sin(t * 0.3) * 0.6, 4.2, 13.0)
		cam.look_at(seat + Vector3(0, -1.2, 0))
		if ui.current == "shop":
			cam.position = seat + Vector3(sin(t * 0.3) * 0.6, 4.6, 11.0)
			cam.look_at(seat + Vector3(0, -1.2, 0))
		cam.fov = 62.0
	gear.update(t)
	_texts()


## Gagal salto: ambruk sesuai sampai mana putarannya, tertancap sebentar, lalu bangun.
## Sudut 0 = tegak, 90 = telentang, 180 = kepala di bawah, -90 atau 270 = tengkurap.
func _tumble_pose(o: Dictionary, from: float, p: float) -> void:
	var a := wrapf(rad_to_deg(from), -90.0, 270.0)
	var rest := 270.0                       # hampir selesai berputar: nyungsep muka
	if a < -20.0:
		rest = -90.0                        # baru mulai: jatuh tengkurap
	elif a < 135.0:
		rest = 90.0                         # jatuh telentang
	elif a < 230.0:
		rest = 180.0                        # kepala menancap di salju
	var up := 0.0 if rest < 100.0 else 360.0
	var angle := lerpf(a, rest, ease(clampf(p / 0.12, 0.0, 1.0), 0.5))
	if p > 0.62:
		angle = lerpf(rest, up, smoothstep(0.62, 1.0, p))
	var tilt := absf(wrapf(angle, -180.0, 180.0))
	var lift := lerpf(0.0, -0.25, tilt / 90.0) if tilt <= 90.0 else lerpf(-0.25, 0.3, (tilt - 90.0) / 90.0)
	o["spin"].rotation.x = deg_to_rad(angle)
	o["spin"].position.y = 0.8 + lift
	if rest == 180.0 and p < 0.62:          # kaki menendang-nendang di udara
		for i in 2:
			o["legs"][i].rotation.x = sin(p * 55.0 + i * PI) * 0.55


## Jejak di salju: jalan/lari = tapak kaki kiri-kanan, meluncur = satu jalur lebar bekas perut.
## Ukurannya ikut besar saat jadi raksasa.
func _trail(i: int, r: RefCounted, gait: int, size: float) -> void:
	var pts: Array = trail_points[i]
	var here := W.at(r.d, r.x, 0.07)
	var belly := gait == 3
	var last = pts[-1] if not pts.is_empty() else null
	var stride: float = 1.0 if belly else (1.5 if gait == 1 else 2.4) * size
	if last != null and last["belly"] == belly and last["pos"].distance_to(here) < stride:
		return
	var ahead := Vector3(Race.bend(r.d + 1.0) - Race.bend(r.d) + r.vx / maxf(r.speed, 8.0), 0.0, -1.0).normalized()
	var side := Vector3(-ahead.z, 0.0, ahead.x)
	var foot := 1.0 if last == null or last.get("foot", -1.0) < 0.0 else -1.0
	var at := here if belly else here + side * foot * 0.34 * size
	pts.append({"pos": at, "belly": belly, "size": size, "ahead": ahead, "side": side, "foot": foot})
	while pts.size() > 48:
		pts.pop_front()
	var mesh: ImmediateMesh = trails[i].mesh
	mesh.clear_surfaces()
	var started := false
	for n in pts.size():
		var m = pts[n]
		if m == null:
			continue
		var p = pts[n - 1] if n > 0 else null
		if m["belly"] and (p == null or not p["belly"] or p["pos"].distance_to(m["pos"]) > 6.0):
			continue
		if not started:
			mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			started = true
		var s: float = m["size"]
		if m["belly"]:
			# makin tipis di ujung belakang
			var wide: float = (0.3 + 0.4 * float(n) / pts.size()) * s
			var from: Vector3 = p["pos"]
			var to: Vector3 = m["pos"]
			var w: Vector3 = m["side"] * wide
			for v in [from - w, to - w, to + w, from - w, to + w, from + w]:
				mesh.surface_add_vertex(v)
		else:
			var f: Vector3 = m["ahead"]
			var g: Vector3 = m["side"]
			_dot_mark(mesh, m["pos"], f, g, 0.22 * s, 0.30 * s)                  # telapak
			for toe in [-1.0, 0.0, 1.0]:                                          # tiga jari
				_dot_mark(mesh, m["pos"] + f * (0.45 - absf(toe) * 0.07) * s + g * toe * 0.19 * s, f, g, 0.085 * s, 0.11 * s)
	if started:
		mesh.surface_end()


## Bulatan lonjong menempel di permukaan salju.
func _dot_mark(mesh: ImmediateMesh, mid: Vector3, ahead: Vector3, side: Vector3, wide: float, long: float) -> void:
	var rim: Array = []
	for k in 10:
		var a := k * TAU / 10.0
		var v := mid + side * cos(a) * wide + ahead * sin(a) * long
		v.y = mid.y + (v.z - mid.z) * W.SLOPE
		rim.append(v)
	for k in 10:
		mesh.surface_add_vertex(mid)
		mesh.surface_add_vertex(rim[k])
		mesh.surface_add_vertex(rim[(k + 1) % 10])

## Mengambil gambar contoh untuk diperiksa.
func _shots() -> void:
	ui.show_page("splash")
	await get_tree().create_timer(0.6).timeout
	_save("shot_0.png")
	_menu()
	await get_tree().create_timer(0.6).timeout
	_save("shot_1.png")
	data.coins = 250
	ui.show_page("shop")
	await get_tree().create_timer(0.6).timeout
	_save("shot_2.png")
	await _start()
	await _frames(20)
	await get_tree().create_timer(0.3).timeout
	_save("shot_hitung.png")
	data.ctrl = 1
	race.go()
	await get_tree().create_timer(0.6).timeout
	_save("shot_tombol.png")
	_pause(true)
	ui.show_page("settings")
	await get_tree().create_timer(0.5).timeout
	_save("shot_atur.png")
	_pause(false)
	data.ctrl = 0
	while race.phase == Race.Phase.AIM:
		await get_tree().process_frame
	print("MULAI fase=%d kecepatan=%.0f" % [race.phase, race.player.speed])
	while race.player.d < 243.0 and race.phase == Race.Phase.RIDE:
		await get_tree().process_frame
	race.player.item = 1
	race.traps.append([900, 3, race.player.d + 7.0, race.player.x - 3.0, 1])
	race.shots.append([901, 1, race.player.d + 6.0, race.player.x + 2.0, 0, -1, 9.0])
	_sync(0.016)
	await get_tree().create_timer(0.35).timeout
	_save("shot_3.png")
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.index = 1
	tap.position = get_viewport().get_final_transform() * ui.weapon.get_global_rect().get_center()
	Input.parse_input_event(tap)
	await _frames(3)
	print("SENJATA sisa=%d peluru=%d" % [race.player.item, race.shots.size()])
	_pause(true)
	await get_tree().create_timer(0.6).timeout
	_save("shot_4.png")
	_pause(false)
	for n in 2:
		race.player.ink = 0.0
		_sync(0.016)
		race.player.ink = 4.0
		_sync(0.016)
		await get_tree().create_timer(0.3).timeout
		_save("tinta%d.png" % n)
	race.player.ink = 0.0
	race.player.d = Race.LENGTH - 5.0
	while race.phase == Race.Phase.RIDE:
		race.step(1.0 / 30.0)
	await get_tree().create_timer(0.8).timeout
	_save("shot_5.png")
	_menu()
	ui.show_page("together")
	await get_tree().create_timer(0.5).timeout
	_save("shot_6.png")
	ui.show_host(["192.168.1.5"])
	ui.friend_here(true)
	await get_tree().create_timer(0.5).timeout
	_save("shot_7.png")
	ui.show_join()
	ui.add_room("192.168.1.5")
	await get_tree().create_timer(0.5).timeout
	_save("shot_8.png")
	for m in Maps.LIST.size():
		data.map = m
		_menu()
		await _start()
		race.go()
		var spot := 0
		for ahead in [-16.0, 30.0]:
			paused = true
			race.player.d = Race.forks[0][0] + ahead
			race.player.x = 8.0
			race.player.target = 8.0
			_sync(3.0)
			_sync(3.0)
			await get_tree().create_timer(0.4).timeout
			_save("peta%d_%d.png" % [m, spot])
			spot += 1
		paused = false
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("res://" + name)