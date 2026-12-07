extends RefCounted
class_name Catalog
## Katalog item kosmetik "Garasi Gaya". Semua item hanya kosmetik (tidak pay-to-win).
##
## CARA MENAMBAH ITEM BARU:
##   1. (Opsional) buat model baru di blender/buat_aset.py lalu ekspor .glb.
##   2. Tambahkan satu baris di ITEMS:
##        "id_unik": {"slot": ..., "name": ..., "price": ..., "model": ..., "color": ...},
##      - slot   : salah satu kunci SLOTS di bawah.
##      - price  : harga uang game. 0 = item awal (langsung dimiliki).
##      - model  : nama file di assets/models tanpa .glb ("" = tanpa model).
##      - color  : warna hex untuk bagian yang bisa dicat (opsional).
##      - wheel / wheel_r : khusus motor, model roda & jari-jarinya (roda berputar di game).
##      - reward : "pass" atau "streak" kalau item tidak dijual, tapi hadiah (opsional).
##   3. Kalau item hadiah Pass, daftarkan juga di Quests.PASS_FREE / PASS_PREMIUM.

## Slot yang bisa dipakai bersamaan. "optional" = boleh dilepas (kosong).
const SLOTS := {
	"motor": {"name": "Motor", "optional": false},
	"warna": {"name": "Warna Motor", "optional": false},
	"kepala": {"name": "Kepala", "optional": false},
	"jaket": {"name": "Baju", "optional": false},
	"spion": {"name": "Spion", "optional": false},
	"tas": {"name": "Tas", "optional": false},
	"kaca": {"name": "Kaca Depan", "optional": true},
	"knalpot": {"name": "Knalpot", "optional": true},
	"lampu": {"name": "Lampu", "optional": true},
}

## Tab di toko. Satu tab bisa berisi beberapa slot.
const TABS := [
	{"name": "Motor", "slots": ["motor"]},
	{"name": "Warna", "slots": ["warna"]},
	{"name": "Kepala", "slots": ["kepala"]},
	{"name": "Baju", "slots": ["jaket"]},
	{"name": "Spion", "slots": ["spion"]},
	{"name": "Tas", "slots": ["tas"]},
	{"name": "Aksesoris", "slots": ["kaca", "knalpot", "lampu"]},
	{"name": "Layanan", "slots": [], "services": true},   # item sekali pakai, lihat Reviews.SERVICES
]

## Material di model .glb yang warnanya diganti oleh item slot tertentu.
const PAINT := {
	"Q_cat_bodi": "warna",
	"Q_jaket": "jaket",
	"Q_cat_helm": "kepala",
	"Q_cat_tas": "tas",
	"Q_cat_knalpot": "knalpot",
}

const ITEMS := {
	# Motor (ganti model)
	"motor_matic": {"slot": "motor", "name": "Matic Qanterin", "price": 0, "model": "motor_matic", "wheel": "roda_standar", "wheel_r": 0.3},
	"motor_bebek": {"slot": "motor", "name": "Bebek Klasik", "price": 150000, "model": "motor_bebek", "wheel": "roda_bebek", "wheel_r": 0.32},
	"motor_listrik": {"slot": "motor", "name": "Listrik Neon", "price": 0, "model": "motor_listrik", "wheel": "roda_listrik", "wheel_r": 0.3, "reward": "pass"},
	# Warna motor
	"warna_krem": {"slot": "warna", "name": "Krem", "price": 0, "color": "f4efe6"},
	"warna_merah": {"slot": "warna", "name": "Merah", "price": 20000, "color": "e0392b"},
	"warna_biru": {"slot": "warna", "name": "Biru", "price": 20000, "color": "2f6fd6"},
	"warna_hijau": {"slot": "warna", "name": "Hijau", "price": 20000, "color": "3aa856"},
	"warna_hitam": {"slot": "warna", "name": "Hitam Doff", "price": 25000, "color": "2b2b30"},
	"warna_pink": {"slot": "warna", "name": "Pink", "price": 25000, "color": "ff7fb4"},
	"warna_mint": {"slot": "warna", "name": "Mint", "price": 0, "color": "7fe0c4", "reward": "pass"},
	"warna_emas": {"slot": "warna", "name": "Emas", "price": 0, "color": "e8b923", "reward": "pass"},
	# Kepala
	"helm_kuning": {"slot": "kepala", "name": "Helm Kuning", "price": 0, "model": "helm_standar", "color": "ffd21f"},
	"helm_putih": {"slot": "kepala", "name": "Helm Putih", "price": 15000, "model": "helm_standar", "color": "f4f4f4"},
	"topi_kurir": {"slot": "kepala", "name": "Topi Kurir", "price": 15000, "model": "topi", "color": "ff7a1a"},
	"helm_retro": {"slot": "kepala", "name": "Helm Retro", "price": 30000, "model": "helm_retro", "color": "8a5a3a"},
	"helm_fullface": {"slot": "kepala", "name": "Helm Full-face", "price": 50000, "model": "helm_fullface", "color": "2b2b30"},
	"helm_emas": {"slot": "kepala", "name": "Helm Emas", "price": 0, "model": "helm_fullface", "color": "e8b923", "reward": "pass"},
	# Baju / jaket
	"jaket_oranye": {"slot": "jaket", "name": "Jaket Oranye", "price": 0, "color": "ff7a1a"},
	"jaket_merah": {"slot": "jaket", "name": "Jaket Merah", "price": 15000, "color": "d63a2f"},
	"jaket_biru": {"slot": "jaket", "name": "Jaket Biru", "price": 15000, "color": "2f6fd6"},
	"jaket_hijau": {"slot": "jaket", "name": "Jaket Hijau", "price": 15000, "color": "3aa856"},
	"jaket_hitam": {"slot": "jaket", "name": "Jaket Hitam", "price": 20000, "color": "2b2b30"},
	"jaket_kuning": {"slot": "jaket", "name": "Jaket Kuning", "price": 0, "color": "ffd21f", "reward": "pass"},
	"jaket_neon": {"slot": "jaket", "name": "Jaket Neon", "price": 0, "color": "b6ff2e", "reward": "pass"},
	# Spion
	"spion_tanpa": {"slot": "spion", "name": "Tanpa Spion", "price": 0, "model": ""},
	"spion_bulat": {"slot": "spion", "name": "Spion Bulat", "price": 10000, "model": "spion_bulat"},
	"spion_kotak": {"slot": "spion", "name": "Spion Kotak", "price": 10000, "model": "spion_kotak"},
	"spion_tanduk": {"slot": "spion", "name": "Spion Tanduk", "price": 25000, "model": "spion_tanduk"},
	# Tas antar
	"tas_oranye": {"slot": "tas", "name": "Kotak Oranye", "price": 0, "model": "tas_kotak", "color": "ff7a1a"},
	"tas_biru": {"slot": "tas", "name": "Kotak Biru", "price": 15000, "model": "tas_kotak", "color": "2f6fd6"},
	"tas_termos": {"slot": "tas", "name": "Termos Bulat", "price": 0, "model": "tas_termos", "color": "e94e3c", "reward": "pass"},
	"tas_emas": {"slot": "tas", "name": "Kotak Emas", "price": 0, "model": "tas_kotak", "color": "e8b923", "reward": "pass"},
	"tas_setia": {"slot": "tas", "name": "Kurir Setia", "price": 0, "model": "tas_kotak", "color": "7b4dd6", "reward": "streak"},
	# Aksesoris
	"kaca_bening": {"slot": "kaca", "name": "Kaca Bening", "price": 20000, "model": "kaca_bening"},
	"kaca_tinggi": {"slot": "kaca", "name": "Kaca Tinggi", "price": 30000, "model": "kaca_tinggi"},
	"knalpot_racing": {"slot": "knalpot", "name": "Knalpot Racing", "price": 35000, "model": "knalpot_racing", "color": "b8bec7"},
	"knalpot_emas": {"slot": "knalpot", "name": "Knalpot Emas", "price": 0, "model": "knalpot_racing", "color": "e8b923", "reward": "pass"},
	"lampu_sorot": {"slot": "lampu", "name": "Lampu Sorot Ganda", "price": 25000, "model": "lampu_sorot"},
}

static func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func is_reward(id: String) -> bool:
	return item(id).has("reward")


## Item awal (harga 0 dan bukan hadiah): langsung dimiliki pemain baru.
static func starter_items() -> Array[String]:
	var out: Array[String] = []
	for id: String in ITEMS:
		if int(ITEMS[id]["price"]) == 0 and not ITEMS[id].has("reward"):
			out.append(id)
	return out


## Item yang dipakai pemain baru untuk setiap slot ("" = kosong).
static func default_equipped() -> Dictionary:
	var eq := {}
	for slot: String in SLOTS:
		eq[slot] = ""
	for id in starter_items():
		var slot: String = ITEMS[id]["slot"]
		if eq[slot] == "":
			eq[slot] = id
	return eq


static func items_in_slots(slots: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in ITEMS:
		if ITEMS[id]["slot"] in slots:
			out.append(id)
	return out
