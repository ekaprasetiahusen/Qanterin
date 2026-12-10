extends Control
class_name GarasiGaya
## Toko skin "Garasi Gaya": pilih item, lihat pratinjau 3D, beli dengan uang game, pakai.
## Semua item hanya kosmetik. Daftar item ada di Catalog.

signal closed

var _showcase: Showcase
var _money_label: Label
var _grid: GridContainer
var _tab_buttons: Array[Button] = []
var _tab := 0
var _selected := ""
var _sel_name: Label
var _sel_info: Label
var _action: Button
var _palette := HBoxContainer.new()
var _color := ""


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
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	margin.add_child(row)

	# Kiri: pratinjau + tombol aksi untuk item terpilih.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(left)
	_showcase = Showcase.new(GameData.equipped, Vector2(390, 335))
	left.add_child(_showcase)
	_sel_name = UiKit.title("", 30)
	left.add_child(_sel_name)
	_sel_info = UiKit.body("", 22)
	_sel_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sel_info.add_theme_color_override("font_color", UiTheme.CREAM)
	left.add_child(_sel_info)
	_palette.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(_palette)
	_action = UiKit.button("", Vector2(340, 72), 28)
	_action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_action.pressed.connect(_on_action)
	left.add_child(_action)

	# Kanan: judul, tab kategori, kartu item.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	var title := UiKit.title("GARASI GAYA", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_money_label = UiKit.body("", 26)
	_money_label.add_theme_color_override("font_color", UiTheme.YELLOW)
	header.add_child(_money_label)
	var close := UiKit.button("Tutup", Vector2(140, 60), 24)
	close.pressed.connect(close_screen)
	header.add_child(close)
	right.add_child(header)

	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	for i in Catalog.TABS.size():
		var b := UiKit.button(String(Catalog.TABS[i]["name"]), Vector2(0, 54), 22)
		b.pressed.connect(_select_tab.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)
	right.add_child(tabs)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_grid)

	_select_tab(0)


func close_screen() -> void:
	closed.emit()
	queue_free()


func _select_tab(index: int) -> void:
	_tab = index
	for i in _tab_buttons.size():
		_tab_buttons[i].modulate = Color.WHITE if i == index else Color(0.75, 0.75, 0.8)
	if Catalog.TABS[index].get("services", false):
		_select_item(String(Reviews.SERVICES.keys()[0]))
		return
	var slots: Array = Catalog.TABS[index]["slots"]
	var first := String(GameData.equipped.get(slots[0], ""))
	if first == "":
		first = Catalog.items_in_slots(slots)[0]
	_select_item(first)


func _select_item(id: String) -> void:
	_selected = id
	_color = GameData.helmet_color(id)
	if Reviews.SERVICES.has(id):
		_showcase.set_equipped(GameData.equipped)
		_refresh()
		return
	_preview()
	_refresh()


func _preview() -> void:
	var id := _selected
	var preview := GameData.equipped.duplicate()
	preview[Catalog.item(id)["slot"]] = id
	preview["preview_color"] = _color
	_showcase.set_equipped(preview, Catalog.item(id).get("slot") == "kepala")


func _status(id: String) -> String:
	var info := Catalog.item(id)
	if GameData.equipped.get(info["slot"], "") == id:
		return "Dipakai"
	if GameData.owns(id):
		return "Dimiliki"
	if info.get("reward", "") == "pass":
		return "Hadiah Pass"
	if info.get("reward", "") == "streak":
		return "Hadiah Beruntun"
	return "Rp " + Hud.rupiah(int(info["price"]))


func _refresh() -> void:
	for child in _palette.get_children():
		_palette.remove_child(child)
		child.queue_free()
	var choices := GameData.helmet_palette(_selected)
	_palette.visible = not choices.is_empty()
	for label in choices:
		var hex := String(choices[label])
		var button := UiKit.button(("✓ " if hex == _color else "") + String(label), Vector2(120, 46), 19)
		var sample := GradientTexture2D.new()
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color(hex), Color(hex)])
		sample.gradient = gradient
		sample.width = 18
		sample.height = 18
		button.icon = sample
		button.pressed.connect(_choose_color.bind(hex))
		_palette.add_child(button)
	_money_label.text = "Dompet Rp " + Hud.rupiah(GameData.money)
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	if Catalog.TABS[_tab].get("services", false):
		for id: String in Reviews.SERVICES:
			_grid.add_child(_make_service_card(id))
	else:
		for id in Catalog.items_in_slots(Catalog.TABS[_tab]["slots"]):
			_grid.add_child(_make_card(id))

	if Reviews.SERVICES.has(_selected):
		var svc: Dictionary = Reviews.SERVICES[_selected]
		var price := GameData.service_price(_selected)
		_sel_name.text = String(svc["name"])
		_sel_info.text = "%s\nRating sekarang: %s (%d ulasan)" % [svc["desc"], GameData.rating_text(), GameData.review_count()]
		_action.text = "Beli & Pakai Rp " + Hud.rupiah(price)
		_action.disabled = GameData.money < price or not GameData.service_usable(_selected)
		return

	var info := Catalog.item(_selected)
	var slot := String(info["slot"])
	_sel_name.text = String(info["name"])
	_sel_info.text = "%s  •  %s" % [Catalog.SLOTS[slot]["name"], _status(_selected)]
	if info.has("pasangan"):
		_sel_info.text += "\nGratis saat memiliki " + String(Catalog.item(info.pasangan).name)
	elif info.has("bonus_helm"):
		_sel_info.text += "\nTermasuk " + String(Catalog.item(info.bonus_helm).name)
	var equipped: bool = GameData.equipped.get(slot, "") == _selected
	_action.disabled = false
	if equipped and Catalog.SLOTS[slot]["optional"]:
		_action.text = "Lepas"
	elif equipped and _color != GameData.helmet_color(_selected):
		_action.text = "Simpan warna"
	elif equipped:
		_action.text = "Sedang Dipakai"
		_action.disabled = true
	elif GameData.owns(_selected):
		_action.text = "Pakai"
	elif info.has("reward"):
		_action.text = "Dapatkan di Quest & Pass" if info["reward"] == "pass" else "Hadiah 7 hari beruntun"
		_action.disabled = true
	else:
		_action.text = "Beli Rp " + Hud.rupiah(int(info["price"]))
		_action.disabled = GameData.money < int(info["price"])


func _make_card(id: String) -> Button:
	var info := Catalog.item(id)
	var card := UiKit.button("%s\n%s" % [info["name"], _status(id)], Vector2(220, 104), 20)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1, 1, 1, 0.08)
	normal.set_corner_radius_all(16)
	normal.set_border_width_all(4 if id == _selected else 2)
	normal.border_color = UiTheme.YELLOW if id == _selected else Color(1, 1, 1, 0.2)
	if GameData.equipped.get(info["slot"], "") == id:
		normal.bg_color = Color(UiTheme.ORANGE, 0.45)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		card.add_theme_stylebox_override(state, normal)
	if not GameData.owns(id) and info.has("reward"):
		card.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	if info.has("color"):
		var swatch := ColorRect.new()
		swatch.color = Color(String(info["color"]))
		swatch.size = Vector2(26, 26)
		swatch.position = Vector2(10, 10)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(swatch)
	card.pressed.connect(_select_item.bind(id))
	return card


## Buka langsung tab Layanan (dari kartu Rating Kurir).
func open_services() -> void:
	for i in Catalog.TABS.size():
		if Catalog.TABS[i].get("services", false):
			_select_tab(i)


func _make_service_card(id: String) -> Button:
	var usable := GameData.service_usable(id)
	var status := "Rp " + Hud.rupiah(GameData.service_price(id)) if usable else "Belum bisa dipakai"
	var card := UiKit.button("%s\n%s" % [Reviews.SERVICES[id]["name"], status], Vector2(220, 104), 20)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1, 1, 1, 0.08)
	normal.set_corner_radius_all(16)
	normal.set_border_width_all(4 if id == _selected else 2)
	normal.border_color = UiTheme.YELLOW if id == _selected else Color(1, 1, 1, 0.2)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		card.add_theme_stylebox_override(state, normal)
	card.pressed.connect(_select_item.bind(id))
	return card


## Item Layanan dipakai langsung, jadi minta konfirmasi dulu.
func _confirm_service() -> void:
	var id := _selected
	var parts := UiKit.overlay(self)
	var root: Control = parts[0]
	var box: VBoxContainer = parts[1]
	box.add_child(UiKit.title(String(Reviews.SERVICES[id]["name"])))
	var what := "Hapus 1 ulasan terburuk dari rating %s (%d ulasan)?" if id == "kupon_maaf" \
		else "Reset rating %s (%d ulasan) jadi \"Belum ada rating\"?"
	var body := UiKit.body((what % [GameData.rating_text(), GameData.review_count()]) \
		+ "\nHarga Rp %s. Tidak bisa dibatalkan." % Hud.rupiah(GameData.service_price(id)))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	var no := UiKit.button("Batal", Vector2(200, 66))
	no.pressed.connect(root.queue_free)
	var yes := UiKit.button("Ya, Pakai", Vector2(220, 66))
	yes.pressed.connect(func() -> void:
		root.queue_free()
		if GameData.use_service(id):
			Sound.play("sukses")
		_refresh())
	row.add_child(no)
	row.add_child(yes)
	box.add_child(row)


func _choose_color(hex: String) -> void:
	_color = hex
	_preview()
	_refresh()


func _on_action() -> void:
	if Reviews.SERVICES.has(_selected):
		_confirm_service()
		return
	var info := Catalog.item(_selected)
	var slot := String(info["slot"])
	if GameData.equipped.get(slot, "") == _selected:
		GameData.unequip(slot)
	elif GameData.owns(_selected):
		GameData.equip(_selected)
	elif GameData.buy_item(_selected):
		Sound.play("sukses")
	if _color != "" and GameData.owns(_selected):
		GameData.set_helmet_color(_selected, _color)
	_select_item(_selected)
