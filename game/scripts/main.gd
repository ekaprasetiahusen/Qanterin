extends Node3D
## Qanterin - permainan utama.
## Kota 4x4 blok berisi 4 warung, 8 rumah, rumah sakit, bank, dan rumah warga lain.
## Bangunan dari blender/impor_pack.py (assets/models/pack). Apartemen menyusul bersama kota baru.
## Pesanan muncul acak; pemain jemput di warung lalu antar ke rumah sebelum waktu habis.
## Uang, level, rating, dan upgrade disimpan lewat autoload GameData.

const BLOCK := 30.0            # jarak antar jalan
const ROAD_WIDTH := 8.0
const ZONE_OFFSET := 9.0       # jarak zona jemput/antar dari pusat blok

const WARUNG_NAMES := ["Warung Bu Sari", "Bakso Mang Ujang", "Sate Pak Kumis", "Kopi Senja"]
const RUMAH_NAMES := ["Rumah Pak Budi", "Rumah Bu Ani", "Kos Melati", "Rumah Om Joni",
	"Rumah Kak Rina", "Rumah Mbah Darmi", "Rumah Dek Tono", "Rumah Ci Mei"]

## Peta blok: W = warung, R = rumah, F = gedung pengisi (urut FILLERS). Baris = z, kolom = x.
const CITY_LAYOUT := [
	"RRFR",   # z = -45
	"FWRW",   # z = -15
	"RRWF",   # z =  15
	"WFRR",   # z =  45
]
const BLOCK_COORDS := [-45, -15, 15, 45]
const HOUSES := ["rumah_1", "rumah_2", "rumah_3", "rumah_4", "rumah_5"]
const FILLERS := ["rumah_sakit", "bank", "rumah_ganda", "rumah_ganda"]

const COLOR_PICKUP := Color(1.0, 0.55, 0.15)
const COLOR_DROPOFF := Color(0.35, 0.65, 1.0)

var motor: Motor
var camera: Camera3D
var arrow: Node3D
var hud: Hud
var traffic: Traffic

var warungs: Array[Place] = []
var rumahs: Array[Place] = []
var orders: Array[Order] = []
var current_place: Place

var _next_order_id := 1
var _spawn_timer := 0.8
var _play_time := 0.0
var _materials := {}
var _rng := RandomNumberGenerator.new()
var _zone_to_place := {}
var _shake := 0.0          # guncangan kamera setelah tabrakan
var _cam_roll := 0.0
var _props := {}           # nama model -> daftar Transform3D (digambar dengan MultiMesh)
var _house_mats := {}      # varian warna atap rumah


func _ready() -> void:
	_rng.seed = 2026
	_build_environment()
	_build_city()
	_build_props()
	_rng.randomize() # kota selalu sama, pesanan selalu acak

	motor = Motor.new()
	motor.position = Vector3(0, 0.2, 0)
	add_child(motor)
	motor.crashed.connect(_on_crashed)

	traffic = Traffic.new()
	add_child(traffic)
	traffic.setup(motor, GameData.level, int(GameData.settings["traffic"]))

	camera = Camera3D.new()
	camera.fov = 70.0
	add_child(camera)
	_update_camera(1.0)

	arrow = _build_arrow()

	hud = Hud.new()
	add_child(hud)
	hud.setup(motor, self)
	hud.action_pressed.connect(_on_action)
	hud.menu_requested.connect(_go_to_menu)
	Sound.play_music()
	hud.show_toast("Selamat datang di Qanterin!\nPesanan pertama segera masuk...")


func _process(delta: float) -> void:
	_update_camera(delta)
	_tick_orders(delta)
	_play_time += delta
	GameData.add_travel(absf(motor.speed) * delta, delta)
	if _play_time >= 10.0:
		_play_time -= 10.0
		GameData.quest_event("play", 10)
	_update_targets()
	_refresh_action()
	motor.fx.carrying = _carried_count() > 0
	hud.update_orders(orders)
	hud.set_bag(_carried_count(), GameData.bag_capacity())
	Sound.set_engine(not get_tree().paused, absf(motor.speed) / motor.max_speed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and hud.controls.action_enabled:
		_on_action()
	elif event.is_action_pressed("ui_cancel"):
		hud.back_pressed()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			hud.back_pressed()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			# HP dikunci / pindah aplikasi: jeda game dan simpan.
			if hud and not get_tree().paused and OS.has_feature("mobile"):
				hud.open_pause()
			GameData.save_game()


func _go_to_menu() -> void:
	get_tree().paused = false
	Sound.set_engine(false)
	GameData.save_game()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


# ---------------------------------------------------------------- pesanan

## Jumlah pesanan aktif maksimal: kapasitas tas + 1 (tas lebih besar = pesanan lebih banyak),
## minimal ikut level (naik tiap 3 level), paling banyak 5.
const MAX_ORDERS := 5

func max_active_orders() -> int:
	var by_level := 1 + (GameData.level - 1) / 3
	return clampi(maxi(by_level, GameData.bag_capacity() + 1), 1, MAX_ORDERS)


func _tick_orders(delta: float) -> void:
	if orders.size() < max_active_orders():
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			spawn_order()
			# Tas masih longgar: pesanan berikutnya datang lebih cepat.
			var room := orders.size() < GameData.bag_capacity()
			_spawn_timer = _rng.randf_range(1.5, 3.0) if room else _rng.randf_range(3.0, 7.0)

	for o in orders.duplicate():
		o.time_left -= delta
		if o.time_left <= 0.0:
			orders.erase(o)
			GameData.record_failure(o.dropoff.title)
			Sound.play("gagal")
			hud.show_toast("Waduh! Pesanan ke %s batal.\nWaktunya habis." % o.dropoff.title)


func spawn_order(pickup: Place = null, dropoff: Place = null) -> Order:
	var o := Order.new()
	o.id = _next_order_id
	_next_order_id += 1
	o.pickup = pickup if pickup else warungs[_rng.randi() % warungs.size()]
	o.dropoff = dropoff if dropoff else rumahs[_rng.randi() % rumahs.size()]
	# Jarak jalan kira-kira 1,3x jarak lurus (kota kotak-kotak).
	var dist := (motor.global_position.distance_to(o.pickup.pos()) + o.pickup.pos().distance_to(o.dropoff.pos())) * 1.3
	var tight := maxf(0.55, 1.0 - 0.05 * (GameData.level - 1))
	o.time_limit = 20.0 + dist / 9.0 * tight
	o.time_left = o.time_limit
	o.pay = roundi((7000.0 + dist * 70.0) / 500.0) * 500
	orders.append(o)
	Sound.play("ding")
	hud.show_toast("Ding! Pesanan baru dari %s." % o.pickup.title)
	return o


func _carried_count() -> int:
	var n := 0
	for o in orders:
		if o.picked:
			n += 1
	return n


func _pickable_at(place: Place) -> Array[Order]:
	var result: Array[Order] = []
	var space := GameData.bag_capacity() - _carried_count()
	for o in orders:
		if result.size() >= space:
			break
		if not o.picked and o.pickup == place:
			result.append(o)
	return result


func _deliverable_at(place: Place) -> Array[Order]:
	var result: Array[Order] = []
	for o in orders:
		if o.picked and o.dropoff == place:
			result.append(o)
	return result


func _on_action() -> void:
	if current_place == null:
		return
	var delivered := _deliverable_at(current_place)
	if not delivered.is_empty():
		_deliver(delivered)
		return
	var picked := _pickable_at(current_place)
	if not picked.is_empty():
		for o in picked:
			o.picked = true
			o.condition = 1.0
			GameData.quest_event("pickup_at", 1, current_place.title)
			GameData.record_pickup(current_place.title)
		var first := picked[0]
		Sound.play("ambil")
		hud.show_toast("Pesanan aman di tas!\nGas ke %s!" % first.dropoff.title)


func _deliver(list: Array[Order]) -> void:
	var total := 0
	var best_stars := 0
	var leveled := false
	var multi := _carried_count() >= 2
	var rating_before := GameData.rating()
	var had_reviews := GameData.review_count() > 0
	var last_customer := ""
	for o in list:
		var stars := o.stars()
		var earned := o.pay + o.tip()
		total += earned
		best_stars = maxi(best_stars, stars)
		orders.erase(o)
		leveled = GameData.add_delivery(stars, earned, o.dropoff.title, o.time_limit - o.time_left) or leveled
		last_customer = o.dropoff.title
		GameData.quest_event("deliver")
		GameData.quest_event("clean")
		GameData.quest_event("no_late")
		GameData.quest_event("earn", earned)
		if stars == 5:
			GameData.quest_event("five_star")
		if multi:
			GameData.quest_event("multi")
	var cheer: String = ["Sampai juga...", "Sampai juga...", "Lumayan, Kurir!", "Mantap!", "SEMPURNA!"][best_stars - 1]
	var msg := "%s  %d/5 bintang dari %s\n+Rp %s   %s" % [cheer, best_stars, last_customer, Hud.rupiah(total), _rating_change(rating_before, had_reviews)]
	Sound.play("naik_level" if leveled else "sukses")
	if leveled:
		msg += "\nNAIK LEVEL %d! Pesanan makin seru!" % GameData.level
	hud.show_toast(msg, 3.0)
	hud.show_stars(best_stars)


## "Rating 4,4 (naik 0,1)" untuk notifikasi setelah antar.
func _rating_change(before: float, had_reviews: bool) -> String:
	var now := GameData.rating()
	var text := "Rating " + Reviews.fmt(now)
	var diff := snappedf(now, 0.1) - snappedf(before, 0.1)
	if had_reviews and absf(diff) >= 0.05:
		text += " (%s %s)" % ["naik" if diff > 0 else "turun", Reviews.fmt(absf(diff))]
	return text


func _on_crashed(strength: float) -> void:
	Sound.play("tabrak", randf_range(0.9, 1.1))
	_shake = clampf(0.35 + strength, 0.0, 1.0)
	GameData.quest_reset("clean")
	GameData.record_crash()
	if GameData.settings["vibrate"]:
		Input.vibrate_handheld(roundi(40 + strength * 120))
	var any := false
	for o in orders:
		if o.picked:
			o.condition = clampf(o.condition - strength * 0.25, 0.0, 1.0)
			any = true
	if any:
		hud.show_toast("Aduh! Makanannya terguncang!" if strength > 0.5 else "Hati-hati, Kurir!", 1.5)


func _refresh_action() -> void:
	if current_place == null:
		hud.set_action(false, "")
	elif not _deliverable_at(current_place).is_empty():
		hud.set_action(true, "ANTAR")
	elif not _pickable_at(current_place).is_empty():
		hud.set_action(true, "AMBIL")
	else:
		hud.set_action(false, "")


## Tempat yang sedang dituju: warung yang punya pesanan (kalau tas masih muat)
## dan rumah tujuan pesanan yang sedang dibawa.
func active_targets() -> Array[Place]:
	var result: Array[Place] = []
	var has_space := _carried_count() < GameData.bag_capacity()
	for o in orders:
		var p: Place = null
		if o.picked:
			p = o.dropoff
		elif has_space:
			p = o.pickup
		if p and not result.has(p):
			result.append(p)
	return result


## Kendaraan warga untuk minimap (titik abu-abu).
func minimap_traffic() -> Array[Vector3]:
	return traffic.vehicle_positions() if traffic else ([] as Array[Vector3])


func minimap_targets() -> Array:
	var list := []
	for p in active_targets():
		list.append({"pos": p.pos(), "color": COLOR_PICKUP if p.is_warung else COLOR_DROPOFF})
	return list


func _update_targets() -> void:
	var targets := active_targets()
	for p in warungs + rumahs:
		p.set_active(targets.has(p))
	# Panah menunjuk tujuan terdekat.
	var nearest: Place = null
	var best := INF
	for p in targets:
		var d := motor.global_position.distance_to(p.pos())
		if d < best:
			best = d
			nearest = p
	arrow.visible = nearest != null
	if nearest:
		arrow.global_position = motor.global_position + Vector3.UP * 3.0
		var flat := Vector3(nearest.pos().x, arrow.global_position.y, nearest.pos().z)
		if arrow.global_position.distance_to(flat) > 0.5:
			arrow.look_at(flat)
		var mat: StandardMaterial3D = (arrow.get_child(0) as MeshInstance3D).material_override
		mat.albedo_color = COLOR_PICKUP if nearest.is_warung else COLOR_DROPOFF


func _on_zone_entered(body: Node3D, zone: Area3D) -> void:
	if body == motor:
		current_place = _zone_to_place[zone]


func _on_zone_exited(body: Node3D, zone: Area3D) -> void:
	if body == motor and current_place == _zone_to_place[zone]:
		current_place = null


func _update_camera(delta: float) -> void:
	if motor == null:
		return
	var ratio := clampf(absf(motor.speed) / motor.max_speed, 0.0, 1.0)
	var back := motor.global_transform.basis.z
	# Makin ngebut: kamera sedikit menjauh & merendah, sudut pandang melebar.
	var desired := motor.global_position + back * (7.5 + 1.2 * ratio) + Vector3.UP * (4.5 - 0.5 * ratio)
	camera.global_position = camera.global_position.lerp(desired, 1.0 - exp(-5.0 * delta))
	camera.look_at(motor.global_position + Vector3.UP * 1.2)
	camera.fov = lerpf(camera.fov, 70.0 + 14.0 * ratio, 1.0 - exp(-3.0 * delta))
	# Miring sedikit mengikuti belokan.
	_cam_roll = lerpf(_cam_roll, -motor.steer_now * 0.05 * ratio, 1.0 - exp(-4.0 * delta))
	camera.rotate_object_local(Vector3.BACK, _cam_roll)
	# Guncangan setelah tabrakan, mereda sendiri.
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 2.5, 0.0)
		camera.h_offset = randf_range(-1.0, 1.0) * _shake * 0.3
		camera.v_offset = randf_range(-1.0, 1.0) * _shake * 0.3
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
	if hud:
		hud.set_speed(ratio)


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
	# Warna lebih hangat & hidup + kabut tipis di kejauhan (menyamarkan ujung kota).
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.86, 0.9, 0.98)
	env.fog_density = 0.007
	env.fog_sky_affect = 0.25
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


func _build_city() -> void:
	var half := BLOCK * 2.0 + ROAD_WIDTH / 2.0  # 64
	_box(Vector3(0, -0.5, 0), Vector3(140, 1, 140), Color(0.45, 0.7, 0.35))
	_build_roads(half)
	_build_trees()
	var edge := 68.0
	_box(Vector3(0, 1.5, -edge), Vector3(140, 3, 2), Color(0.6, 0.6, 0.6))
	_box(Vector3(0, 1.5, edge), Vector3(140, 3, 2), Color(0.6, 0.6, 0.6))
	_box(Vector3(-edge, 1.5, 0), Vector3(2, 3, 140), Color(0.6, 0.6, 0.6))
	_box(Vector3(edge, 1.5, 0), Vector3(2, 3, 140), Color(0.6, 0.6, 0.6))

	var wi := 0
	var ri := 0
	var fi := 0
	for row in CITY_LAYOUT.size():
		for col in BLOCK_COORDS.size():
			var block := Vector2(BLOCK_COORDS[col], BLOCK_COORDS[row])
			# Blok di utara menghadap selatan (+Z), blok di selatan menghadap utara (-Z).
			var faces_south: bool = block.y < 0
			match CITY_LAYOUT[row][col]:
				"W":
					warungs.append(_build_place(block, true, WARUNG_NAMES[wi], faces_south))
					wi += 1
				"R":
					rumahs.append(_build_place(block, false, RUMAH_NAMES[ri], faces_south))
					ri += 1
				_:
					_build_filler(block, FILLERS[fi % FILLERS.size()], faces_south)
					fi += 1
	_build_traffic_props()


## Jalan dari ubin jalan.glb (8x8 m). Pakai MultiMesh: ratusan ubin, sedikit draw call.
func _build_roads(half: float) -> void:
	var tile := _mesh_from("res://assets/models/jalan.glb")
	var per_line := int(half * 2.0 / ROAD_WIDTH)  # 16 ubin per jalan
	var transforms: Array[Transform3D] = []
	for i in range(-2, 3):
		var c := i * BLOCK
		for k in per_line:
			var t := -half + ROAD_WIDTH / 2.0 + k * ROAD_WIDTH
			transforms.append(Transform3D(Basis(), Vector3(c, 0.0, t)))
			transforms.append(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(t, 0.004, c)))
	_multimesh(tile, transforms, false)


## Pohon di sudut-sudut blok, dengan tabrakan batang.
func _build_trees() -> void:
	var tree := _mesh_from("res://assets/models/pohon.glb")
	var transforms: Array[Transform3D] = []
	for bx in BLOCK_COORDS:
		for bz in BLOCK_COORDS:
			for corner in [Vector2(-11, -11), Vector2(11, -11), Vector2(-11, 11), Vector2(11, 11)]:
				var pos := Vector3(bx + corner.x, 0, bz + corner.y)
				var s := _rng.randf_range(0.8, 1.25)
				var rot := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s))
				transforms.append(Transform3D(rot, pos))
				_collider(pos + Vector3(0, 1.5, 0), Vector3(0.7, 3, 0.7))
	_multimesh(tree, transforms, true)


func _multimesh(mesh: Mesh, transforms: Array[Transform3D], shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for idx in transforms.size():
		mm.set_instance_transform(idx, transforms[idx])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


## Warung atau rumah + zona jemput/antar di sisi jalan yang dihadapinya.
func _build_place(block: Vector2, is_warung: bool, title: String, faces_south: bool) -> Place:
	var center := Vector3(block.x, 0, block.y)
	var inst := _building("toko" if is_warung else _pick(HOUSES), center, PI if faces_south else 0.0)
	var top := Traffic.model_aabb(inst).end.y
	_decorate_place(inst.transform, is_warung)

	var place := Place.new()
	place.title = title
	place.is_warung = is_warung

	place.label = Label3D.new()
	place.label.text = title
	place.label.font_size = 80
	place.label.outline_size = 20
	place.label.pixel_size = 0.012
	place.label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	place.label.position = center + Vector3(0, top + 1.5, 0)
	add_child(place.label)

	var zone := Area3D.new()
	zone.position = center + Vector3(0, 0, ZONE_OFFSET if faces_south else -ZONE_OFFSET)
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
	place.zone = zone
	_zone_to_place[zone] = place

	var color := COLOR_PICKUP if is_warung else COLOR_DROPOFF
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
	place.disc = mi
	place.set_active(false)
	return place


## Bangunan dari paket (depan menghadap -Z) + tabrakan seukuran modelnya. Rumah diberi warna atap acak.
func _building(model: String, pos: Vector3, rot_y: float) -> Node3D:
	var inst: Node3D = (load("res://assets/models/pack/%s.glb" % model) as PackedScene).instantiate()
	inst.position = pos
	inst.rotation.y = rot_y  # model menghadap -Z (utara); PI = menghadap selatan
	add_child(inst)
	if model.begins_with("rumah_") and model != "rumah_sakit":
		var variant := _rng.randi() % 4 + 1
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, _house_mat(mi.mesh.surface_get_material(i), variant))
	var box := Traffic.model_aabb(inst)
	var xf := inst.transform
	_collider(xf * box.get_center(), (xf.basis * box.size).abs())
	return inst


func _house_mat(base: Material, variant: int) -> Material:
	var key := "%d:%d" % [base.get_instance_id(), variant]
	if not _house_mats.has(key):
		var m := base.duplicate() as BaseMaterial3D
		var tex := "res://assets/textures/pack/housetexture%d.png" % variant
		if m and ResourceLoader.exists(tex):
			m.albedo_texture = load(tex)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_house_mats[key] = m if m else base
	return _house_mats[key]


## Blok pengisi: rumah sakit, bank, atau dua rumah warga berdampingan.
func _build_filler(block: Vector2, kind: String, faces_south: bool) -> void:
	var center := Vector3(block.x, 0, block.y)
	var rot := PI if faces_south else 0.0
	var front := Vector3(0, 0, 1.0 if faces_south else -1.0)
	if kind == "rumah_ganda":
		for side: float in [-1.0, 1.0]:
			_building(_pick(["rumah_1", "rumah_2", "rumah_3"]), center + Vector3(4.3 * side, 0, 0), rot)
		return
	_building(kind, center, rot)
	# Kerucut lalu lintas di depan gedung besar.
	for k in 3:
		_add_prop("pack/kerucut", Transform3D(Basis(), center + front * 9.6 + Vector3(-2.0 + k * 2.0, 0, 0)))


## Lampu lalu lintas di tiap perempatan dalam kota (satu per arah datang, di sisi kiri jalan)
## dan rambu di beberapa sudut.
func _build_traffic_props() -> void:
	for gx in range(1, Traffic.GRID.size() - 1):
		for gz in range(1, Traffic.GRID.size() - 1):
			var g := Traffic.node_pos(Vector2i(gx, gz))
			for d: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
				var left := Vector3(d.z, 0, -d.x)
				var pos := g - d * 6.0 + left * 4.6
				_add_prop("pack/lampu_lalin", Transform3D(Basis.looking_at(-d, Vector3.UP), pos))
				_collider(pos + Vector3(0, 1.5, 0), Vector3(0.3, 3.0, 0.3))
			var sign_pos := g + Vector3(-7.0, 0, 4.6)
			_add_prop("pack/rambu_1", Transform3D(Basis.looking_at(Vector3.FORWARD, Vector3.UP), sign_pos))
			_collider(sign_pos + Vector3(0, 1.2, 0), Vector3(0.2, 2.4, 0.2))


func _pick(list: Array) -> String:
	return list[_rng.randi() % list.size()]


## Hiasan di sekitar warung/rumah (koordinat lokal bangunan, depan = -Z).
func _decorate_place(xf: Transform3D, is_warung: bool) -> void:
	if is_warung:
		_add_prop("papan_menu", xf * Transform3D(Basis(Vector3.UP, 0.25), Vector3(-3.6, 0, -5.9)))
		_add_prop("pot_tanaman", xf * Transform3D(Basis(), Vector3(4.4, 0, -5.4)))
		return
	for side: float in [-1.0, 1.0]:
		_add_prop("pot_tanaman", xf * Transform3D(Basis(), Vector3(2.0 * side, 0, -6.3)))
		# Pagar di sisi kiri/kanan halaman (ruas 2 m diputar searah Z).
		for k in 6:
			_add_prop("pagar", xf * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(8.4 * side, 0, -4.0 + k * 2.0)))
		var side_pos := xf * Vector3(8.4 * side, 0.5, 1.0)
		_collider(side_pos, (xf.basis * Vector3(0.2, 1.0, 12.0)).abs())
	for k in 8:
		_add_prop("pagar", xf * Transform3D(Basis(), Vector3(-7.0 + k * 2.0, 0, 7.4)))
	_collider(xf * Vector3(0, 0.5, 7.4), (xf.basis * Vector3(16.0, 1.0, 0.2)).abs())


## Lampu jalan di sepanjang trotoar, lengan lampu menjorok ke jalan.
func _build_street_lamps() -> void:
	for i in range(-2, 3):
		var c := i * BLOCK
		for mid in BLOCK_COORDS:
			for side: float in [-1.0, 1.0]:
				var along: float = float(mid) + 7.5 * side
				var off: float = 4.4 * side
				# Jalan arah utara-selatan (x tetap): lampu di x = c ± 4,4.
				var rot_ns := PI if side > 0 else 0.0
				_add_prop("tiang_lampu", Transform3D(Basis(Vector3.UP, rot_ns), Vector3(c + off, 0, along)))
				_collider(Vector3(c + off, 2.0, along), Vector3(0.3, 4.0, 0.3))
				# Jalan arah barat-timur (z tetap): lampu di z = c ± 4,4.
				var rot_ew := PI / 2.0 if side > 0 else -PI / 2.0
				_add_prop("tiang_lampu", Transform3D(Basis(Vector3.UP, rot_ew), Vector3(along, 0, c + off)))
				_collider(Vector3(along, 2.0, c + off), Vector3(0.3, 4.0, 0.3))


func _add_prop(model: String, xf: Transform3D) -> void:
	if not _props.has(model):
		var fresh: Array[Transform3D] = []
		_props[model] = fresh
	(_props[model] as Array[Transform3D]).append(xf)


## Semua hiasan kota digambar sekaligus per jenis (sedikit draw call, ramah HP).
func _build_props() -> void:
	_build_street_lamps()
	for model: String in _props:
		var list: Array[Transform3D] = _props[model]
		_multimesh(_mesh_from("res://assets/models/%s.glb" % model), list, model in ["tiang_lampu", "pack/lampu_lalin"])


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
	mat.albedo_color = COLOR_PICKUP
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
