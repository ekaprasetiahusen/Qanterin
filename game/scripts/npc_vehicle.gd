extends AnimatableBody3D
class_name NpcVehicle
## Kendaraan warga: jalan di lajur kiri mengikuti grid jalan, belok acak di perempatan,
## melambat & berhenti kalau ada pemain/kendaraan/pejalan kaki di depannya.
## Anti-macet: hanya mengantre di belakang kendaraan searah, mengalah ke kendaraan yang sudah
## di dalam perempatan, dan kalau tertahan terlalu lama jalan pelan menembus kendaraan lain.

const LOOK_AHEAD := 5.5     # jarak pandang dari bumper depan
const HALF_WIDTH := 1.6
const STUCK_LIMIT := 3.0     # detik diam sebelum memaksa jalan
const NUDGE_TIME := 2.0      # lama mengabaikan kendaraan lain saat memaksa jalan

var traffic: Traffic
var rider_visual: RiderVisual   # hanya motor warga
var wheels: Array[Node3D] = []  # roda mobil/bus (berputar)
var length := 4.0               # panjang kendaraan (m)
var max_speed := 7.0
var speed := 0.0
var _from: Vector2i
var _to: Vector2i
var _target: Vector3
var _exiting := false   # true = sedang menuju akhir ruas (sebelum perempatan)
var _stuck := 0.0
var _nudge := 0.0


func _ready() -> void:
	sync_to_physics = false


func start(a: Vector2i, b: Vector2i, pos: Vector3) -> void:
	_from = a
	_to = b
	global_position = pos
	var dir := _dir()
	_target = Traffic.lane_point(Traffic.node_pos(_from), dir, 30.0 - Traffic.STOP_LINE)
	_exiting = true
	speed = max_speed * 0.7   # sudah melaju saat kota muncul
	look_at(global_position + dir, Vector3.UP)


func _dir() -> Vector3:
	return (Traffic.node_pos(_to) - Traffic.node_pos(_from)).normalized()


func _physics_process(delta: float) -> void:
	var to_target := _target - global_position
	to_target.y = 0.0
	if to_target.length() < 0.6:
		_next_target()
		to_target = _target - global_position
		to_target.y = 0.0

	var forward := -global_transform.basis.z
	_nudge = maxf(_nudge - delta, 0.0)
	var block := _blocked(forward)
	# Tertahan kendaraan lain terlalu lama: paksa jalan pelan supaya kota tidak macet total.
	_stuck = _stuck + delta if (block == 1 and speed < 0.3) else 0.0
	if _stuck > STUCK_LIMIT:
		_stuck = 0.0
		_nudge = NUDGE_TIME
	var desired := max_speed
	if block == 2:
		desired = 0.0
	elif block == 1:
		desired = 0.0 if _nudge <= 0.0 else max_speed * 0.35
	speed = move_toward(speed, desired, (14.0 if desired < speed else 4.0) * delta)

	if rider_visual:
		rider_visual.animate(delta, speed, 0.0, max_speed)
	for w in wheels:
		w.rotation.x -= speed / maxf(w.position.y, 0.2) * delta
	var move_dir := to_target.normalized()
	global_position += move_dir * minf(speed * delta, to_target.length())
	if speed > 0.1:
		# Putar halus ke arah gerak (belok di perempatan).
		var want := Basis.looking_at(move_dir, Vector3.UP)
		global_basis = global_basis.slerp(want, clampf(6.0 * delta, 0.0, 1.0)).orthonormalized()


func _next_target() -> void:
	if _exiting:
		# Sampai mulut perempatan: pilih jalan berikutnya (tidak putar balik kalau bisa).
		var options := Traffic.neighbors(_to)
		if options.size() > 1:
			options.erase(_from)
		var next: Vector2i = options[randi() % options.size()]
		_from = _to
		_to = next
		_target = Traffic.lane_point(Traffic.node_pos(_from), _dir(), Traffic.STOP_LINE)
		_exiting = false
	else:
		_target = Traffic.lane_point(Traffic.node_pos(_from), _dir(), 30.0 - Traffic.STOP_LINE)
		_exiting = true


## Ada sesuatu tepat di depan? 0 = jalan, 1 = tertahan kendaraan NPC, 2 = ada pemain/pejalan kaki.
func _blocked(forward: Vector3) -> int:
	var right := Vector3(-forward.z, 0.0, forward.x)
	var me_inside := Traffic.in_intersection(global_position)
	var result := 0
	for o in traffic.obstacles():
		if o == self:
			continue
		var rel := o.global_position - global_position
		var ahead := rel.dot(forward)
		if ahead <= 0.5 or ahead >= length * 0.5 + LOOK_AHEAD or absf(rel.dot(right)) >= HALF_WIDTH:
			continue
		if not (o is NpcVehicle):
			return 2   # pemain & pejalan kaki selalu didahulukan
		var other_fwd := -o.global_transform.basis.z
		if other_fwd.dot(forward) > 0.5:
			result = 1   # antre di belakang kendaraan searah
		elif not me_inside and Traffic.in_intersection(o.global_position):
			result = 1   # yang sudah di perempatan jalan duluan
		# Kendaraan lain yang memotong saat kita sudah di perempatan: jalan terus.
	return result
