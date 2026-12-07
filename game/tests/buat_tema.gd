extends Node
## Membuat ulang assets/ui/tema_qanterin.tres dari UiTheme.make_theme().
## Jalankan dari folder game:  godot --headless --path . res://tests/buat_tema.tscn
func _ready() -> void:
	var err := ResourceSaver.save(UiTheme.make_theme(), "res://assets/ui/tema_qanterin.tres")
	print("tema disimpan: ", error_string(err))
	get_tree().quit()
