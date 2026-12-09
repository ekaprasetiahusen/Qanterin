extends RefCounted
class_name Catalog
## Katalog item kosmetik "Garasi Gaya". Semua item hanya kosmetik (tidak pay-to-win).
##
## CARA MENAMBAH ITEM BARU:
##   1. (Opsional) buat model baru di blender/buat_aset.py (aksesoris) atau impor paket lewat
##      blender/impor_pack.py (motor, karakter), lalu ekspor .glb.
##   2. Tambahkan satu baris di ITEMS:
##        "id_unik": {"slot": ..., "name": ..., "price": ..., "model": ..., "color": ...},
##      - slot   : salah satu kunci SLOTS di bawah.
##      - price  : harga uang game. 0 = item awal (langsung dimiliki).
##      - model  : nama file di assets/models tanpa .glb ("" = tanpa model).
##                 Motor: "motor/<jenis>_<n>". Kurir: nama karakter di assets/models/pack/kurir_<nama>.glb.
##      - color  : warna hex untuk bagian yang bisa dicat (opsional).
##      - ride   : khusus motor, pose naik motor kurir ("Matic", "Bebek", "Sport").
##      - reward : "pass" atau "streak" kalau item tidak dijual, tapi hadiah (opsional).
##   3. Kalau item hadiah Pass, daftarkan juga di Quests.PASS_FREE / PASS_PREMIUM.

## Slot yang bisa dipakai bersamaan. "optional" = boleh dilepas (kosong).
const SLOTS := {
	"kurir": {"name": "Kurir", "optional": false},
	"motor": {"name": "Motor", "optional": false},
	"warna": {"name": "Warna Motor", "optional": false},
	"kepala": {"name": "Helm", "optional": false},
	"jaket": {"name": "Baju", "optional": false},
	"spion": {"name": "Spion", "optional": false},
	"tas": {"name": "Tas", "optional": false},
	"kaca": {"name": "Kaca Depan", "optional": true},
	"knalpot": {"name": "Knalpot", "optional": true},
	"lampu": {"name": "Lampu", "optional": true},
}

## Tab di toko. Satu tab bisa berisi beberapa slot.
const TABS := [
	{"name": "Kurir", "slots": ["kurir"]},
	{"name": "Motor", "slots": ["motor"]},
	{"name": "Warna", "slots": ["warna"]},
	{"name": "Helm", "slots": ["kepala"]},
	{"name": "Baju", "slots": ["jaket"]},
	{"name": "Spion", "slots": ["spion"]},
	{"name": "Tas", "slots": ["tas"]},
	{"name": "Aksesoris", "slots": ["kaca", "knalpot", "lampu"]},
	{"name": "Layanan", "slots": [], "services": true},   # item sekali pakai, lihat Reviews.SERVICES
]

## Material di model .glb yang warnanya diganti oleh item slot tertentu.
const PAINT := {
	"Body": "warna",          # bodi motor (blender/Motorcycle - Des 2026)
	"Box": "tas",             # box / tas makanan bawaan motor
	"Q_cat_bodi": "warna",
	"Q_jaket": "jaket",
	"Q_cat_helm": "kepala",
	"Helmet": "kepala",
	"Q_cat_tas": "tas",
	"Q_cat_knalpot": "knalpot",
}

const ITEMS := {
	# Kurir (karakter yang naik motor)
	"kurir_pria": {"slot": "kurir", "name": "Kurir Pria", "price": 0, "model": "pria_1"},
	"kurir_wanita": {"slot": "kurir", "name": "Kurir Wanita", "price": 0, "model": "wanita_1"},
	"kurir_pirang": {"slot": "kurir", "name": "Kurir Rapi", "price": 30000, "model": "pria_3"},
	"kurir_kuncir": {"slot": "kurir", "name": "Kurir Sporty", "price": 30000, "model": "wanita_2"},
	# Motor (ganti model). Id lama (motor_matic, motor_bebek, motor_listrik) tetap dipakai supaya save lama aman.
	"motor_matic": {"slot": "motor", "name": "Matic Ojol", "price": 0, "bonus_helm": "helm_matic_1", "model": "motor/matic_1", "ride": "Matic"},
	"motor_matic_urban": {"slot": "motor", "name": "Matic Urban", "price": 120000, "bonus_helm": "helm_matic_2", "model": "motor/matic_2", "ride": "Matic"},
	"motor_matic_maxi": {"slot": "motor", "name": "Matic Maxi", "price": 250000, "bonus_helm": "helm_matic_3", "model": "motor/matic_3", "ride": "Matic"},
	"motor_bebek": {"slot": "motor", "name": "Bebek Ojol", "price": 150000, "bonus_helm": "helm_bebek_1", "model": "motor/bebek_1", "ride": "Bebek"},
	"motor_bebek_sporty": {"slot": "motor", "name": "Bebek Sporty", "price": 180000, "bonus_helm": "helm_bebek_2", "model": "motor/bebek_2", "ride": "Bebek"},
	"motor_bebek_retro": {"slot": "motor", "name": "Bebek Retro", "price": 280000, "bonus_helm": "helm_bebek_3", "model": "motor/bebek_3", "ride": "Bebek"},
	"motor_sport": {"slot": "motor", "name": "Sport Ojol", "price": 220000, "bonus_helm": "helm_sport_1", "model": "motor/sport_1", "ride": "Sport"},
	"motor_sport_fairing": {"slot": "motor", "name": "Sport Fairing", "price": 320000, "bonus_helm": "helm_sport_2", "model": "motor/sport_2", "ride": "Sport"},
	"motor_listrik": {"slot": "motor", "name": "Sport Racing", "price": 0, "bonus_helm": "helm_sport_3", "model": "motor/sport_3", "ride": "Sport", "reward": "pass"},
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
	"helm_matic_1": {"palette": {"Daun": "29844d", "Arang": "333b38"}, "slot": "kepala", "name": "Helm Matic Ojol", "price": 25000, "pasangan": "motor_matic", "model": "helm/helmet_matic_1"},
	"helm_matic_2": {"palette": {"Biru kota": "315c87", "Perak": "afbfca"}, "slot": "kepala", "name": "Helm Matic Urban", "price": 35000, "pasangan": "motor_matic_urban", "model": "helm/helmet_matic_2"},
	"helm_matic_3": {"palette": {"Burgundi": "80374a", "Grafit": "454755"}, "slot": "kepala", "name": "Helm Matic Maxi", "price": 50000, "pasangan": "motor_matic_maxi", "model": "helm/helmet_matic_3"},
	"helm_bebek_1": {"palette": {"Giok": "267466", "Gading": "eee1be"}, "slot": "kepala", "name": "Helm Bebek Ojol", "price": 25000, "pasangan": "motor_bebek", "model": "helm/helmet_bebek_1"},
	"helm_bebek_2": {"palette": {"Jingga": "e86828", "Biru baja": "425977"}, "slot": "kepala", "name": "Helm Bebek Sporty", "price": 35000, "pasangan": "motor_bebek_sporty", "model": "helm/helmet_bebek_2"},
	"helm_bebek_3": {"palette": {"Krem": "e6c99b", "Cokelat": "76492f"}, "slot": "kepala", "name": "Helm Bebek Retro", "price": 50000, "pasangan": "motor_bebek_retro", "model": "helm/helmet_bebek_3"},
	"helm_sport_1": {"palette": {"Zaitun": "677648", "Pasir": "c8ac85"}, "slot": "kepala", "name": "Helm Sport Ojol", "price": 25000, "pasangan": "motor_sport", "model": "helm/helmet_sport_1"},
	"helm_sport_2": {"palette": {"Kobalt": "254da9", "Putih es": "dae9ed"}, "slot": "kepala", "name": "Helm Sport Fairing", "price": 35000, "pasangan": "motor_sport_fairing", "model": "helm/helmet_sport_2"},
	"helm_sport_3": {"palette": {"Merah": "d62d38", "Karbon": "35333e"}, "slot": "kepala", "name": "Helm Sport Racing", "price": 50000, "pasangan": "motor_listrik", "model": "helm/helmet_sport_3"},
	"helm_kuning": {"slot": "kepala", "name": "Helm Terbuka", "palette": {"Kuning": "ffd21f", "Putih": "f4f4f4"}, "price": 0, "model": "pack/helm_terbuka", "color": "ffd21f"},
	"helm_putih": {"slot": "kepala", "name": "Helm Putih", "legacy": true, "price": 15000, "model": "pack/helm_terbuka", "color": "f4f4f4"},
	"topi_kurir": {"slot": "kepala", "name": "Topi Kurir", "price": 15000, "model": "pack/topi", "color": "ff7a1a"},
	"helm_retro": {"slot": "kepala", "name": "Helm Retro", "palette": {"Tembakau": "8a5a3a", "Gading": "e8dcbd"}, "price": 30000, "model": "pack/helm_klasik", "color": "8a5a3a"},
	"helm_fullface": {"slot": "kepala", "name": "Helm Full-face", "palette": {"Grafit": "2b2b30", "Baja": "646e79"}, "price": 50000, "model": "pack/helm_full", "color": "2b2b30"},
	"helm_emas": {"slot": "kepala", "name": "Helm Emas", "legacy": true, "price": 0, "model": "pack/helm_full", "color": "e8b923", "reward": "pass"},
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
	"tas_termos": {"slot": "tas", "name": "Box Termos Merah", "price": 0, "model": "tas_termos", "color": "e94e3c", "reward": "pass"},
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
	eq["kepala"] = item(eq["motor"])["bonus_helm"]
	return eq


static func items_in_slots(slots: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in ITEMS:
		if ITEMS[id]["slot"] in slots and not ITEMS[id].get("legacy", false):
			out.append(id)
	return out
