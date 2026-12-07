extends Node
## Autoload "UiTheme": warna & tema bergaya Qanterin (oranye hangat + biru malam).
## Tema dipakai lewat Project Settings (gui/theme/custom = assets/ui/tema_qanterin.tres).
## Kalau make_theme() diubah, buat ulang file tema:
##   godot --headless --path . res://tests/buat_tema.tscn

const ORANGE := Color("ff7a1a")
const ORANGE_LIGHT := Color("ff9a3d")
const ORANGE_DARK := Color("d95f0a")
const YELLOW := Color("ffd21f")
const NAVY := Color("1d2235")
const CREAM := Color("fff3d6")


func _ready() -> void:
	# Semua tombol di game otomatis "membal" saat ditekan.
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("no_bounce"):
		var b := node as BaseButton
		b.button_down.connect(_bounce.bind(b, 0.92, 0.08))
		b.button_up.connect(_bounce.bind(b, 1.0, 0.25))


func _bounce(b: BaseButton, to: float, time: float) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	b.pivot_offset = b.size / 2.0
	var tw := b.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_BACK if to >= 1.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector2(to, to), time)

static func _box(bg: Color, radius := 18, border := 0, border_color := Color.TRANSPARENT, margin := 14.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_color
	s.content_margin_left = margin + 6.0
	s.content_margin_right = margin + 6.0
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 26

	# Tombol: oranye membulat dengan bayangan bawah.
	var normal := _box(ORANGE)
	normal.shadow_color = Color(0, 0, 0, 0.35)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 4)
	var hover := _box(ORANGE_LIGHT)
	hover.shadow_color = normal.shadow_color
	hover.shadow_size = 4
	hover.shadow_offset = Vector2(0, 4)
	var pressed := _box(ORANGE_DARK)
	var disabled := _box(Color(0.35, 0.37, 0.45))
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("hover_pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", CREAM)
	t.set_color("font_disabled_color", "Button", Color(0.75, 0.75, 0.8))
	t.set_color("font_outline_color", "Button", Color(0.45, 0.18, 0.0, 0.8))
	t.set_constant("outline_size", "Button", 4)

	# Panel gelap dengan garis oranye.
	t.set_stylebox("panel", "PanelContainer", _box(Color(NAVY, 0.96), 26, 3, ORANGE, 24.0))

	# Slider
	var track := _box(Color(1, 1, 1, 0.2), 8, 0, Color.TRANSPARENT, 0.0)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := _box(ORANGE, 8, 0, Color.TRANSPARENT, 0.0)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)

	t.set_color("font_color", "Label", Color.WHITE)
	return t
