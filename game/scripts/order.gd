extends RefCounted
class_name Order
## Satu pesanan: jemput di warung, antar ke rumah sebelum waktu habis.

var id: int
var pickup: Place
var dropoff: Place
var time_limit: float
var time_left: float
var pay: int
var picked := false
var condition := 1.0   # 1 = makanan utuh, 0 = hancur


func target() -> Place:
	return dropoff if picked else pickup


## Bintang 1-5: 60% sisa waktu, 40% kondisi makanan.
func stars() -> int:
	var time_score := clampf(time_left / (time_limit * 0.5), 0.0, 1.0)
	var score := 0.6 * time_score + 0.4 * condition
	return clampi(ceili(score * 5.0), 1, 5)


func tip() -> int:
	var s := stars()
	return 0 if s < 4 else roundi(pay * 0.1 * (s - 3) / 500.0) * 500
