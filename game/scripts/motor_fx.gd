extends Node3D
class_name MotorFx
## Efek partikel motor (CPUParticles3D, ringan untuk HP):
## asap knalpot, debu roda belakang, uap makanan dari tas, dan percikan saat menabrak.

var exhaust: CPUParticles3D
var dust: CPUParticles3D
var steam: CPUParticles3D
var sparks: CPUParticles3D
var carrying := false     # diisi main.gd: ada pesanan di tas?

## Material partikel dipakai bersama (hemat memori).
static var _mats := {}


func _ready() -> void:
	exhaust = _make(18, 0.9, Vector3(0.26, 0.45, 0.85), Color(0.85, 0.85, 0.85, 0.45), 0.11, 0.6)
	exhaust.direction = Vector3(0, 0.4, 1)
	exhaust.spread = 15.0
	exhaust.initial_velocity_min = 0.6
	exhaust.initial_velocity_max = 1.2
	exhaust.gravity = Vector3(0, 0.6, 0)

	dust = _make(24, 0.7, Vector3(0, 0.08, 0.75), Color(0.78, 0.66, 0.48, 0.55), 0.25, 0.7)
	dust.direction = Vector3(0, 0.6, 1)
	dust.spread = 35.0
	dust.initial_velocity_min = 1.0
	dust.initial_velocity_max = 2.2
	dust.gravity = Vector3(0, -0.8, 0)
	dust.emitting = false

	steam = _make(10, 1.3, Vector3(0, 1.55, 0.62), Color(1, 1, 1, 0.45), 0.14, 0.45)
	steam.direction = Vector3.UP
	steam.spread = 12.0
	steam.initial_velocity_min = 0.3
	steam.initial_velocity_max = 0.6
	steam.gravity = Vector3(0, 0.4, 0)
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.12
	steam.emitting = false

	sparks = _make(26, 0.5, Vector3(0, 0.7, -0.9), Color(1.0, 0.8, 0.25, 1.0), 0.07, 0.0)
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.direction = Vector3(0, 0.6, -1)
	sparks.spread = 70.0
	sparks.initial_velocity_min = 3.0
	sparks.initial_velocity_max = 6.0
	sparks.gravity = Vector3(0, -12, 0)
	sparks.emitting = false


## Dipanggil motor setiap frame fisika.
func update(speed: float, max_speed: float, braking: bool) -> void:
	var ratio := absf(speed) / maxf(max_speed, 0.1)
	# Gas makin dalam = asap makin kencang menyembur.
	exhaust.initial_velocity_max = 1.2 + ratio * 2.0
	dust.emitting = (ratio > 0.55) or (braking and absf(speed) > 4.0)
	steam.emitting = carrying


## Percikan saat tabrakan (strength 0..1).
func crash(strength: float) -> void:
	sparks.initial_velocity_max = 4.0 + strength * 4.0
	sparks.restart()
	sparks.emitting = true


func _make(amount: int, life: float, pos: Vector3, color: Color, size: float, grow: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.position = pos
	p.local_coords = false   # asap tertinggal di jalan, bukan ikut motor
	# Bola low-poly kecil: bulat dari semua arah, tetap ringan.
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 6
	ball.rings = 3
	ball.material = _material()
	p.mesh = ball
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	if grow > 0.0:
		var curve := Curve.new()
		curve.max_value = 2.0
		curve.add_point(Vector2(0, 0.5))
		curve.add_point(Vector2(1, 0.5 + grow))
		p.scale_amount_curve = curve
	add_child(p)
	return p


func _material() -> StandardMaterial3D:
	if not _mats.has("p"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		_mats["p"] = m
	return _mats["p"]
