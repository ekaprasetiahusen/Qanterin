extends Control
class_name QuestPassScreen
## Layar "Quest & Pass": kiri 3 quest harian, kanan lajur 30 tingkat Qanterin Pass.

signal closed

var _quest_box: VBoxContainer
var _streak_label: Label
var _toast: Label
var _pass_info: Label
var _xp_bar: ProgressBar
var _tiers: HBoxContainer
var _premium_btn: Button
var _scroll: ScrollContainer


func _ready() -> void:
	GameData.ensure_daily()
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
	var title := UiKit.title("QUEST & PASS", 40)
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

	# --- Kiri: quest harian ---
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(440, 0)
	row.add_child(left_panel)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left_panel.add_child(left)
	left.add_child(UiKit.title("Quest Harian", 30))
	_streak_label = UiKit.body("", 20)
	_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_streak_label.add_theme_color_override("font_color", UiTheme.CREAM)
	left.add_child(_streak_label)
	_quest_box = VBoxContainer.new()
	_quest_box.add_theme_constant_override("separation", 10)
	left.add_child(_quest_box)

	# --- Kanan: Pass ---
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.clip_contents = true
	row.add_child(right_panel)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right_panel.add_child(right)
	right.add_child(UiKit.title("Qanterin Pass: %s" % Quests.PASS_NAME, 30))
	_pass_info = UiKit.body("", 20)
	_pass_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pass_info.add_theme_color_override("font_color", UiTheme.CREAM)
	right.add_child(_pass_info)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 26)
	_xp_bar.show_percentage = false
	_xp_bar.max_value = Quests.XP_PER_TIER
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiTheme.YELLOW
	fill.set_corner_radius_all(10)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.15)
	back.set_corner_radius_all(10)
	_xp_bar.add_theme_stylebox_override("fill", fill)
	_xp_bar.add_theme_stylebox_override("background", back)
	right.add_child(_xp_bar)

	var lanes := HBoxContainer.new()
	lanes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(lanes)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 8)
	labels.add_child(_lane_label("", 30))
	labels.add_child(_lane_label("Gratis", 92))
	labels.add_child(_lane_label("Premium", 92))
	lanes.add_child(labels)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lanes.add_child(_scroll)
	_tiers = HBoxContainer.new()
	_tiers.add_theme_constant_override("separation", 8)
	_scroll.add_child(_tiers)

	_premium_btn = UiKit.button("", Vector2(0, 76), 20)
	_premium_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_premium_btn.pressed.connect(_on_premium)
	right.add_child(_premium_btn)

	_toast = UiKit.body("", 26)
	_toast.add_theme_color_override("font_color", UiTheme.YELLOW)
	_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.position.y -= 150
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)

	_refresh()
	# Gulir ke tingkat sekarang.
	await get_tree().process_frame
	_scroll.scroll_horizontal = maxi(0, (GameData.pass_tier() - 2) * 120)


func close_screen() -> void:
	closed.emit()
	queue_free()


func _lane_label(text: String, h: float) -> Label:
	var l := UiKit.body(text, 20)
	l.custom_minimum_size = Vector2(100, h)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", UiTheme.YELLOW)
	return l


func _show(text: String) -> void:
	_toast.text = text
	_toast.size = Vector2(get_viewport_rect().size.x, 0)
	_toast.position.x = 0
	_toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.5)


func _refresh() -> void:
	# Quest
	for c in _quest_box.get_children():
		_quest_box.remove_child(c)
		c.queue_free()
	for i in GameData.quests.size():
		_quest_box.add_child(_make_quest_row(i))
	var reroll := "Ganti quest: 1x gratis hari ini" if not GameData.reroll_used else "Ganti quest sudah dipakai hari ini"
	_streak_label.text = "Beruntun %d hari  •  %s" % [GameData.streak, reroll]

	# Pass
	var tier := GameData.pass_tier()
	var into := GameData.pass_xp - tier * Quests.XP_PER_TIER
	if tier >= Quests.PASS_TIERS:
		_pass_info.text = "Tingkat %d (MAKS)  •  sisa %d hari" % [tier, GameData.pass_days_left()]
		_xp_bar.value = Quests.XP_PER_TIER
	else:
		_pass_info.text = "Tingkat %d  •  %d/%d XP  •  sisa %d hari" % [
			tier, into, Quests.XP_PER_TIER, GameData.pass_days_left()]
		_xp_bar.value = into
	for c in _tiers.get_children():
		_tiers.remove_child(c)
		c.queue_free()
	for t in range(1, Quests.PASS_TIERS + 1):
		_tiers.add_child(_make_tier(t))
	if GameData.pass_premium:
		_premium_btn.text = "Pass Premium aktif. Terima kasih!"
		_premium_btn.disabled = true
	else:
		_premium_btn.text = "Beli Pass Premium %s\n(tersedia setelah rilis di Play Store)" % Quests.PASS_PRICE_TEXT
		_premium_btn.disabled = not PassStore.available()


func _make_quest_row(i: int) -> Control:
	var q: Dictionary = GameData.quests[i]
	var r: Dictionary = Quests.REWARDS[q["tier"]]
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.07)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	panel.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var name := UiKit.body("[%s] %s" % [String(q["tier"]).capitalize(), q["text"]], 19)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.show_percentage = false
	bar.max_value = int(q["target"])
	bar.value = int(q["progress"])
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiTheme.ORANGE
	fill.set_corner_radius_all(6)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.15)
	back.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	v.add_child(bar)
	var progress := _progress_text(q)
	var info := UiKit.body("%s   Hadiah: Rp %s + %d XP" % [progress, Hud.rupiah(int(r["money"])), int(r["xp"])], 16)
	info.add_theme_color_override("font_color", UiTheme.CREAM)
	v.add_child(info)

	var btn: Button
	if q["claimed"]:
		btn = UiKit.button("Selesai", Vector2(110, 56), 20)
		btn.disabled = true
	elif GameData.quest_done(q):
		btn = UiKit.button("Klaim", Vector2(110, 56), 22)
		btn.pressed.connect(_on_claim_quest.bind(i))
	else:
		btn = UiKit.button("Ganti", Vector2(110, 56), 20)
		btn.disabled = not GameData.can_reroll(i)
		btn.pressed.connect(_on_reroll.bind(i))
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(btn)
	return panel


func _progress_text(q: Dictionary) -> String:
	var p := int(q["progress"])
	var t := int(q["target"])
	match String(q["event"]):
		"earn":
			return "Rp %s/%s" % [Hud.rupiah(p), Hud.rupiah(t)]
		"play":
			return "%d/%d menit" % [p / 60, t / 60]
	return "%d/%d" % [p, t]


func _make_tier(t: int) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	var num := UiKit.body("Tk %d" % t, 20)
	num.custom_minimum_size = Vector2(112, 30)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.add_theme_color_override("font_color", UiTheme.YELLOW if t <= GameData.pass_tier() else Color(1, 1, 1, 0.5))
	col.add_child(num)
	col.add_child(_make_reward(t, false))
	col.add_child(_make_reward(t, true))
	return col


func _make_reward(t: int, premium: bool) -> Button:
	var reward: Variant = GameData.pass_reward(t, premium)
	var text := Quests.reward_text(reward)
	var b := UiKit.button(text, Vector2(112, 92), 17)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	var reached := t <= GameData.pass_tier()
	var item_reward := reward is String
	if reward == null:
		sb.bg_color = Color(1, 1, 1, 0.04)
		b.disabled = true
	elif GameData.pass_claimed(t, premium):
		sb.bg_color = Color(0.2, 0.55, 0.3, 0.6)
		b.text = text + "\n(diambil)"
		b.disabled = true
	elif GameData.can_claim_pass(t, premium):
		sb.bg_color = UiTheme.ORANGE
		sb.set_border_width_all(3)
		sb.border_color = UiTheme.YELLOW
		b.text = text + "\nKLAIM"
		b.pressed.connect(_on_claim_pass.bind(t, premium))
	else:
		sb.bg_color = Color(0.5, 0.35, 0.8, 0.35) if premium else Color(1, 1, 1, 0.1)
		if item_reward:
			sb.set_border_width_all(2)
			sb.border_color = UiTheme.YELLOW
		b.disabled = true
		if premium and not GameData.pass_premium and reached:
			b.text = text + "\n(Premium)"
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.75))
	return b


func _on_claim_quest(i: int) -> void:
	var msg := GameData.claim_quest(i)
	if msg != "":
		Sound.play("sukses")
		_show("Quest diklaim! " + msg)
	_refresh()


func _on_reroll(i: int) -> void:
	if GameData.reroll_quest(i):
		_show("Quest diganti!")
	_refresh()


func _on_claim_pass(t: int, premium: bool) -> void:
	var got := GameData.claim_pass(t, premium)
	if got != "":
		Sound.play("naik_level")
		_show("Hadiah tingkat %d: %s" % [t, got])
	_refresh()


func _on_premium() -> void:
	PassStore.purchase()
