extends Node
## Data progres pemain (autoload "GameData"), disimpan lokal di user://save.json.
## Tanpa login dan tanpa internet.

signal changed
## Dikirim saat quest harian selesai (siap diklaim). Teks untuk notifikasi.
signal quest_completed(text: String)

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
var total_deliveries := 0        # total antar sepanjang masa, termasuk yang gagal
var total_stars := 0

## Rating gaya Play Store: jumlah ulasan per bintang (indeks 1-5) & 5 ulasan terakhir.
var star_counts: Array[int] = [0, 0, 0, 0, 0, 0]
var recent_reviews := []         # {stars, name, text}, terbaru di depan
var reset_count := 0              # sudah berapa kali Paket Mulai Bersih dipakai
var upgrades := {"speed": 0, "brake": 0, "bag": 0}

## Pengaturan: volume musik & efek (0-1), sensitivitas setir (0,5-1,5), getar.
var settings := {"music": 0.7, "sfx": 0.9, "steer": 1.0, "vibrate": true, "traffic": 1}

## Garasi Gaya: item yang dimiliki & dipakai (lihat Catalog).
var owned: Array[String] = []
var equipped := {}
var helmet_colors := {}


func helmet_palette(id: String) -> Dictionary:
	var palette: Dictionary = Catalog.item(id).get("palette", {}).duplicate()
	if id == "helm_fullface" and owns("helm_emas"):
		palette["Emas Pass"] = "e8b923"
	return palette


func helmet_color(id: String) -> String:
	var palette := helmet_palette(id)
	if palette.is_empty():
		return ""
	return String(helmet_colors.get(id, palette.values()[0]))


func set_helmet_color(id: String, color: String) -> bool:
	if not owns(id) or color not in helmet_palette(id).values():
		return false
	helmet_colors[id] = color
	save_game()
	changed.emit()
	return true

## Quest harian.
var quest_date := ""
var quests := []                 # 3 Dictionary (lihat Quests.roll_one)
var reroll_used := false
var streak := 0                  # hari beruntun menyelesaikan quest
var streak_last := ""            # tanggal terakhir streak bertambah

## Qanterin Pass.
var pass_id := Quests.PASS_ID
var pass_start := ""
var pass_xp := 0
var pass_premium := false
var pass_claimed_free: Array[int] = []
var pass_claimed_premium: Array[int] = []

## Profil kurir & statistik sepanjang masa (lihat ProfileScreen dan Badges).
const NAME_MAX := 16
const DEFAULT_NAME := "Kurir Qanterin"
var courier_name := DEFAULT_NAME
var stats := {}

## Hanya untuk uji otomatis: paksa tanggal "YYYY-MM-DD".
var date_override := ""


func _ready() -> void:
	stats = empty_stats()
	_reset_cosmetics()
	load_game()
	ensure_daily()


func review_count() -> int:
	var n := 0
	for s in range(1, 6):
		n += star_counts[s]
	return n


## Rata-rata semua ulasan (0 kalau belum ada).
func rating() -> float:
	var n := review_count()
	if n == 0:
		return 0.0
	var sum := 0
	for s in range(1, 6):
		sum += s * star_counts[s]
	return float(sum) / float(n)


## Teks rating siap tampil: "4,4" atau "Belum ada rating".
func rating_text() -> String:
	return "Belum ada rating" if review_count() == 0 else Reviews.fmt(rating())


func courier_title() -> String:
	return Reviews.title_for(rating(), review_count())


## Catat 1 ulasan pelanggan.
func add_review(stars: int, customer: String) -> void:
	stars = clampi(stars, 1, 5)
	star_counts[stars] += 1
	recent_reviews.push_front({"stars": stars, "name": customer, "text": Reviews.comment(stars)})
	while recent_reviews.size() > Reviews.RECENT_MAX:
		recent_reviews.pop_back()


# --- Layanan (item sekali pakai) ---------------------------------------------------

func service_price(id: String) -> int:
	if id == "kupon_maaf":
		return Reviews.KUPON_PRICE
	return mini(Reviews.RESET_BASE_PRICE + Reviews.RESET_STEP * reset_count, Reviews.RESET_MAX_PRICE)


func service_usable(id: String) -> bool:
	if id == "kupon_maaf":
		for s in range(1, 5):
			if star_counts[s] > 0:
				return true
		return false
	return review_count() > 0


## Beli & langsung pakai item Layanan. Mengembalikan true kalau berhasil.
func use_service(id: String) -> bool:
	if not Reviews.SERVICES.has(id) or not service_usable(id):
		return false
	var price := service_price(id)
	if money < price:
		return false
	money -= price
	if id == "kupon_maaf":
		for s in range(1, 5):
			if star_counts[s] > 0:
				star_counts[s] -= 1
				break
	else:
		star_counts = [0, 0, 0, 0, 0, 0]
		recent_reviews.clear()
		reset_count += 1
	quest_event("buy")
	save_game()
	changed.emit()
	return true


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
	quest_event("buy")
	save_game()
	changed.emit()
	return true


## Catat pesanan sukses. Mengembalikan true kalau naik level.
func add_delivery(stars: int, earned: int, customer := "Pelanggan", duration := -1.0) -> bool:
	money += earned
	total_deliveries += 1
	total_stars += stars
	add_review(stars, customer)
	stats["success"] += 1
	stats["money_earned"] += earned
	_bump(stats["customers"], customer)
	stats["clean_run"] += 1
	stats["best_clean_run"] = maxi(stats["best_clean_run"], stats["clean_run"])
	if stars == 5:
		stats["five_total"] += 1
		stats["five_run"] += 1
		stats["best_five_run"] = maxi(stats["best_five_run"], stats["five_run"])
	else:
		stats["five_run"] = 0
	if duration > 0.0 and (stats["fastest"] <= 0.0 or duration < stats["fastest"]):
		stats["fastest"] = duration
	level_progress += 1
	var leveled := false
	if level < MAX_LEVEL and level_progress >= DELIVERIES_PER_LEVEL:
		level += 1
		level_progress = 0
		leveled = true
	add_pass_xp(stars * Quests.XP_PER_STAR)
	save_game()
	changed.emit()
	return leveled


## Pesanan gagal dihitung 1 bintang di rating.
func record_failure(customer := "Pelanggan") -> void:
	total_deliveries += 1
	total_stars += 1
	add_review(1, customer)
	stats["late"] += 1
	stats["five_run"] = 0
	quest_reset("no_late")
	save_game()
	changed.emit()


# --- Profil & statistik ------------------------------------------------------------

static func empty_stats() -> Dictionary:
	return {
		"success": 0, "late": 0, "money_earned": 0, "distance": 0.0, "play_time": 0.0,
		"fastest": 0.0, "five_total": 0, "five_run": 0, "best_five_run": 0,
		"clean_run": 0, "best_clean_run": 0, "crashes": 0, "warungs": {}, "customers": {},
	}


static func _bump(counter: Dictionary, key: String) -> void:
	counter[key] = int(counter.get(key, 0)) + 1


func record_pickup(warung: String) -> void:
	_bump(stats["warungs"], warung)


func record_crash() -> void:
	stats["crashes"] += 1
	stats["clean_run"] = 0


## Jarak (meter) & waktu main (detik). Tersimpan bersama simpanan berikutnya.
func add_travel(meters: float, seconds: float) -> void:
	stats["distance"] += meters
	stats["play_time"] += seconds


## Nama yang paling sering muncul di penghitung ("-" kalau kosong).
func favorite(kind: String) -> String:
	var best := "-"
	var most := 0
	var counter: Dictionary = stats[kind]
	for k: String in counter:
		if int(counter[k]) > most:
			most = int(counter[k])
			best = k
	return best


func on_time_percent() -> int:
	var total := int(stats["success"]) + int(stats["late"])
	return 0 if total == 0 else roundi(100.0 * int(stats["success"]) / total)


func set_courier_name(text: String) -> void:
	text = text.strip_edges().left(NAME_MAX)
	courier_name = text if text != "" else DEFAULT_NAME
	save_game()
	changed.emit()


## Nilai untuk lencana (lihat Badges.LIST).
func badge_value(stat: String) -> float:
	match stat:
		"items":
			return owned.size() - Catalog.starter_items().size()
		"fastest_ok":
			return 1.0 if float(stats["fastest"]) > 0.0 and float(stats["fastest"]) <= Badges.FAST_SECONDS else 0.0
	return float(stats.get(stat, 0))


# --- Garasi Gaya ----------------------------------------------------------------

func owns(id: String) -> bool:
	return id in owned


func buy_item(id: String) -> bool:
	var info := Catalog.item(id)
	if info.is_empty() or owns(id) or Catalog.is_reward(id):
		return false
	var price := int(info["price"])
	if money < price:
		return false
	money -= price
	grant_item(id)
	equipped[String(info["slot"])] = id
	quest_event("buy")
	save_game()
	changed.emit()
	return true


func equip(id: String) -> bool:
	if not owns(id):
		return false
	equipped[String(Catalog.item(id)["slot"])] = id
	save_game()
	changed.emit()
	return true


## Lepas item di slot opsional (kaca, knalpot, lampu).
func unequip(slot: String) -> void:
	if Catalog.SLOTS.get(slot, {}).get("optional", false):
		equipped[slot] = ""
		save_game()
		changed.emit()


func grant_item(id: String) -> void:
	if not Catalog.item(id).is_empty() and not owns(id):
		owned.append(id)
	if id == "helm_emas" and not owns("helm_fullface"):
		owned.append("helm_fullface")
	var bonus := String(Catalog.item(id).get("bonus_helm", ""))
	if bonus != "" and not owns(bonus):
		owned.append(bonus)


func _reset_cosmetics() -> void:
	helmet_colors.clear()
	owned.clear()
	for id in Catalog.starter_items():
		grant_item(id)
	equipped = Catalog.default_equipped()


# --- Quest harian -----------------------------------------------------------------

func today() -> String:
	return date_override if date_override != "" else Time.get_date_string_from_system()


static func day_number(date: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(date + "T00:00:00") / 86400)


## Ganti quest kalau sudah berganti hari, dan putuskan streak yang bolong.
func ensure_daily() -> void:
	var t := today()
	if pass_start == "":
		pass_start = t
	if streak_last != "" and day_number(t) - day_number(streak_last) > 1:
		streak = 0
	if quest_date != t or quests.size() != 3:
		quest_date = t
		quests = Quests.roll_day(t, bag_capacity())
		reroll_used = false
		save_game()
		changed.emit()


func quest_done(q: Dictionary) -> bool:
	return int(q["progress"]) >= int(q["target"])


func quest_event(event: String, amount := 1, param := "") -> void:
	ensure_daily()
	var any := false
	for q: Dictionary in quests:
		if q["event"] != event or q["claimed"] or quest_done(q):
			continue
		if q["param"] != "" and q["param"] != param:
			continue
		q["progress"] = mini(int(q["progress"]) + amount, int(q["target"]))
		any = true
		if quest_done(q):
			quest_completed.emit("Quest selesai: %s!\nKlaim di menu Quest & Pass." % q["text"])
	if any:
		save_game()


## Event beruntun (tanpa nabrak / tanpa telat) mulai lagi dari 0.
func quest_reset(event: String) -> void:
	for q: Dictionary in quests:
		if q["event"] == event and not q["claimed"] and not quest_done(q):
			q["progress"] = 0


## Klaim hadiah quest. Mengembalikan teks hadiah, atau "" kalau gagal.
func claim_quest(index: int) -> String:
	if index < 0 or index >= quests.size():
		return ""
	var q: Dictionary = quests[index]
	if q["claimed"] or not quest_done(q):
		return ""
	q["claimed"] = true
	var r: Dictionary = Quests.REWARDS[q["tier"]]
	money += int(r["money"])
	add_pass_xp(int(r["xp"]))
	var msg := "+Rp %s  +%d XP" % [Hud.rupiah(int(r["money"])), int(r["xp"])]
	var t := today()
	if streak_last != t:
		streak += 1
		streak_last = t
		if streak % 7 == 3:
			money += Quests.STREAK_DAY3_MONEY
			msg += "\nBonus beruntun hari ke-%d: +Rp %s" % [streak, Hud.rupiah(Quests.STREAK_DAY3_MONEY)]
		elif streak % 7 == 0:
			add_pass_xp(Quests.STREAK_DAY7_XP)
			if owns(Quests.STREAK_DAY7_ITEM):
				money += 20000
				msg += "\nBonus 7 hari: +%d XP +Rp 20.000" % Quests.STREAK_DAY7_XP
			else:
				grant_item(Quests.STREAK_DAY7_ITEM)
				msg += "\nBonus 7 hari: Tas Kurir Setia + %d XP" % Quests.STREAK_DAY7_XP
	save_game()
	changed.emit()
	return msg


func can_reroll(index: int) -> bool:
	if reroll_used or index < 0 or index >= quests.size():
		return false
	var q: Dictionary = quests[index]
	return not q["claimed"] and not quest_done(q)


## Ganti 1 quest (gratis 1x sehari) dengan quest lain di tingkat yang sama.
func reroll_quest(index: int) -> bool:
	if not can_reroll(index):
		return false
	var q: Dictionary = quests[index]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	quests[index] = Quests.roll_one(String(q["tier"]), rng, bag_capacity(), String(q["id"]))
	reroll_used = true
	save_game()
	changed.emit()
	return true


# --- Qanterin Pass --------------------------------------------------------------------

func pass_days_left() -> int:
	return maxi(0, Quests.PASS_DAYS - (day_number(today()) - day_number(pass_start)))


func add_pass_xp(xp: int) -> void:
	if pass_days_left() > 0:
		pass_xp = mini(pass_xp + xp, Quests.PASS_TIERS * Quests.XP_PER_TIER)


func pass_tier() -> int:
	return mini(pass_xp / Quests.XP_PER_TIER, Quests.PASS_TIERS)


func pass_reward(tier: int, premium: bool) -> Variant:
	return Quests.premium_reward(tier) if premium else Quests.free_reward(tier)


func pass_claimed(tier: int, premium: bool) -> bool:
	return tier in (pass_claimed_premium if premium else pass_claimed_free)


func can_claim_pass(tier: int, premium: bool) -> bool:
	if tier < 1 or tier > pass_tier() or pass_claimed(tier, premium):
		return false
	if premium and not pass_premium:
		return false
	return pass_reward(tier, premium) != null


func claim_pass(tier: int, premium: bool) -> String:
	if not can_claim_pass(tier, premium):
		return ""
	var reward: Variant = pass_reward(tier, premium)
	if reward is int:
		money += int(reward)
	else:
		grant_item(String(reward))
	if premium:
		pass_claimed_premium.append(tier)
	else:
		pass_claimed_free.append(tier)
	save_game()
	changed.emit()
	return Quests.reward_text(reward)


## Untuk titik merah di menu: ada quest/hadiah Pass yang bisa diklaim?
func has_unclaimed() -> bool:
	for q: Dictionary in quests:
		if not q["claimed"] and quest_done(q):
			return true
	for tier in range(1, pass_tier() + 1):
		if can_claim_pass(tier, false) or can_claim_pass(tier, true):
			return true
	return false


# --- Simpan & muat ---------------------------------------------------------------

func save_game() -> void:
	var data := {
		"version": 3,
		"money": money,
		"level": level,
		"level_progress": level_progress,
		"total_deliveries": total_deliveries,
		"total_stars": total_stars,
		"star_counts": star_counts,
		"recent_reviews": recent_reviews,
		"reset_count": reset_count,
		"profile": {"name": courier_name, "stats": stats},
		"upgrades": upgrades,
		"settings": settings,
		"owned": owned,
		"helmet_colors": helmet_colors,
		"equipped": equipped,
		"quest_date": quest_date,
		"quests": quests,
		"reroll_used": reroll_used,
		"streak": streak,
		"streak_last": streak_last,
		"pass": {
			"id": pass_id, "start": pass_start, "xp": pass_xp, "premium": pass_premium,
			"claimed_free": pass_claimed_free, "claimed_premium": pass_claimed_premium,
		},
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
	star_counts = [0, 0, 0, 0, 0, 0]
	if d.has("star_counts"):
		var sc: Array = d["star_counts"]
		for s in range(1, mini(6, sc.size())):
			star_counts[s] = maxi(0, int(sc[s]))
	elif total_deliveries > 0:
		_migrate_star_counts()
	recent_reviews = []
	for r in d.get("recent_reviews", []):
		if typeof(r) == TYPE_DICTIONARY:
			recent_reviews.append({"stars": clampi(int(r.get("stars", 1)), 1, 5),
				"name": String(r.get("name", "")), "text": String(r.get("text", ""))})
	reset_count = int(d.get("reset_count", 0))
	var prof: Dictionary = d.get("profile", {})
	courier_name = String(prof.get("name", DEFAULT_NAME)).left(NAME_MAX)
	stats = empty_stats()
	var st_saved: Dictionary = prof.get("stats", {})
	for k: String in stats:
		if not st_saved.has(k):
			continue
		match typeof(stats[k]):
			TYPE_INT:
				stats[k] = int(st_saved[k])
			TYPE_FLOAT:
				stats[k] = float(st_saved[k])
			TYPE_DICTIONARY:
				var src: Dictionary = st_saved[k]
				for who: String in src:
					stats[k][who] = int(src[who])
	var up: Dictionary = d.get("upgrades", {})
	for key in upgrades.keys():
		upgrades[key] = clampi(int(up.get(key, 0)), 0, int(UPGRADES[key]["max"]))
	var st: Dictionary = d.get("settings", {})
	settings["music"] = clampf(float(st.get("music", 0.7)), 0.0, 1.0)
	settings["sfx"] = clampf(float(st.get("sfx", 0.9)), 0.0, 1.0)
	settings["steer"] = clampf(float(st.get("steer", 1.0)), 0.5, 1.5)
	settings["vibrate"] = bool(st.get("vibrate", true))
	settings["traffic"] = clampi(int(st.get("traffic", 1)), 0, 2)   # 0 Sepi, 1 Normal, 2 Ramai

	# Kosmetik: abaikan id yang sudah tidak ada di katalog.
	_reset_cosmetics()
	for id in d.get("owned", []):
		grant_item(String(id))
	var saved_colors: Variant = d.get("helmet_colors", {})
	if saved_colors is Dictionary:
		for id in saved_colors:
			if owns(id) and saved_colors[id] in helmet_palette(id).values():
				helmet_colors[id] = saved_colors[id]
	var eq: Dictionary = d.get("equipped", {})
	var legacy_head := String(eq.get("kepala", ""))
	if legacy_head == "helm_emas" and owns("helm_emas"):
		eq["kepala"] = "helm_fullface"
		helmet_colors["helm_fullface"] = "e8b923"
	if legacy_head == "helm_putih":
		eq["kepala"] = "helm_kuning"
		helmet_colors["helm_kuning"] = "f4f4f4"
	for slot: String in Catalog.SLOTS:
		var id := String(eq.get(slot, equipped[slot]))
		if id == "" and Catalog.SLOTS[slot]["optional"]:
			equipped[slot] = ""
		elif owns(id) and Catalog.item(id)["slot"] == slot:
			equipped[slot] = id

	quest_date = String(d.get("quest_date", ""))
	quests = []
	for q in d.get("quests", []):
		if typeof(q) == TYPE_DICTIONARY and not Quests.find_def(String(q.get("id", ""))).is_empty():
			var qd: Dictionary = q
			qd["progress"] = int(qd.get("progress", 0))
			qd["target"] = int(qd.get("target", 1))
			qd["claimed"] = bool(qd.get("claimed", false))
			qd["param"] = String(qd.get("param", ""))
			quests.append(qd)
	reroll_used = bool(d.get("reroll_used", false))
	streak = int(d.get("streak", 0))
	streak_last = String(d.get("streak_last", ""))

	var p: Dictionary = d.get("pass", {})
	if String(p.get("id", "")) == Quests.PASS_ID:
		pass_start = String(p.get("start", ""))
		pass_xp = int(p.get("xp", 0))
		pass_premium = bool(p.get("premium", false))
		pass_claimed_free.clear()
		for t in p.get("claimed_free", []):
			pass_claimed_free.append(int(t))
		pass_claimed_premium.clear()
		for t in p.get("claimed_premium", []):
			pass_claimed_premium.append(int(t))
	if legacy_head in ["helm_emas", "helm_putih"]:
		save_game()
	for id in owned:
		if Catalog.item(id).has("pasangan") and id not in d.get("owned", []):
			save_game()
			break
	changed.emit()


## Save lama hanya punya total bintang: bagi ke 2 bintang terdekat supaya rata-ratanya sama persis.
func _migrate_star_counts() -> void:
	var n := total_deliveries
	var total := clampi(total_stars, n, n * 5)
	var low := mini(total / n, 5)
	var high_count := total - low * n
	star_counts[low] += n - high_count
	if high_count > 0:
		star_counts[low + 1] += high_count


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	save_game()


## Reset semua progres (uang, level, upgrade, item, quest, Pass). Pengaturan tetap.
func reset_progress() -> void:
	money = 0
	level = 1
	level_progress = 0
	total_deliveries = 0
	total_stars = 0
	star_counts = [0, 0, 0, 0, 0, 0]
	recent_reviews = []
	reset_count = 0
	stats = empty_stats()
	upgrades = {"speed": 0, "brake": 0, "bag": 0}
	_reset_cosmetics()
	quest_date = ""
	quests = []
	reroll_used = false
	streak = 0
	streak_last = ""
	pass_start = ""
	pass_xp = 0
	pass_premium = false
	pass_claimed_free.clear()
	pass_claimed_premium.clear()
	ensure_daily()
	save_game()
	changed.emit()
