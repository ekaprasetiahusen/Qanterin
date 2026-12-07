extends CenterContainer
class_name SettingsPanel
## Panel Pengaturan: volume musik, volume efek, sensitivitas setir, getar, lalu lintas.
## Dipakai di menu utama dan menu pause. Tersimpan otomatis.

signal closed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.animate_in(self)
	mouse_filter = Control.MOUSE_FILTER_STOP  # blokir sentuhan ke belakang panel

	var panel := PanelContainer.new()
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)

	box.add_child(UiKit.title("PENGATURAN"))
	box.add_child(_slider_row("Musik", "music", 0.0, 1.0, func(_v: float) -> void: Sound.apply_volumes()))
	box.add_child(_slider_row("Efek suara", "sfx", 0.0, 1.0, func(_v: float) -> void:
		Sound.apply_volumes()
		Sound.play("klik")))
	box.add_child(_slider_row("Sensitivitas setir", "steer", 0.5, 1.5, func(_v: float) -> void: pass))

	var vib := CheckButton.new()
	vib.text = "Getar saat menabrak"
	vib.button_pressed = bool(GameData.settings["vibrate"])
	vib.focus_mode = Control.FOCUS_NONE
	vib.toggled.connect(func(on: bool) -> void:
		GameData.set_setting("vibrate", on)
		if on:
			Input.vibrate_handheld(80))
	box.add_child(vib)

	# Lalu lintas: Sepi untuk HP yang berat, Ramai untuk kota yang hidup.
	var traffic_row := HBoxContainer.new()
	traffic_row.add_theme_constant_override("separation", 12)
	var tl := Label.new()
	tl.text = "Lalu lintas"
	tl.custom_minimum_size = Vector2(260, 0)
	traffic_row.add_child(tl)
	var group := ButtonGroup.new()
	for i in 3:
		var b := UiKit.button(["Sepi", "Normal", "Ramai"][i], Vector2(140, 52), 22)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = int(GameData.settings["traffic"]) == i
		b.pressed.connect(GameData.set_setting.bind("traffic", i))
		traffic_row.add_child(b)
	box.add_child(traffic_row)

	var close := UiKit.button("Simpan & Tutup", Vector2(320, 72))
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	box.add_child(close)


func _slider_row(label_text: String, key: String, min_v: float, max_v: float, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(260, 0)
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = 0.05
	slider.value = float(GameData.settings[key])
	slider.custom_minimum_size = Vector2(360, 48)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	var value_lbl := Label.new()
	value_lbl.custom_minimum_size = Vector2(80, 0)
	value_lbl.text = "%d%%" % roundi(slider.value * 100.0)
	slider.value_changed.connect(func(v: float) -> void:
		GameData.settings[key] = v
		value_lbl.text = "%d%%" % roundi(v * 100.0)
		on_change.call(v))
	slider.drag_ended.connect(func(_changed: bool) -> void: GameData.save_game())
	row.add_child(slider)
	row.add_child(value_lbl)
	return row
