extends Control
## Menu utama Qanterin: logo, motor 3D berputar, statistik pemain, dan tombol.

const GAME_SCENE := "res://scenes/main.tscn"

var _showcase: Showcase
var _stats: Button
var _stats_stars: StarRow
var _quest_dot: Panel
var _screen: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.fade_in_screen.call_deferred(self)
	_build_background()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	margin.add_child(row)

	_showcase = Showcase.new(GameData.equipped)
	row.add_child(_showcase)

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

	# Statistik bisa disentuh untuk membuka kartu Rating Kurir.
	var stats := UiKit.button("", Vector2(0, 44), 22)
	_stats = stats
	stats.flat = true
	stats.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		stats.add_theme_color_override(c, UiTheme.CREAM)
	stats.pressed.connect(_open_screen.bind(RatingCard))
	var stats_row := HBoxContainer.new()
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_stats_stars = StarRow.new(0.0, 20)
	_stats_stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats_row.add_child(_stats_stars)
	stats_row.add_child(stats)
	col.add_child(stats_row)

	col.add_child(_spacer(10))
	var fresh := GameData.total_deliveries == 0 and GameData.money == 0
	var play := UiKit.button("MULAI ANTAR!" if fresh else "LANJUT ANTAR!", Vector2(420, 92), 40)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(func() -> void: get_tree().change_scene_to_file(GAME_SCENE))
	col.add_child(play)

	var mid := HBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 16)
	var profile := UiKit.button("Profil", Vector2(160, 70), 26)
	profile.pressed.connect(_open_screen.bind(ProfileScreen))
	mid.add_child(profile)
	var shop := UiKit.button("Garasi Gaya", Vector2(220, 70), 26)
	shop.pressed.connect(_open_screen.bind(GarasiGaya))
	mid.add_child(shop)
	var quest := UiKit.button("Quest & Pass", Vector2(220, 70), 26)
	quest.pressed.connect(_open_screen.bind(QuestPassScreen))
	_quest_dot = _make_dot()
	quest.add_child(_quest_dot)
	mid.add_child(quest)
	col.add_child(mid)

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

	_refresh()
	GameData.changed.connect(_refresh)   # rating & dompet selalu terkini
	Sound.set_engine(false)
	Sound.play_music()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(_screen):
			_screen.call("close_screen")
		else:
			get_tree().quit()


## Perbarui statistik, motor di panggung, dan titik merah hadiah.
func _refresh() -> void:
	var rating := "Belum ada rating" if GameData.review_count() == 0 \
		else "%s (%d)" % [Reviews.fmt(GameData.rating()), GameData.review_count()]
	_stats.text = "%s  •  Rp %s  •  Lv %d  •  %s  ›" % [GameData.courier_name, Hud.rupiah(GameData.money), GameData.level, rating]
	_stats_stars.value = GameData.rating()
	_showcase.set_equipped(GameData.equipped)
	_quest_dot.visible = GameData.has_unclaimed()


## Buka Garasi Gaya / Quest & Pass sebagai layar penuh di atas menu.
func _open_screen(screen_class: Variant) -> void:
	if is_instance_valid(_screen):
		return
	_screen = screen_class.new()
	_screen.connect("closed", _refresh)
	if _screen.has_signal("services_requested"):
		_screen.connect("services_requested", _open_services)
	add_child(_screen)


## Dari kartu Rating Kurir: "Perbaiki Rating" membuka tab Layanan di Garasi Gaya.
func _open_services() -> void:
	_screen.call("close_screen")
	_screen = null
	_open_screen(GarasiGaya)
	(_screen as GarasiGaya).open_services()


func _make_dot() -> Panel:
	var dot := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("e8231a")
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(3)
	sb.border_color = Color.WHITE
	dot.add_theme_stylebox_override("panel", sb)
	dot.size = Vector2(24, 24)
	dot.position = Vector2(204, -8)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dot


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
