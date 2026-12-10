extends Node
## Uji otomatis sistem inti. Jalankan dari folder game:
##   godot --path . res://tests/autotest.tscn
## PERHATIAN: tes ini mereset progres save di PC ini (tidak mempengaruhi HP).
## Screenshot disimpan di user:// (lihat log).

var main: Node3D
var frame := 0
var fails := 0
var order: Order
var game_data: Node
var menu: Control
var npc_start := {}
var crashes_before := 0
var paused_order: Order
var paused_time: float
var paused_pos: Vector3
var paused_vehicle: Vector3


func _ready() -> void:
	game_data = GameData
	game_data.reset_progress()
	game_data.star_counts.assign([0, 0, 0, 0, 4, 8])
	game_data.save_game()
	game_data.load_game()
	main = load("res://scenes/main.tscn").instantiate()
	process_mode = Node.PROCESS_MODE_ALWAYS   # tes tetap jalan saat game dijeda
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	_check(main.hud._rating_row.visible and main.hud._rating_label.text == "4,7", "HUD awal save 12 ulasan menampilkan 4,7")
	game_data.reset_progress()
	_check(not main.hud._rating_row.visible, "indikator tersembunyi sebelum ulasan pertama")


func _check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var img := get_viewport().get_texture().get_image()
	var path := OS.get_user_data_dir().path_join(name + ".png")
	img.save_png(path)
	print("SHOT ", path)


func _process(_delta: float) -> void:
	frame += 1
	if frame > 900:
		print("AUTOTEST TIMEOUT")
		get_tree().quit(99)
		return
	var motor: Motor = main.motor if is_instance_valid(main) else null
	match frame:
		5:
			_check(main.warungs.size() == 4 and main.rumahs.size() == 8, "kota punya 4 warung & 8 rumah")
			_check(main.traffic.vehicles.size() >= 2 and main.traffic.walkers.size() >= 3, "kendaraan (%d) & pejalan kaki (%d) muncul" % [main.traffic.vehicles.size(), main.traffic.walkers.size()])
			for n in main.traffic.vehicles + main.traffic.walkers:
				npc_start[n] = n.global_position
			motor.gas_pressed = true
			main._spawn_timer = 0.0  # percepat pesanan pertama (frame tes bisa sangat cepat)
		60:
			motor.gas_pressed = false
			_check(motor.speed > 3.0, "motor bisa jalan (speed %.1f)" % motor.speed)
			_check(main.orders.size() >= 1, "pesanan acak muncul otomatis")
			var moved_v := 0
			for v in main.traffic.vehicles:
				if v.global_position.distance_to(npc_start[v]) > 0.5:
					moved_v += 1
			var moved_w := 0
			for w in main.traffic.walkers:
				if w.global_position.distance_to(npc_start[w]) > 0.3:
					moved_w += 1
			_check(moved_v > 0, "kendaraan warga bergerak (%d)" % moved_v)
			_check(moved_w > 0, "pejalan kaki bergerak (%d)" % moved_w)
			_check(game_data.stats["distance"] > 0.1, "jarak tempuh tercatat (%.1f m)" % game_data.stats["distance"])
			# Bikin hidup: animasi, kamera, partikel, suasana kota.
			var rv: RiderVisual = motor._body_visual
			_check(rv.wheels.size() == 2 and absf(rv.wheels[0].rotation.x) > 0.01, "roda motor berputar")
			var anchor := rv.rider.transform
			for speed in [16.0, 3.0, 0.0]:
				rv.animate(0.016, speed, 0.8)
				_check(rv.rider.transform.is_equal_approx(anchor), "posisi kurir terhadap pijakan tetap saat menikung dan mengerem")
			var swinging := 0
			for w in main.traffic.walkers:
				if w.anim and w.anim.is_playing() and w.anim.current_animation == "Walk":
					swinging += 1
			_check(swinging > 0, "warga berjalan dengan animasi (%d)" % swinging)
			var spinning := 0
			for v in main.traffic.vehicles:
				if not v.wheels.is_empty() and absf(v.wheels[0].rotation.x) > 0.01:
					spinning += 1
			_check(spinning > 0, "roda mobil warga berputar (%d)" % spinning)
			_check(main.camera.fov > 70.5, "sudut kamera melebar saat ngebut (%.1f)" % main.camera.fov)
			_check(motor.fx.exhaust.emitting, "asap knalpot keluar")
			var env: Environment = (main.find_children("*", "WorldEnvironment", false, false)[0] as WorldEnvironment).environment
			_check(env.fog_enabled and env.tonemap_mode == Environment.TONE_MAPPER_FILMIC, "kabut & warna hangat aktif")
			_check(main._props.has("tiang_lampu") and main._props.has("pagar") and main._props.has("papan_menu") and main._props.has("pot_tanaman"), "lampu jalan, pagar, papan menu, pot tanaman ada")
			main.orders.clear()
			order = main.spawn_order(main.warungs[0], main.rumahs[0])
		65:
			_shot("01_jalan")
			motor.global_position = order.pickup.pos() + Vector3(0, 0.3, 0)
			motor.speed = 0.0
		80:
			_check(main.current_place == order.pickup, "masuk zona warung")
			_check(main.hud.controls.action_text == "AMBIL", "tombol AMBIL muncul")
			_shot("ambil")
			var controls: TouchControls = main.hud.controls
			var calls := [0]
			controls.action_pressed.connect(func(): calls[0] += 1)
			_touch(controls, 3, controls.action_rect().get_center(), true)
			_touch(controls, 3, controls.action_rect().get_center(), true)
			_touch(controls, 3, controls.action_rect().get_center(), false)
			_check(calls[0] == 1, "satu ketukan hanya satu aksi")
			_touch(controls, 0, controls.joy_base() + Vector2.RIGHT * 70, true)
			_touch(controls, 1, controls.gas_rect().get_center(), true)
			_check(motor.gas_pressed and motor.steer_input > 0, "gas dan kemudi bersamaan")
			_touch(controls, 1, Vector2.ZERO, false)
			_touch(controls, 2, controls.brake_rect().get_center(), true)
			_check(not motor.gas_pressed and motor.brake_pressed, "gas lepas dan rem ditekan")
			_touch(controls, 2, Vector2.ZERO, false, true)
			_check(not motor.brake_pressed, "pembatalan sentuh melepas rem")
			controls.release_all()
			_check(order.picked, "pesanan diambil")
		90:
			motor.global_position = order.dropoff.pos() + Vector3(0, 0.3, 0)
		105:
			_check(main.hud.controls.action_text == "ANTAR", "tombol ANTAR muncul")
			_check(motor.fx.steam.emitting, "uap makanan keluar dari tas")
			_shot("antar")
			_touch(main.hud.controls, 3, main.hud.controls.action_rect().get_center(), true)
			_touch(main.hud.controls, 3, Vector2.ZERO, false)
			_check(not main.orders.has(order), "pesanan selesai diantar")
			_check(game_data.money > 0, "dapat uang Rp %d" % game_data.money)
			_check(FileAccess.file_exists("user://save.json"), "progres tersimpan")
			_check(game_data.review_count() == 1 and game_data.recent_reviews[0]["name"] == order.dropoff.title, "ulasan pelanggan tercatat")
			_check(game_data.stats["success"] == 1 and game_data.stats["fastest"] > 0.0, "statistik antar & waktu tercepat tercatat")
			_check(game_data.favorite("warungs") == order.pickup.title, "warung favorit tercatat")
			_check(main.hud._burst.visible, "ikon bintang hasil antar muncul")
			_check(main.hud._rating_row.visible and main.hud._rating_label.text == Reviews.fmt(game_data.rating()), "ikon bintang rating di HUD")
			_check(main.hud._shown_money < game_data.money, "uang berhitung naik di HUD")
			main.hud.show_stars(5)
			_check(main.hud.confetti.emitting, "konfeti bintang 5")
		110:
			_shot("02_antar")
			var next_order: Order = main.spawn_order(main.warungs[0], main.rumahs[0])
			main.current_place = next_order.pickup
			main._on_action()
			next_order.condition = 0.2
			main.current_place = next_order.dropoff
			main._on_action()
			main._on_action()
			_check(game_data.review_count() == 2 and main.hud._rating_label.text == "4,5", "pengantaran kedua memperbarui rata-rata tepat satu kali")
			game_data.money = 100000
			main.hud.open_garage()
		115:
			_shot("03_bengkel")
			var before: float = motor.max_speed
			main.hud._on_buy("speed")
			_check(game_data.upgrades["speed"] == 1 and motor.max_speed > before, "upgrade Mesin Ngebut")
			game_data.money = 0
			game_data.load_game()
			_check(game_data.upgrades["speed"] == 1, "upgrade terbaca lagi dari save")
			main.hud.close_garage()
			_check(get_tree().paused and main.hud._pause_root.visible, "Bengkel kembali ke Jeda")
			main.hud.close_pause()
		120:
			# Pesanan gagal kalau waktu habis.
			var o: Order = main.spawn_order()
			o.time_left = 0.01
		125:
			_check(game_data.total_deliveries == 3, "pesanan telat tercatat gagal")
			_check(game_data.star_counts[1] == 1 and game_data.review_count() == 3, "pesanan telat = ulasan 1 bintang")
			_check(main.hud._rating_label.text == Reviews.fmt(game_data.rating()), "HUD mengikuti rata-rata ulasan berikutnya")
			paused_order = main.spawn_order()
			paused_time = paused_order.time_left
			paused_pos = motor.position
			paused_vehicle = main.traffic.vehicles[0].position
			main.hud.back_pressed()
			_check(get_tree().paused, "tombol Back membuka pause")
		130:
			_shot("04_pause")
			var buttons: Array = main.hud._pause_root.find_children("*", "Button", true, false)
			for button: Button in buttons:
				if button.text == "Toko":
					button.pressed.emit()
			var shop: GarasiGaya = main.hud._shop
			_check(shop != null and shop.can_process(), "Toko aktif saat simulasi dijeda")
			game_data.money = 0
			var inventory := GameData.owned.duplicate()
			shop._select_item("warna_biru")
			shop._on_action()
			_check(game_data.money == 0 and game_data.owned == inventory, "saldo kurang tidak mengubah inventaris")
			game_data.money = 20000
			shop._on_action()
			shop._on_action()
			game_data.load_game()
			_check(game_data.money == 0 and game_data.owned.count("warna_biru") == 1, "pembelian tersimpan dan ditagih satu kali")
		133:
			_shot("toko_jeda")
			_check(paused_time == paused_order.time_left and motor.position == paused_pos and main.traffic.vehicles[0].position == paused_vehicle, "waktu pesanan, motor dan lalu lintas tetap saat belanja")
			main.hud._shop.close_screen()
			_check(get_tree().paused and main.hud._pause_root.visible, "tutup toko kembali ke Jeda")
			main.hud._show_settings()
		135:
			_shot("05_pengaturan")
			for c in main.hud.get_children():
				if c is SettingsPanel:
					c.queue_free()
			main.hud.close_pause()
			_check(not get_tree().paused, "lanjut dari pause")
		140:
			# Tabrak kendaraan warga dari depan.
			var v: NpcVehicle = main.traffic.vehicles[0]
			var fwd := -v.global_transform.basis.z
			motor.global_position = v.global_position + fwd * 3.2 + Vector3(0, 0.3, 0)
			motor.look_at(v.global_position + Vector3(0, 0.3, 0))
			motor.speed = 12.0
			motor.gas_pressed = true
			crashes_before = game_data.stats["crashes"]
		150:
			motor.gas_pressed = false
			_check(game_data.stats["crashes"] > crashes_before, "nabrak kendaraan warga = tabrakan")
			_check(motor.fx.sparks.emitting, "percikan saat tabrakan")
			_test_orders_and_traffic(motor)
			_shot("05b_lalulintas")
		160:
			remove_child(main)
			main.free()
			menu = load("res://scenes/menu.tscn").instantiate()
			add_child(menu)
		170:
			_test_steering_fit()
			_test_shop()
			_test_quests()
			_test_pass()
			_test_rating()
			_test_profile()
			game_data.changed.emit()
			_check(menu._stats.text.contains(Reviews.fmt(game_data.rating())), "rating di menu = rating terkini")
			menu._refresh()
		180:
			_shot("06_menu")
			menu._open_screen(GarasiGaya)
		190:
			_shot("07_garasi")
			var shop: GarasiGaya = menu._screen
			var before := GameData.equipped.duplicate()
			var money := GameData.money
			shop._select_item("kurir_wanita")
			shop._select_tab(1)
			shop._select_item("motor_bebek_retro")
			shop._select_tab(3)
			shop._select_item("helm_bebek_3")
			var visual := shop._showcase.rider
			_check(visual.is_visible_in_tree() and visual.equipped.kurir == "kurir_wanita" and visual.equipped.motor == "motor_bebek_retro" and visual.equipped.kepala == "helm_bebek_3", "pratinjau kurir, motor dan helm tampil bersama")
			_check(shop._grid.is_visible_in_tree() and GameData.equipped == before and GameData.money == money, "memilih kartu hanya mengubah pratinjau")

		200:
			_shot("08_garasi_helm")
			menu._screen.close_screen()
		205:
			menu._open_screen(QuestPassScreen)
		220:
			_shot("09_quest_pass")
			menu._screen.close_screen()
		225:
			menu._open_screen(RatingCard)
		235:
			_shot("10_rating")
			menu._open_services()
			_check(menu._screen is GarasiGaya and Reviews.SERVICES.has(menu._screen._selected), "Perbaiki Rating membuka tab Layanan")
		245:
			_shot("11_layanan")
			menu._screen._confirm_service()
		250:
			_shot("12_konfirmasi_reset")
			menu._screen.close_screen()
		255:
			menu._open_screen(ProfileScreen)
		265:
			_shot("13_profil")
			menu._screen.close_screen()
		270:
			game_data.reset_progress()
			print("AUTOTEST DONE, gagal: ", fails)
			get_tree().quit(fails)


func _test_orders_and_traffic(motor: Motor) -> void:
	# Tas besar = pesanan aktif lebih banyak.
	var bag_before: int = game_data.upgrades["bag"]
	game_data.upgrades["bag"] = 0
	_check(main.max_active_orders() == 1, "tas 1: maksimal 1 pesanan")
	game_data.upgrades["bag"] = 2
	_check(main.max_active_orders() == 3, "tas 3: maksimal 3 pesanan")
	game_data.upgrades["bag"] = bag_before

	# Anti-macet: aturan siapa mengalah di perempatan.
	motor.global_position = Vector3(30, 0.3, 30)
	var a: NpcVehicle = main.traffic.vehicles[0]
	var b: NpcVehicle = main.traffic.vehicles[1]
	var base := Vector3(-60, 0, -60)
	a.set_physics_process(false)
	b.set_physics_process(false)
	a.global_position = base + Vector3(0, 0, 10)
	a.look_at(base + Vector3(0, 0, -10), Vector3.UP)
	var fwd := -a.global_transform.basis.z
	b.global_position = base + Vector3(0, 0, 5)
	b.look_at(b.global_position + Vector3(10, 0, 0), Vector3.UP)
	_check(a._blocked(fwd) == 1, "mengalah ke kendaraan yang sudah di perempatan")
	b.look_at(b.global_position + Vector3(0, 0, -10), Vector3.UP)
	_check(a._blocked(fwd) == 1, "antre di belakang kendaraan searah")
	a.global_position = base + Vector3(0, 0, 3)
	b.global_position = base + Vector3(0, 0, -1)
	b.look_at(b.global_position + Vector3(10, 0, 0), Vector3.UP)
	_check(a._blocked(fwd) == 0, "sudah di perempatan: tidak berhenti untuk kendaraan yang memotong")
	# Pengaman: diam terlalu lama -> jalan pelan menembus.
	b.look_at(b.global_position + Vector3(0, 0, -10), Vector3.UP)
	a._stuck = NpcVehicle.STUCK_LIMIT + 0.1
	a.speed = 0.0
	a._physics_process(0.016)
	_check(a._nudge > 0.0 and a.speed > 0.0, "kendaraan yang tertahan lama jalan lagi")
	a.set_physics_process(true)
	b.set_physics_process(true)


func _touch(controls: TouchControls, id: int, pos: Vector2, down: bool, cancel := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = pos
	event.pressed = down
	event.canceled = cancel
	controls._input(event)


## Ambil verteks telapak dan jari dari mesh GLB; jahitan UV dapat menduplikasi verteks.
func _glove_samples(mesh: MeshInstance3D, skeleton: Skeleton3D) -> Dictionary:
	var samples := {"L": {}, "R": {}}
	var skin := mesh.skin
	var bones := []
	for i in skin.get_bind_count():
		var index := skeleton.find_bone(skin.get_bind_name(i))
		bones.append(index if index >= 0 else skin.get_bind_bone(i))
	for surface in mesh.mesh.get_surface_count():
		var data := mesh.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var ids: PackedInt32Array = data[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
		var stride := weights.size() / vertices.size()
		for v in vertices.size():
			var hand := {"L": 0.0, "R": 0.0}
			var influences := []
			for j in stride:
				var weight := weights[v * stride + j]
				if weight <= 0:
					continue
				var bind := ids[v * stride + j]
				var bone: int = bones[bind]
				var label := String(skeleton.get_bone_name(bone))
				if label.get_slice(".", 0) in ["Palm", "MiddleHand", "Fingers", "Thumb1", "Thumb2"]:
					hand[label.right(1)] += weight
				influences.append([bone, skin.get_bind_pose(bind) * vertices[v], weight])
			for side in hand:
				if hand[side] > .5:
					samples[side][vertices[v]] = influences
	return samples


func _test_steering_fit() -> void:
	var worst := 0.0
	var worst_pair := ""
	for courier in Catalog.items_in_slots(["kurir"]):
		for bike in Catalog.items_in_slots(["motor"]):
			var rv := RiderVisual.new({"kurir": courier, "motor": bike})
			add_child(rv)
			var sk := rv.character.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
			var mesh := rv.character.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
			var samples := _glove_samples(mesh, sk)
			var grip := rv.handlebar.find_child("*_Grip", true, false) as Node3D
			for steer in [-1.0, -.5, 0.0, .5, 1.0]:
				rv.animate(.125, 15.0 * steer, steer)
				for side in samples:
					var center := Vector3.ZERO
					for influences in samples[side].values():
						for entry in influences:
							center += (sk.get_bone_global_pose(entry[0]) * Vector3(entry[1])) * float(entry[2])
					center = sk.to_global(center / samples[side].size())
					var sx := signf(grip.to_local(center).x)
					var target := grip.position + Vector3.RIGHT * sx * (grip.scale.x + .005)
					var err := center.distance_to(rv.handlebar.to_global(target))
					if err > worst:
						worst = err
						worst_pair = "%s/%s/%s/%s" % [courier, bike, side, steer]
			rv.free()
	_check(worst < .006, "36 pose: pusat mesh tangan ke grip saat belok dan suspensi (maks %.2f mm %s)" % [worst * 1000, worst_pair])


func _test_shop() -> void:
	_check(GameData.owns("helm_matic_1"), "helm motor awal gratis")
	_check(not GameData.buy_item("motor_matic_maxi") and not GameData.owns("helm_matic_3"), "pembelian gagal tanpa bonus")
	GameData.money = 35000
	_check(GameData.buy_item("helm_matic_2") and GameData.money == 0, "beli helm tanpa motor")
	GameData.money = 120000
	_check(GameData.buy_item("motor_matic_urban") and GameData.money == 0 and GameData.owned.count("helm_matic_2") == 1 and GameData.equipped.kepala == "helm_matic_2", "bonus tanpa duplikasi atau perubahan helm")
	GameData.grant_item("motor_listrik")
	_check(GameData.owns("helm_sport_3"), "bonus motor hadiah")
	GameData.owned.erase("helm_sport_3")
	GameData.save_game()
	GameData.load_game()
	GameData.load_game()
	_check(GameData.owned.count("helm_sport_3") == 1 and GameData.money == 0 and GameData.equipped.kepala == "helm_matic_2", "migrasi save lama idempoten")
	var shop := GarasiGaya.new()
	add_child(shop)
	shop._select_item("helm_bebek_3")
	shop._choose_color("76492f")
	_check(not GameData.owns("helm_bebek_3") and GameData.helmet_color("helm_bebek_3") == "e6c99b", "pratinjau cokelat tidak mengubah warna milik pemain")
	GameData.money = 50000
	shop._on_action()
	_check(GameData.owns("helm_bebek_3") and GameData.helmet_color("helm_bebek_3") == "76492f", "pembelian helm mencakup warna pilihan")
	shop._choose_color("e6c99b")
	shop._on_action()
	shop._select_item("helm_sport_3")
	shop._choose_color("d62d38")
	shop._on_action()
	GameData.load_game()
	_check(GameData.helmet_color("helm_bebek_3") == "e6c99b" and GameData.helmet_color("helm_sport_3") == "d62d38", "krem Retro dan merah Racing tersimpan terpisah")
	GameData.grant_item("helm_putih")
	GameData.equip("helm_putih")
	GameData.load_game()
	_check(GameData.equipped.kepala == "helm_kuning" and GameData.helmet_color("helm_kuning") == "f4f4f4" and GameData.owns("helm_putih"), "hak dan warna helm putih lama dipulihkan")
	_check(not GameData.set_helmet_color("helm_fullface", "e8b923"), "emas memerlukan hak Pass")
	GameData.grant_item("helm_emas")
	_check(GameData.set_helmet_color("helm_fullface", "e8b923"), "hadiah Pass membuka lapisan emas")
	shop.free()
	GameData.reset_progress()
	var gd := game_data
	_check(gd.owns("motor_matic") and gd.equipped["motor"] == "motor_matic", "item awal dimiliki & dipakai")
	gd.money = 400000
	_check(gd.buy_item("warna_merah") and gd.equipped["warna"] == "warna_merah", "beli & pakai warna merah")
	_check(not gd.buy_item("motor_listrik"), "item hadiah Pass tidak bisa dibeli")
	for id in ["motor_bebek", "helm_retro", "jaket_biru", "spion_tanduk", "tas_biru", "kaca_tinggi", "knalpot_racing", "lampu_sorot"]:
		_check(gd.buy_item(id), "beli " + id)
	var spent: int = 400000 - gd.money
	_check(spent == 20000 + 150000 + 30000 + 15000 + 25000 + 15000 + 30000 + 35000 + 25000, "uang berkurang sesuai harga (Rp %d)" % spent)
	_check(gd.equip("motor_matic") and gd.equipped["motor"] == "motor_matic", "ganti balik ke motor matic")
	gd.unequip("lampu")
	_check(gd.equipped["lampu"] == "", "lampu bisa dilepas")
	gd.unequip("tas")
	_check(gd.equipped["tas"] == "tas_biru", "tas tidak bisa dilepas")
	gd.equip("lampu_sorot")
	gd.equip("motor_bebek")
	var rv := RiderVisual.new(gd.equipped)
	_check(rv.wheels.size() == 2 and rv.handlebar != null and rv.anim != null and rv.head.get_child_count() == 1 and rv.model_count() >= 8,
		"motor dirakit dari roda, setang, kurir, helm & item (%d model)" % rv.model_count())
	var mirrors_hidden := true
	for m in rv.find_children("*_Mirrors", "", true, false):
		mirrors_hidden = mirrors_hidden and not (m as Node3D).visible
	_check(mirrors_hidden, "spion bawaan diganti spion pilihan")
	for id: String in Catalog.items_in_slots(["motor", "kurir"]):
		var eq := {"motor": "motor_matic", "kurir": "kurir_pria", "kepala": "helm_kuning"}
		eq[Catalog.item(id)["slot"]] = id
		eq.kepala = Catalog.item(eq.motor).bonus_helm
		var one := RiderVisual.new(eq)
		_check(one.wheels.size() == 2 and one.handlebar != null and one.character != null and one.model_count() >= 4, "%s terpasang" % id)
		var expected := String(Catalog.item(eq.motor).model).get_file()
		if Catalog.item(id).slot == "motor":
			gd.grant_item(id)
			_check(gd.owns(Catalog.item(id).bonus_helm), "hak kepemilikan helm " + expected)
		_check(one.head.get_child(0).scene_file_path == "res://assets/models/helm/helmet_%s.glb" % expected and one.head.find_child("HeadAttach", true, false) != null, "helm pasangan " + expected)
		one.free()
	_check(_has_color(rv, Color("e0392b")) and _has_color(rv, Color("2f6fd6")), "warna motor & jaket terpasang")
	rv.free()
	gd.money = 0
	gd.load_game()
	_check(gd.owns("kaca_tinggi") and gd.equipped["motor"] == "motor_bebek" and gd.money == 400000 - spent, "item terbaca lagi dari save")


func _has_color(node: Node, c: Color) -> bool:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(i) as BaseMaterial3D
			if m and m.albedo_color.is_equal_approx(c):
				return true
	for ch in node.get_children():
		if _has_color(ch, c):
			return true
	return false


func _test_quests() -> void:
	var gd := game_data
	gd.date_override = "2026-12-01"
	gd.quest_date = ""
	gd.ensure_daily()
	_check(gd.quests.size() == 3, "3 quest harian muncul")
	var rng := RandomNumberGenerator.new()
	gd.quests[0] = Quests.roll_one("mudah", rng, 1, "warung2")
	while gd.quests[0]["id"] != "antar5":
		gd.quests[0] = Quests.roll_one("mudah", rng, 1, "")
	gd.quests[1] = Quests.roll_one("sedang", rng, 1, "")
	while gd.quests[1]["id"] != "mulus3":
		gd.quests[1] = Quests.roll_one("sedang", rng, 1, "")
	for i in 4:
		gd.quest_event("deliver")
	_check(gd.claim_quest(0) == "", "quest belum selesai tidak bisa diklaim")
	gd.quest_event("deliver")
	_check(gd.quest_done(gd.quests[0]), "quest Antar 5 selesai")
	var money0: int = gd.money
	var xp0: int = gd.pass_xp
	_check(gd.claim_quest(0) != "" and gd.money == money0 + 5000 and gd.pass_xp == xp0 + 100, "klaim quest dapat Rp 5.000 + 100 XP")
	_check(gd.streak == 1, "streak hari ke-1")
	gd.quest_event("clean")
	gd.quest_event("clean")
	gd.quest_reset("clean")
	_check(int(gd.quests[1]["progress"]) == 0, "quest tanpa nabrak mulai lagi setelah nabrak")
	var old_id: String = gd.quests[2]["id"]
	_check(gd.reroll_quest(2) and gd.quests[2]["id"] != old_id, "ganti quest")
	_check(not gd.reroll_quest(1), "ganti quest cuma 1x sehari")
	gd.date_override = "2026-12-02"
	gd.ensure_daily()
	_check(gd.quest_date == "2026-12-02" and not gd.reroll_used, "quest baru di hari berikutnya")
	_check(gd.streak == 1, "streak masih jalan besoknya")
	gd.date_override = "2026-12-04"
	gd.ensure_daily()
	_check(gd.streak == 0, "streak putus kalau bolong sehari")
	gd.date_override = ""
	gd.quest_date = ""
	gd.ensure_daily()


func _test_pass() -> void:
	var gd := game_data
	gd.pass_start = gd.today()
	gd.pass_xp = 2600
	_check(gd.pass_tier() == 5, "XP 2600 = tingkat 5")
	var m0: int = gd.money
	_check(gd.claim_pass(2, false) != "" and gd.money == m0 + 10000, "klaim tingkat 2 gratis: Rp 10.000")
	_check(gd.claim_pass(4, false) != "" and gd.owns("jaket_kuning"), "klaim tingkat 4 gratis: Jaket Kuning")
	_check(gd.claim_pass(4, false) == "", "hadiah tidak bisa diklaim 2x")
	_check(gd.claim_pass(6, false) == "", "tingkat belum tercapai tidak bisa diklaim")
	_check(gd.claim_pass(1, true) == "", "premium terkunci tanpa Pass Premium")
	_check(not PassStore.available(), "tombol beli Pass belum aktif sebelum rilis")
	gd.pass_premium = true
	_check(gd.has_unclaimed(), "titik merah: ada hadiah premium")
	_check(gd.claim_pass(1, true) != "" and gd.owns("jaket_neon"), "premium berlaku mundur: Jaket Neon")
	gd.pass_premium = false
	gd.save_game()
	gd.load_game()
	_check(2 in gd.pass_claimed_free and 1 in gd.pass_claimed_premium, "klaim Pass tersimpan")
	gd.add_delivery(5, 1000)
	_check(gd.pass_xp == 2650, "5 bintang = +50 XP Pass")

func _test_rating() -> void:
	var gd := game_data
	gd.star_counts.assign([0, 8, 5, 12, 40, 120])
	_check(gd.review_count() == 185 and Reviews.fmt(gd.rating()) == "4,4", "rating rata-rata 814/185 = 4,4 (%s)" % Reviews.fmt(gd.rating()))
	_check(gd.courier_title() == "Kurir Terpercaya", "gelar sesuai rating")
	gd.star_counts.assign([0, 0, 0, 0, 3, 2])
	_check(gd.courier_title() == "", "gelar butuh minimal 20 ulasan")
	gd.star_counts.assign([0, 0, 0, 0, 0, 0])
	_check(gd.rating_text() == "Belum ada rating", "tanpa ulasan = Belum ada rating")
	var keep_total: int = gd.total_deliveries
	gd.total_deliveries = 3
	gd.total_stars = 11
	gd._migrate_star_counts()
	_check(gd.review_count() == 3 and is_equal_approx(gd.rating(), 11.0 / 3.0), "save lama: rating tetap sama setelah dipindah")
	gd.total_deliveries = keep_total
	for i in 7:
		gd.add_review(5, "Rumah Bu Ani")
	_check(gd.recent_reviews.size() == Reviews.RECENT_MAX, "ulasan terbaru maksimal 5")
	gd.star_counts.assign([0, 8, 5, 12, 40, 120])
	gd.money = 300000
	_check(gd.use_service("kupon_maaf") and gd.star_counts[1] == 7 and gd.money == 285000, "Kupon Maaf hapus 1 ulasan terburuk")
	var total_before: int = gd.total_deliveries
	_check(gd.service_price("mulai_bersih") == 100000, "harga Paket Mulai Bersih Rp 100.000")
	_check(gd.use_service("mulai_bersih") and gd.review_count() == 0 and gd.money == 185000, "Paket Mulai Bersih reset rating")
	_check(gd.total_deliveries == total_before and gd.level >= 1, "total antar tidak ikut direset")
	_check(gd.service_price("mulai_bersih") == 150000, "harga reset naik Rp 50.000")
	_check(not gd.use_service("mulai_bersih") and not gd.use_service("kupon_maaf"), "layanan mati kalau belum ada ulasan")
	gd.reset_count = 10
	_check(gd.service_price("mulai_bersih") == 300000, "harga reset maksimal Rp 300.000")
	gd.reset_count = 1
	gd.save_game()
	gd.load_game()
	_check(gd.reset_count == 1 and gd.review_count() == 0, "data rating tersimpan")
	# Data contoh untuk screenshot kartu rating.
	gd.star_counts.assign([0, 3, 2, 6, 18, 41])
	for r in [[4, "Kos Melati"], [2, "Rumah Om Joni"], [5, "Rumah Pak Budi"], [5, "Rumah Ci Mei"], [5, "Rumah Bu Ani"]]:
		gd.add_review(r[0], r[1])
	gd.star_counts.assign([0, 3, 3, 6, 19, 44])
	gd.save_game()

func _test_profile() -> void:
	var gd := game_data
	gd.set_courier_name("  Andri Kurir Paling Ngebut Sekota  ")
	_check(gd.courier_name.length() == gd.NAME_MAX, "nama kurir dipotong maks. 16 huruf")
	gd.set_courier_name("   ")
	_check(gd.courier_name == gd.DEFAULT_NAME, "nama kosong kembali ke nama awal")
	gd.set_courier_name("Kurir Andri")
	_check(Badges.earned(Badges.LIST[0]), "lencana Antar Pertama didapat")
	_check(not Badges.earned(Badges.LIST[1]), "lencana 100 antar belum didapat")
	gd.save_game()
	gd.load_game()
	_check(gd.courier_name == "Kurir Andri" and gd.stats["success"] >= 1, "profil & statistik tersimpan")