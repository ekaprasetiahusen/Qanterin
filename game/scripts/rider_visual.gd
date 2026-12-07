extends Node3D
class_name RiderVisual
## Merakit motor + kurir dari item yang dipakai (lihat Catalog), lalu menganimasikannya:
## roda berputar, suspensi mengayun, kurir condong saat ngebut/ngerem, kepala menoleh saat belok.
## Dipakai di dalam game, di menu utama, di pratinjau Garasi Gaya, dan untuk motor warga.

## Titik-titik penting (koordinat Godot, motor menghadap -Z).
const WHEEL_Z := 0.65
const SEAT := Vector3(0, 0.95, 0.3)       # poros badan kurir (jok)
const NECK := Vector3(0, 1.62, 0.17)      # poros kepala kurir (leher)
const RIDER_MODELS := ["kurir"]           # badan kurir (tanpa kepala)

var equipped := {}

## Material yang sudah dicat disimpan & dipakai ulang (hemat memori).
static var _painted := {}
## Garis tepi kartun, dipakai bersama semua karakter.
static var outline: ShaderMaterial
static var _outlined := {}
const NO_OUTLINE := ["Q_mata", "Q_alis", "Q_mulut", "Q_putih", "Q_pipi"]

var body: Node3D          # motor + aksesoris + kurir (ikut suspensi)
var rider: Node3D         # badan kurir (condong)
var head: Node3D          # kepala + helm/topi (menoleh)
var wheels: Array[Node3D] = []
var _wheel_r := 0.3
var _t := 0.0
var _pitch := 0.0
var _lean_fwd := 0.0
var _last_speed := 0.0


func _init(p_equipped: Dictionary = {}) -> void:
	if not p_equipped.is_empty():
		apply(p_equipped)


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

	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	rider = Node3D.new()
	rider.name = "Rider"
	rider.position = SEAT
	body.add_child(rider)
	head = Node3D.new()
	head.name = "Head"
	head.position = NECK - SEAT
	rider.add_child(head)

	for model in RIDER_MODELS:
		_add(model, rider, -SEAT, colors)
	_add("kurir_kepala", head, -NECK, colors)

	var motor_info := Catalog.item(String(equipped.get("motor", "")))
	_wheel_r = float(motor_info.get("wheel_r", 0.3))
	for z in [-WHEEL_Z, WHEEL_Z]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, _wheel_r, z)
		add_child(pivot)
		_add(String(motor_info.get("wheel", "roda_standar")), pivot, Vector3.ZERO, colors)
		wheels.append(pivot)

	for slot: String in equipped:
		var info := Catalog.item(String(equipped[slot]))
		var model := String(info.get("model", ""))
		if model == "":
			continue
		if slot == "kepala":
			_add(model, head, -NECK, colors)
		else:
			_add(model, body, Vector3.ZERO, colors)


## Jumlah bagian model yang terpasang (untuk uji otomatis).
func model_count() -> int:
	return find_children("*", "MeshInstance3D", true, false).size()


func _add(model: String, parent: Node3D, offset: Vector3, colors: Dictionary) -> void:
	var path := "res://assets/models/%s.glb" % model
	if not ResourceLoader.exists(path):
		push_warning("Model tidak ada: " + path)
		return
	var node: Node3D = (load(path) as PackedScene).instantiate()
	node.position = offset
	parent.add_child(node)
	_paint(node, colors)
	add_outline(node)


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
	# Suspensi: hidung naik saat gas, turun saat rem, plus getaran jalan.
	_pitch = lerpf(_pitch, clampf(accel * 0.006, -0.08, 0.06), 6.0 * delta)
	body.rotation.x = _pitch
	body.position.y = sin(_t * 17.0) * 0.012 * ratio + absf(sin(_t * 5.3)) * 0.01 * ratio
	# Kurir condong ke depan saat ngebut, ke belakang saat rem mendadak.
	_lean_fwd = lerpf(_lean_fwd, -0.1 * ratio - clampf(accel * 0.004, -0.08, 0.08), 5.0 * delta)
	rider.rotation.x = _lean_fwd
	# Kepala menoleh ke arah belokan.
	head.rotation.y = lerpf(head.rotation.y, -steer * 0.45, 6.0 * delta)


## Gerakan santai saat diam (menu & garasi): kepala melihat-lihat, napas.
func idle(delta: float) -> void:
	if body == null:
		return
	_t += delta
	head.rotation.y = sin(_t * 0.7) * 0.35
	rider.rotation.x = sin(_t * 1.8) * 0.015
	body.position.y = 0.0


## Pasang garis tepi kartun ke semua mesh di dalam node.
## Bagian wajah (mata, alis, mulut) sengaja tanpa garis tepi supaya wajah tetap mulus.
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
