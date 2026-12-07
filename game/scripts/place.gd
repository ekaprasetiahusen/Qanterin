extends RefCounted
class_name Place
## Satu tempat di kota: warung (tempat jemput) atau rumah (tempat antar).

var title: String
var is_warung: bool
var zone: Area3D
var disc: MeshInstance3D
var label: Label3D


func pos() -> Vector3:
	return zone.global_position


## Tandai tempat ini sedang jadi tujuan (lingkaran zona tampil & nama menyala).
func set_active(active: bool) -> void:
	disc.visible = active
	label.modulate = Color(1, 0.9, 0.3) if active else Color(1, 1, 1, 0.55)
