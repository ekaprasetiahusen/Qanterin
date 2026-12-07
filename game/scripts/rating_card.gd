extends Control
class_name RatingCard
## Kartu "Rating Kurir" gaya Play Store: angka besar, bintang, sebaran 5-1, ulasan terbaru.

signal closed
signal services_requested


func _ready() -> void:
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
	outer.add_theme_constant_override("separation", 14)
	margin.add_child(outer)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	var title := UiKit.title("RATING KURIR", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var fix := UiKit.button("Perbaiki Rating", Vector2(240, 60), 24)
	fix.pressed.connect(func() -> void: services_requested.emit())
	header.add_child(fix)
	var close := UiKit.button("Tutup", Vector2(140, 60), 24)
	close.pressed.connect(close_screen)
	header.add_child(close)
	outer.add_child(header)

	# Ringkasan: angka besar + bintang | batang sebaran.
	var summary := PanelContainer.new()
	outer.add_child(summary)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	summary.add_child(row)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(300, 0)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(left)
	var count := GameData.review_count()
	var big := UiKit.title("-" if count == 0 else Reviews.fmt(GameData.rating()), 84)
	big.add_theme_color_override("font_color", Color.WHITE)
	left.add_child(big)
	var stars := StarRow.new(GameData.rating(), 40)
	stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(stars)
	var reviews := UiKit.body("Belum ada rating" if count == 0 else "%d ulasan" % count, 22)
	reviews.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reviews.add_theme_color_override("font_color", UiTheme.CREAM)
	left.add_child(reviews)
	var gelar := GameData.courier_title()
	if gelar == "":
		gelar = "Gelar muncul setelah %d ulasan" % Reviews.TITLE_MIN_REVIEWS
	var gl := UiKit.body(gelar, 24)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.add_theme_color_override("font_color", UiTheme.YELLOW)
	left.add_child(gl)
	var total := UiKit.body("Total antar: %d" % GameData.total_deliveries, 18)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	left.add_child(total)

	var bars := VBoxContainer.new()
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	bars.add_theme_constant_override("separation", 10)
	row.add_child(bars)
	var most := maxi(1, count)   # panjang batang = persentase dari semua ulasan
	for s in range(5, 0, -1):
		bars.add_child(_bar_row(s, GameData.star_counts[s], most))

	# Ulasan terbaru.
	var recent := PanelContainer.new()
	recent.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(recent)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	recent.add_child(list)
	var rt := UiKit.title("Ulasan terbaru", 26)
	rt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	list.add_child(rt)
	if GameData.recent_reviews.is_empty():
		list.add_child(UiKit.body("Belum ada ulasan. Yuk antar pesanan pertamamu!", 20))
	for r: Dictionary in GameData.recent_reviews:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		var sr := StarRow.new(float(r["stars"]), 22)
		sr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(sr)
		var who := UiKit.body(String(r["name"]), 20)
		who.custom_minimum_size = Vector2(230, 0)
		who.add_theme_color_override("font_color", UiTheme.YELLOW)
		line.add_child(who)
		line.add_child(UiKit.body("\"%s\"" % r["text"], 20))
		list.add_child(line)


func _bar_row(stars: int, n: int, most: int) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := UiKit.body(str(stars), 22)
	l.custom_minimum_size = Vector2(20, 0)
	h.add_child(l)
	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size = Vector2(0, 18)
	bar.show_percentage = false
	bar.max_value = most
	bar.value = n
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiTheme.YELLOW
	fill.set_corner_radius_all(9)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.15)
	back.set_corner_radius_all(9)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	h.add_child(bar)
	var c := UiKit.body(str(n), 20)
	c.custom_minimum_size = Vector2(60, 0)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(c)
	return h


func close_screen() -> void:
	closed.emit()
	queue_free()
