extends Node3D
class_name RiderVisual
## Merakit motor + kurir dari item yang dipakai (lihat Catalog).
## Dipakai di dalam game, di menu utama, dan di pratinjau Garasi Gaya.

var equipped := {}

## Material yang sudah dicat disimpan & dipakai ulang (hemat memori, tidak dibuat ulang tiap ganti item).
static var _painted := {}


func _init(p_equipped: Dictionary = {}) -> void:
	if not p_equipped.is_empty():
		apply(p_equipped)


func apply(p_equipped: Dictionary) -> void:
	equipped = p_equipped.duplicate()
	for c in get_children():
		remove_child(c)
		c.queue_free()

	var colors := {}
	for slot: String in equipped:
		var info := Catalog.item(String(equipped[slot]))
		if info.has("color"):
			colors[slot] = Color(String(info["color"]))

	var models: Array[String] = []
	models.append_array(Catalog.BASE_MODELS)
	for slot: String in equipped:
		var info := Catalog.item(String(equipped[slot]))
		var model := String(info.get("model", ""))
		if model != "":
			models.append(model)

	for model in models:
		var path := "res://assets/models/%s.glb" % model
		if not ResourceLoader.exists(path):
			push_warning("Model tidak ada: " + path)
			continue
		var node: Node = (load(path) as PackedScene).instantiate()
		add_child(node)
		_paint(node, colors)


## Ganti warna permukaan yang materialnya terdaftar di Catalog.PAINT.
func _paint(node: Node, colors: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat == null:
				continue
			var slot: String = Catalog.PAINT.get(mat.resource_name, "")
			if slot == "" or not colors.has(slot):
				continue
			var c: Color = colors[slot]
			var key := "%s:%s" % [mat.resource_name, c.to_html()]
			if not _painted.has(key):
				var m := mat.duplicate() as BaseMaterial3D
				if m == null:
					continue
				m.albedo_color = c
				# Item emas sedikit mengilap.
				if c.is_equal_approx(Color("e8b923")):
					m.metallic = 0.7
					m.roughness = 0.3
				_painted[key] = m
			mi.set_surface_override_material(i, _painted[key])
	for child in node.get_children():
		_paint(child, colors)
