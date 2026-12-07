extends Node3D
class_name Traffic
## Lalu lintas kota: kendaraan warga di lajur KIRI jalan dan pejalan kaki di trotoar.
## NPC berupa AnimatableBody3D: motor pemain menabraknya = tabrakan biasa
## (makanan terguncang), NPC tidak rusak. Jumlah NPC mengikuti pengaturan & level.

const GRID := [-60.0, -30.0, 0.0, 30.0, 60.0]        # garis tengah jalan
const BLOCKS := [-45.0, -15.0, 15.0, 45.0]           # pusat blok bangunan
const LANE := 2.0           # jarak lajur dari garis tengah jalan
const STOP_LINE := 6.0      # titik keluar/masuk perempatan
const SIDEWALK := 10.0      # jarak trotoar dari pusat blok
const VIEW_RANGE := 70.0    # NPC lebih jauh dari ini tidak digambar (hemat HP)
const HIP_Y := 0.62         # pinggul warga chibi (lihat blender/buat_aset.py)
const SHOULDER_Y := 1.15    # bahu warga chibi

## Batas NPC per pengaturan "traffic": 0 = Sepi, 1 = Normal, 2 = Ramai.
const MAX_VEHICLES := [4, 7, 10]
const MAX_WALKERS := [6, 10, 14]

## Jenis kendaraan: model, ukuran tabrakan (x, y, z), kecepatan (m/s).
const VEHICLE_TYPES := [
	{"kind": "mobil", "size": Vector3(1.8, 1.7, 3.7), "speed": 7.0},
	{"kind": "angkot", "size": Vector3(1.8, 2.2, 4.3), "speed": 6.0},
	{"kind": "motor", "size": Vector3(0.8, 1.6, 1.9), "speed": 8.0},
]
const CAR_COLORS := ["e0392b", "2f6fd6", "f4f4f4", "2b2b30", "3aa856", "ffd21f", "8a5a3a", "ff7fb4"]
const SHIRT_COLORS := ["3aa856", "2f6fd6", "e0392b", "ffd21f", "7b4dd6", "f4f4f4", "ff7a1a", "2ec4b6"]

var player: Node3D
var vehicles: Array[NpcVehicle] = []
var walkers: Array[NpcWalker] = []
var _rng := RandomNumberGenerator.new()
var _painted := {}


func setup(p_player: Node3D, level: int, density: int) -> void:
	player = p_player
	_rng.randomize()
	density = clampi(density, 0, 2)
	var amount := clampf(0.6 + 0.04 * level, 0.0, 1.0)
	var n_vehicles := maxi(2, ceili(MAX_VEHICLES[density] * amount))
	var n_walkers := maxi(3, ceili(MAX_WALKERS[density] * amount))
	for i in n_vehicles:
		_spawn_vehicle(VEHICLE_TYPES[i % VEHICLE_TYPES.size()])
	for i in n_walkers:
		_spawn_walker(i % 5 == 4)   # sebagian pedagang dorong gerobak


static func node_pos(n: Vector2i) -> Vector3:
	return Vector3(GRID[n.x], 0.0, GRID[n.y])


static func neighbors(n: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var m: Vector2i = n + d
		if m.x >= 0 and m.x < GRID.size() and m.y >= 0 and m.y < GRID.size():
			out.append(m)
	return out


## Titik di lajur kiri: arah jalan dir, kiri = (dir.z, 0, -dir.x).
static func lane_point(base: Vector3, dir: Vector3, along: float) -> Vector3:
	return base + dir * along + Vector3(dir.z, 0.0, -dir.x) * LANE


## Di dalam kotak perempatan (dekat titik simpang mana pun)?
static func in_intersection(pos: Vector3) -> bool:
	for gx: float in GRID:
		if absf(pos.x - gx) < STOP_LINE:
			for gz: float in GRID:
				if absf(pos.z - gz) < STOP_LINE:
					return true
	return false


## Semua yang harus dihindari NPC (pemain, kendaraan, pejalan kaki).
func obstacles() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if is_instance_valid(player):
		out.append(player)
	out.append_array(vehicles)
	out.append_array(walkers)
	return out


func vehicle_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for v in vehicles:
		out.append(v.global_position)
	return out


func _spawn_vehicle(type: Dictionary) -> void:
	# Cari ruas jalan yang belum ada kendaraannya.
	for attempt in 30:
		var a := Vector2i(_rng.randi() % GRID.size(), _rng.randi() % GRID.size())
		var nb := neighbors(a)
		var b: Vector2i = nb[_rng.randi() % nb.size()]
		var dir := (node_pos(b) - node_pos(a)).normalized()
		var pos := lane_point(node_pos(a), dir, _rng.randf_range(STOP_LINE, 30.0 - STOP_LINE))
		if is_instance_valid(player) and pos.distance_to(player.global_position) < 12.0:
			continue
		var is_free := true
		for v in vehicles:
			if v.global_position.distance_to(pos) < 9.0:
				is_free = false
				break
		if not is_free:
			continue
		var v := NpcVehicle.new()
		v.traffic = self
		v.max_speed = float(type["speed"]) * _rng.randf_range(0.85, 1.1)
		var visual := _vehicle_visual(String(type["kind"]))
		v.add_child(visual)
		v.rider_visual = visual as RiderVisual
		_add_shape(v, type["size"])
		add_child(v)
		v.start(a, b, pos)
		vehicles.append(v)
		return


func _spawn_walker(with_cart: bool) -> void:
	var w := NpcWalker.new()
	w.traffic = self
	w.block = Vector2(BLOCKS[_rng.randi() % 4], BLOCKS[_rng.randi() % 4])
	w.corner = _rng.randi() % 4
	w.direction = 1 if _rng.randf() < 0.5 else -1
	w.speed = _rng.randf_range(1.1, 1.6) * (0.7 if with_cart else 1.0)
	# Warga dirakit dari badan + 2 kaki + 2 lengan supaya bisa melangkah & mengayun tangan.
	var paint := {"Q_baju": SHIRT_COLORS[_rng.randi() % SHIRT_COLORS.size()]}
	var person := Node3D.new()
	person.add_child(_instance("warga_badan", paint))
	for side: float in [-1.0, 1.0]:
		var leg := _instance("warga_kaki", paint)
		leg.position = Vector3(0.1 * side, HIP_Y, 0)
		person.add_child(leg)
		w.legs.append(leg)
		var arm := _instance("warga_lengan", paint)
		arm.position = Vector3(0.26 * side, SHOULDER_Y, 0)
		person.add_child(arm)
		w.arms.append(arm)
	RiderVisual.add_outline(person)
	w.add_child(person)
	w.body_visual = person
	w.carrying = with_cart
	if with_cart:
		var cart := _instance("gerobak", {"Q_baju": SHIRT_COLORS[_rng.randi() % SHIRT_COLORS.size()]})
		cart.position = Vector3(0, 0, -1.25)
		w.add_child(cart)
		_add_shape(w, Vector3(1.2, 1.8, 2.2), Vector3(0, 0.9, -0.8))
		w.can_cross = false   # gerobak tetap di trotoar
	else:
		_add_shape(w, Vector3(0.6, 1.8, 0.6))
	add_child(w)
	w.start(_rng.randf())
	walkers.append(w)


func _vehicle_visual(kind: String) -> Node3D:
	var color: String = CAR_COLORS[_rng.randi() % CAR_COLORS.size()]
	if kind != "motor":
		return _instance(kind, {"Q_cat_mobil": color})
	# Motor warga: dirakit dari item katalog acak (tanpa tas antar), roda ikut berputar.
	var eq := {
		"motor": "motor_bebek" if _rng.randf() < 0.5 else "motor_matic",
		"warna": _pick(["warna_merah", "warna_biru", "warna_hijau", "warna_hitam", "warna_krem", "warna_pink"]),
		"kepala": _pick(["helm_putih", "helm_kuning", "helm_fullface", "helm_retro"]),
		"jaket": _pick(["jaket_merah", "jaket_biru", "jaket_hijau", "jaket_hitam"]),
		"spion": _pick(["spion_bulat", "spion_kotak"]),
	}
	var rv := RiderVisual.new(eq)
	_prepare(rv, {})
	return rv


func _pick(list: Array) -> String:
	return list[_rng.randi() % list.size()]


## Muat model .glb, warnai material tertentu, matikan bayangan & batasi jarak gambar.
func _instance(model: String, paint: Dictionary) -> Node3D:
	var node: Node3D = (load("res://assets/models/%s.glb" % model) as PackedScene).instantiate()
	_prepare(node, paint)
	return node


func _prepare(node: Node, paint: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = VIEW_RANGE
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat and paint.has(mat.resource_name):
				var key := "%s:%s" % [mat.resource_name, paint[mat.resource_name]]
				if not _painted.has(key):
					var m := mat.duplicate() as BaseMaterial3D
					m.albedo_color = Color(String(paint[mat.resource_name]))
					_painted[key] = m
				mi.set_surface_override_material(i, _painted[key])
	for c in node.get_children():
		_prepare(c, paint)


func _add_shape(body: CollisionObject3D, size: Vector3, offset := Vector3.ZERO) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = offset if offset != Vector3.ZERO else Vector3(0, size.y / 2.0, 0)
	body.add_child(cs)
