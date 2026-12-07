extends Node
## Data progres pemain (autoload "GameData"), disimpan lokal di user://save.json.
## Tanpa login dan tanpa internet.

signal changed

const SAVE_PATH := "user://save.json"
const DELIVERIES_PER_LEVEL := 3
const MAX_LEVEL := 10

const UPGRADES := {
	"speed": {"name": "Mesin Ngebut", "desc": "Kecepatan maksimal +2,5 m/s", "max": 5, "base_cost": 20000},
	"brake": {"name": "Rem Pakem", "desc": "Rem lebih kuat, belok lebih lincah", "max": 5, "base_cost": 15000},
	"bag": {"name": "Tas Jumbo", "desc": "Bawa 1 pesanan lagi sekaligus", "max": 2, "base_cost": 50000},
}

var money := 0
var level := 1
var level_progress := 0          # pesanan sukses di level ini
var total_deliveries := 0        # termasuk yang gagal (untuk rating)
var total_stars := 0
var upgrades := {"speed": 0, "brake": 0, "bag": 0}

## Pengaturan: volume musik & efek (0-1), sensitivitas setir (0,5-1,5), getar.
var settings := {"music": 0.7, "sfx": 0.9, "steer": 1.0, "vibrate": true}


func _ready() -> void:
	load_game()


func rating() -> float:
	if total_deliveries == 0:
		return 0.0
	return float(total_stars) / float(total_deliveries)


func bag_capacity() -> int:
	return 1 + int(upgrades["bag"])


## Harga upgrade berikutnya, atau -1 kalau sudah maksimal.
func upgrade_cost(key: String) -> int:
	var lvl := int(upgrades[key])
	var info: Dictionary = UPGRADES[key]
	if lvl >= int(info["max"]):
		return -1
	return int(info["base_cost"]) * (lvl + 1)


func buy_upgrade(key: String) -> bool:
	var cost := upgrade_cost(key)
	if cost < 0 or money < cost:
		return false
	money -= cost
	upgrades[key] = int(upgrades[key]) + 1
	save_game()
	changed.emit()
	return true


## Catat pesanan sukses. Mengembalikan true kalau naik level.
func add_delivery(stars: int, earned: int) -> bool:
	money += earned
	total_deliveries += 1
	total_stars += stars
	level_progress += 1
	var leveled := false
	if level < MAX_LEVEL and level_progress >= DELIVERIES_PER_LEVEL:
		level += 1
		level_progress = 0
		leveled = true
	save_game()
	changed.emit()
	return leveled


## Pesanan gagal dihitung 1 bintang di rating.
func record_failure() -> void:
	total_deliveries += 1
	total_stars += 1
	save_game()
	changed.emit()


func save_game() -> void:
	var data := {
		"version": 1,
		"money": money,
		"level": level,
		"level_progress": level_progress,
		"total_deliveries": total_deliveries,
		"total_stars": total_stars,
		"upgrades": upgrades,
		"settings": settings,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Save rusak, mulai dari awal.")
		return
	var d: Dictionary = parsed
	money = int(d.get("money", 0))
	level = clampi(int(d.get("level", 1)), 1, MAX_LEVEL)
	level_progress = int(d.get("level_progress", 0))
	total_deliveries = int(d.get("total_deliveries", 0))
	total_stars = int(d.get("total_stars", 0))
	var up: Dictionary = d.get("upgrades", {})
	for key in upgrades.keys():
		upgrades[key] = clampi(int(up.get(key, 0)), 0, int(UPGRADES[key]["max"]))
	var st: Dictionary = d.get("settings", {})
	settings["music"] = clampf(float(st.get("music", 0.7)), 0.0, 1.0)
	settings["sfx"] = clampf(float(st.get("sfx", 0.9)), 0.0, 1.0)
	settings["steer"] = clampf(float(st.get("steer", 1.0)), 0.5, 1.5)
	settings["vibrate"] = bool(st.get("vibrate", true))
	changed.emit()


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	save_game()


## Reset progres (uang, level, upgrade). Pengaturan tetap.
func reset_progress() -> void:
	money = 0
	level = 1
	level_progress = 0
	total_deliveries = 0
	total_stars = 0
	upgrades = {"speed": 0, "brake": 0, "bag": 0}
	save_game()
	changed.emit()
