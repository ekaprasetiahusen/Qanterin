extends Control
class_name ProfileScreen
## Layar "Profil Kurir": nama, tampilan 3D, gelar, level, rating, statistik, koleksi, lencana.
## Dibuka dari menu utama dan menu pause.

signal closed

var _name_edit: LineEdit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.animate_in(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = UiTheme.NAVY
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	margin.add_child(outer)

	var header := HBoxContainer.new()
	var title := UiKit.title("PROFIL KURIR", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := UiKit.button("Tutup", Vector2(140, 60), 24)
	close.pressed.connect(close_screen)
	header.add_child(close)
	outer.add_child(header)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 20)
	outer.add_child(row)
	row.add_child(_build_card())
	row.add_child(_build_details())


func close_screen() -> void:
	if _name_edit and _name_edit.text.strip_edges() != GameData.courier_name:
		GameData.set_courier_name(_name_edit.text)
	closed.emit()
	queue_free()


## Kiri: kartu identitas kurir.
func _build_card() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var preview := Showcase.new(GameData.equipped, Vector2(340, 250))
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(preview)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	_name_edit = LineEdit.new()
	_name_edit.text = GameData.courier_name
	_name_edit.max_length = GameData.NAME_MAX
	_name_edit.placeholder_text = "Nama kurir"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.add_theme_font_size_override("font_size", 26)
	_name_edit.text_submitted.connect(func(t: String) -> void:
		GameData.set_courier_name(t)
		_name_edit.text = GameData.courier_name)
	name_row.add_child(_name_edit)
	var save := UiKit.button("Simpan", Vector2(110, 52), 20)
	save.pressed.connect(func() -> void:
		GameData.set_courier_name(_name_edit.text)
		_name_edit.text = GameData.courier_name
		_name_edit.release_focus())
	name_row.add_child(save)
	box.add_child(name_row)

	var gelar := GameData.courier_title()
	var gl := UiKit.body(gelar if gelar != "" else "Gelar muncul setelah %d ulasan" % Reviews.TITLE_MIN_REVIEWS, 22)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.add_theme_color_override("font_color", UiTheme.YELLOW)
	box.add_child(gl)

	var lvl := UiKit.body("Level %d" % GameData.level + ("  (MAKS)" if GameData.level >= GameData.MAX_LEVEL else
		"  •  %d/%d antar ke level %d" % [GameData.level_progress, GameData.DELIVERIES_PER_LEVEL, GameData.level + 1]), 20)
	lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lvl)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 16)
	bar.show_percentage = false
	bar.max_value = GameData.DELIVERIES_PER_LEVEL
	bar.value = GameData.DELIVERIES_PER_LEVEL if GameData.level >= GameData.MAX_LEVEL else GameData.level_progress
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiTheme.ORANGE
	fill.set_corner_radius_all(8)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.15)
	back.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	box.add_child(bar)

	var rating_row := HBoxContainer.new()
	rating_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rating_row.add_theme_constant_override("separation", 10)
	rating_row.add_child(StarRow.new(GameData.rating(), 28))
	var count := GameData.review_count()
	rating_row.add_child(UiKit.body("Belum ada rating" if count == 0 else "%s  (%d ulasan)" % [Reviews.fmt(GameData.rating()), count], 22))
	box.add_child(rating_row)
	return panel


## Kanan: statistik, koleksi, lencana (bisa digulir).
func _build_details() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)

	var s := GameData.stats
	box.add_child(_section("Statistik"))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	var play := int(s["play_time"])
	var fastest := float(s["fastest"])
	for pair in [
		["Total antar", str(GameData.total_deliveries)],
		["Sukses", str(s["success"])],
		["Telat", str(s["late"])],
		["Tepat waktu", "%d%%" % GameData.on_time_percent()],
		["Total uang", "Rp " + Hud.rupiah(int(s["money_earned"]))],
		["Jarak tempuh", "%s km" % ("%.1f" % (float(s["distance"]) / 1000.0)).replace(".", ",")],
		["Waktu main", "%d jam %d mnt" % [play / 3600, (play / 60) % 60]],
		["Antar tercepat", "-" if fastest <= 0.0 else "%d detik" % roundi(fastest)],
		["Rekor bintang 5", "%dx beruntun" % int(s["best_five_run"])],
		["Rekor tanpa nabrak", "%dx beruntun" % int(s["best_clean_run"])],
		["Tabrakan", str(s["crashes"])],
		["Bintang 5", "%dx" % int(s["five_total"])],
		["Warung favorit", GameData.favorite("warungs")],
		["Pelanggan setia", GameData.favorite("customers")],
	]:
		var k := UiKit.body(pair[0], 18)
		k.add_theme_color_override("font_color", UiTheme.CREAM)
		grid.add_child(k)
		var v := UiKit.body(pair[1], 19)
		v.add_theme_color_override("font_color", Color.WHITE)
		grid.add_child(v)
	box.add_child(grid)

	box.add_child(_section("Koleksi"))
	var col := UiKit.body("Item Garasi Gaya %d/%d   •   Pass tingkat %d/%d   •   Quest beruntun %d hari" % [
		GameData.owned.size(), Catalog.ITEMS.size(), GameData.pass_tier(), Quests.PASS_TIERS, GameData.streak], 19)
	box.add_child(col)

	box.add_child(_section("Lencana  %d/%d" % [Badges.earned_count(), Badges.LIST.size()]))
	var badges := GridContainer.new()
	badges.columns = 4
	badges.add_theme_constant_override("h_separation", 10)
	badges.add_theme_constant_override("v_separation", 10)
	for b: Dictionary in Badges.LIST:
		badges.add_child(_badge(b))
	box.add_child(badges)
	return panel


func _section(text: String) -> Label:
	var l := UiKit.title(text, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _badge(b: Dictionary) -> Control:
	var got := Badges.earned(b)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(170, 92)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.bg_color = Color(UiTheme.ORANGE, 0.55) if got else Color(1, 1, 1, 0.06)
	sb.set_border_width_all(2)
	sb.border_color = UiTheme.YELLOW if got else Color(1, 1, 1, 0.15)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var head := UiKit.body(String(b["name"]), 18)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_color_override("font_color", UiTheme.YELLOW if got else Color(1, 1, 1, 0.55))
	v.add_child(head)
	var desc := UiKit.body(String(b["desc"]), 14)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_color_override("font_color", Color(1, 1, 1, 0.85 if got else 0.45))
	v.add_child(desc)
	if not got:
		var val := GameData.badge_value(String(b["stat"]))
		var target := float(b["target"])
		var prog := UiKit.body("%d%%" % roundi(clampf(val / target, 0.0, 1.0) * 100.0), 14)
		prog.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		prog.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
		v.add_child(prog)
	return p
