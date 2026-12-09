extends Control
class_name TouchControls
## Kontrol sentuh multi-touch: joystick virtual (kiri), tombol GAS dan REM (kanan),
## serta tombol aksi kontekstual (AMBIL / ANTAR). Semua digambar sendiri supaya
## beberapa jari bisa dipakai bersamaan. Di PC, klik mouse dianggap sentuhan.

signal action_pressed

const JOY_RADIUS := 110.0
const ICONS := {
	"GAS": preload("res://assets/ui/kontrol/gas.svg"),
	"REM": preload("res://assets/ui/kontrol/rem.svg"),
	"AMBIL": preload("res://assets/ui/kontrol/ambil.svg"),
	"ANTAR": preload("res://assets/ui/kontrol/antar.svg"),
}
const KNOB_RADIUS := 45.0

var motor: Motor
var action_enabled := false
var action_text := "AMBIL"

var _action_touch := -1
var _joy_touch := -1
var _joy_vec := Vector2.ZERO
var _gas_touch := -1
var _brake_touch := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Margin aman (kiri, atas, kanan, bawah) dalam koordinat viewport,
## memperhitungkan poni/notch di HP.
func margins() -> Vector4:
	var pad := 24.0
	if not OS.has_feature("mobile"):
		return Vector4(pad, pad, pad, pad)
	var win := DisplayServer.window_get_size()
	if win.x <= 0:
		return Vector4(pad, pad, pad, pad)
	var sa := DisplayServer.get_display_safe_area()
	var k := get_viewport().get_visible_rect().size.x / float(win.x)
	return Vector4(
		maxf(sa.position.x * k, 0.0) + pad,
		maxf(sa.position.y * k, 0.0) + pad,
		maxf((win.x - sa.end.x) * k, 0.0) + pad,
		maxf((win.y - sa.end.y) * k, 0.0) + pad)


func joy_base() -> Vector2:
	var s := get_viewport().get_visible_rect().size
	var m := margins()
	return Vector2(m.x + JOY_RADIUS + 30.0, s.y - m.w - JOY_RADIUS - 30.0)


func gas_rect() -> Rect2:
	var s := get_viewport().get_visible_rect().size
	var m := margins()
	return Rect2(s.x - m.z - 142.0, s.y - m.w - 162.0, 142.0, 162.0)


func brake_rect() -> Rect2:
	var s := get_viewport().get_visible_rect().size
	var m := margins()
	return Rect2(gas_rect().position.x - 144.0, s.y - m.w - 124.0, 130.0, 124.0)


func action_rect() -> Rect2:
	var g := gas_rect()
	return Rect2(g.position.x - 156.0, g.end.y - 228.0, 142.0, 92.0)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		var idx: int = event.index
		if event.pressed and not event.canceled:
			if action_enabled and action_rect().has_point(p):
				if _action_touch == -1:
					_action_touch = idx
					action_pressed.emit()
			elif gas_rect().has_point(p):
				_gas_touch = idx
			elif brake_rect().has_point(p):
				_brake_touch = idx
			elif _joy_touch == -1 and p.x < get_viewport().get_visible_rect().size.x * 0.45:
				_joy_touch = idx
				_update_joy(p)
		else:
			if idx == _action_touch:
				_action_touch = -1
			if idx == _joy_touch:
				_joy_touch = -1
				_joy_vec = Vector2.ZERO
			if idx == _gas_touch:
				_gas_touch = -1
			if idx == _brake_touch:
				_brake_touch = -1
		_apply()
	elif event is InputEventScreenDrag:
		var p: Vector2 = event.position
		var idx: int = event.index
		if idx == _joy_touch:
			_update_joy(p)
		# Jari boleh digeser antara GAS dan REM.
		if idx == _gas_touch and brake_rect().has_point(p):
			_gas_touch = -1
			_brake_touch = idx
		elif idx == _brake_touch and gas_rect().has_point(p):
			_brake_touch = -1
			_gas_touch = idx
		_apply()


func _update_joy(p: Vector2) -> void:
	_joy_vec = ((p - joy_base()) / JOY_RADIUS).limit_length(1.0)


func _apply() -> void:
	if motor:
		motor.steer_input = clampf(_joy_vec.x * float(GameData.settings["steer"]), -1.0, 1.0)
		motor.gas_pressed = _gas_touch != -1
		motor.brake_pressed = _brake_touch != -1
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		release_all()


func release_all() -> void:
	_action_touch = -1
	_joy_touch = -1
	_gas_touch = -1
	_brake_touch = -1
	_joy_vec = Vector2.ZERO
	_apply()


func _draw() -> void:
	var base := joy_base()
	draw_circle(base, JOY_RADIUS, Color(1, 1, 1, 0.12))
	draw_arc(base, JOY_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 3.0)
	var knob_alpha := 0.6 if _joy_touch != -1 else 0.35
	draw_circle(base + _joy_vec * JOY_RADIUS, KNOB_RADIUS, Color(1, 1, 1, knob_alpha))

	_draw_button(gas_rect(), "GAS", _gas_touch != -1, Color(0.2, 0.75, 0.3))
	_draw_button(brake_rect(), "REM", _brake_touch != -1, Color(0.9, 0.3, 0.25))
	if action_enabled:
		_draw_button(action_rect(), action_text, _action_touch != -1, Color(1.0, 0.55, 0.1))


func _draw_button(rect: Rect2, text: String, pressed: bool, color: Color) -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#263645").lerp(color, 0.72 if pressed else 0.22)
	panel.bg_color.a = 0.95
	panel.set_corner_radius_all(22)
	panel.set_border_width_all(4 if pressed else 2)
	panel.border_color = Color.WHITE if pressed else color.lightened(0.25)
	draw_style_box(panel, rect)
	var center := rect.get_center() + Vector2.DOWN * (3 if pressed else 0)
	var icon_size := minf(64.0, rect.size.y * 0.52)
	draw_texture_rect(ICONS[text], Rect2(center - Vector2(icon_size / 2, icon_size * 0.72), Vector2.ONE * icon_size), false)
	draw_string(ThemeDB.fallback_font, Vector2(rect.position.x, center.y + icon_size * 0.28 + 23), text.capitalize(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 23)
