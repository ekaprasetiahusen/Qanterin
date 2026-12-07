extends Control
## Menu utama Qanterin: logo, motor 3D berputar, statistik pemain, dan tombol.

const GAME_SCENE := "res://scenes/main.tscn"

var _pivot: Node3D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	margin.add_child(row)

	row.add_child(_build_showcase())

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 14)
	row.add_child(col)

	var logo_row := HBoxContainer.new()
	logo_row.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_row.add_theme_constant_override("separation", 18)
	var icon := TextureRect.new()
	icon.texture = load("res://icon.svg")
	icon.custom_minimum_size = Vector2(110, 110)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo_row.add_child(icon)
	var title := Label.new()
	title.text = "QANTERIN"
	title.add_theme_font_size_override("font_size", 92)
	title.add_theme_color_override("font_outline_color", Color("5a1e00"))
	title.add_theme_constant_override("outline_size", 18)
	logo_row.add_child(title)
	col.add_child(logo_row)

	var tagline := Label.new()
	tagline.text = "Pesanan panas, antar secepat kilat!"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 30)
	tagline.add_theme_color_override("font_color", UiTheme.YELLOW)
	tagline.add_theme_color_override("font_outline_color", Color("5a1e00"))
	tagline.add_theme_constant_override("outline_size", 8)
	col.add_child(tagline)

	var stats := Label.new()
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 22)
	stats.add_theme_color_override("font_color", UiTheme.CREAM)
	var rating := "-" if GameData.total_deliveries == 0 else "%.1f" % GameData.rating()
	stats.text = "Dompet Rp %s   •   Level %d   •   Rating %s" % [Hud.rupiah(GameData.money), GameData.level, rating]
	col.add_child(stats)

	col.add_child(_spacer(10))
	var fresh := GameData.total_deliveries == 0 and GameData.money == 0
	var play := UiKit.button("MULAI ANTAR!" if fresh else "LANJUT ANTAR!", Vector2(420, 92), 40)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(func() -> void: get_tree().change_scene_to_file(GAME_SCENE))
	col.add_child(play)

	var small := HBoxContainer.new()
	small.alignment = BoxContainer.ALIGNMENT_CENTER
	small.add_theme_constant_override("separation", 16)
	var how := UiKit.button("Cara Main", Vector2(200, 64), 24)
	how.pressed.connect(_show_how_to_play)
	var settings := UiKit.button("Pengaturan", Vector2(200, 64), 24)
	settings.pressed.connect(func() -> void: add_child(SettingsPanel.new()))
	var quit := UiKit.button("Keluar", Vector2(160, 64), 24)
	quit.pressed.connect(func() -> void: get_tree().quit())
	small.add_child(how)
	small.add_child(settings)
	small.add_child(quit)
	col.add_child(small)

	var version := Label.new()
	version.text = "v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0")
	version.add_theme_font_size_override("font_size", 18)
	version.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.position -= Vector2(20, 10)
	add_child(version)

	Sound.set_engine(false)
	Sound.play_music()


func _process(delta: float) -> void:
	if _pivot:
		_pivot.rotation.y += delta * 0.6


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _build_background() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color("ffb21f"))
	grad.set_color(1, Color("e8441a"))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(1, 1)
	var bg := TextureRect.new()
	bg.texture = tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Garis-garis kecepatan dekoratif.
	for i in 6:
		var line := ColorRect.new()
		line.color = Color(1, 0.95, 0.85, 0.12)
		line.size = Vector2(260 + i * 40, 10)
		line.position = Vector2(-40 + (i % 3) * 30, 120 + i * 90)
		add_child(line)


## Motor + kurir 3D berputar di panggung bundar.
func _build_showcase() -> Control:
	var container := SubViewportContainer.new()
	container.stretch = true
	container.custom_minimum_size = Vector2(500, 500)
	container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	container.add_child(vp)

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
	_pivot.add_child(load("res://assets/models/motor.glb").instantiate())
	_pivot.add_child(load("res://assets/models/kurir.glb").instantiate())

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
	return container


func _show_how_to_play() -> void:
	var parts := UiKit.overlay(self)
	var root: Control = parts[0]
	var box: VBoxContainer = parts[1]
	box.add_child(UiKit.title("CARA MAIN"))
	box.add_child(UiKit.body(UiKit.how_to_play_text()))
	var ok := UiKit.button("Siap, Gas!", Vector2(280, 70))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(root.queue_free)
	box.add_child(ok)


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
