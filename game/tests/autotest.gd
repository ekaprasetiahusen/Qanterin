extends SceneTree
## Uji otomatis alur satu pesanan. Jalankan dari folder game:
##   godot --path . --script res://tests/autotest.gd
## Hasil screenshot disimpan di user:// (lihat log).

var main: Node3D
var frame := 0
var log_lines: PackedStringArray = []


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _shot(name: String) -> void:
	var img := root.get_texture().get_image()
	var path := OS.get_user_data_dir().path_join(name + ".png")
	img.save_png(path)
	print("SHOT ", path)


func _process(_delta: float) -> bool:
	frame += 1
	var motor: Motor = main.motor
	match frame:
		5:
			motor.gas_pressed = true
			motor.steer_input = 0.3
		60:
			print("speed after 1s: ", motor.speed, " pos: ", motor.global_position)
			_shot("01_driving")
			motor.gas_pressed = false
			motor.steer_input = 0.0
		70:
			motor.global_position = main.warung_zone.global_position + Vector3(0, 0.3, 0)
			motor.speed = 0.0
		85:
			print("in warung zone: ", main.current_zone == main.warung_zone, " action: ", main.hud.controls.action_enabled)
			_shot("02_warung")
			main._on_action()
			print("state after pickup: ", main.state)
		95:
			motor.global_position = main.rumah_zone.global_position + Vector3(0, 0.3, 0)
		110:
			print("in rumah zone: ", main.current_zone == main.rumah_zone)
			main._on_action()
			print("state after deliver: ", main.state)
		120:
			_shot("03_result")
			print("AUTOTEST DONE")
			return true
	return false
