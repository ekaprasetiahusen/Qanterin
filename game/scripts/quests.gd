extends RefCounted
class_name Quests
## Data quest harian & Qanterin Pass. Logika progres ada di GameData.
##
## Jenis event (dipanggil lewat GameData.quest_event):
##   deliver     pesanan sukses diantar
##   pickup_at   ambil pesanan di warung tertentu (param = nama warung)
##   play        detik bermain
##   five_star   antar dengan 5 bintang
##   clean       antar tanpa menabrak (direset saat nabrak)
##   buy         beli upgrade Bengkel atau item Garasi Gaya
##   earn        uang yang didapat hari ini
##   multi       antar saat masih ada pesanan lain di tas
##   no_late     antar tanpa ada pesanan telat (direset saat telat)

const REWARDS := {
	"mudah": {"money": 5000, "xp": 100},
	"sedang": {"money": 10000, "xp": 200},
	"sulit": {"money": 20000, "xp": 300},
}

const WARUNGS := ["Warung Bu Sari", "Bakso Mang Ujang", "Sate Pak Kumis", "Kopi Senja"]

## Kumpulan quest per tingkat. Tambah quest baru cukup dengan menambah baris.
## "needs_bag": quest hanya muncul kalau tas bisa membawa >= 2 pesanan.
const POOL := {
	"mudah": [
		{"id": "antar5", "text": "Antar 5 pesanan", "event": "deliver", "target": 5},
		{"id": "warung2", "text": "Jemput 2x di %s", "event": "pickup_at", "target": 2, "param": "warung"},
		{"id": "main10", "text": "Main selama 10 menit", "event": "play", "target": 600},
	],
	"sedang": [
		{"id": "bintang3", "text": "Dapat 3x bintang 5", "event": "five_star", "target": 3},
		{"id": "mulus3", "text": "Antar 3x berturut-turut tanpa nabrak", "event": "clean", "target": 3},
		{"id": "belanja1", "text": "Upgrade atau beli 1 item", "event": "buy", "target": 1},
	],
	"sulit": [
		{"id": "uang100", "text": "Kumpulkan Rp 100.000 hari ini", "event": "earn", "target": 100000},
		{"id": "sekaligus", "text": "Antar 2 pesanan sekaligus", "event": "multi", "target": 1, "needs_bag": true},
		{"id": "tepat10", "text": "Antar 10 pesanan tanpa telat", "event": "no_late", "target": 10},
	],
}

## Event yang progresnya kembali ke 0 kalau gagal (lihat GameData.quest_reset).
const STREAK_EVENTS := ["clean", "no_late"]

const STREAK_DAY3_MONEY := 10000
const STREAK_DAY7_ITEM := "tas_setia"
const STREAK_DAY7_XP := 500

# --- Qanterin Pass -------------------------------------------------------------

const PASS_ID := "s1"
const PASS_NAME := "Musim Perdana"
const PASS_PRODUCT_ID := "qanterin_pass_s1"   # produk Google Play (tahap 7)
const PASS_PRICE_TEXT := "Rp 9.000"
const PASS_DAYS := 30
const PASS_TIERS := 30
const XP_PER_TIER := 500
const XP_PER_STAR := 10

## Hadiah per tingkat: int = uang game, String = id item Catalog.
const PASS_FREE := {
	2: 10000, 4: "jaket_kuning", 6: 20000, 10: "warna_mint", 13: 30000,
	20: 50000, 25: "tas_termos", 30: 75000,
}
const PASS_PREMIUM_SPECIAL := {
	1: "jaket_neon", 2: 10000, 4: 15000, 5: "warna_emas", 6: 15000, 10: "helm_emas",
	13: 20000, 15: "knalpot_emas", 20: "tas_emas", 25: 30000, 30: "motor_listrik",
}


## Hadiah jalur premium; tingkat yang tidak istimewa dapat Rp 5.000-15.000.
static func premium_reward(tier: int) -> Variant:
	if PASS_PREMIUM_SPECIAL.has(tier):
		return PASS_PREMIUM_SPECIAL[tier]
	return 5000 + (tier % 3) * 5000


static func free_reward(tier: int) -> Variant:
	return PASS_FREE.get(tier, null)


static func reward_text(reward: Variant) -> String:
	if reward == null:
		return "-"
	if reward is int:
		return "Rp %drb" % (int(reward) / 1000)
	return String(Catalog.item(String(reward)).get("name", String(reward)))


## Buat 3 quest untuk satu hari. Seed dari tanggal, jadi hasilnya tetap sepanjang hari.
static func roll_day(date: String, bag_capacity: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(date)
	var out := []
	for tier: String in ["mudah", "sedang", "sulit"]:
		out.append(roll_one(tier, rng, bag_capacity, ""))
	return out


static func roll_one(tier: String, rng: RandomNumberGenerator, bag_capacity: int, exclude_id: String) -> Dictionary:
	var options := []
	for q: Dictionary in POOL[tier]:
		if q.get("needs_bag", false) and bag_capacity < 2:
			continue
		if q["id"] == exclude_id:
			continue
		options.append(q)
	var pick: Dictionary = options[rng.randi() % options.size()]
	var quest := {
		"id": pick["id"], "tier": tier, "event": pick["event"], "target": pick["target"],
		"text": pick["text"], "param": "", "progress": 0, "claimed": false,
	}
	if pick.get("param", "") == "warung":
		quest["param"] = WARUNGS[rng.randi() % WARUNGS.size()]
		quest["text"] = String(pick["text"]) % quest["param"]
	return quest


static func find_def(id: String) -> Dictionary:
	for tier: String in POOL:
		for q: Dictionary in POOL[tier]:
			if q["id"] == id:
				return q
	return {}
