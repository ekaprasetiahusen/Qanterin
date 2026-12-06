extends Node3D
## Prototipe greybox Qanterin.
## Membangun kota kotak-kotak, satu warung, satu rumah, motor, kamera, panah arah,
## HUD, dan alur satu pesanan: ambil -> antar -> layar hasil.

const ORDER_TIME := 90.0       # detik
const BASE_PAY := 15000        # rupiah
const BLOCK := 30.0            # jarak antar jalan
const ROAD_WIDTH := 8.0

enum State { PICKUP, DELIVER, FINISHED }

const WARUNG_BLOCK := Vector2(-15, -15)
const RUMAH_BLOCK := Vector2(45, 45)

var state := State.PICKUP
var time_left := ORDER_TIME

var motor: Motor
var camera: Camera3D
var arrow: Node3D
var hud: Hud
var warung_zone: Area3D
var rumah_zone: Area3D
var current_zone: Area3D

var _materials := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2026
	_build_environment()
	_build_city()
	warung_zone = _build_place(WARUNG_BLOCK, "res://assets/models/warung.glb", PI, Vector3(10, 4, 9.4),
		Color(1.0, 0.55, 0.15), "WARUNG BU SARI", Vector3(0, 0, 9))
	rumah_zone = _build_place(RUMAH_BLOCK, "res://assets/models/rumah.glb", 0.0, Vector3(9.4, 5, 8.4),
		Color(0.35, 0.6, 1.0), "RUMAH PAK BUDI", Vector3(0, 0, -9))

	motor = Motor.new()
	motor.position = Vector3(0, 0.2, 12)
	add_child(motor)

	camera = Camera3D.new()
	camera.fov = 70.0
	add_child(camera)
	_update_camera(1.0)

	arrow = _build_arrow()

	hud = Hud.new()
	add_child(hud)
	hud.setup(motor)
	hud.action_pressed.connect(_on_action)
	hud.restart_pressed.connect(func() -> void: get_tree().reload_current_scene())
	motor.crashed.connect(_on_crashed)
	_refresh_action()
	hud.show_toast("Ding! Pesanan baru masuk.\nJemput di Warung Bu Sari!")


func _process(delta: float) -> void:
	_update_camera(delta)
	if state == State.FINISHED:
		return

	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_finish(false)
		return

	var target := _target_zone().global_position
	arrow.global_position = motor.global_position + Vector3.UP * 3.0
	var flat_target := Vector3(target.x, arrow.global_position.y, target.z)
	if arrow.global_position.distance_to(flat_target) > 0.5:
		arrow.look_at(flat_target)

	var objective := "Jemput pesanan di Warung Bu Sari" if state == State.PICKUP else "Antar ke Rumah Pak Budi, selagi hangat!"
	hud.update_status(objective, time_left, motor.global_position.distance_to(target), motor.food_condition())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		if state == State.FINISHED:
			get_tree().reload_current_scene()
		elif hud.controls.action_enabled:
			_on_action()


func _target_zone() -> Area3D:
	return warung_zone if state == State.PICKUP else rumah_zone


func _on_action() -> void:
	if state == State.PICKUP and current_zone == warung_zone:
		state = State.DELIVER
		motor.impact_damage = 0.0 # makanan baru masuk tas
		hud.show_toast("Pesanan aman di tas!\nGas ke Rumah Pak Budi!")
	elif state == State.DELIVER and current_zone == rumah_zone:
		_finish(true)
		return
	_refresh_action()


func _on_crashed(strength: float) -> void:
	if state == State.DELIVER:
		hud.show_toast("Aduh! Makanannya terguncang!" if strength > 0.5 else "Hati-hati, Kurir!")


func _refresh_action() -> void:
	if state == State.PICKUP and current_zone == warung_zone:
		hud.set_action(true, "AMBIL")
	elif state == State.DELIVER and current_zone == rumah_zone:
		hud.set_action(true, "ANTAR")
	else:
		hud.set_action(false, "")


func _finish(success: bool) -> void:
	state = State.FINISHED
	arrow.visible = false
	motor.set_physics_process(false)
	hud.set_action(false, "")
	var condition := motor.food_condition()
	if not success:
		hud.show_result(false, 0, 0, 0, condition)
		return
	# Bintang: 60% kecepatan (sisa waktu), 40% kondisi makanan.
	var time_score := clampf(time_left / (ORDER_TIME * 0.5), 0.0, 1.0)
	var score := 0.6 * time_score + 0.4 * condition
	var stars := clampi(ceili(score * 5.0), 1, 5)
	var tip := 0
	if stars >= 4:
		tip = 2000 * (stars - 3)
	hud.show_result(true, stars, BASE_PAY, tip, condition)


func _on_zone_entered(body: Node3D, zone: Area3D) -> void:
	if body == motor:
		current_zone = zone
		_refresh_action()


func _on_zone_exited(body: Node3D, zone: Area3D) -> void:
	if body == motor and current_zone == zone:
		current_zone = null
		_refresh_action()


func _update_camera(delta: float) -> void:
	if motor == null:
		return
	var back := motor.global_transform.basis.z
	var desired := motor.global_position + back * 7.5 + Vector3.UP * 4.5
	camera.global_position = camera.global_position.lerp(desired, 1.0 - exp(-5.0 * delta))
	camera.look_at(motor.global_position + Vector3.UP * 1.2)


# ---------------------------------------------------------------- pembangun dunia

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.35, 0.6, 0.95)
	sky_mat.sky_horizon_color = Color(0.75, 0.88, 1.0)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


func _build_city() -> void:
	var half := BLOCK * 2.0 + ROAD_WIDTH / 2.0  # 64
	_box(Vector3(0, -0.5, 0), Vector3(140, 1, 140), Color(0.45, 0.7, 0.35))
	_build_roads(half)
	_build_trees()
	# Tembok batas kota
	var edge := 68.0
	_box(Vector3(0, 1.5, -edge), Vector3(140, 3, 2), Color(0.6, 0.6, 0.6))
	_box(Vector3(0, 1.5, edge), Vector3(140, 3, 2), Color(0.6, 0.6, 0.6))
	_box(Vector3(-edge, 1.5, 0), Vector3(2, 3, 140), Color(0.6, 0.6, 0.6))
	_box(Vector3(edge, 1.5, 0), Vector3(2, 3, 140), Color(0.6, 0.6, 0.6))
	# Gedung pengisi di tiap blok
	for bx in [-45, -15, 15, 45]:
		for bz in [-45, -15, 15, 45]:
			var block := Vector2(bx, bz)
			if block == WARUNG_BLOCK or block == RUMAH_BLOCK:
				continue
			var size := Vector3(_rng.randf_range(10, 18), _rng.randf_range(4, 14), _rng.randf_range(10, 18))
			var col := Color.from_hsv(_rng.randf(), 0.25, 0.9)
			_box(Vector3(bx, size.y / 2.0, bz), size, col)


## Bangunan tujuan + zona ambil/antar di pinggir jalan (offset dari pusat blok).
## Jalan dari ubin jalan.glb (8x8 m). Pakai MultiMesh: ratusan ubin, sedikit draw call.
func _build_roads(half: float) -> void:
	var tile := _mesh_from("res://assets/models/jalan.glb")
	var per_line := int(half * 2.0 / ROAD_WIDTH)  # 16 ubin per jalan
	var transforms: Array[Transform3D] = []
	for i in range(-2, 3):
		var c := i * BLOCK
		for k in per_line:
			var t := -half + ROAD_WIDTH / 2.0 + k * ROAD_WIDTH
			# Jalan arah Z (ubin asli memanjang di Z).
			transforms.append(Transform3D(Basis(), Vector3(c, 0.0, t)))
			# Jalan arah X: diputar 90 derajat, sedikit lebih tinggi agar tidak berkedip.
			transforms.append(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(t, 0.004, c)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tile
	mm.instance_count = transforms.size()
	for idx in transforms.size():
		mm.set_instance_transform(idx, transforms[idx])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## Pohon di sudut-sudut blok, dengan tabrakan batang.
func _build_trees() -> void:
	var tree := _mesh_from("res://assets/models/pohon.glb")
	var transforms: Array[Transform3D] = []
	for bx in [-45, -15, 15, 45]:
		for bz in [-45, -15, 15, 45]:
			for corner in [Vector2(-11, -11), Vector2(11, -11), Vector2(-11, 11), Vector2(11, 11)]:
				var pos := Vector3(bx + corner.x, 0, bz + corner.y)
				var s := _rng.randf_range(0.8, 1.25)
				var rot := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s))
				transforms.append(Transform3D(rot, pos))
				_collider(pos + Vector3(0, 1.5, 0), Vector3(0.7, 3, 0.7))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tree
	mm.instance_count = transforms.size()
	for idx in transforms.size():
		mm.set_instance_transform(idx, transforms[idx])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _mesh_from(path: String) -> Mesh:
	var scene: Node = load(path).instantiate()
	var found := scene.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh
	scene.free()
	return mesh


func _collider(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


## Model menghadap -Z (depan), rot_y memutarnya supaya depan menghadap zona.
func _build_place(block: Vector2, model: String, rot_y: float, collider: Vector3, color: Color, title: String, zone_offset: Vector3) -> Area3D:
	var center := Vector3(block.x, 0, block.y)
	var inst: Node3D = load(model).instantiate()
	inst.position = center
	inst.rotation.y = rot_y
	add_child(inst)
	_collider(center + Vector3(0, collider.y / 2.0, 0), collider)

	var sign_label := Label3D.new()
	sign_label.text = title
	sign_label.font_size = 96
	sign_label.outline_size = 24
	sign_label.pixel_size = 0.012
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_label.position = center + Vector3(0, 7.5, 0)
	add_child(sign_label)

	var zone := Area3D.new()
	zone.position = center + zone_offset
	var shape := CylinderShape3D.new()
	shape.radius = 3.5
	shape.height = 3.0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 1.5, 0)
	zone.add_child(cs)
	add_child(zone)
	zone.body_entered.connect(_on_zone_entered.bind(zone))
	zone.body_exited.connect(_on_zone_exited.bind(zone))

	var disc := CylinderMesh.new()
	disc.top_radius = 3.5
	disc.bottom_radius = 3.5
	disc.height = 0.05
	var mi := MeshInstance3D.new()
	mi.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.position = Vector3(0, 0.05, 0)
	zone.add_child(mi)
	return zone


func _build_arrow() -> Node3D:
	var pivot := Node3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.45
	cone.height = 1.2
	var mi := MeshInstance3D.new()
	mi.mesh = cone
	mi.rotation_degrees = Vector3(-90, 0, 0) # ujung kerucut menghadap -Z (arah look_at)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.1)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	pivot.add_child(mi)
	add_child(pivot)
	return pivot


func _box(pos: Vector3, size: Vector3, color: Color, collide := true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color)
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		var shape := BoxShape3D.new()
		shape.size = size
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		body.add_child(mi)
		add_child(body)
	else:
		mi.position = pos
		add_child(mi)


func _mat(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		_materials[color] = m
	return _materials[color]
