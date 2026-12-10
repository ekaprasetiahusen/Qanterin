extends Node3D
class_name RiderVisual
## Merakit motor + kurir dari item yang dipakai (lihat Catalog), lalu menganimasikannya:
## roda berputar, setang berbelok, suspensi mengayun, kurir condong saat ngebut/ngerem.
## Dipakai di dalam game, di menu utama, di pratinjau Garasi Gaya, dan untuk motor warga.
##
## Model dari blender/impor_pack.py:
##   assets/models/motor/<jenis>_<n>.glb  : <Nama>_Body, _WheelFront, _WheelBack, _Handlebar
##                                          (anak: _Mirrors, _Grip), _Seat
##   assets/models/pack/kurir_<nama>.glb  : karakter berpose naik motor (aksi Ride_<Motor>, mis. Ride_Matic_1),
##                                          titik asalnya = pantat (diletakkan di titik jok)
##   assets/models/pack/karakter.json     : matriks helm per karakter & motor (helm ikut kepala)
##   assets/models/pack/helm_*.glb, topi  : helm dalam ruang "kepala satuan" (blender/buat_helm.py)

## Aksesoris lama (spion, kaca, lampu) dibuat untuk motor lama dengan genggaman setang di sini;
## sekarang digeser ke genggaman setang motor baru.
const OLD_GRIP := Vector3(0, 1.34, -0.59)
const DEFAULT_MOTOR := "motor_matic"
const DEFAULT_KURIR := "pria_1"

var equipped := {}

## Material yang sudah dicat disimpan & dipakai ulang (hemat memori).
static var _painted := {}
## Garis tepi kartun, dipakai bersama semua karakter.
static var outline: ShaderMaterial
static var _outlined := {}
const NO_OUTLINE := ["Q_mata", "Q_alis", "Q_mulut", "Q_putih", "Q_pipi", "Eyes"]
static var _char_data := {}

var body: Node3D          # motor + aksesoris + kurir (ikut suspensi)
var rider: Node3D         # kurir (condong), titik asal di jok
var head: Node3D          # helm/topi (ikut kepala kurir)
var character: Node3D     # model karakter kurir
var handlebar: Node3D     # setang (berbelok)
var anim: AnimationPlayer
var wheels: Array[Node3D] = []
var _wheel_r := 0.3
var _t := 0.0
var _pitch := 0.0

var _last_speed := 0.0
var _ride := "Ride_Matic"


func _init(p_equipped: Dictionary = {}) -> void:
	if not p_equipped.is_empty():
		apply(p_equipped)


func _ready() -> void:
	_start_pose()


func apply(p_equipped: Dictionary) -> void:
	equipped = p_equipped.duplicate()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	wheels.clear()

	var colors := {}
	for slot: String in equipped:
		var info := Catalog.item(String(equipped[slot]))
		if info.has("color"):
			colors[slot] = Color(String(info["color"]))

	var helmet_id := String(equipped.get("kepala", ""))
	var paint := String(equipped.get("preview_color", GameData.helmet_color(helmet_id)))
	if paint != "":
		colors["kepala"] = Color(paint)

	body = Node3D.new()
	body.name = "Body"
	add_child(body)

	# --- motor
	var motor_info := Catalog.item(String(equipped.get("motor", "")))
	if motor_info.is_empty():
		motor_info = Catalog.item(DEFAULT_MOTOR)
	var motor := _add(String(motor_info["model"]), body, Vector3.ZERO, colors)
	for n in motor.find_children("*", "", true, false):
		var nm := String(n.name)
		if nm.ends_with("_WheelFront") or nm.ends_with("_WheelBack"):
			wheels.append(n as Node3D)
		elif nm.ends_with("_Handlebar"):
			handlebar = n as Node3D
	if not wheels.is_empty():
		_wheel_r = maxf(wheels[0].position.y, 0.1)
	var seat := _local_pos(motor.find_child("*_Seat", true, false) as Node3D, body)

	# --- kurir
	rider = Node3D.new()
	rider.name = "Rider"
	rider.position = seat
	body.add_child(rider)
	var who := String(equipped.get("karakter", ""))
	if who == "":
		who = String(Catalog.item(String(equipped.get("kurir", ""))).get("model", DEFAULT_KURIR))
	var ride := String(motor_info["model"]).get_file().capitalize().replace(" ", "_")   # motor/matic_1 -> Matic_1
	_ride = "Ride_" + ride
	character = _add("pack/kurir_" + who, rider, Vector3.ZERO, colors)
	var players := character.find_children("*", "AnimationPlayer", true, false)
	anim = players[0] if not players.is_empty() else null
	_start_pose()

	# --- helm / topi menempel di kepala
	head = Node3D.new()
	head.name = "Head"
	rider.add_child(head)
	var info: Dictionary = char_info(who).get(ride, {})
	rider.position.y += float(info.get("seat_height", 0.0))
	if info.has("footrest") and not ride.begins_with("Matic"):
		var point: Array = info.footrest
		# Pasak kiri dan kanan menempel pada rangka; titik pose tepat di permukaan atas.
		for sign_x in [-1, 1]:
			var peg := MeshInstance3D.new()
			var pad := BoxMesh.new()
			pad.size = Vector3(0.17, 0.035, 0.06)
			peg.mesh = pad
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color("#353739")
			peg.material_override = rubber
			peg.position = Vector3(sign_x * (float(point[0]) - 0.045), float(point[1]) - pad.size.y / 2, point[2])
			motor.add_child(peg)
	if info.has("helm"):
		var m: Array = info["helm"]
		head.transform = Transform3D(Vector3(m[0], m[1], m[2]), Vector3(m[3], m[4], m[5]),
			Vector3(m[6], m[7], m[8]), Vector3(m[9], m[10], m[11]))

	# --- item
	var grip := _local_pos(motor.find_child("*_Grip", true, false) as Node3D, handlebar) if handlebar else OLD_GRIP
	for slot: String in equipped:
		var item := Catalog.item(String(equipped[slot]))
		var model := String(item.get("model", ""))
		if model == "" or slot in ["motor", "kurir", "tas"]:
			continue   # tas: warna box bawaan motor saja
		match slot:
			"kepala":
				var hat := _add(model, head, Vector3.ZERO, colors)
				if item.has("pasangan"):
					# Konversi ukuran helm meter ke ruang kepala satuan (lebar, tinggi, kedalaman).
					hat.scale = Vector3.ONE / Vector3(0.21, 0.23, 0.24)
					hat.position = Vector3(0, 0.06, 0.04)
			"spion", "kaca", "lampu":
				if handlebar:
					if slot == "spion":
						for m in handlebar.find_children("*_Mirrors", "", true, false):
							(m as Node3D).visible = false   # ganti spion bawaan
					_add(model, handlebar, grip - OLD_GRIP, colors)
			_:
				_add(model, body, Vector3.ZERO, colors)


## Data pose kurir dari karakter.json (posisi & ukuran kepala per jenis motor).
static func char_info(who: String) -> Dictionary:
	if _char_data.is_empty():
		var f := FileAccess.open("res://assets/models/pack/karakter.json", FileAccess.READ)
		if f:
			_char_data = JSON.parse_string(f.get_as_text())
	return _char_data.get(who, {})


func _start_pose() -> void:
	if anim and anim.is_inside_tree() and anim.has_animation(_ride):
		anim.play(_ride)
		anim.pause()
		_pose_steering(0.0)


## Klip Ride menyimpan kiri, lurus, kanan pada jarak waktu yang sama.
func _pose_steering(angle: float) -> void:
	if anim and anim.assigned_animation == _ride:
		anim.seek(anim.current_animation_length * clampf(0.5 + angle / 0.24, 0.0, 1.0), true)


## Jumlah bagian model yang terpasang (untuk uji otomatis).
func model_count() -> int:
	return find_children("*", "MeshInstance3D", true, false).size()


## Posisi node relatif terhadap node leluhurnya (boleh dipanggil sebelum masuk scene tree).
func _local_pos(node: Node3D, ancestor: Node3D) -> Vector3:
	if node == null:
		return Vector3.ZERO
	var xf := Transform3D()
	var n: Node = node
	while n and n != ancestor:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf.origin


func _add(model: String, parent: Node3D, offset: Vector3, colors: Dictionary) -> Node3D:
	var path := "res://assets/models/%s.glb" % model
	if not ResourceLoader.exists(path):
		push_warning("Model tidak ada: " + path)
		var empty := Node3D.new()
		parent.add_child(empty)
		return empty
	var node: Node3D = (load(path) as PackedScene).instantiate()
	node.position = offset
	parent.add_child(node)
	_paint(node, colors)
	add_outline(node)
	return node


## Gerakkan bagian-bagian motor. speed m/s (negatif = mundur), steer -1..1.
func animate(delta: float, speed: float, steer: float, max_speed := 18.0) -> void:
	if body == null:
		return
	_t += delta
	var ratio := clampf(absf(speed) / max_speed, 0.0, 1.0)
	var accel := (speed - _last_speed) / maxf(delta, 0.001)
	_last_speed = speed
	for w in wheels:
		w.rotation.x -= speed / _wheel_r * delta
	if handlebar:
		handlebar.rotation.y = lerpf(handlebar.rotation.y, -steer * 0.12, minf(8.0 * delta, 1.0))
		_pose_steering(handlebar.rotation.y)
	# Suspensi: hidung naik saat gas, turun saat rem, plus getaran jalan.
	_pitch = lerpf(_pitch, clampf(accel * 0.006, -0.08, 0.06), 6.0 * delta)
	body.rotation.x = _pitch
	body.position.y = sin(_t * 17.0) * 0.012 * ratio + absf(sin(_t * 5.3)) * 0.01 * ratio



## Gerakan santai saat diam (menu & garasi): napas pelan.
func idle(delta: float) -> void:
	if body == null:
		return
	_t += delta
	body.rotation.x = sin(_t * 1.8) * 0.006
	if handlebar:
		handlebar.rotation.y = 0.0
		_pose_steering(0.0)
	body.position.y = 0.0


## Pasang garis tepi kartun ke semua mesh di dalam node.
## Bagian wajah (mata) sengaja tanpa garis tepi supaya wajah tetap bersih.
static func add_outline(node: Node) -> void:
	if outline == null:
		outline = ShaderMaterial.new()
		outline.shader = load("res://assets/shaders/garis_tepi.gdshader")
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mi: MeshInstance3D in meshes:
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i)
			if m == null:
				m = mi.mesh.surface_get_material(i)
			if m == null or NO_OUTLINE.has(m.resource_name):
				continue
			var key := m.get_instance_id()
			if not _outlined.has(key):
				var copy := m.duplicate() as Material
				copy.next_pass = outline
				_outlined[key] = copy
			mi.set_surface_override_material(i, _outlined[key])


## Ganti warna permukaan yang materialnya terdaftar di Catalog.PAINT.
func _paint(node: Node, colors: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat == null:
				continue
			var slot: String = Catalog.PAINT.get(mat.resource_name, "")
			if slot == "" or not colors.has(slot):
				continue
			var c: Color = colors[slot]
			var key := "%s:%s" % [mat.resource_name, c.to_html()]
			if not _painted.has(key):
				var m := mat.duplicate() as BaseMaterial3D
				if m == null:
					continue
				m.albedo_color = c
				# Item emas sedikit mengilap.
				if c.is_equal_approx(Color("e8b923")):
					m.metallic = 0.7
					m.roughness = 0.3
				_painted[key] = m
			mi.set_surface_override_material(i, _painted[key])
	for child in node.get_children():
		_paint(child, colors)
