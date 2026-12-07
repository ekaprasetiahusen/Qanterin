extends Control
class_name Minimap
## Peta kecil kota (utara di atas). Titik oranye = warung tempat jemput,
## titik biru = rumah tujuan pesanan di tas, titik abu-abu = kendaraan warga, segitiga kuning = kamu.

const WORLD_SIZE := 136.0

var main: Node
var motor: Motor


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _to_map(v: Vector3) -> Vector2:
	return (Vector2(v.x, v.z) + Vector2.ONE * WORLD_SIZE / 2.0) * (size.x / WORLD_SIZE)


func _draw() -> void:
	var k := size.x / WORLD_SIZE
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.2, 0.12, 0.6))
	var road := Color(1, 1, 1, 0.35)
	for i in range(-2, 3):
		var c := i * 30.0
		draw_line(_to_map(Vector3(c, 0, -64)), _to_map(Vector3(c, 0, 64)), road, 8.0 * k)
		draw_line(_to_map(Vector3(-64, 0, c)), _to_map(Vector3(64, 0, c)), road, 8.0 * k)

	if main and main.has_method("minimap_traffic"):
		for v: Vector3 in main.minimap_traffic():
			draw_circle(_to_map(v), 3.5, Color(0.8, 0.82, 0.86, 0.9))

	if main and main.has_method("minimap_targets"):
		for t in main.minimap_targets():
			var p := _to_map(t["pos"])
			draw_circle(p, 7.0, Color.BLACK)
			draw_circle(p, 5.5, t["color"])

	if motor:
		var p := _to_map(motor.global_position)
		var f3 := -motor.global_transform.basis.z
		var f := Vector2(f3.x, f3.z).normalized()
		var r := Vector2(-f.y, f.x)
		var tri := PackedVector2Array([p + f * 10.0, p - f * 6.0 + r * 6.0, p - f * 6.0 - r * 6.0])
		draw_colored_polygon(tri, Color(1.0, 0.85, 0.1))
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color.BLACK, 1.5)

	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.7), false, 2.0)
