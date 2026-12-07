extends Node3D
## Foto cepat karakter dari depan (untuk memeriksa wajah & bentuk setelah buat_aset.py diubah).
## Jalankan: godot --path . res://tests/foto_karakter.tscn  -> user://foto_karakter.png

var frame := 0


func _ready() -> void:
	var rv := RiderVisual.new({"motor": "motor_matic", "warna": "warna_merah", "kepala": "helm_putih",
		"jaket": "jaket_biru", "tas": "tas_biru"})
	rv.position = Vector3(-1.2, 0, 0)
	rv.rotation.y = PI * 0.85
	add_child(rv)
	var rv2 := RiderVisual.new({"motor": "motor_bebek", "kepala": "topi_kurir", "jaket": "jaket_hijau"})
	rv2.position = Vector3(0.4, 0, 0)
	rv2.rotation.y = PI * 1.1
	add_child(rv2)
	var person := Node3D.new()
	person.add_child((load("res://assets/models/warga_badan.glb") as PackedScene).instantiate())
	for side: float in [-1.0, 1.0]:
		var leg: Node3D = (load("res://assets/models/warga_kaki.glb") as PackedScene).instantiate()
		leg.position = Vector3(0.1 * side, Traffic.HIP_Y, 0)
		leg.rotation.x = 0.3 * side
		person.add_child(leg)
		var arm: Node3D = (load("res://assets/models/warga_lengan.glb") as PackedScene).instantiate()
		arm.position = Vector3(0.26 * side, Traffic.SHOULDER_Y, 0)
		arm.rotation.x = -0.3 * side
		person.add_child(arm)
	RiderVisual.add_outline(person)
	person.position = Vector3(1.7, 0, 0.3)
	person.rotation.y = PI * 0.9
	add_child(person)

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
	cam.look_at_from_position(Vector3(0.2, 1.6, 5.2), Vector3(0.2, 1.1, 0))


func _process(_delta: float) -> void:
	frame += 1
	if frame == 10:
		get_viewport().get_texture().get_image().save_png("user://foto_karakter.png")
		get_tree().quit()