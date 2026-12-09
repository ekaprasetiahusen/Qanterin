extends SubViewportContainer
class_name Showcase
## Panggung 3D kecil: motor + kurir berputar. Dipakai di menu dan Garasi Gaya.

var rider: RiderVisual
var spin_speed := 0.6
var _pivot: Node3D


func _init(equipped: Dictionary, min_size := Vector2(500, 500)) -> void:
	stretch = true
	custom_minimum_size = min_size
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)

	var stage := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.6
	disc.bottom_radius = 1.7
	disc.height = 0.15
	stage.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = UiTheme.CREAM
	stage.material_override = mat
	stage.position = Vector3(0, -0.08, 0)
	vp.add_child(stage)

	_pivot = Node3D.new()
	_pivot.rotation.y = -0.8
	vp.add_child(_pivot)
	rider = RiderVisual.new(equipped)
	_pivot.add_child(rider)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.2
	vp.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.9, 0.8)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var cam := Camera3D.new()
	cam.transform = Transform3D(Basis(), Vector3(0, 1.7, 3.6)).looking_at(Vector3(0, 0.9, 0))
	cam.fov = 40
	vp.add_child(cam)


var _display_hat: Node3D


func set_equipped(equipped: Dictionary, helmet_only := false) -> void:
	if is_instance_valid(_display_hat):
		_pivot.remove_child(_display_hat)
		_display_hat.queue_free()
		_display_hat = null
	rider.apply(equipped)
	rider.visible = not helmet_only
	if helmet_only and rider.head.get_child_count():
		_display_hat = rider.head.get_child(0).duplicate()
		_pivot.add_child(_display_hat)
		_display_hat.position = Vector3.UP * 0.92
		_display_hat.scale = _display_hat.scale * 1.75


func _process(delta: float) -> void:
	_pivot.rotation.y += delta * spin_speed
	rider.idle(delta)
