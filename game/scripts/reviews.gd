extends RefCounted
class_name Reviews
## Data rating kurir gaya Play Store: komentar pelanggan, gelar, dan item Layanan.
## Logika simpan ada di GameData (star_counts, recent_reviews).

const RECENT_MAX := 5
const TITLE_MIN_REVIEWS := 20

## Komentar otomatis per bintang. Tambah kalimat baru cukup di sini.
const COMMENTS := {
	5: ["Masih panas, mantap!", "Cepat banget, makasih Kak!", "Kurir terbaik se-kota!", "Utuh & wangi, langganan deh."],
	4: ["Cepat, makasih!", "Mantap, cuma agak goyang dikit.", "Oke banget, Kak.", "Lumayan ngebut nih."],
	3: ["Lumayan, agak lama ya.", "Sampai sih, tapi kuahnya tumpah dikit.", "Biasa aja, Kak."],
	2: ["Lama banget, Kak...", "Makanannya udah dingin.", "Kok berantakan isinya?"],
	1: ["Pesanannya nggak datang...", "Laper nunggu, akhirnya masak mie.", "Waduh, kecewa berat."],
}

## Gelar kurir: [rating minimal, nama]. Dicek dari atas.
const TITLES := [
	[4.8, "Kurir Bintang Lima"],
	[4.5, "Kurir Andalan"],
	[4.0, "Kurir Terpercaya"],
	[3.0, "Kurir Pemula"],
	[0.0, "Kurir Perlu Belajar"],
]

## Item sekali pakai di tab "Layanan" Garasi Gaya (uang game saja).
const SERVICES := {
	"kupon_maaf": {
		"name": "Kupon Maaf Pelanggan",
		"desc": "Hapus 1 ulasan terburuk dari rating.",
	},
	"mulai_bersih": {
		"name": "Paket Mulai Bersih",
		"desc": "Reset semua rating jadi \"Belum ada rating\".\nUang, level, skin & total antar tidak ikut direset.",
	},
}
const KUPON_PRICE := 15000
const RESET_BASE_PRICE := 100000
const RESET_STEP := 50000
const RESET_MAX_PRICE := 300000


static func comment(stars: int) -> String:
	var list: Array = COMMENTS[clampi(stars, 1, 5)]
	return list[randi() % list.size()]


static func title_for(rating: float, count: int) -> String:
	if count < TITLE_MIN_REVIEWS:
		return ""
	for t: Array in TITLES:
		if rating >= float(t[0]) - 0.0001:
			return t[1]
	return ""


## 4.35 -> "4,4" (gaya Indonesia, 1 angka di belakang koma).
static func fmt(rating: float) -> String:
	return ("%.1f" % rating).replace(".", ",")
