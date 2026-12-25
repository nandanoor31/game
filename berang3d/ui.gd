extends CanvasLayer
## Semua tampilan: pembuka, menu, toko, pengaturan, layar main, hasil.

signal play
signal map_step(step: int)
signal replay
signal to_menu
signal pause(on: bool)
signal settings_changed
signal look_changed
signal host_room
signal join_room
signal connect_ip(ip: String)
signal leave_room
signal start_match(bots: int)

const Art := preload("res://art.gd")
const Save := preload("res://save.gd")
const Race := preload("res://race.gd")
const Maps := preload("res://maps.gd")
const UPDATE_JSON := "https://github.com/nandanoor31/game/releases/download/berang3d/update.json"
const BUILD := 15
const NAVY := Color(0.06, 0.22, 0.38)
const ORANGE := Color(1.0, 0.56, 0.08)
const BLUE := Color(0.13, 0.55, 0.92)
const GREEN := Color(0.18, 0.72, 0.38)

var save: RefCounted
var pages := {}
var current := ""
var font: FontVariation
var update_url := ""
const APK_BARU := "user://berang-baru.apk"
var unduhan: HTTPRequest
var apk_siap := false

var menu_coins: Label
var menu_best: Label
var menu_rows: Array = []   # pilihan yang disembunyikan saat petualangan
var shop_coins: Label
var shop_list: VBoxContainer
var shop_tab := 0
var shop_page := 0
var shop_pager: HBoxContainer
var shop_page_label: Label
var shop_tabs: Array = []
var toggles := {}
var lbl_drops: Label
var lbl_rank: Label
var lbl_status: Label
var tide: TextureRect
var wind: Control
var lbl_hint: Label
var lbl_count: Label
var map_labels: Array = []
var lbl_pop: Label
var pop_tween: Tween
var bar_marks: Array = []
var loading_screen: ColorRect
var res_title: Label
var res_text: Label
var res_coins: Label
var btn_update: Button
var btn_again: Button
var together_note: Label
var host_info: Label
var host_status: Label
var btn_start: Button
var bot_buttons: Array = []
var bot_choice := 0
var room_list: VBoxContainer
var join_note: Label
var weapon: Button
var arrows: Array = []       # [kiri, kanan]
var arrow_gap: Control
var stick_ring: Panel
var btn_flip: Button
var btn_dodge: Button
var btn_brake: Button
var brake_bar: ProgressBar
var energy_bar: ProgressBar
var energy_col := Color.WHITE
var stick_knob: Panel
var settings_from := "menu"
var steppers: Array = []
var weapon_icon: Control
var weapon_name: Label
var weapon_now := 0
var ink: Control
var ink_left := 0.0

# ---- tata letak tombol (bisa digeser, diperbesar, dipudarkan)
const CTL_KEYS := ["senjata", "salto", "elak", "rem", "kiri", "kanan"]
const CTL_BASE := {"senjata": Vector2(180, 180), "salto": Vector2(196, 180), "elak": Vector2(180, 180),
		"rem": Vector2(196, 180), "kiri": Vector2(230, 190), "kanan": Vector2(230, 190)}
const CTL_NAME := {"senjata": "Senjata", "salto": "Salto", "elak": "Elak", "rem": "Rem",
		"kiri": "Panah kiri", "kanan": "Panah kanan"}
var layout_mode := false
var ctl_scale := {}
var ctl_op := {}
var lay_sel := ""
var lay_touch := {}
var lay_drag := false
var lay_grab := Vector2.ZERO
var lay_pinch := 0.0
var lay_pinch_scale := 1.0
var sel_frame: Panel
var lay_info: Label


func setup(data: RefCounted) -> void:
	save = data
	font = _weight(600)
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 34
	for page in ["splash", "menu", "shop", "settings", "hud", "layout", "pause", "result", "together", "host", "join"]:
		var root := Control.new()
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.theme = t
		root.visible = false
		add_child(root)
		pages[page] = root
	_splash()
	_menu()
	_shop()
	_settings()
	_hud()
	_layout()
	_pause()
	_result()
	_together()
	_host()
	_join()
	_loading()
	_check_update()


## Keterangan singkat mode yang dipilih.
func _show_best() -> void:
	var adventure: bool = save.kind == 4
	_paint_options()
	if save.kind == 5:
		var dp := Save.daily_pick()
		menu_best.text = "Tantangan hari ini\n%s  -  %s\nMasuk 2 besar, bonus 100 koin" % [Maps.LIST[dp[0]]["name"], Maps.TRACKS[dp[0]][dp[1]]]
		return
	if adventure:
		var st := Maps.stage(save.stage)
		menu_best.text = "Babak %d\n%s  -  %s\nMasuk 2 besar untuk lanjut" % [save.stage + 1,
				Maps.LIST[st["map"]]["name"], Maps.TRACKS[st["map"]][st["track"]]]
		return
	menu_best.text = ["Rekor tetesan: %d" % save.best, "Pegang mahkota paling lama",
			"Paling belakang tersingkir", "Dikejar air bah, rekor %d m" % save.flood_best, "", "", "Lawan sendirian: pecahkan rekor waktumu", "Kumpulkan tetesan sebanyak mungkin", "Kalahkan raksasa penjaga lintasan",
			"Jalan tanpa akhir, jaga semangatmu\nRekor skor: %d" % save.endless_best][save.kind]


func show_page(name: String) -> void:
	if name == "settings" and current in ["menu", "pause"]:
		settings_from = current
	current = name
	for s in steppers:
		s.call()
	if layout_mode and name != "layout":
		layout_mode = false
		lay_touch.clear()
	if name == "hud":
		apply_layout()
	for k in pages:
		pages[k].visible = k == name or (k == "hud" and name in ["pause", "result", "layout"])
	if name == "menu":
		menu_coins.text = str(save.coins)
		_show_best()
		btn_update.visible = update_url != ""
	elif name == "shop":
		_fill_shop()
	elif name == "layout":
		_enter_layout()
	var p: Control = pages[name]
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.25)


# ---------- bahan dasar ----------

func _weight(w: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://font/Fredoka.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return f


func _text(parent: Node, text: String, size: int, color := Color.WHITE, outline := NAVY, bold := 600) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _weight(bold))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline.a > 0.0:
		l.add_theme_color_override("font_outline_color", outline)
		l.add_theme_constant_override("outline_size", int(size * 0.22))
	parent.add_child(l)
	return l


## Tulisan panjang mengecil sendiri, tidak melebarkan kotaknya.
func _fit(l: Label, size: int) -> Label:
	l.clip_text = true
	l.draw.connect(func():
		var f := l.get_theme_font("font")
		var wide := 0.0
		for line in l.text.split("\n"):
			wide = maxf(wide, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		wide += size * 0.25
		var used := size
		if l.size.x > 40.0 and wide > l.size.x:
			used = int(size * l.size.x / wide)
		if l.get_theme_font_size("font_size") != used:
			l.add_theme_font_size_override("font_size", used), CONNECT_DEFERRED)
	return l


func _box(color: Color, radius := 34, lip := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(18)
	s.content_margin_left = 30
	s.content_margin_right = 30
	if lip > 0:
		s.border_width_bottom = lip
		s.border_color = color.darkened(0.35)
	s.shadow_color = Color(0, 0.1, 0.2, 0.22)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 6)
	return s


func _button(parent: Node, text: String, color: Color, size := 38, height := 108) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_override("font", _weight(700))
	b.add_theme_font_size_override("font_size", size)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_outline_color", color.darkened(0.55))
	b.add_theme_constant_override("outline_size", 8)
	b.add_theme_stylebox_override("normal", _box(color, 36, 12))
	b.add_theme_stylebox_override("hover", _box(color.lightened(0.06), 36, 12))
	b.add_theme_stylebox_override("pressed", _box(color.darkened(0.12), 36, 4))
	b.add_theme_stylebox_override("disabled", _box(Color(0.6, 0.66, 0.72), 36, 12))
	var shine := Panel.new()
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gs := StyleBoxFlat.new()
	gs.bg_color = Color(1, 1, 1, 0.22)
	gs.set_corner_radius_all(20)
	shine.add_theme_stylebox_override("panel", gs)
	shine.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shine.offset_left = 18
	shine.offset_right = -18
	shine.offset_top = 8
	shine.offset_bottom = height * 0.32
	b.add_child(shine)
	parent.add_child(b)
	return b


func _column(parent: Control, margin := 40) -> VBoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, margin)
	m.add_theme_constant_override("margin_top", 56)
	m.add_theme_constant_override("margin_bottom", 56)
	parent.add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 22)
	m.add_child(v)
	return v


func _row(parent: Node, gap := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", gap)
	parent.add_child(h)
	return h


func _space(parent: Node) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(c)
	return c


func _chip(parent: Node, icon: String, text: String) -> Label:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.92), 40))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(p)
	var h := _row(p, 10)
	h.add_child(Art.make(icon, 46))
	return _text(h, text, 36, NAVY, Color(0, 0, 0, 0), 700)


func _card(parent: Node) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(Color(0.97, 0.99, 1.0, 0.96), 48))
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	p.add_child(v)
	return v


func _dim(page: Control, alpha: float) -> void:
	var r := ColorRect.new()
	r.color = Color(0.02, 0.1, 0.2, alpha)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(r)


# ---------- halaman ----------

func _splash() -> void:
	var page: Control = pages["splash"]
	var bg := ColorRect.new()
	bg.color = Color(0.10, 0.50, 0.85)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(bg)
	var v := _column(page)
	_space(v)
	var logo := Art.make("logo", 420)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo.pivot_offset = Vector2(210, 210)
	v.add_child(logo)
	_text(v, "BERANG", 112, Color(1.0, 0.86, 0.2), NAVY, 700)
	_text(v, "MELUNCUR", 82, Color.WHITE, NAVY, 700)
	_space(v)
	_text(v, "Siap-siap basah...", 34)
	bg.gui_input.connect(func(e: InputEvent):
		if e is InputEventScreenTouch and e.pressed and current == "splash":
			show_page("menu"))


## Layar memuat: menutupi permainan selama lintasan disiapkan.
func _loading() -> void:
	loading_screen = ColorRect.new()
	loading_screen.color = Color(0.10, 0.50, 0.85)
	loading_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_screen.visible = false
	var t := Theme.new()
	t.default_font = font
	loading_screen.theme = t
	add_child(loading_screen)
	var v := _column(loading_screen)
	_space(v)
	var logo := Art.make("logo", 300)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(logo)
	_text(v, "Memuat...", 72, Color(1.0, 0.86, 0.2), NAVY, 700)
	_text(v, "Lintasannya lagi disiapkan", 34)
	_space(v)


func show_loading(on: bool) -> void:
	loading_screen.visible = on


func start_splash() -> void:
	show_page("splash")
	var logo: Control = pages["splash"].get_child(1).get_child(0).get_child(1)
	logo.scale = Vector2(0.2, 0.2)
	var t := create_tween()
	t.tween_property(logo, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(logo, "rotation", -0.1, 0.15)
	t.tween_property(logo, "rotation", 0.1, 0.2)
	t.tween_property(logo, "rotation", 0.0, 0.15)
	t.tween_interval(1.2)
	t.tween_callback(func():
		if current == "splash":
			show_page("menu"))


func _menu() -> void:
	var v := _column(pages["menu"])
	v.add_theme_constant_override("separation", 16)
	var top := _row(v)
	menu_coins = _chip(top, "coin", "0")
	_space(top)
	var gear := _button(top, "Atur", BLUE, 30, 84)
	gear.pressed.connect(func(): show_page("settings"))
	_text(v, "BERANG", 92, Color(1.0, 0.86, 0.2), NAVY, 700)
	var sub := _text(v, "MELUNCUR", 62, Color.WHITE, NAVY, 700)
	sub.add_theme_constant_override("line_spacing", -20)
	_space(v)
	btn_update = _button(v, "Versi baru nih! Unduh", GREEN, 32, 90)
	btn_update.pressed.connect(_unduh_atau_pasang)
	_menu_options(v)
	menu_best = _fit(_text(v, "", 24), 24)
	menu_best.custom_minimum_size.y = 100
	var go := _button(v, "GAS MAIN!", ORANGE, 62, 160)
	go.pressed.connect(func(): play.emit())
	go.resized.connect(func(): go.pivot_offset = go.size * 0.5)
	var beat := create_tween().set_loops()
	beat.tween_property(go, "scale", Vector2(1.04, 1.04), 0.6).set_trans(Tween.TRANS_SINE)
	beat.tween_property(go, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	var pair := _row(v, 16)
	var duo := _button(pair, "Main Bareng", GREEN, 36, 108)
	duo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	duo.pressed.connect(func(): show_together(""))
	var shop := _button(pair, "Toko", BLUE, 36, 108)
	shop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop.pressed.connect(func(): show_page("shop"))


## Pilihan di menu utama: tiap jenis pilihan punya bentuknya sendiri, dan letaknya tidak pernah berpindah.
const MODE_NAMES := ["Klasik", "Mahkota", "Gugur", "Ombak", "Petualangan", "Harian", "Lomba Waktu", "Panen", "Boss", "Tanpa Henti"]
var opt_mode: Array = []
var opt_arena: Array = []
var opt_track: Array = []
var opt_bots: Array = []
var opt_level: Array = []
var opt_scroll: ScrollContainer
var opt_rows := {}


func _menu_options(v: VBoxContainer) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	v.add_child(box)
	# mode: kotak-kotak 3 x 3
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for i in MODE_NAMES.size():
		var b := _button(grid, MODE_NAMES[i], BLUE, 24, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt_mode.append(b)
		b.pressed.connect(func():
			save.kind = i
			save.write_file()
			_show_best()
			map_step.emit(0))    # pemandangan ikut mode
	# arena: deretan kotak yang digeser ke samping
	opt_scroll = ScrollContainer.new()
	opt_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	opt_scroll.custom_minimum_size.y = 60
	box.add_child(opt_scroll)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 8)
	opt_scroll.add_child(strip)
	for i in Maps.LIST.size():
		var b := _button(strip, Maps.LIST[i]["name"], BLUE, 24, 52)
		b.custom_minimum_size.x = 210
		opt_arena.append(b)
		b.pressed.connect(func():
			if not _arena_open(i):
				say("Arena terkunci, buka di Toko")
				return
			save.map = i
			save.write_file()
			map_step.emit(0))
	opt_rows["arena"] = opt_scroll
	# jalur: tiga kotak
	var lane := _row(box, 8)
	for i in 3:
		var b := _button(lane, "", BLUE, 22, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt_track.append(b)
		b.pressed.connect(func():
			save.track = i
			save.write_file()
			map_step.emit(0))
	opt_rows["jalur"] = lane
	# lawan: angka 0 sampai 4
	var foes := _row(box, 8)
	var l1 := _text(foes, "Lawan", 26, Color.WHITE, NAVY, 700)
	l1.custom_minimum_size.x = 120
	for i in 5:
		var b := _button(foes, str(i), BLUE, 26, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt_bots.append(b)
		b.pressed.connect(func():
			save.bots = i
			save.write_file()
			_paint_options())
	opt_rows["lawan"] = foes
	# musuh: tiga tingkat
	var skill := _row(box, 8)
	var l2 := _text(skill, "Musuh", 26, Color.WHITE, NAVY, 700)
	l2.custom_minimum_size.x = 120
	for i in 3:
		var b := _button(skill, ["Mudah", "Sedang", "Sulit"][i], BLUE, 24, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt_level.append(b)
		b.pressed.connect(func():
			save.level = i
			save.write_file()
			_paint_options())
	opt_rows["musuh"] = skill
	_paint_options()


func _arena_open(i: int) -> bool:
	return i < 5 or save.owned.has("arena_%d" % i)


func _paint_chips(list: Array, chosen: int, locked := -1) -> void:
	for i in list.size():
		var color := ORANGE if i == chosen else BLUE
		if locked >= 0 and not _arena_open(i):
			color = Color(0.55, 0.62, 0.70)
		list[i].add_theme_stylebox_override("normal", _box(color, 36, 12))
		list[i].add_theme_stylebox_override("hover", _box(color, 36, 12))


## Pilihan yang diatur sendiri oleh mode (petualangan, harian, ...) dipudarkan dan tidak bisa ditekan, tapi tetap di tempatnya.
func _paint_options() -> void:
	if opt_mode.is_empty():
		return
	var k: int = save.kind
	var fixed: bool = k in [4, 5]
	var solo: bool = fixed or k in [6, 8, 9]
	_paint_chips(opt_mode, k)
	_paint_chips(opt_arena, -1 if fixed else save.map, 0)
	for i in opt_track.size():
		opt_track[i].text = Maps.TRACKS[save.map][i]
	_paint_chips(opt_track, -1 if fixed else save.track)
	_paint_chips(opt_bots, -1 if solo else save.bots)
	_paint_chips(opt_level, -1 if solo else save.level)
	var off := {"arena": fixed, "jalur": fixed, "lawan": solo, "musuh": solo}
	for name in opt_rows:
		var row: Control = opt_rows[name]
		row.modulate.a = 0.4 if off[name] else 1.0
		var chips: Array = {"arena": opt_arena, "jalur": opt_track, "lawan": opt_bots, "musuh": opt_level}[name]
		for b in chips:
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE if off[name] else Control.MOUSE_FILTER_STOP
	opt_scroll.set_deferred("scroll_horizontal", maxi(0, save.map * 218 - 200))


func _map_picker(parent: Node, color: Color, outline: Color) -> Array:
	var row := _row(parent, 12)
	var back := _button(row, "<", BLUE, 40, 90)
	back.custom_minimum_size.x = 96
	var name_ := _fit(_text(row, "", 40, color, outline, 700), 40)
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var next := _button(row, ">", BLUE, 40, 90)
	next.custom_minimum_size.x = 96
	back.pressed.connect(func(): map_step.emit(-1))
	next.pressed.connect(func(): map_step.emit(1))
	map_labels.append(name_)
	var lanes := _stepper(parent, "track", "Jalur", 0, 2, color, outline)
	for c in lanes.get_children():
		if c is Button:
			c.custom_minimum_size.y = 62
			c.pressed.connect(func(): map_step.emit(0))    # bangun ulang pemandangan
	show_map()
	return [row, lanes]


func show_map() -> void:
	_paint_options()
	for l in map_labels:
		l.text = Maps.LIST[save.map]["name"]
	for s in steppers:    # nama jalur ikut tema
		s.call()


func _shop() -> void:
	var page: Control = pages["shop"]
	_dim(page, 0.0)
	var v := _column(page)
	var top := _row(v)
	_text(top, "Toko", 68, Color(1.0, 0.86, 0.2), NAVY, 700)
	_space(top)
	shop_coins = _chip(top, "coin", "0")
	var tabs := _row(v, 10)
	for n in 5:
		var b := _button(tabs, ["Bantuan", "Warna", "Topi", "Gaya", "Papan"][n], BLUE, 22, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			shop_tab = n
			shop_page = 0
			_fill_shop())
		shop_tabs.append(b)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	shop_list = VBoxContainer.new()
	shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_list.add_theme_constant_override("separation", 8)
	scroll.add_child(shop_list)
	shop_pager = _row(v, 12)
	var prev := _button(shop_pager, "<", BLUE, 40, 72)
	prev.custom_minimum_size.x = 110
	shop_page_label = _text(shop_pager, "", 30, Color.WHITE, NAVY, 700)
	shop_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var more := _button(shop_pager, ">", BLUE, 40, 72)
	more.custom_minimum_size.x = 110
	prev.pressed.connect(func():
		shop_page -= 1
		_fill_shop())
	more.pressed.connect(func():
		shop_page += 1
		_fill_shop())
	var back := _button(v, "Kembali", BLUE)
	back.pressed.connect(func(): show_page("menu"))


func _fill_shop() -> void:
	shop_coins.text = str(save.coins)
	for i in shop_tabs.size():
		var color := ORANGE if i == shop_tab else Color(0.55, 0.62, 0.70)
		shop_tabs[i].add_theme_stylebox_override("normal", _box(color, 36, 12))
		shop_tabs[i].add_theme_stylebox_override("hover", _box(color, 36, 12))
	for c in shop_list.get_children():
		shop_list.remove_child(c)
		c.queue_free()
	var groups: Array = [["alat", "sekali", "arena"], ["warna"], ["topi"], ["muka"], ["papan", "jejak", "nada"]][shop_tab]
	var list: Array = Save.ITEMS.filter(func(x): return x[1] in groups)
	shop_pager.visible = false
	for it in list:
		var p := PanelContainer.new()
		var skin := _box(Color(0.97, 0.99, 1.0, 0.94), 28)
		skin.set_content_margin_all(8)
		p.add_theme_stylebox_override("panel", skin)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shop_list.add_child(p)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		p.add_child(line)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(box)
		_fit(_text(box, it[2], 24, NAVY, Color(0, 0, 0, 0), 700), 24)
		var note: String = it[3]
		if it[1] == "sekali":
			note += " (punya %d)" % int(save.stock.get(it[0], 0))
		var desc := _text(box, note, 17, NAVY.lightened(0.25), Color(0, 0, 0, 0), 500)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(10, 0)
		var id: String = it[0]
		var have: bool = it[1] != "sekali" and save.owned.has(id)
		var label := "%d koin" % it[4]
		var color := ORANGE
		if have and it[1] in ["alat", "arena"]:
			label = "Punya"
			color = GREEN
		elif have:
			var on: bool = save.look[it[1]] == id
			label = "Dipakai" if on else "Pakai"
			color = GREEN if on else BLUE
		var b := _button(line, label, color, 24, 60)
		b.custom_minimum_size.x = 190
		b.disabled = (have and it[1] in ["alat", "arena"]) or (not have and save.coins < it[4])
		b.pressed.connect(func():
			if save.owned.has(id) and save.item(id)[1] != "sekali":
				save.equip(id)
			elif not save.buy(id):
				return
			_fill_shop.call_deferred()
			look_changed.emit())

func _settings() -> void:
	var page: Control = pages["settings"]
	_dim(page, 0.45)
	var v := _column(page)
	_space(v)
	var card := _card(v)
	_text(card, "Pengaturan", 56, NAVY, Color(0, 0, 0, 0), 700)
	for pair in [["sound", "Efek suara"], ["music", "Musik"], ["vibrate", "Getar"]]:
		var key: String = pair[0]
		var label: String = pair[1]
		var b := _button(card, "", GREEN, 36, 96)
		toggles[key] = b
		var paint := func():
			var on: bool = save.get(key)
			b.text = "%s: %s" % [label, "Nyala" if on else "Mati"]
			b.add_theme_stylebox_override("normal", _box(GREEN if on else Color(0.55, 0.62, 0.70), 36, 12))
			b.add_theme_stylebox_override("hover", b.get_theme_stylebox("normal"))
		paint.call()
		b.pressed.connect(func():
			save.set(key, not save.get(key))
			save.write_file()
			paint.call()
			settings_changed.emit())
	var mode := _button(card, "", ORANGE, 32, 88)
	var paint_mode := func(): mode.text = "Kontrol: %s" % ("Tombol panah" if save.ctrl == 1 else "Setir geser")
	mode.pressed.connect(func():
		save.ctrl = 1 - save.ctrl
		save.write_file()
		paint_mode.call())
	var s_geser := _stepper(card, "sens", "Sensitif setir", 1, 5, NAVY, Color(0, 0, 0, 0))
	var s_tombol := _stepper(card, "sens_btn", "Sensitif tombol", 1, 5, NAVY, Color(0, 0, 0, 0))
	var show_sens := func():
		paint_mode.call()
		s_geser.visible = save.ctrl == 0
		s_tombol.visible = save.ctrl == 1
	steppers.append(show_sens)
	show_sens.call()
	mode.pressed.connect(show_sens)
	_stepper(card, "assist", "Bantuan belok", 0, 2, NAVY, Color(0, 0, 0, 0))
	_stepper(card, "cam_dist", "Jarak kamera", 1, 5, NAVY, Color(0, 0, 0, 0))
	_stepper(card, "cam_follow", "Kamera ikut", 1, 5, NAVY, Color(0, 0, 0, 0))
	var lay := _button(card, "Atur tombol", ORANGE, 32, 88)
	lay.pressed.connect(func(): show_page("layout"))
	var back := _button(card, "Sip, kembali", BLUE)
	back.pressed.connect(func(): show_page(settings_from))
	_space(v)
	_text(v, "Versi 0.15.0", 24)


## Baris pilihan angka: tombol kurang, tulisan, tombol tambah.
func _stepper(parent: Node, key: String, label: String, low: int, high: int, color: Color, outline: Color) -> HBoxContainer:
	var row := _row(parent, 12)
	var less := _button(row, "-", BLUE, 44, 84)
	less.custom_minimum_size.x = 96
	# pilihan di kartu pengaturan ditulis dua baris: nama di atas, nilainya di bawah
	var two := key.begins_with("sens") or key in ["cam_dist", "cam_follow", "assist"]
	var shown := _fit(_text(row, "", 28 if two else 32, color, outline, 700), 28 if two else 32)
	shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var more := _button(row, "+", BLUE, 44, 84)
	more.custom_minimum_size.x = 96
	var paint := func():
		var v: int = save.get(key)
		var word := str(v)
		if key.begins_with("sens"):
			word = ["Sangat pelan", "Pelan", "Sedang", "Cepat", "Sangat cepat"][v - 1]
		elif key == "cam_dist":
			word = ["Sangat dekat", "Dekat", "Sedang", "Jauh", "Sangat jauh"][v - 1]
		elif key == "cam_follow":
			word = ["Sangat lambat", "Lambat", "Sedang", "Cepat", "Sangat cepat"][v - 1]
		elif key == "level":
			word = ["Mudah", "Sedang", "Sulit"][v]
		elif key == "kind":
			word = ["Klasik", "Mahkota", "Gugur", "Ombak", "Petualangan", "Harian", "Lomba Waktu", "Panen", "Boss"][v]
		elif key == "track":
			word = Maps.TRACKS[save.map][v]
		elif key == "assist":
			word = ["Mati", "Sebagian", "Penuh"][v]
		shown.text = ("%s\n%s" if two else "%s: %s") % [label, word]
	steppers.append(paint)
	paint.call()
	var change := func(step: int):
		save.set(key, clampi(save.get(key) + step, low, high))
		save.write_file()
		paint.call()
	less.pressed.connect(func(): change.call(-1))
	more.pressed.connect(func(): change.call(1))
	return row


func _hud() -> void:
	var page: Control = pages["hud"]
	var v := _column(page, 28)
	var top := _row(v)
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(left)
	lbl_drops = _chip(left, "drop", "0")
	_space(top)
	lbl_rank = _text(top, "", 64, Color(1.0, 0.86, 0.2), NAVY, 700)
	_space(top)
	var stop := _button(top, "II", BLUE, 34, 90)
	stop.custom_minimum_size.x = 100
	stop.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	stop.pressed.connect(func(): pause.emit(true))
	lbl_status = _fit(_text(v, "", 34, Color.WHITE, NAVY, 700), 34)
	_space(v)
	lbl_hint = _fit(_text(v, "", 44, Color.WHITE, NAVY, 700), 44)
	# air naik dari bawah layar saat ombak sudah dekat
	var fade := Gradient.new()
	fade.set_color(0, Color(0.05, 0.45, 0.95, 0.0))
	fade.set_color(1, Color(0.05, 0.45, 0.95, 0.85))
	var paint := GradientTexture2D.new()
	paint.gradient = fade
	paint.fill_from = Vector2(0, 0)
	paint.fill_to = Vector2(0, 1)
	tide = TextureRect.new()
	tide.texture = paint
	tide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tide.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tide.offset_top = -420
	tide.modulate.a = 0.0
	page.add_child(tide)
	wind = Control.new()
	wind.set_anchors_preset(Control.PRESET_FULL_RECT)
	wind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind.visible = false
	wind.draw.connect(_draw_wind)
	page.add_child(wind)
	stick_ring = _dot(page, 120, Color(1, 1, 1, 0.3))
	stick_knob = _dot(page, 76, Color(0.13, 0.55, 0.92, 0.8))
	btn_flip = _button(page, "", ORANGE, 38, 180)
	for state in ["normal", "hover", "pressed"]:
		btn_flip.add_theme_stylebox_override(state, _box(ORANGE, 90, 12))
	var icon := Control.new()
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(_draw_flip.bind(icon))
	btn_flip.add_child(icon)
	btn_flip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	btn_flip.offset_left = 40
	btn_flip.offset_right = 236
	btn_flip.offset_top = -470
	btn_flip.offset_bottom = -290
	btn_flip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_flip.visible = false
	btn_dodge = _button(page, "ELAK!", Color(0.12, 0.72, 0.60), 40, 180)
	btn_dodge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_dodge.offset_left = -220
	btn_dodge.offset_right = -40
	btn_dodge.offset_top = -690
	btn_dodge.offset_bottom = -510
	btn_dodge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_dodge.visible = false
	btn_brake = _button(page, "REM", Color(0.85, 0.27, 0.27), 44, 180)
	btn_brake.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	btn_brake.offset_left = 40
	btn_brake.offset_right = 236
	btn_brake.offset_top = -690
	btn_brake.offset_bottom = -510
	btn_brake.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_brake.visible = false
	brake_bar = ProgressBar.new()
	brake_bar.max_value = 1.0
	brake_bar.show_percentage = false
	brake_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	brake_bar.offset_left = 40
	brake_bar.offset_right = 236
	brake_bar.offset_top = -722
	brake_bar.offset_bottom = -698
	brake_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brake_bar.visible = false
	page.add_child(brake_bar)
	energy_bar = ProgressBar.new()
	energy_bar.max_value = 1.0
	energy_bar.show_percentage = false
	energy_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	energy_bar.offset_left = 40
	energy_bar.offset_right = -130
	energy_bar.offset_top = 214
	energy_bar.offset_bottom = 240
	energy_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_bar.visible = false
	page.add_child(energy_bar)
	arrow_gap = Control.new()
	arrow_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow_gap.custom_minimum_size.y = 210
	arrow_gap.visible = false
	v.add_child(arrow_gap)
	for side in [-1, 1]:
		var b := _button(page, "<" if side < 0 else ">", BLUE, 90, 190)
		b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if side < 0 else Control.PRESET_BOTTOM_RIGHT)
		b.offset_left = 36 if side < 0 else -266
		b.offset_right = 266 if side < 0 else -36
		b.offset_top = -240
		b.offset_bottom = -50
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.modulate.a = 0.8
		b.visible = false
		arrows.append(b)

	lbl_pop = _fit(_text(page, "", 72, Color(1.0, 0.89, 0.2), NAVY, 700), 72)
	lbl_pop.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	lbl_pop.visible = false

	lbl_count = _text(page, "", 300, Color(1.0, 0.89, 0.2), NAVY, 700)
	lbl_count.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	lbl_count.visible = false

	ink = Art.make("ink", 720)
	ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	ink.visible = false
	page.add_child(ink)
	weapon = _button(page, "", Color(0.55, 0.28, 0.85), 30, 180)
	weapon.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	weapon.offset_left = -220
	weapon.offset_right = -40
	weapon.offset_top = -470
	weapon.offset_bottom = -290
	weapon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weapon.visible = false
	weapon_icon = Art.make("w1", 104)
	weapon_icon.position = Vector2(38, 18)
	weapon.add_child(weapon_icon)
	weapon_name = _text(weapon, "", 28, Color.WHITE, NAVY, 700)
	weapon_name.position = Vector2(0, 124)
	weapon_name.size = Vector2(180, 40)

	var bar := Panel.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.85), 12))
	bar.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	bar.offset_left = -46
	bar.offset_right = -28
	bar.offset_top = -260
	bar.offset_bottom = 260
	page.add_child(bar)
	for c in [Color(0.93, 0.25, 0.30), Color(0.25, 0.75, 0.40), Color(0.62, 0.35, 0.85), Color(0.95, 0.45, 0.70), BLUE]:
		var m := Panel.new()
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_stylebox_override("panel", _box(c, 15))
		m.size = Vector2(32, 32)
		m.position = Vector2(-7, 488)
		bar.add_child(m)
		bar_marks.append(m)


func set_progress(i: int, fraction: float) -> void:
	bar_marks[i].position.y = 488.0 * (1.0 - clampf(fraction, 0.0, 1.0))


func set_racers(count: int, mine: int) -> void:
	var colors := [BLUE, Color(0.93, 0.25, 0.30), Color(0.25, 0.75, 0.40), Color(0.62, 0.35, 0.85), Color(0.95, 0.45, 0.70)]
	for i in bar_marks.size():
		bar_marks[i].visible = i < count
		bar_marks[i].add_theme_stylebox_override("panel", _box(colors[i], 15))
		if i == mine:
			bar_marks[i].move_to_front()


## Jendela intip korban jebakan; dibuat sekali, dipakai berulang.
var peek: PanelContainer
var peek_cam: Camera3D
var peek_view: SubViewport
var peek_label: Label

func _build_peek() -> void:
	peek = PanelContainer.new()
	peek.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.97)
	s.set_corner_radius_all(22)
	s.set_content_margin_all(8)
	s.shadow_color = Color(0, 0, 0, 0.3)
	s.shadow_size = 8
	peek.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	peek.add_child(v)
	var box := SubViewportContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(box)
	peek_view = SubViewport.new()
	peek_view.size = Vector2i(320, 230)
	peek_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	box.add_child(peek_view)
	peek_cam = Camera3D.new()
	peek_cam.fov = 55.0
	peek_view.add_child(peek_cam)
	peek_label = Label.new()
	peek_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	peek_label.add_theme_font_size_override("font_size", 24)
	peek_label.add_theme_color_override("font_color", Color(0.08, 0.2, 0.4))
	v.add_child(peek_label)
	var page: Control = pages["hud"]
	page.add_child(peek)
	peek.visible = false

func show_peek(on: bool, text := "") -> void:
	if peek == null:
		if not on:
			return
		_build_peek()
	peek.visible = on
	peek_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if on:
		peek_label.text = text
		peek_cam.current = true
		peek.reset_size()
		var wide := peek.get_viewport().get_visible_rect().size.x    # tengah atas, di bawah nomor urutan
		peek.global_position = Vector2((wide - peek.get_combined_minimum_size().x) * 0.5, 134.0)


## Tombol senjata jadi abu-abu kalau sekarang tidak akan mempan: gambar dan namanya
## tetap kelihatan, dan tetap bisa dipencet untuk membuang senjata.
var weapon_gray: ShaderMaterial

func set_blocked(why: String) -> void:
	if weapon_gray == null:
		var code := Shader.new()
		code.code = "shader_type canvas_item;\nvoid fragment() {\n\tfloat g = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));\n\tCOLOR.rgb = vec3(g * 0.7 + 0.2);\n}"
		weapon_gray = ShaderMaterial.new()
		weapon_gray.shader = code
	var use: ShaderMaterial = weapon_gray if why != "" else null
	weapon.material = use
	weapon_icon.material = use

func set_weapon(item: int, ink_time: float) -> void:
	if layout_mode:
		return
	if ink_time > ink_left + 0.5:    # baru kena: bentuk cipratan baru
		ink.splash_seed = randi()
		ink.queue_redraw()
	ink_left = ink_time
	ink.visible = ink_time > 0.0
	ink.modulate.a = clampf(ink_time, 0.0, 1.0)
	weapon.visible = item > 0
	if item != weapon_now and item > 0:
		weapon_icon.kind = "w%d" % item
		weapon_icon.queue_redraw()
		weapon_name.text = Race.NAMES[item]
		weapon.pivot_offset = Vector2(90, 90)
		weapon.scale = Vector2.ONE * 0.4 * _scale_of("senjata")
		create_tween().tween_property(weapon, "scale", Vector2.ONE * _scale_of("senjata"), 0.3).set_trans(Tween.TRANS_BACK)
	weapon_now = item


# ---------- tata letak tombol ----------

func _ctl(key: String) -> Control:
	match key:
		"senjata":
			return weapon
		"salto":
			return btn_flip
		"elak":
			return btn_dodge
		"rem":
			return btn_brake
		"kiri":
			return arrows[0]
	return arrows[1]


func _vp() -> Vector2:
	var s: Vector2 = pages["hud"].size
	return s if s.x > 10.0 else get_viewport().get_visible_rect().size


## Kotak tombol di layar, sudah memperhitungkan ukuran yang diubah.
func _rect_of(c: Control) -> Rect2:
	var t := c.get_global_transform()
	return Rect2(t * Vector2.ZERO, Vector2.ZERO).expand(t * c.size)


func _op(key: String) -> float:
	return float(ctl_op.get(key, 1.0))


func _scale_of(key: String) -> float:
	return float(ctl_scale.get(key, 1.0))


## Letak asli tombol (titik tengah) kalau belum pernah diatur.
func _default_center(key: String) -> Vector2:
	var vp := _vp()
	match key:
		"senjata":
			return Vector2(vp.x - 130.0, vp.y - 380.0)
		"salto":
			return Vector2(138.0, vp.y - 380.0)
		"elak":
			return Vector2(vp.x - 130.0, vp.y - 600.0)
		"rem":
			return Vector2(138.0, vp.y - 600.0)
		"kiri":
			return Vector2(151.0, vp.y - 145.0)
	return Vector2(vp.x - 151.0, vp.y - 145.0)


func _entry(key: String) -> Array:
	if save.layout.has(key):
		return (save.layout[key] as Array).duplicate()
	var c := _default_center(key)
	var vp := _vp()
	return [c.x / vp.x, c.y / vp.y, 1.0, 1.0]


func _place(key: String, e: Array) -> void:
	var c := _ctl(key)
	var vp := _vp()
	var base: Vector2 = CTL_BASE[key]
	var s := float(e[2])
	var a := float(e[3]) if e.size() > 3 else 1.0
	var center := Vector2(float(e[0]) * vp.x, float(e[1]) * vp.y)
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.size = base
	c.pivot_offset = base * 0.5
	c.position = center - base * 0.5
	c.scale = Vector2(s, s)
	ctl_scale[key] = s
	ctl_op[key] = a
	if key in ["senjata", "elak"]:
		c.modulate.a = a
	if key == "rem":
		brake_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
		brake_bar.size = Vector2(base.x * s, 24.0)
		brake_bar.position = Vector2(center.x - base.x * s * 0.5, center.y - base.y * s * 0.5 - 32.0)
		brake_bar.modulate.a = a


func apply_layout() -> void:
	for k in CTL_KEYS:
		if save.layout.has(k):
			_place(k, save.layout[k])


func _set_entry(key: String, e: Array) -> void:
	e[0] = clampf(float(e[0]), 0.06, 0.94)
	e[1] = clampf(float(e[1]), 0.08, 0.96)
	e[2] = clampf(float(e[2]), 0.5, 2.0)
	e[3] = clampf(float(e[3]), 0.2, 1.0)
	save.layout[key] = e
	_place(key, e)
	_show_all()
	_lay_refresh()


func _layout() -> void:
	var page: Control = pages["layout"]
	_dim(page, 0.4)
	var v := _column(page)
	_text(v, "Atur Tombol", 52, Color.WHITE, NAVY, 700)
	_text(v, "Geser tombol, cubit dua jari untuk ukuran", 24)
	lay_info = _text(v, "", 30, Color(1.0, 0.89, 0.2), NAVY, 700)
	var r1 := _row(v, 10)
	var r2 := _row(v, 10)
	var list := [["Kecil", 2, -0.1], ["Besar", 2, 0.1], ["Pudar", 3, -0.1], ["Jelas", 3, 0.1]]
	for it in list:
		var b := _button(r1, it[0], BLUE, 28, 72)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx: int = it[1]
		var d: float = it[2]
		b.pressed.connect(func(): _lay_adjust(idx, d))
	var reset := _button(r2, "Atur ulang", ORANGE, 28, 72)
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.pressed.connect(_lay_reset)
	var done := _button(r2, "Selesai", GREEN, 28, 72)
	done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	done.pressed.connect(func():
		save.write_file()
		show_page("settings"))
	sel_frame = Panel.new()
	sel_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.draw_center = false
	st.set_border_width_all(6)
	st.border_color = Color(1.0, 0.89, 0.2)
	st.set_corner_radius_all(28)
	sel_frame.add_theme_stylebox_override("panel", st)
	page.add_child(sel_frame)


func _enter_layout() -> void:
	layout_mode = false
	weapon_now = 0
	set_weapon(1, 0.0)
	layout_mode = true
	lay_touch.clear()
	lay_drag = false
	if lay_sel == "":
		lay_sel = "senjata"
	_show_all()
	_lay_refresh()


## Di layar pengaturan semua tombol ditampilkan penuh supaya bisa diatur.
func _show_all() -> void:
	for k in CTL_KEYS:
		var c := _ctl(k)
		c.visible = true
		c.modulate = Color(1, 1, 1, _op(k))
	brake_bar.visible = true
	brake_bar.value = 1.0
	brake_bar.modulate.a = _op("rem")


func _lay_refresh() -> void:
	if sel_frame == null or lay_sel == "":
		return
	var e := _entry(lay_sel)
	sel_frame.global_position = _rect_of(_ctl(lay_sel)).grow(8).position
	sel_frame.size = _rect_of(_ctl(lay_sel)).grow(8).size
	lay_info.text = "%s: ukuran %d%%, tembus %d%%" % [CTL_NAME[lay_sel], roundi(float(e[2]) * 100.0), roundi(float(e[3]) * 100.0)]


func _lay_adjust(idx: int, d: float) -> void:
	if lay_sel == "":
		return
	var e := _entry(lay_sel)
	e[idx] = float(e[idx]) + d
	_set_entry(lay_sel, e)
	save.write_file()


func _lay_reset() -> void:
	save.layout.clear()
	var vp := _vp()
	for k in CTL_KEYS:
		var c := _default_center(k)
		_place(k, [c.x / vp.x, c.y / vp.y, 1.0, 1.0])
	_show_all()
	_lay_refresh()
	save.write_file()


func _lay_pick(pos: Vector2) -> String:
	for i in range(CTL_KEYS.size() - 1, -1, -1):
		var k: String = CTL_KEYS[i]
		if _rect_of(_ctl(k)).grow(10).has_point(pos):
			return k
	return ""


func _pinch_dist() -> float:
	var p: Array = lay_touch.values()
	return (p[0] - p[1]).length() if p.size() >= 2 else 0.0


func _input(e: InputEvent) -> void:
	if current != "layout":
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			lay_touch[e.index] = e.position
			if lay_touch.size() == 1:
				var k := _lay_pick(e.position)
				lay_drag = k != ""
				if lay_drag:
					lay_sel = k
					lay_grab = _rect_of(_ctl(k)).get_center() - e.position
					_lay_refresh()
			elif lay_touch.size() == 2 and lay_sel != "":
				lay_drag = false
				lay_pinch = _pinch_dist()
				lay_pinch_scale = float(_entry(lay_sel)[2])
		else:
			lay_touch.erase(e.index)
			lay_drag = false
			save.write_file()
	elif e is InputEventScreenDrag:
		lay_touch[e.index] = e.position
		if lay_sel == "":
			return
		var en := _entry(lay_sel)
		if lay_touch.size() >= 2 and lay_pinch > 1.0:
			en[2] = lay_pinch_scale * _pinch_dist() / lay_pinch
			_set_entry(lay_sel, en)
		elif lay_drag and lay_touch.size() == 1:
			var c: Vector2 = e.position + lay_grab
			var vp := _vp()
			en[0] = c.x / vp.x
			en[1] = c.y / vp.y
			_set_entry(lay_sel, en)


func _dot(page: Control, size: float, color: Color) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(int(size / 2))
	p.add_theme_stylebox_override("panel", s)
	p.size = Vector2(size, size)
	p.visible = false
	page.add_child(p)
	return p


## Penanda setir geser: lingkaran di titik tempel dan bulatan yang mengikuti jari.
func set_stick(shown: bool, from: Vector2, x: float) -> void:
	stick_ring.visible = shown
	stick_knob.visible = shown
	if shown:
		stick_ring.position = from - stick_ring.size * 0.5
		stick_knob.position = Vector2(x, from.y) - stick_knob.size * 0.5


## Ikon salto: berang-berang terbalik dengan kaki dilipat, diapit panah putaran.
func _draw_flip(c: Control) -> void:
	var mid := c.size / 2.0 - Vector2(0, 5)
	var u := minf(c.size.x, c.size.y) * 0.43
	var p := func(x: float, y: float) -> Vector2: return mid + Vector2(x, y) * u
	var limb := func(pts: Array, w: float) -> void:
		for i in pts.size() - 1:
			c.draw_line(pts[i], pts[i + 1], Color.WHITE, w * u, true)
		for q in pts:
			c.draw_circle(q, w * u / 2.0, Color.WHITE)
	limb.call([p.call(0.02, 0.18), p.call(0.10, -0.20)], 0.34)                                    # badan
	limb.call([p.call(0.10, -0.20), p.call(-0.26, -0.50), p.call(-0.42, -0.14)], 0.17)            # kaki dilipat
	limb.call([p.call(0.02, 0.10), p.call(-0.30, -0.06)], 0.14)                                   # tangan
	limb.call([p.call(0.14, -0.24), p.call(0.30, -0.52), p.call(0.20, -0.74)], 0.12)              # ekor
	c.draw_circle(p.call(-0.02, 0.43), 0.22 * u, Color.WHITE)                                     # kepala
	for s in [-1.0, 1.0]:
		c.draw_circle(p.call(-0.02 + s * 0.17, 0.60), 0.09 * u, Color.WHITE)
		c.draw_circle(p.call(-0.02 + s * 0.08, 0.40), 0.033 * u, NAVY)
	c.draw_circle(p.call(-0.02, 0.51), 0.045 * u, NAVY)
	for start in [-48.0, 132.0]:                                                                  # dua panah putaran
		var from := deg_to_rad(start)
		var to := from + deg_to_rad(88.0)
		var r := 0.88 * u
		c.draw_arc(mid, r, from, to, 24, Color.WHITE, 0.11 * u, true)
		var out := Vector2(cos(to), sin(to))
		var go := Vector2(-sin(to), cos(to))
		var tip: Vector2 = mid + out * r
		c.draw_colored_polygon(PackedVector2Array([tip + go * 0.24 * u, tip + out * 0.15 * u, tip - out * 0.15 * u]), Color.WHITE)

func set_flip(shown: bool, active: bool, safe: bool) -> void:
	if layout_mode:
		return
	btn_flip.visible = shown
	var op := _op("salto")
	if not active:    # di tanah: tetap kelihatan, hanya lebih pudar
		btn_flip.modulate = Color(1, 1, 1, 0.35 * op)
	elif safe:
		btn_flip.modulate = Color(1, 1, 1, op)
	else:
		btn_flip.modulate = Color(0.55, 0.55, 0.6, 0.8 * op)


func set_brake(shown: bool, frac: float, active: bool, usable: bool) -> void:
	if layout_mode:
		return
	btn_brake.visible = shown
	brake_bar.visible = shown
	brake_bar.value = frac
	var op := _op("rem")
	btn_brake.modulate = Color(1, 1, 1, op) if usable and frac > 0.02 else Color(0.55, 0.55, 0.6, 0.8 * op)
	btn_brake.pivot_offset = Vector2(98, 90)
	btn_brake.scale = Vector2.ONE * _scale_of("rem") * (0.92 if active else 1.0)


## Bar semangat mode Tanpa Henti.
func set_energy(shown: bool, frac: float) -> void:
	energy_bar.visible = shown and not layout_mode
	energy_bar.value = frac
	var col := Color(0.30, 0.80, 0.35) if frac > 0.5 else (Color(1.0, 0.65, 0.15) if frac > 0.25 else Color(0.92, 0.25, 0.25))
	if col != energy_col:
		energy_col = col
		energy_bar.add_theme_stylebox_override("fill", _box(col, 12))


func brake_hit(pos: Vector2) -> bool:
	return btn_brake.visible and _rect_of(btn_brake).grow(30).has_point(pos)


func set_dodge(shown: bool) -> void:
	if layout_mode:
		return
	if shown and not btn_dodge.visible:    # muncul membesar supaya kelihatan
		btn_dodge.pivot_offset = Vector2(90, 90)
		btn_dodge.scale = Vector2.ONE * 0.6 * _scale_of("elak")
		create_tween().tween_property(btn_dodge, "scale", Vector2.ONE * _scale_of("elak"), 0.12)
	btn_dodge.visible = shown


func dodge_hit(pos: Vector2) -> bool:
	return btn_dodge.visible and _rect_of(btn_dodge).grow(30).has_point(pos)


func flip_hit(pos: Vector2) -> bool:
	return btn_flip.visible and _rect_of(btn_flip).grow(24).has_point(pos)


func set_arrows(shown: bool, pressed: int) -> void:
	if layout_mode:
		return
	arrow_gap.visible = shown
	for i in 2:
		arrows[i].visible = shown
		arrows[i].modulate.a = (1.0 if pressed == i * 2 - 1 else 0.7) * _op("kiri" if i == 0 else "kanan")


## -1 = panah kiri, 1 = panah kanan, 0 = bukan tombol panah.
func arrow_hit(pos: Vector2) -> int:
	for i in arrows.size():
		if arrows[i].visible and _rect_of(arrows[i]).grow(36).has_point(pos):
			return i * 2 - 1
	return 0


func weapon_hit(pos: Vector2) -> bool:
	return weapon.visible and _rect_of(weapon).grow(20).has_point(pos)


## Efek turbo: garis angin melesat dari tengah ke pinggir layar.
func _draw_wind() -> void:
	var mid := wind.size * Vector2(0.5, 0.55)
	for i in 38:
		var a := randf() * TAU
		var from := Vector2(cos(a) * wind.size.x * 0.55, sin(a) * wind.size.y * 0.45) * randf_range(0.75, 1.05)
		wind.draw_line(mid + from, mid + from * randf_range(1.18, 1.45), Color(1, 1, 1, randf_range(0.35, 0.8)), randf_range(3.0, 8.0), true)


func set_turbo(on: bool) -> void:
	wind.visible = on
	if on:
		wind.queue_redraw()


func set_status(text: String, near: float) -> void:
	if lbl_status.text != text:
		lbl_status.text = text
	tide.modulate.a = near


func update_hud(drops: int, rank: String, hint: String) -> void:
	if lbl_drops.text != str(drops):
		lbl_drops.text = str(drops)
	if lbl_rank.text != rank:
		lbl_rank.text = rank
	if lbl_hint.text != hint:
		lbl_hint.text = hint


func set_count(number: int) -> void:
	lbl_count.visible = number > 0
	if number == 0:
		return
	lbl_count.text = str(number)
	var size := get_viewport().get_visible_rect().size
	lbl_count.position.y = size.y * 0.22
	lbl_count.pivot_offset = Vector2(size.x * 0.5, lbl_count.size.y * 0.5)
	lbl_count.scale = Vector2(1.6, 1.6)
	create_tween().tween_property(lbl_count, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)


func say(text: String) -> void:
	lbl_pop.text = text
	lbl_pop.visible = true
	var h := get_viewport().get_visible_rect().size.y
	lbl_pop.position.y = h * 0.30
	lbl_pop.modulate.a = 1.0
	if pop_tween:
		pop_tween.kill()
	pop_tween = create_tween()
	pop_tween.tween_property(lbl_pop, "position:y", h * 0.24, 0.7)
	pop_tween.tween_property(lbl_pop, "modulate:a", 0.0, 0.35)


func _pause() -> void:
	var page: Control = pages["pause"]
	_dim(page, 0.55)
	var v := _column(page, 80)
	_space(v)
	var card := _card(v)
	_text(card, "Jeda dulu", 60, NAVY, Color(0, 0, 0, 0), 700)
	_button(card, "Lanjut", ORANGE).pressed.connect(func(): pause.emit(false))
	_button(card, "Atur kontrol & kamera", BLUE, 32).pressed.connect(func(): show_page("settings"))
	_button(card, "Ulangi", BLUE).pressed.connect(func(): replay.emit())
	_button(card, "Ke menu", BLUE).pressed.connect(func(): to_menu.emit())
	_space(v)


func _result() -> void:
	var page: Control = pages["result"]
	_dim(page, 0.5)
	var v := _column(page, 60)
	_space(v)
	var card := _card(v)
	res_title = _fit(_text(card, "", 58, ORANGE, NAVY, 700), 58)
	res_text = _fit(_text(card, "", 32, NAVY, Color(0, 0, 0, 0), 600), 32)
	var row := _row(card)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(Art.make("coin", 64))
	res_coins = _text(row, "", 54, NAVY, Color(0, 0, 0, 0), 700)
	btn_again = _button(card, "Gas lagi!", ORANGE, 44, 120)
	btn_again.pressed.connect(func(): replay.emit())
	_button(card, "Ke menu", BLUE, 34, 96).pressed.connect(func(): to_menu.emit())
	_space(v)


func result(title: String, detail: String, coins: int, again := "Gas lagi!") -> void:
	btn_again.visible = again != ""
	btn_again.text = again
	res_title.text = title
	res_text.text = detail
	res_coins.text = "+%d" % coins
	show_page("result")


## Tombol unduh hanya muncul bila di GitHub ada versi lebih baru.
func _check_update() -> void:
	var http := HTTPRequest.new()
	http.timeout = 12.0
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray):
		if code != 200:
			return
		var data = JSON.parse_string(body.get_string_from_utf8())
		if data is Dictionary and int(data.get("build", 0)) <= BUILD and FileAccess.file_exists(APK_BARU):
			DirAccess.remove_absolute(APK_BARU) # sisa unduhan yang sudah terpasang
		if data is Dictionary and int(data.get("build", 0)) > BUILD:
			update_url = str(data.get("url", ""))
			if current == "menu":
				btn_update.visible = true)
	http.request(UPDATE_JSON)


## Unduh APK di dalam game (tanpa browser), lalu buka pemasang Android.
func _unduh_atau_pasang() -> void:
	if apk_siap:
		_pasang()
		return
	if unduhan != null:
		return
	unduhan = HTTPRequest.new()
	unduhan.download_file = APK_BARU + ".part"
	unduhan.use_threads = true
	unduhan.download_chunk_size = 262144
	add_child(unduhan)
	unduhan.request_completed.connect(_unduhan_selesai)
	btn_update.text = "Mengunduh..."
	if unduhan.request(update_url) != OK:
		_unduhan_selesai(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
		return
	var jam := Timer.new()
	jam.wait_time = 0.2
	jam.autostart = true
	unduhan.add_child(jam)
	jam.timeout.connect(func():
		var total := unduhan.get_body_size()
		if total > 0:
			btn_update.text = "Mengunduh %d%%" % int(100.0 * unduhan.get_downloaded_bytes() / total))


func _unduhan_selesai(hasil: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	unduhan.queue_free()
	unduhan = null
	if hasil != HTTPRequest.RESULT_SUCCESS or code != 200 or DirAccess.rename_absolute(APK_BARU + ".part", APK_BARU) != OK:
		btn_update.text = "Gagal, ketuk untuk ulang"
		return
	apk_siap = true
	_pasang()


func _pasang() -> void:
	btn_update.text = "Pasang versi baru"
	if OS.get_name() == "Android":
		OS.shell_open(ProjectSettings.globalize_path(APK_BARU))


# ---------- main bareng ----------

func _page_card(page: String, title: String) -> VBoxContainer:
	var root: Control = pages[page]
	_dim(root, 0.45)
	var v := _column(root)
	_space(v)
	var card := _card(v)
	_text(card, title, 56, NAVY, Color(0, 0, 0, 0), 700)
	_space(v)
	return card


func _note(card: VBoxContainer, text: String, size := 30) -> Label:
	var l := _text(card, text, size, NAVY, Color(0, 0, 0, 0), 500)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 540
	return l


func _together() -> void:
	var card := _page_card("together", "Main Bareng")
	_note(card, "Dua HP harus di WiFi atau hotspot yang sama.")
	together_note = _note(card, "", 28)
	together_note.add_theme_color_override("font_color", Color(0.85, 0.2, 0.2))
	_button(card, "Buat Ruang", ORANGE).pressed.connect(func(): host_room.emit())
	_button(card, "Gabung ke Teman", GREEN).pressed.connect(func(): join_room.emit())
	_button(card, "Kembali", BLUE).pressed.connect(func(): show_page("menu"))


func show_together(note: String) -> void:
	together_note.text = note
	together_note.visible = note != ""
	show_page("together")


func _host() -> void:
	var card := _page_card("host", "Ruang Kamu")
	host_status = _note(card, "", 36)
	host_info = _note(card, "", 26)
	_map_picker(card, NAVY, Color(0, 0, 0, 0))
	_note(card, "Lawan komputer", 32)
	var row := _row(card, 12)
	for n in 4:
		var b := _button(row, "1 vs 1" if n == 0 else "+%d" % n, BLUE, 30, 90)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): _pick_bots(n))
		bot_buttons.append(b)
	_stepper(card, "level", "Musuh", 0, 2, NAVY, Color(0, 0, 0, 0))
	btn_start = _button(card, "Mulai!", ORANGE, 46, 120)
	btn_start.pressed.connect(func(): start_match.emit(bot_choice))
	_button(card, "Batal", BLUE, 32, 90).pressed.connect(func(): leave_room.emit())


func _pick_bots(n: int) -> void:
	bot_choice = n
	for i in bot_buttons.size():
		var color := ORANGE if i == n else Color(0.55, 0.62, 0.70)
		bot_buttons[i].add_theme_stylebox_override("normal", _box(color, 36, 12))
		bot_buttons[i].add_theme_stylebox_override("hover", _box(color, 36, 12))


func show_host(ips: Array) -> void:
	host_info.text = "Kalau teman tidak menemukan ruang,\nketik alamat ini: %s" % (", ".join(PackedStringArray(ips)) if ips.size() > 0 else "(belum tersambung WiFi)")
	_pick_bots(bot_choice)
	friend_here(false)
	show_page("host")


func friend_here(here: bool) -> void:
	host_status.text = "Teman sudah masuk!" if here else "Menunggu teman..."
	btn_start.disabled = not here


func _join() -> void:
	var card := _page_card("join", "Gabung")
	join_note = _note(card, "")
	room_list = VBoxContainer.new()
	room_list.add_theme_constant_override("separation", 14)
	card.add_child(room_list)
	var input := LineEdit.new()
	input.placeholder_text = "atau ketik alamat teman"
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.custom_minimum_size.y = 88
	input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	input.add_theme_font_size_override("font_size", 34)
	input.add_theme_color_override("font_color", NAVY)
	input.add_theme_color_override("font_placeholder_color", Color(0.45, 0.55, 0.65))
	input.add_theme_stylebox_override("normal", _box(Color(0.88, 0.93, 0.98), 30))
	card.add_child(input)
	_button(card, "Sambung", GREEN, 36, 100).pressed.connect(func(): connect_ip.emit(input.text))
	_button(card, "Batal", BLUE, 32, 90).pressed.connect(func(): leave_room.emit())


func show_join() -> void:
	for c in room_list.get_children():
		room_list.remove_child(c)
		c.queue_free()
	join_note.text = "Mencari ruang temanmu..."
	show_page("join")


func add_room(ip: String) -> void:
	for c in room_list.get_children():
		if c.get_meta("ip") == ip:
			return
	var b := _button(room_list, "Masuk ke ruang %s" % ip.get_slice(".", 3), ORANGE, 36, 100)
	b.set_meta("ip", ip)
	b.pressed.connect(func(): connect_ip.emit(ip))
	join_note.text = "Ketemu! Tekan untuk masuk."


func join_status(text: String) -> void:
	join_note.text = text
