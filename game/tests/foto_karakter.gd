extends Node3D
## Foto cepat kurir & warga (untuk memeriksa pose, helm & warna setelah impor_pack.py diubah).
## Jalankan: godot --path . res://tests/foto_karakter.tscn  -> user://foto_karakter.png

var bike_sheet := OS.get_environment("FOTO_PIJAKAN")
var frame := 0
var matrix_view := OS.get_environment("FOTO_MATRIKS")


func _ready() -> void:
	var riders := [
		{"motor": "motor_matic", "warna": "warna_merah", "kepala": "helm_putih", "jaket": "jaket_biru", "tas": "tas_biru", "kurir": "kurir_pria"},
		{"motor": "motor_bebek_retro", "kepala": "topi_kurir", "jaket": "jaket_hijau", "kurir": "kurir_wanita", "spion": "spion_bulat"},
		{"motor": "motor_listrik", "warna": "warna_hitam", "kepala": "helm_fullface", "jaket": "jaket_merah", "kurir": "kurir_kuncir"},
		{"motor": "motor_matic", "kepala": "helm_retro", "jaket": "jaket_oranye", "kurir": "kurir_pirang"},
	]
	if OS.get_environment("FOTO_SEMUA") != "":
		riders.clear()
		for who in Traffic.PEOPLE:
			riders.append({"motor": "motor_bebek", "kepala": "helm_putih", "jaket": "jaket_hijau", "karakter": who})
	if OS.get_environment("FOTO_DEPAN") != "":
		riders = [riders[int(OS.get_environment("FOTO_DEPAN"))]]
	if matrix_view != "":
		riders.clear()
		for courier in Catalog.items_in_slots(["kurir"]):
			for bike in Catalog.items_in_slots(["motor"]):
				riders.append({"kurir": courier, "motor": bike, "kepala": Catalog.item(bike).bonus_helm})
	if bike_sheet != "":
		riders.clear()
		for angle in 3:
			for courier in Catalog.items_in_slots(["kurir"]):
				riders.append({"kurir": courier, "motor": bike_sheet, "kepala": Catalog.item(bike_sheet).bonus_helm})
	for i in riders.size():
		var rv := RiderVisual.new(riders[i])
		rv.position = Vector3(-3.3 + i * 2.2, 0, 0) if riders.size() < 5 else Vector3(-4.2 + i * 1.2, 0, -absf(i - 3.5) * 0.3)
		rv.rotation.y = PI * 0.75
		if OS.get_environment("FOTO_DEPAN") != "":
			rv.position = Vector3.ZERO
			rv.rotation.y = PI * 0.88
		if matrix_view != "":
			rv.position = Vector3((i % 9 - 4) * 2.5, (1.5 - floori(i / 9.0)) * 2.35, 0)
			rv.rotation.y = PI * (0.5 if matrix_view == "samping" else 0.75)
		if bike_sheet != "":
			rv.position = Vector3((i % 4 - 1.5) * 2.35, (1 - floori(i / 4.0)) * 1.95, 0)
			rv.rotation.y = [PI / 2, -PI / 2, PI * .75][floori(i / 4.0)]
			if OS.get_environment("FOTO_BELAKANG") == "1":
				rv.rotation.y = 0
			if OS.get_environment("TANDA_PIJAKAN") == "1":
				var pose := RiderVisual.char_info(Catalog.item(riders[i].kurir).model)
				var key := String(Catalog.item(bike_sheet).model).get_file().capitalize().replace(" ", "_")
				var ref: Array = pose[key].footrest
				_mark(rv.body, rv.rider.position, Color.LIME_GREEN)
				var grip := rv.handlebar.find_child("*_Grip", true, false) as Node3D
				for sign_x in [-1, 1]:
					_mark(rv.body, Vector3(sign_x * float(ref[0]), ref[1], ref[2]), Color.CYAN)
					_mark(rv.handlebar, grip.position + Vector3.RIGHT * sign_x * (grip.scale.x + 0.005), Color.MAGENTA)
		add_child(rv)
	var w: Node3D = (load("res://assets/models/pack/warga_wanita_2.glb") as PackedScene).instantiate()
	w.visible = matrix_view == "" and bike_sheet == ""
	w.position = Vector3(3.6, 0, 0.3)
	w.rotation.y = PI * 0.9
	add_child(w)
	RiderVisual.add_outline(w)
	var ap: AnimationPlayer = w.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play("Walk")

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.95, 0.9)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	cam.fov = 35
	add_child(cam)
	if bike_sheet != "":
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = maxf(5.95, 9.6 / get_viewport().get_visible_rect().size.aspect())
		cam.look_at_from_position(Vector3(0, .88, 20), Vector3(0, .88, 0))
		return
	if matrix_view != "":
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = maxf(10, 23 / get_viewport().get_visible_rect().size.aspect())
		cam.look_at_from_position(Vector3(0, 1.05, 20), Vector3(0, 1.05, 0))
		return
	if OS.get_environment("FOTO_DEPAN") != "":
		cam.look_at_from_position(Vector3(0, 1.75, 2.4), Vector3(0, 1.25, 0))
		return
	cam.look_at_from_position(Vector3(0.4, 2.0, 7.5) if OS.get_environment("FOTO_DEKAT") == "" else Vector3(-0.2, 1.9, 3.2), Vector3(0.4, 0.9, 0) if OS.get_environment("FOTO_DEKAT") == "" else Vector3(-0.2, 1.4, 0))


func _mark(parent: Node3D, point: Vector3, tint: Color) -> void:
	var dot := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = .014
	sphere.height = .028
	dot.mesh = sphere
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = tint
	paint.no_depth_test = true
	dot.material_override = paint
	dot.position = point
	parent.add_child(dot)


func _process(_delta: float) -> void:
	frame += 1
	if frame == 10:
		get_viewport().get_texture().get_image().save_png("user://foto_karakter.png")
		get_tree().quit()
