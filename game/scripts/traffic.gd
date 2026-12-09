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

## Batas NPC per pengaturan "traffic": 0 = Sepi, 1 = Normal, 2 = Ramai.
const MAX_VEHICLES := [4, 7, 10]
const MAX_WALKERS := [6, 10, 14]

## Jenis kendaraan (model dari blender/impor_pack.py di assets/models/pack), dipilih acak dari
## "models"; ukuran tabrakan dihitung dari model. Kecepatan dalam m/s.
const VEHICLE_TYPES := [
	{"kind": "mobil", "models": ["mobil_sedan", "mobil_sedan2", "mobil_suv", "mobil_sport", "mobil_sport2"], "speed": 7.5},
	{"kind": "motor", "speed": 8.0},
	{"kind": "mobil", "models": ["mobil_taksi", "mobil_sedan", "mobil_suv"], "speed": 7.0},
	{"kind": "bus", "models": ["bus", "bus_sekolah"], "speed": 5.5},
	{"kind": "motor", "speed": 8.0},
	{"kind": "mobil", "models": ["mobil_sedan2", "mobil_sport", "ambulans"], "speed": 7.5},
]
## Karakter warga (assets/models/pack/warga_<nama>.glb & kurir_<nama>.glb).
const PEOPLE := ["pria_1", "pria_2", "pria_3", "pria_4", "wanita_1", "wanita_2", "wanita_3", "wanita_4"]
const CITIZEN_MOTORS := ["motor_matic", "motor_matic_urban", "motor_matic_maxi", "motor_bebek",
	"motor_bebek_sporty", "motor_bebek_retro", "motor_sport", "motor_sport_fairing"]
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
		var visual := _vehicle_visual(type)
		v.add_child(visual)
		v.rider_visual = visual as RiderVisual
		var box := AABB(Vector3(-0.4, 0, -1.0), Vector3(0.8, 1.6, 2.0))   # motor
		if not visual is RiderVisual:
			box = Traffic.model_aabb(visual)
			for n in visual.find_children("*Wheel*", "Node3D", true, false):
				v.wheels.append(n as Node3D)
		v.length = box.size.z
		_add_shape(v, box.size, box.get_center())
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
	# Warga: karakter beranimasi (Walk/Idle) dengan warna baju acak.
	var paint := {"Q_baju": SHIRT_COLORS[_rng.randi() % SHIRT_COLORS.size()]}
	var person := _instance("pack/warga_" + _pick(PEOPLE), paint)
	RiderVisual.add_outline(person)
	var players := person.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		w.anim = players[0]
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


func _vehicle_visual(type: Dictionary) -> Node3D:
	var color: String = CAR_COLORS[_rng.randi() % CAR_COLORS.size()]
	if String(type["kind"]) != "motor":
		return _instance("pack/" + _pick(type["models"]), {"Q_cat_mobil": color})
	# Motor warga: motor & karakter acak, roda ikut berputar.
	var eq := {
		"motor": _pick(CITIZEN_MOTORS),
		"karakter": _pick(PEOPLE),
		"warna": _pick(["warna_merah", "warna_biru", "warna_hijau", "warna_hitam", "warna_krem", "warna_pink"]),
		"kepala": _pick(["helm_putih", "helm_kuning", "helm_fullface", "helm_retro"]),
		"jaket": _pick(["jaket_merah", "jaket_biru", "jaket_hijau", "jaket_hitam"]),
		"tas": _pick(["tas_oranye", "tas_biru", "tas_termos"]),
	}
	var rv := RiderVisual.new(eq)
	_prepare(rv, {})
	return rv


## Kotak pembungkus semua mesh di dalam node (koordinat lokal node).
static func model_aabb(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var n: Node = mi
		while n and n != node:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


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
