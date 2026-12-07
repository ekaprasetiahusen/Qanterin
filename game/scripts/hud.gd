extends CanvasLayer
class_name Hud
## HUD: daftar pesanan aktif, minimap, uang/level/rating, kapasitas tas,
## tombol & panel Bengkel (upgrade), notifikasi singkat, dan kontrol sentuh.

signal action_pressed
signal menu_requested

const MAP_SIZE := 180.0

var controls: TouchControls
var minimap: Minimap
var motor: Motor

var _orders_label: RichTextLabel
var _stats_label: Label
var _toast: Label
var _toast_tween: Tween
var _garage_btn: Button
var _pause_btn: Button
var _pause_root: Control
var _garage_root: CenterContainer
var _garage_money: Label
var _garage_rows := {}
var _bag := Vector2i(0, 1)


func setup(p_motor: Motor, main: Node) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	motor = p_motor
	GameData.quest_completed.connect(_on_quest_completed)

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

	_toast = _make_label(38)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	_toast.visible = false

	_garage_btn = _make_button("BENGKEL", Vector2(170, 60), 26)
	_garage_btn.pressed.connect(open_garage)
	add_child(_garage_btn)

	_pause_btn = _make_button("II", Vector2(76, 60), 28)
	_pause_btn.pressed.connect(open_pause)
	add_child(_pause_btn)

	_build_garage()
	GameData.changed.connect(_refresh_stats)
	_refresh_stats()


func set_action(enabled: bool, text: String) -> void:
	if controls.action_enabled != enabled or controls.action_text != text:
		controls.action_enabled = enabled
		controls.action_text = text
		controls.queue_redraw()


## Tulis daftar pesanan aktif. Merah kalau waktunya tinggal sedikit.
func update_orders(orders: Array[Order]) -> void:
	if orders.is_empty():
		_orders_label.text = "[i]Menunggu pesanan masuk...[/i]"
		return
	var lines: PackedStringArray = []
	for o in orders:
		var t := int(ceilf(o.time_left))
		var time_txt := "%d:%02d" % [t / 60, t % 60]
		var color := "#ff5a4a" if o.time_left < 15.0 else "#ffffff"
		var what := ("Antar ke [b]%s[/b]  (makanan %d%%)" % [o.dropoff.title, roundi(o.condition * 100.0)]) if o.picked \
			else ("Jemput di [b]%s[/b]" % o.pickup.title)
		lines.append("[color=%s]%s[/color]  %s  [color=#ffd21f]Rp %s[/color]" % [color, time_txt, what, rupiah(o.pay)])
	_orders_label.text = "\n".join(lines)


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
	for entry in [["Lanjut Antar!", close_pause], ["Cara Main", _show_how_to_play],
			["Pengaturan", _show_settings], ["Ke Menu Utama", func() -> void: menu_requested.emit()]]:
		var b := UiKit.button(entry[0], Vector2(360, 70))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(entry[1])
		box.add_child(b)


func close_pause() -> void:
	if _pause_root:
		_pause_root.queue_free()
		_pause_root = null
	if _garage_root.visible:
		return
	controls.visible = true
	get_tree().paused = false


## Tombol Back Android / Esc: tutup panel yang terbuka, atau buka pause.
func back_pressed() -> void:
	if _garage_root.visible:
		close_garage()
	elif _pause_root:
		if _pause_root.visible:  # abaikan saat sub-panel (Pengaturan/Cara Main) terbuka
			close_pause()
	else:
		open_pause()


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
	get_tree().paused = true
	Sound.set_engine(false)
	controls.release_all()
	controls.visible = false
	_toast.visible = false
	_refresh_garage()
	_garage_root.visible = true


func close_garage() -> void:
	_garage_root.visible = false
	controls.visible = true
	get_tree().paused = false


func _process(_delta: float) -> void:
	if controls == null:
		return
	var m := controls.margins()
	var w := get_viewport().get_visible_rect().size.x
	_orders_label.position = Vector2(m.x, m.y)
	minimap.position = Vector2(w - m.z - MAP_SIZE, m.y)
	_stats_label.position = Vector2(w - m.z - _stats_label.size.x, m.y + MAP_SIZE + 4.0)
	_garage_btn.position = Vector2(minimap.position.x - 16.0 - _garage_btn.size.x, m.y)
	_pause_btn.position = Vector2(_garage_btn.position.x - 12.0 - _pause_btn.size.x, m.y)
	_toast.size = Vector2(w, 0)
	_toast.position = Vector2(0, m.y + 140.0)


func _refresh_stats() -> void:
	var rating_txt := "-" if GameData.review_count() == 0 else "%s (%d)" % [Reviews.fmt(GameData.rating()), GameData.review_count()]
	_stats_label.text = "Rp %s\nLevel %d  (%d/%d)\nRating %s\nTas %d/%d" % [
		rupiah(GameData.money), GameData.level, GameData.level_progress,
		GameData.DELIVERIES_PER_LEVEL, rating_txt, _bag.x, _bag.y]
	if _garage_root and _garage_root.visible:
		_refresh_garage()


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

	var close := _make_button("Lanjut Antar!", Vector2(300, 70), 28)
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
