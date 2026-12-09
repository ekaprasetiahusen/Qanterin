extends AnimatableBody3D
class_name NpcWalker
## Pejalan kaki: keliling trotoar satu blok, kadang berhenti sebentar,
## kadang menyeberang ke blok sebelah di perempatan (kendaraan berhenti untuknya).

## Sudut trotoar relatif pusat blok, urut searah jarum jam (dilihat dari atas).
const CORNERS := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]

var traffic: Traffic
var body_visual: Node3D
var anim: AnimationPlayer      # animasi Walk / Idle dari model karakter
var carrying := false          # dorong gerobak
var block := Vector2.ZERO
var corner := 0
var direction := 1
var speed := 1.3
var can_cross := true
var crossing := false
var _target := Vector3.ZERO
var _wait := 0.0
var _phase := 0.0


func _ready() -> void:
	sync_to_physics = false


func start(t: float) -> void:
	# Mulai di antara dua sudut trotoar (t = 0..1).
	var a := _corner_pos(corner)
	corner = posmod(corner + direction, 4)
	_target = _corner_pos(corner)
	global_position = a.lerp(_target, t)
	_phase = randf() * TAU


func _corner_pos(i: int) -> Vector3:
	var c: Vector2 = CORNERS[i]
	return Vector3(block.x + c.x * Traffic.SIDEWALK, 0.0, block.y + c.y * Traffic.SIDEWALK)


func _physics_process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		_animate(delta, false)
		return
	var to := _target - global_position
	to.y = 0.0
	if to.length() < 0.3:
		_arrive()
		return
	var step := minf(speed * delta, to.length())
	global_position += to.normalized() * step
	var want := Basis.looking_at(to.normalized(), Vector3.UP)
	global_basis = global_basis.slerp(want, clampf(8.0 * delta, 0.0, 1.0)).orthonormalized()
	_animate(delta, true)


func _arrive() -> void:
	crossing = false
	var roll := randf()
	if roll < 0.15:
		_wait = randf_range(1.5, 3.5)   # berhenti sebentar (lihat-lihat warung)
	elif can_cross and roll < 0.4 and _try_cross():
		return
	corner = posmod(corner + direction, 4)
	_target = _corner_pos(corner)


## Seberangi jalan ke blok tetangga (searah x atau z dari sudut sekarang).
func _try_cross() -> bool:
	var c: Vector2 = CORNERS[corner]
	var options := []
	for s: Vector2 in [Vector2(c.x, 0), Vector2(0, c.y)]:
		var nb: Vector2 = block + s * 30.0
		if absf(nb.x) < 50.0 and absf(nb.y) < 50.0:
			options.append(s)
	if options.is_empty():
		return false
	var step: Vector2 = options[randi() % options.size()]
	block += step * 30.0
	# Sudut di blok baru yang berhadapan (cerminkan sumbu yang diseberangi).
	var nc := Vector2(c.x * (-1.0 if step.x != 0.0 else 1.0), c.y * (-1.0 if step.y != 0.0 else 1.0))
	corner = CORNERS.find(nc)
	_target = _corner_pos(corner)
	crossing = true
	return true


## Pakai animasi jalan/diam bawaan karakter; kecepatan langkah mengikuti kecepatan jalan.
func _animate(_delta: float, walking: bool) -> void:
	if anim == null:
		return
	var want := "Walk" if walking else "Idle"
	if anim.current_animation != want and anim.has_animation(want):
		anim.play(want, 0.25)
	anim.speed_scale = speed / 1.3 if walking else 1.0