extends Control
class_name SpeedLines
## Garis-garis kecepatan di tepi layar saat motor ngebut (digambar sendiri, tanpa tekstur).

const COUNT := 26
var intensity := 0.0      # 0..1, diisi HUD dari rasio kecepatan
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_intensity(value: float) -> void:
	# Mulai terlihat di atas 60% kecepatan maksimum.
	var v := clampf((value - 0.6) / 0.4, 0.0, 1.0)
	if v == 0.0 and intensity == 0.0:
		return
	intensity = v
	queue_redraw()


func _draw() -> void:
	if intensity <= 0.0:
		return
	var s := size
	var center := s * 0.5
	var radius := s.length() * 0.5
	for i in COUNT:
		var angle := _rng.randf() * TAU
		var dir := Vector2.from_angle(angle)
		# Hanya di pinggir layar, supaya jalan di tengah tetap jelas.
		var start := center + dir * radius * _rng.randf_range(0.62, 0.8)
		var finish := start + dir * radius * _rng.randf_range(0.15, 0.3)
		var a := intensity * _rng.randf_range(0.25, 0.55)
		draw_line(start, finish, Color(1, 1, 1, a), _rng.randf_range(1.5, 3.5), true)
