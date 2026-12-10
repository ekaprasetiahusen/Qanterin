extends CanvasLayer
class_name Hud
## HUD: daftar pesanan aktif, minimap, uang/level/rating, kapasitas tas,
## tombol & panel Bengkel (upgrade), notifikasi singkat, dan kontrol sentuh.

signal action_pressed
signal menu_requested

const MAP_SIZE := 180.0
const STAR_ON := preload("res://assets/ui/bintang.svg")
const STAR_OFF := preload("res://assets/ui/bintang_kosong.svg")

var controls: TouchControls
var minimap: Minimap
var motor: Motor

var _orders_label: RichTextLabel
var _stats_label: Label
var _toast: Label
var _toast_tween: Tween
var _pause_btn: Button
var _pause_root: Control
var _garage_root: CenterContainer
var _garage_money: Label
var _garage_rows := {}
var _bag := Vector2i(0, 1)
var _rating_row: HBoxContainer
var _shop: GarasiGaya
var _rating_label: Label
var _burst: HBoxContainer
var _burst_tween: Tween
var _orders_key := ""
var speed_lines: SpeedLines
var confetti: CPUParticles2D
var _shown_money := 0.0     # uang yang tampil, berhitung naik ke GameData.money
var _money_pop: Tween


func setup(p_motor: Motor, main: Node) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	motor = p_motor
	GameData.quest_completed.connect(_on_quest_completed)
	_shown_money = GameData.money

	speed_lines = SpeedLines.new()
	add_child(speed_lines)

	controls = TouchControls.new()
	controls.motor = motor
	add_child(controls)
	controls.action_pressed.connect(func() -> void: action_pressed.emit())

	minimap = Minimap.new()
	minimap.main = main
	minimap.motor = motor
	minimap.size = Vector2(MAP_SIZE, MAP_SIZE)
	add_child(minimap)

	_orders_label = RichTextLabel.new()
	_orders_label.bbcode_enabled = true
	_orders_label.fit_content = true
	_orders_label.scroll_active = false
	_orders_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_orders_label.size = Vector2(640, 40)
	_orders_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_orders_label.add_theme_font_size_override("normal_font_size", 26)
	_orders_label.add_theme_font_size_override("bold_font_size", 28)
	_orders_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_orders_label.add_theme_constant_override("outline_size", 8)
	add_child(_orders_label)

	_stats_label = _make_label(22)
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_label.size = Vector2(MAP_SIZE + 60.0, 0)

	# Rating terkini dengan ikon bintang, di bawah statistik.
	_rating_row = HBoxContainer.new()
	_rating_row.add_theme_constant_override("separation", 6)
	_rating_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rating_icon := TextureRect.new()
	rating_icon.texture = STAR_ON
	rating_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rating_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rating_icon.custom_minimum_size = Vector2(22, 22)
	rating_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rating_row.add_child(rating_icon)
	_rating_label = _make_label(22)
	_rating_label.get_parent().remove_child(_rating_label)
	_rating_row.add_child(_rating_label)
	add_child(_rating_row)

	# Bintang hasil antar yang muncul satu per satu.
	_burst = HBoxContainer.new()
	_burst.alignment = BoxContainer.ALIGNMENT_CENTER
	_burst.add_theme_constant_override("separation", 10)
	_burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_burst.visible = false
	for i in 5:
		var star := TextureRect.new()
		star.texture = STAR_OFF
		star.custom_minimum_size = Vector2(56, 56)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.pivot_offset = Vector2(28, 28)
		_burst.add_child(star)
	add_child(_burst)

	_toast = _make_label(38)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	_toast.visible = false

	_pause_btn = _make_button("II", Vector2(76, 60), 28)
	_pause_btn.pressed.connect(open_pause)
	add_child(_pause_btn)

	confetti = _make_confetti()
	add_child(confetti)

	_build_garage()
	GameData.changed.connect(_refresh_stats)
	_refresh_stats()
	UiKit.fade_in_screen(self)


func set_action(enabled: bool, text: String) -> void:
	if controls.action_enabled != enabled or controls.action_text != text:
		controls.action_enabled = enabled
		controls.action_text = text
		controls.queue_redraw()


## Tulis daftar pesanan aktif + ikon bintang perkiraan (turun kalau telat / makanan terguncang).
## Merah kalau waktunya tinggal sedikit.
func update_orders(orders: Array[Order]) -> void:
	var lines: PackedStringArray = []
	var stars: PackedInt32Array = []
	for o in orders:
		var t := int(ceilf(o.time_left))
		var time_txt := "%d:%02d" % [t / 60, t % 60]
		var color := "#ff5a4a" if o.time_left < 15.0 else "#ffffff"
		var what := ("Antar ke [b]%s[/b]  (makanan %d%%)" % [o.dropoff.title, roundi(o.condition * 100.0)]) if o.picked \
			else ("Jemput di [b]%s[/b]" % o.pickup.title)
		lines.append("[color=%s]%s[/color]  %s  [color=#ffd21f]Rp %s[/color]  " % [color, time_txt, what, rupiah(o.pay)])
		stars.append(o.stars())
	var key := "\n".join(lines) + str(stars)
	if key == _orders_key:
		return
	_orders_key = key
	_orders_label.clear()
	if orders.is_empty():
		_orders_label.append_text("[i]Menunggu pesanan masuk...[/i]")
		return
	for i in lines.size():
		if i > 0:
			_orders_label.newline()
		_orders_label.append_text(lines[i])
		for s in 5:
			_orders_label.add_image(STAR_ON if s < stars[i] else STAR_OFF, 22, 22)


## Deretan 5 bintang hasil antar: muncul satu per satu dengan bunyi.
func show_stars(count: int) -> void:
	if _burst_tween:
		_burst_tween.kill()
	_burst.visible = true
	_burst.modulate.a = 1.0
	_burst_tween = create_tween()
	for i in 5:
		var star: TextureRect = _burst.get_child(i)
		star.texture = STAR_OFF
		star.scale = Vector2.ONE
	for i in 5:
		var star: TextureRect = _burst.get_child(i)
		_burst_tween.tween_interval(0.18)
		if i < count:
			_burst_tween.tween_callback(func() -> void:
				star.texture = STAR_ON
				star.scale = Vector2(1.6, 1.6)
				Sound.play("klik", 1.0 + i * 0.12))
			_burst_tween.tween_property(star, "scale", Vector2.ONE, 0.15)
	_burst_tween.tween_interval(2.2)
	_burst_tween.tween_property(_burst, "modulate:a", 0.0, 0.5)
	_burst_tween.tween_callback(func() -> void: _burst.visible = false)
	if count == 5:
		var w := get_viewport().get_visible_rect().size.x
		confetti.position = Vector2(w * 0.5, -10.0)
		confetti.emission_rect_extents = Vector2(w * 0.45, 4.0)
		confetti.restart()
		confetti.emitting = true

func show_toast(text: String, duration := 2.5) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(duration)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


## Muncul setelah notifikasi antar selesai, supaya tidak saling menimpa.
func _on_quest_completed(text: String) -> void:
	get_tree().create_timer(3.2).timeout.connect(_show_quest_toast.bind(text))


func _show_quest_toast(text: String) -> void:
	Sound.play("naik_level")
	show_toast(text, 3.0)


func is_overlay_open() -> bool:
	return get_tree().paused


## Menu pause: Lanjut, Cara Main, Pengaturan, Menu Utama.
func open_pause() -> void:
	if get_tree().paused:
		return
	get_tree().paused = true
	Sound.set_engine(false)
	controls.release_all()
	controls.visible = false
	_toast.visible = false
	var parts := UiKit.overlay(self)
	_pause_root = parts[0]
	var box: VBoxContainer = parts[1]
	box.add_child(UiKit.title("ISTIRAHAT DULU, KURIR"))
	var info := UiKit.body("Pesanan menunggu. Timer berhenti selama jeda.", 22)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(info)
	for entry in [["Lanjutkan", close_pause], ["Toko", _open_shop], ["Bengkel", open_garage], ["Profil Kurir", _show_profile], ["Cara Main", _show_how_to_play],
			["Pengaturan", _show_settings], ["Ke Menu Utama", func() -> void: menu_requested.emit()]]:
		var b := UiKit.button(entry[0], Vector2(360, 58))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(entry[1])
		box.add_child(b)


func _open_shop() -> void:
	if _shop or not _pause_root or not _pause_root.visible:
		return
	_pause_root.hide()
	_shop = GarasiGaya.new()
	_shop.closed.connect(_close_shop)
	add_child(_shop)


func _close_shop() -> void:
	_shop = null
	motor.refresh_outfit()
	_pause_root.show()


func close_pause() -> void:
	if _shop:
		return
	if _pause_root:
		_pause_root.queue_free()
		_pause_root = null
	if _garage_root.visible:
		return
	controls.visible = true
	get_tree().paused = false


## Tombol Back Android / Esc: tutup panel yang terbuka, atau buka pause.
func back_pressed() -> void:
	if _shop:
		_shop.close_screen()
	elif _garage_root.visible:
		close_garage()
	elif _pause_root:
		if _pause_root.visible:  # abaikan saat sub-panel (Pengaturan/Cara Main) terbuka
			close_pause()
	else:
		open_pause()


func _show_profile() -> void:
	_pause_root.visible = false
	var screen := ProfileScreen.new()
	screen.closed.connect(func() -> void:
		if _pause_root:
			_pause_root.visible = true)
	add_child(screen)


func _show_settings() -> void:
	_pause_root.visible = false
	var panel := SettingsPanel.new()
	panel.closed.connect(func() -> void:
		if _pause_root:
			_pause_root.visible = true)
	add_child(panel)


func _show_how_to_play() -> void:
	_pause_root.visible = false
	var parts := UiKit.overlay(self)
	var root: Control = parts[0]
	var box: VBoxContainer = parts[1]
	box.add_child(UiKit.title("CARA MAIN"))
	box.add_child(UiKit.body(UiKit.how_to_play_text()))
	var ok := UiKit.button("Oke!", Vector2(240, 70))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func() -> void:
		root.queue_free()
		if _pause_root:
			_pause_root.visible = true)
	box.add_child(ok)


func open_garage() -> void:
	if not _pause_root:
		open_pause()
	_pause_root.hide()
	get_tree().paused = true
	Sound.set_engine(false)
	controls.release_all()
	controls.visible = false
	_toast.visible = false
	_refresh_garage()
	_garage_root.visible = true


func close_garage() -> void:
	_garage_root.visible = false
	_pause_root.show()


func set_speed(ratio: float) -> void:
	if speed_lines:
		speed_lines.set_intensity(ratio)


func _process(delta: float) -> void:
	if controls == null:
		return
	# Uang berhitung naik (atau turun) pelan-pelan supaya terasa.
	var target := float(GameData.money)
	if _shown_money != target:
		var step := maxf(absf(target - _shown_money) * 5.0, 800.0) * delta
		_shown_money = move_toward(_shown_money, target, step)
		_update_stats_text()
	var m := controls.margins()
	var w := get_viewport().get_visible_rect().size.x
	_orders_label.position = Vector2(m.x, m.y)
	minimap.position = Vector2(w - m.z - MAP_SIZE, m.y)
	_stats_label.position = Vector2(w - m.z - _stats_label.size.x, m.y + MAP_SIZE + 4.0)
	_pause_btn.position = Vector2(minimap.position.x - 12 - _pause_btn.size.x, m.y)
	_toast.size = Vector2(w, 0)
	_toast.position = Vector2(0, m.y + 140.0)
	_rating_row.position = Vector2(w - m.z - _rating_row.size.x, _stats_label.position.y + _stats_label.size.y + 2.0)
	_burst.size = Vector2(w, 60)
	_burst.position = Vector2(0, _toast.position.y + _toast.size.y + 8.0)


func _refresh_stats() -> void:
	if GameData.money > roundi(_shown_money) and _stats_label.is_inside_tree():
		_pop_money()
	_update_stats_text()
	_rating_row.visible = GameData.review_count() > 0
	_rating_label.text = Reviews.fmt(GameData.rating()) if _rating_row.visible else ""
	_rating_row.reset_size()
	if _garage_root and _garage_root.visible:
		_refresh_garage()


func _update_stats_text() -> void:
	_stats_label.text = "Rp %s\nLevel %d  (%d/%d)\nTas %d/%d" % [
		rupiah(roundi(_shown_money)), GameData.level, GameData.level_progress,
		GameData.DELIVERIES_PER_LEVEL, _bag.x, _bag.y]


## Angka uang berkedip emas & membesar sebentar saat bertambah.
func _pop_money() -> void:
	if _money_pop:
		_money_pop.kill()
	_stats_label.pivot_offset = Vector2(_stats_label.size.x, 0)
	_money_pop = create_tween()
	_money_pop.tween_property(_stats_label, "scale", Vector2(1.15, 1.15), 0.12)
	_money_pop.parallel().tween_property(_stats_label, "modulate", Color(1.0, 0.85, 0.2), 0.12)
	_money_pop.tween_property(_stats_label, "scale", Vector2.ONE, 0.5)
	_money_pop.parallel().tween_property(_stats_label, "modulate", Color.WHITE, 0.8)


## Konfeti saat bintang 5 (CPUParticles2D, ringan untuk HP).
func _make_confetti() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = 90
	p.lifetime = 2.6
	p.explosiveness = 0.85
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(500, 4)
	p.direction = Vector2(0, 1)
	p.spread = 25.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 320.0
	p.gravity = Vector2(0, 260)
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 6.0
	p.scale_amount_max = 11.0
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	colors.colors = PackedColorArray([Color("ff7a1a"), Color("ffd21f"), Color("3aa856"), Color("2f6fd6"), Color("ff7fb4")])
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	p.color_initial_ramp = colors
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	return p


## Isi tas (pesanan dibawa / kapasitas), dipanggil main tiap frame.
func set_bag(carried: int, capacity: int) -> void:
	var bag := Vector2i(carried, capacity)
	if bag != _bag:
		_bag = bag
		_refresh_stats()


# ------------------------------------------------------------------ bengkel

func _build_garage() -> void:
	_garage_root = CenterContainer.new()
	_garage_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_garage_root.visible = false
	add_child(_garage_root)

	_garage_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := PanelContainer.new()
	_garage_root.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	title.text = "BENGKEL QANTERIN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", UiTheme.YELLOW)
	box.add_child(title)

	_garage_money = Label.new()
	_garage_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_garage_money.add_theme_font_size_override("font_size", 24)
	box.add_child(_garage_money)

	for key in GameData.UPGRADES.keys():
		var info: Dictionary = GameData.UPGRADES[key]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 20)
		var texts := VBoxContainer.new()
		texts.custom_minimum_size = Vector2(380, 0)
		var name_lbl := Label.new()
		name_lbl.add_theme_font_size_override("font_size", 26)
		var desc_lbl := Label.new()
		desc_lbl.text = info["desc"]
		desc_lbl.add_theme_font_size_override("font_size", 18)
		desc_lbl.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
		texts.add_child(name_lbl)
		texts.add_child(desc_lbl)
		var buy := _make_button("", Vector2(230, 66), 22)
		buy.pressed.connect(_on_buy.bind(key))
		row.add_child(texts)
		row.add_child(buy)
		box.add_child(row)
		_garage_rows[key] = {"name": name_lbl, "button": buy}

	var close := _make_button("Kembali ke Jeda", Vector2(300, 70), 28)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(close_garage)
	box.add_child(close)


func _refresh_garage() -> void:
	_garage_money.text = "Uang kamu: Rp %s" % rupiah(GameData.money)
	for key in _garage_rows.keys():
		var row: Dictionary = _garage_rows[key]
		var info: Dictionary = GameData.UPGRADES[key]
		(row["name"] as Label).text = "%s   Lv %d/%d" % [info["name"], GameData.upgrades[key], info["max"]]
		var btn: Button = row["button"]
		var cost := GameData.upgrade_cost(key)
		if cost < 0:
			btn.text = "MAKS"
			btn.disabled = true
		else:
			btn.text = "Beli  Rp %s" % rupiah(cost)
			btn.disabled = GameData.money < cost


func _on_buy(key: String) -> void:
	if GameData.buy_upgrade(key):
		motor.apply_upgrades()
		show_toast("%s naik ke Lv %d!" % [GameData.UPGRADES[key]["name"], GameData.upgrades[key]], 1.5)
	_refresh_garage()


# ------------------------------------------------------------------ bantuan

func _make_label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _make_button(text: String, min_size: Vector2, font_size: int) -> Button:
	return UiKit.button(text, min_size, font_size)


static func rupiah(value: int) -> String:
	var s := str(absi(value))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if value < 0 else "") + s + out
