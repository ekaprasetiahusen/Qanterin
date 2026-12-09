extends SceneTree
## Cetak struktur node model .glb (nama, posisi, material, animasi). Contoh:
##   CEK=res://assets/models/pack/bus.glb godot --headless --path . -s tests/cek_aset.gd
func _init() -> void:
	for p in (OS.get_environment("CEK").split(",") if OS.get_environment("CEK") != "" else ["res://assets/models/pack/rumah_1.glb"]):
		var n: Node = (load(p) as PackedScene).instantiate()
		print("== ", p)
		_dump(n, "")
		var ap := n.find_children("*", "AnimationPlayer", true, false)
		if ap.size() > 0:
			print("  anims: ", (ap[0] as AnimationPlayer).get_animation_list())
		var sk := n.find_children("*", "Skeleton3D", true, false)
		if sk.size() > 0:
			var s: Skeleton3D = sk[0]
			print("  bones: ", s.get_bone_count(), " head idx ", s.find_bone("Head"))
		n.free()
	quit()
func _dump(n: Node, ind: String) -> void:
	var extra := ""
	if n is Node3D:
		extra = str((n as Node3D).transform.origin) + " s" + str((n as Node3D).scale)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var mats := []
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			mats.append(m.resource_name if m else "-")
		extra += " mats " + str(mats)
	print(ind, n.name, " <", n.get_class(), "> ", extra)
	for c in n.get_children():
		_dump(c, ind + "  ")