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
var _browse := VBoxContainer.new()
var _detail := CenterContainer.new()
var _count := Label.new()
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
	bg.color = Color("#141a2a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	margin.add_child(_browse)
	_browse.add_theme_constant_override("separation", 16)
	margin.add_child(_detail)
	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	_detail.add_child(left)
	var back := UiKit.button("Kembali ke daftar", Vector2(260, 48), 22)
	back.pressed.connect(_show_list)
	left.add_child(back)
	_detail.hide()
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
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	var title := UiKit.title("GARASI GAYA", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_money_label = UiKit.body("", 26)
	_money_label.add_theme_color_override("font_color", UiTheme.YELLOW)
	_money_label.add_theme_stylebox_override("normal", _panel(Color("#202840"), Color("#374465"), 26))
	header.add_child(_money_label)
	var close := UiKit.button("Tutup", Vector2(140, 60), 24)
	close.pressed.connect(close_screen)
	header.add_child(close)
	_browse.add_child(header)

	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	for i in Catalog.TABS.size():
		var b := UiKit.button(String(Catalog.TABS[i]["name"]), Vector2(0, 54), 22)
		b.pressed.connect(_select_tab.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)
	_browse.add_child(tabs)
	_browse.add_child(_count)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_browse.add_child(scroll)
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


func _show_list() -> void:
	_detail.hide()
	_browse.show()


func _open_product(id: String) -> void:
	_select_item(id)
	_browse.hide()
	_detail.show()


func _select_tab(index: int) -> void:
	_show_list()
	_tab = index
	for i in _tab_buttons.size():
		var color := UiTheme.ORANGE if i == index else Color("#252e48")
		for state in ["normal", "hover", "pressed"]:
			_tab_buttons[i].add_theme_stylebox_override(state, _panel(color, color, 12))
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

	_count.text = "%s · %d item" % [Catalog.TABS[_tab].name, _grid.get_child_count()]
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


func _panel(fill: Color, edge: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _make_card(id: String) -> Button:
	return _product_card(id, Catalog.item(id).name, _status(id))


func _product_card(id: String, title: String, status: String) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(210, 170)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.tooltip_text = title
	var active := id == _selected
	var panel := _panel(Color("#2a3451") if active else Color("#20283f"), UiTheme.YELLOW if active else Color("#344264"), 18)
	for state in ["normal", "pressed", "hover"]:
		card.add_theme_stylebox_override(state, panel)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	var info := Catalog.item(id)
	var slot := String(info.get("slot", "layanan"))
	var glyph := id if slot == "kurir" else slot
	icon.texture = load("res://assets/ui/garasi/%s.svg" % glyph)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(64, 62)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if info.has("color"):
		icon.modulate = Color(info.color)
	stack.add_child(icon)
	var name_label := UiKit.body(title, 23)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(name_label)
	var badge := UiKit.body(status, 18)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tint := Color("#64deb0") if status == "Dipakai" else (Color("#87b6ff") if status == "Dimiliki" else UiTheme.YELLOW)
	badge.add_theme_stylebox_override("normal", _panel(tint, tint, 18))
	badge.add_theme_color_override("font_color", Color("#131927"))
	stack.add_child(badge)
	card.pressed.connect(_open_product.bind(id))
	return card


## Buka langsung tab Layanan (dari kartu Rating Kurir).
func open_services() -> void:
	for i in Catalog.TABS.size():
		if Catalog.TABS[i].get("services", false):
			_select_tab(i)


func _make_service_card(id: String) -> Button:
	var usable := GameData.service_usable(id)
	var status := "Rp " + Hud.rupiah(GameData.service_price(id)) if usable else "Belum bisa dipakai"
	return _product_card(id, Reviews.SERVICES[id].name, status)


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
