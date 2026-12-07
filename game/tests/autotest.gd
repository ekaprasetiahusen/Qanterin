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


func _ready() -> void:
	game_data = GameData
	game_data.reset_progress()
	main = load("res://scenes/main.tscn").instantiate()
	process_mode = Node.PROCESS_MODE_ALWAYS   # tes tetap jalan saat game dijeda
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)


func _check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _shot(name: String) -> void:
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
			motor.gas_pressed = true
			main._spawn_timer = 0.0  # percepat pesanan pertama (frame tes bisa sangat cepat)
		60:
			motor.gas_pressed = false
			_check(motor.speed > 3.0, "motor bisa jalan (speed %.1f)" % motor.speed)
			_check(main.orders.size() >= 1, "pesanan acak muncul otomatis")
			main.orders.clear()
			order = main.spawn_order(main.warungs[0], main.rumahs[0])
		65:
			_shot("01_jalan")
			motor.global_position = order.pickup.pos() + Vector3(0, 0.3, 0)
			motor.speed = 0.0
		80:
			_check(main.current_place == order.pickup, "masuk zona warung")
			_check(main.hud.controls.action_text == "AMBIL", "tombol AMBIL muncul")
			main._on_action()
			_check(order.picked, "pesanan diambil")
		90:
			motor.global_position = order.dropoff.pos() + Vector3(0, 0.3, 0)
		105:
			_check(main.hud.controls.action_text == "ANTAR", "tombol ANTAR muncul")
			main._on_action()
			_check(not main.orders.has(order), "pesanan selesai diantar")
			_check(game_data.money > 0, "dapat uang Rp %d" % game_data.money)
			_check(FileAccess.file_exists("user://save.json"), "progres tersimpan")
		110:
			_shot("02_antar")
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
		120:
			# Pesanan gagal kalau waktu habis.
			var o: Order = main.spawn_order()
			o.time_left = 0.01
		125:
			_check(game_data.total_deliveries == 2, "pesanan telat tercatat gagal")
			main.hud.back_pressed()
			_check(get_tree().paused, "tombol Back membuka pause")
		130:
			_shot("04_pause")
			main.hud._show_settings()
		135:
			_shot("05_pengaturan")
			for c in main.hud.get_children():
				if c is SettingsPanel:
					c.queue_free()
			main.hud.close_pause()
			_check(not get_tree().paused, "lanjut dari pause")
		140:
			remove_child(main)
			main.free()
			menu = load("res://scenes/menu.tscn").instantiate()
			add_child(menu)
		150:
			_test_shop()
			_test_quests()
			_test_pass()
			menu._refresh()
		160:
			_shot("06_menu")
			menu._open_screen(GarasiGaya)
		170:
			_shot("07_garasi")
			var shop: GarasiGaya = menu._screen
			shop._select_tab(Catalog.TABS.size() - 1)
			shop._select_item("lampu_sorot")
		180:
			_shot("08_garasi_aksesoris")
			menu._screen.close_screen()
		185:
			menu._open_screen(QuestPassScreen)
		200:
			_shot("09_quest_pass")
			menu._screen.close_screen()
		205:
			game_data.reset_progress()
			print("AUTOTEST DONE, gagal: ", fails)
			get_tree().quit(fails)


func _test_shop() -> void:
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
	_check(rv.get_child_count() == 8, "motor dirakit dari 8 model (%d)" % rv.get_child_count())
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