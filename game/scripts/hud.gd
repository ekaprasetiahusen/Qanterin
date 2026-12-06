extends CanvasLayer
class_name Hud
## HUD: tujuan pesanan, sisa waktu, jarak, kondisi makanan, kontrol sentuh,
## dan layar hasil di akhir pesanan.

signal action_pressed
signal restart_pressed

var controls: TouchControls
var _lbl_objective: Label
var _lbl_info: Label
var _lbl_timer: Label
var _result_root: CenterContainer
var _lbl_result: Label
var _toast: Label
var _toast_tween: Tween


func setup(motor: Motor) -> void:
	controls = TouchControls.new()
	controls.motor = motor
	add_child(controls)
	controls.action_pressed.connect(func() -> void: action_pressed.emit())

	_lbl_objective = _make_label(32)
	_lbl_info = _make_label(24)
	_lbl_timer = _make_label(48)
	_lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_timer.size = Vector2(260, 60)
	_toast = _make_label(40)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	_toast.visible = false
	_build_result()


func set_action(enabled: bool, text: String) -> void:
	controls.action_enabled = enabled
	controls.action_text = text
	controls.queue_redraw()


func update_status(objective: String, time_left: float, distance: float, condition: float) -> void:
	_lbl_objective.text = objective
	_lbl_info.text = "Tujuan %d m lagi   •   Makanan %d%% utuh" % [roundi(distance), roundi(condition * 100.0)]
	_lbl_timer.text = "%d:%02d" % [int(time_left) / 60, int(time_left) % 60]
	_lbl_timer.add_theme_color_override("font_color",
		Color(1, 0.35, 0.3) if time_left < 15.0 else Color.WHITE)


func show_result(success: bool, stars: int, pay: int, tip: int, condition: float) -> void:
	controls.release_all()
	controls.visible = false
	_lbl_objective.visible = false
	_lbl_info.visible = false
	_toast.visible = false
	if success:
		var headline: String = [
			"Sampai juga...\nTapi pelanggan agak kecewa.",
			"Sampai juga...\nTapi pelanggan agak kecewa.",
			"Lumayan, Kurir!\nLain kali lebih ngebut ya.",
			"Mantap! Pesanan tiba dengan selamat.",
			"SEMPURNA!\nPelanggan senyum lebar!"][clampi(stars, 1, 5) - 1]
		var star_bar := "*".repeat(stars) + "-".repeat(5 - stars)
		_lbl_result.text = "%s\n\nRating  [ %s ]  %d/5\nMakanan masih %d%% utuh\n\nOngkir: Rp %s   +   Tip: Rp %s\nTOTAL: Rp %s" % [
			headline, star_bar, stars, roundi(condition * 100.0), _rupiah(pay), _rupiah(tip), _rupiah(pay + tip)]
	else:
		_lbl_result.text = "Waduh, waktu habis!\n\nPesanan keburu dingin.\nTarik napas, gas lagi yuk!"
	_result_root.visible = true


## Pesan singkat di tengah atas layar, hilang sendiri setelah beberapa detik.
func show_toast(text: String, duration := 2.5) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(duration)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


func _process(_delta: float) -> void:
	if controls == null:
		return
	var m := controls.margins()
	var w := get_viewport().get_visible_rect().size.x
	_lbl_objective.position = Vector2(m.x, m.y)
	_lbl_info.position = Vector2(m.x, m.y + 46.0)
	_lbl_timer.position = Vector2(w - m.z - _lbl_timer.size.x, m.y - 6.0)
	_toast.size = Vector2(w, 0)
	_toast.position = Vector2(0, m.y + 110.0)


func _make_label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _build_result() -> void:
	_result_root = CenterContainer.new()
	_result_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_root.visible = false
	add_child(_result_root)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.14, 0.2, 0.92)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", style)
	_result_root.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	panel.add_child(box)

	_lbl_result = Label.new()
	_lbl_result.add_theme_font_size_override("font_size", 30)
	_lbl_result.add_theme_constant_override("line_spacing", 4)
	_lbl_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_lbl_result)

	var btn := Button.new()
	btn.text = "Antar Lagi!"
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(320, 90)
	btn.add_theme_font_size_override("font_size", 34)
	btn.pressed.connect(func() -> void: restart_pressed.emit())
	box.add_child(btn)


static func _rupiah(value: int) -> String:
	var s := str(value)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
