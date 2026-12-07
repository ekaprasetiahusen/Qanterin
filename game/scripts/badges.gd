extends RefCounted
class_name Badges
## Lencana pencapaian di Profil Kurir. Tambah lencana baru cukup dengan menambah baris.
## "stat" dibaca lewat GameData.badge_value() (kunci GameData.stats, atau "items"/"fastest_ok").

const FAST_SECONDS := 30.0

const LIST := [
	{"name": "Antar Pertama", "desc": "Antar 1 pesanan", "stat": "success", "target": 1},
	{"name": "Kurir Sejati", "desc": "Antar 100 pesanan", "stat": "success", "target": 100},
	{"name": "Bintang 5 x10", "desc": "Dapat 10x bintang 5", "stat": "five_total", "target": 10},
	{"name": "Tanpa Nabrak", "desc": "Antar 10x berturut-turut tanpa nabrak", "stat": "best_clean_run", "target": 10},
	{"name": "Jutawan", "desc": "Dapat total Rp 1.000.000", "stat": "money_earned", "target": 1000000},
	{"name": "Kolektor", "desc": "Punya 10 item Garasi Gaya", "stat": "items", "target": 10},
	{"name": "Penjelajah", "desc": "Tempuh 10 km", "stat": "distance", "target": 10000},
	{"name": "Secepat Kilat", "desc": "Antar dalam 30 detik", "stat": "fastest_ok", "target": 1},
]


static func earned(badge: Dictionary) -> bool:
	return GameData.badge_value(String(badge["stat"])) >= float(badge["target"])


static func earned_count() -> int:
	var n := 0
	for b: Dictionary in LIST:
		if earned(b):
			n += 1
	return n
