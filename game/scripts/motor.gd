extends CharacterBody3D
class_name Motor
## Motor kurir dengan fisika arcade sederhana.
## Input datang dari kontrol sentuh (steer_input, gas_pressed, brake_pressed)
## atau dari keyboard (panah / WASD lewat aksi ui_*), supaya bisa diuji di PC.

signal crashed(strength: float)

@export var max_speed := 18.0        # m/detik
@export var reverse_speed := 6.0
@export var accel := 10.0
@export var brake_decel := 28.0
@export var friction := 5.0
@export var turn_speed := 2.4        # radian/detik pada kecepatan penuh
@export var gravity := 20.0

var steer_input := 0.0               # -1 (kiri) .. 1 (kanan)
var gas_pressed := false
var brake_pressed := false

var speed := 0.0
var impact_damage := 0.0             # 0 = makanan aman, 1 = hancur
var _crash_cooldown := 0.0
var _body_visual: Node3D


func _ready() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.9, 1.2, 2.0)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 0.65, 0)
	add_child(cs)
	_build_visual()


func _physics_process(delta: float) -> void:
	var steer := clampf(steer_input + Input.get_axis("ui_left", "ui_right"), -1.0, 1.0)
	var gas := gas_pressed or Input.is_action_pressed("ui_up")
	var brake := brake_pressed or Input.is_action_pressed("ui_down")

	if gas:
		speed = move_toward(speed, max_speed, accel * delta)
	elif brake:
		if speed > 0.5:
			speed = move_toward(speed, 0.0, brake_decel * delta)
		else:
			speed = move_toward(speed, -reverse_speed, accel * 0.6 * delta)
	else:
		speed = move_toward(speed, 0.0, friction * delta)

	# Belok hanya terasa saat motor bergerak; arah dibalik saat mundur.
	var turn_factor := clampf(absf(speed) / 6.0, 0.0, 1.0) * signf(speed)
	rotation.y -= steer * turn_speed * turn_factor * delta

	var forward := -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= gravity * delta

	move_and_slide()
	_check_crash(delta)

	# Efek miring saat belok, hanya visual.
	if _body_visual:
		var lean := -steer * 0.25 * clampf(absf(speed) / max_speed, 0.0, 1.0)
		_body_visual.rotation.z = lerpf(_body_visual.rotation.z, lean, 8.0 * delta)


func _check_crash(delta: float) -> void:
	_crash_cooldown = maxf(_crash_cooldown - delta, 0.0)
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.5:
			continue # lantai, bukan tembok
		if _crash_cooldown <= 0.0 and absf(speed) > 5.0:
			var strength := absf(speed) / max_speed
			impact_damage = clampf(impact_damage + strength * 0.25, 0.0, 1.0)
			crashed.emit(strength)
			_crash_cooldown = 0.6
		speed *= 0.3
		break


func food_condition() -> float:
	return 1.0 - impact_damage


func _build_visual() -> void:
	_body_visual = Node3D.new()
	add_child(_body_visual)
	_part(BoxMesh.new(), Vector3(0.45, 0.45, 1.5), Vector3(0, 0.65, 0), Vector3.ZERO, Color(0.95, 0.45, 0.1))
	_part(BoxMesh.new(), Vector3(0.7, 0.08, 0.1), Vector3(0, 1.15, -0.65), Vector3.ZERO, Color(0.2, 0.2, 0.2)) # setang
	for z in [-0.72, 0.72]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.35
		wheel.bottom_radius = 0.35
		wheel.height = 0.22
		_part(wheel, Vector3.ONE, Vector3(0, 0.35, z), Vector3(0, 0, 90), Color(0.1, 0.1, 0.1))
	var rider := CapsuleMesh.new()
	rider.radius = 0.25
	rider.height = 1.0
	_part(rider, Vector3.ONE, Vector3(0, 1.35, 0.1), Vector3(-15, 0, 0), Color(0.15, 0.45, 0.85))
	var helmet := SphereMesh.new()
	helmet.radius = 0.22
	helmet.height = 0.44
	_part(helmet, Vector3.ONE, Vector3(0, 2.0, 0.0), Vector3.ZERO, Color(1.0, 0.8, 0.1))
	_part(BoxMesh.new(), Vector3(0.6, 0.55, 0.55), Vector3(0, 1.25, 0.65), Vector3.ZERO, Color(1.0, 0.6, 0.15)) # tas makanan


func _part(mesh: PrimitiveMesh, size: Vector3, pos: Vector3, rot_deg: Vector3, color: Color) -> void:
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	_body_visual.add_child(mi)
