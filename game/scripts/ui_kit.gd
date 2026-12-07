extends RefCounted
class_name UiKit
## Pembuat elemen UI kecil yang dipakai berulang (tombol berbunyi, judul, overlay).


static func button(text: String, min_size := Vector2(300, 72), font_size := 28) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.pressed.connect(func() -> void: Sound.play("klik"))
	return b


static func title(text: String, font_size := 36) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", UiTheme.YELLOW)
	return l


static func body(text: String, font_size := 24) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	return l


## Overlay di tengah layar berisi panel + VBox. Mengembalikan [root, vbox].
static func overlay(parent: Node) -> Array:
	var root := CenterContainer.new()
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(dim)
	parent.add_child(root)
	root.tree_exiting.connect(dim.queue_free)
	root.visibility_changed.connect(func() -> void: dim.visible = root.visible)
	var panel := PanelContainer.new()
	root.add_child(panel)
	pop_in(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	return [root, box]


## Layar penuh muncul: memudar masuk sambil naik sedikit.
static func animate_in(c: Control) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(c, "position:y", c.position.y, 0.3).from(c.position.y + 36.0)


## Panel kecil muncul: membesar dengan sedikit pantulan.
static func pop_in(c: Control) -> void:
	c.modulate.a = 0.0
	c.resized.connect(func() -> void: c.pivot_offset = c.size / 2.0)
	var tw := c.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(c, "scale", Vector2.ONE, 0.3).from(Vector2(0.85, 0.85))


## Tirai hitam memudar saat layar baru dibuka (game / menu).
static func fade_in_screen(parent: Node) -> void:
	var curtain := ColorRect.new()
	curtain.color = Color(0.07, 0.08, 0.12)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(curtain)
	var tw := curtain.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(curtain, "color:a", 0.0, 0.45).set_delay(0.05)
	tw.tween_callback(curtain.queue_free)


static func how_to_play_text() -> String:
	return "1. Pesanan masuk otomatis. Lihat daftarnya di kiri atas.\n" \
		+ "2. Ikuti panah & minimap: OREN = jemput di warung, BIRU = antar ke rumah.\n" \
		+ "3. Berhenti di lingkaran yang menyala, lalu tekan AMBIL / ANTAR.\n" \
		+ "4. Makin cepat & makanan makin utuh = bintang dan tip makin banyak.\n" \
		+ "5. Belanjakan uangmu di BENGKEL: motor ngebut, rem pakem, tas jumbo."
