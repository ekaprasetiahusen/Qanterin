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
			add_child(load("res://scenes/menu.tscn").instantiate())
		160:
			_shot("06_menu")
			game_data.reset_progress()
			print("AUTOTEST DONE, gagal: ", fails)
			get_tree().quit(fails)
