extends RefCounted
class_name PassStore
## Pembelian Qanterin Pass Premium lewat Google Play Billing.
## Sengaja belum aktif: dipasang di tahap 7 (plugin billing + produk
## Quests.PASS_PRODUCT_ID di Play Console). Setelah pembelian berhasil,
## cukup set GameData.pass_premium = true lalu GameData.save_game();
## hadiah premium tingkat yang sudah lewat otomatis bisa diklaim.


static func available() -> bool:
	return false


static func purchase() -> void:
	if not available():
		push_warning("Pembelian Pass belum tersedia sebelum rilis di Play Store.")
