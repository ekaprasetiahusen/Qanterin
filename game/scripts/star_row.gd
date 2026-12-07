extends Control
class_name StarRow
## 5 bintang yang terisi sebagian sesuai nilai (misal 4,4 = 4 penuh + 1 terisi 40%).
## Digambar sendiri, jadi tidak butuh font khusus.

var value := 0.0:
	set(v):
		value = clampf(v, 0.0, 5.0)
		queue_redraw()
var star_size := 32.0
var gap := 4.0
var fill_color := UiTheme.YELLOW
var empty_color := Color(1, 1, 1, 0.2)


func _init(p_value := 0.0, p_size := 32.0) -> void:
	star_size = p_size
	value = p_value
	custom_minimum_size = Vector2(5 * p_size + 4 * gap, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _star(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2.0 + i * PI / 5.0
		var rad := r if i % 2 == 0 else r * 0.45
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	return pts


func _draw() -> void:
	var r := star_size * 0.5
	for i in 5:
		var x := i * (star_size + gap)
		var pts := _star(Vector2(x + r, r * 1.05), r)
		draw_colored_polygon(pts, empty_color)
		var part := clampf(value - i, 0.0, 1.0)
		if part >= 0.999:
			draw_colored_polygon(pts, fill_color)
		elif part > 0.0:
			var clip := PackedVector2Array([Vector2(x, 0), Vector2(x + star_size * part, 0),
				Vector2(x + star_size * part, star_size * 1.2), Vector2(x, star_size * 1.2)])
			for poly in Geometry2D.intersect_polygons(pts, clip):
				draw_colored_polygon(poly, fill_color)
