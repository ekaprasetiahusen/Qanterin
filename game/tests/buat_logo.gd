extends SceneTree
## Olah logo asli (docs/logo_qanterin_asli.png) menjadi aset game:
##   assets/ui/logo_qanterin.png  - logo penuh, latar transparan (menu utama)
##   icon.png                     - ikon aplikasi persegi (lambang Q + kurir)
##   assets/ui/splash.png         - layar pembuka
## Jalankan: godot --headless --path . -s res://tests/buat_logo.gd

func _init() -> void:
	var src := Image.load_from_file(ProjectSettings.globalize_path("res://").path_join("../docs/logo_qanterin_asli.png"))
	src.convert(Image.FORMAT_RGBA8)
	var bg := src.get_pixel(4, 4)

	# Ikon: potong lambang Q persegi, latar krem tetap (ikon Android tidak boleh bolong).
	var icon := Image.create(680, 680, false, Image.FORMAT_RGBA8)
	icon.fill(bg)
	icon.blit_rect(src, Rect2i(102, 46, 600, 600), Vector2i(40, 40))
	icon.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	icon.save_png("res://icon.png")

	# Splash: logo utuh di atas latar krem.
	var splash := src.duplicate() as Image
	splash.resize(480, 507, Image.INTERPOLATE_LANCZOS)
	splash.save_png("res://assets/ui/splash.png")

	# Logo menu: hapus latar krem dari tepi (flood fill), tepi dihaluskan.
	var logo := _cut_background(src, bg)
	logo.resize(560, 592, Image.INTERPOLATE_LANCZOS)
	logo.save_png("res://assets/ui/logo_qanterin.png")
	print("logo selesai, latar: ", bg)
	quit()


func _cut_background(img: Image, bg: Color) -> Image:
	var out := img.duplicate() as Image
	var w := out.get_width()
	var h := out.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	for x in w:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var i := p.y * w + p.x
		if seen[i] == 1:
			continue
		seen[i] = 1
		var c := out.get_pixelv(p)
		var d := _dist(c, bg)
		if d > 0.22:
			continue   # sudah masuk garis hitam / isi logo
		# Makin mirip latar makin transparan (tepi halus).
		var a := clampf((d - 0.08) / 0.14, 0.0, 1.0)
		out.set_pixelv(p, Color(c.r, c.g, c.b, minf(c.a, a)))
		stack.append(p + Vector2i(1, 0))
		stack.append(p + Vector2i(-1, 0))
		stack.append(p + Vector2i(0, 1))
		stack.append(p + Vector2i(0, -1))
	return out


func _dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()