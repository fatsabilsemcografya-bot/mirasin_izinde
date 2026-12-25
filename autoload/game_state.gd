# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# GameState: oyun boyunca hatırlanması gereken her şey burada tutulur.
# Her sahne bu bilgilere "GameState.country_id" gibi yazarak ulaşabilir.
extends Node

## Para veya puan değişince yayınlanır (sağ üstteki bar bunu dinler).
signal stats_changed

const MONTH_NAMES := [
	"Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran",
	"Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık",
]

## Puan türleri ve ekranda görünen adları (Seyahat Günlüğü'ndeki 4 boyut).
const SCORE_NAMES := {
	"hazirlik": "Hazırlık",
	"planlama": "Planlama",
	"bilgi": "Bilgi",
	"koruma": "Koruma",
}

## Araştırma için anonim katılımcı kodu (ör. "A07"). İsim YAZILMAZ.
var participant_code: String = ""

## Karakter oluşturma ekranında seçilenler (avatar parçaları, gezgin adı vb.).
var player: Dictionary = {}

## Haritadan seçilen ülkenin kodu (ör. "JPN") ve kıtası.
var country_id: String = ""
var continent_id: String = ""
var atlas_continent_id: String = ""

## Takvimden seçilen gidiş günü. month: 1 = Ocak ... 12 = Aralık, 0 = seçilmedi.
var year: int = 0
var month: int = 0
var day: int = 0
var duration_days: int = 0   # gezi süresi (ör. 7, 14, 21)

## Bavuldaki eşyaların kimlikleri ve ızgaradaki yerleri.
var suitcase: Array = []
## Her biri {"id": "mont", "x": 0, "y": 0, "r": false}; r = döndürülmüş mü.
var suitcase_layout: Array = []
var wardrobe_layout: Array = []

## Son bavul kontrolünün sonucu (Season.evaluate_packing döndürür). Bavul değişince silinir.
var packing: Dictionary = {}

## Ulaşım adımı: {"question_id", "order", "ratio", "vehicle_id" (son araç), "route_id", "vehicles", "days", "km", "arrival"}.
var transport: Dictionary = {}

## "planning" (hazırlanıyor) veya "arrived" (vardı).
var trip_state: String = "planning"

## Fotoğrafına bakılan miras alanlarının id'leri.
var visited_sites: Array = []
## Sorularını çözüp tamamlanan miras alanları (pasaport damgaları). Yolculuklar arasında kalır.
var completed_sites: Array = []
var market_log: Array = []

## Daha önce sorulan sorular (aynı soru üst üste gelmesin).
var asked_questions: Array = []

## Öğrencinin sınıfı (5-8; ön test başında seçilir, 0 = bilinmiyor). Genel sorular buna göre seçilir.
var grade: int = 0
## Soru istatistikleri: soru id → {"seen": kaç kez soruldu, "correct": kaç kez doğru, "kod": kazanım kodu}.
## Seçici, hiç sorulmamış ve yanlış bilinen soruları öne alır; böylece aynı sorular art arda gelmez.
var question_stats: Dictionary = {}
## Araştırma kaydı: oyunda cevaplanan her soru {"zaman", "baglam", "id", "kod", "secilen", "dogru_mu", "sure_ms"}.
var answer_log: Array = []
## Araştırma kaydı: her bavul kontrolü {"zaman", "ulke", "ay", "mevsim", "deneme", "uygun", "uygunsuz", "her_mevsim", "sure_ms"}.
## uygun / uygunsuz / her_mevsim eşya kimliklerinin listesidir; "deneme" o ülke için kaçıncı kontrol olduğudur.
var packing_log: Array = []
## Bölüm sonu sorularını geçilen ülkeler (sırayla) ve geçilmesi beklenen ülke.
var gates_passed: Array = []
## Geleneksel çocuk oyunlarında en iyi puanlar: {oyun_id: 0..100}.
var game_scores: Dictionary = {}
var gate_pending: String = ""
## Ön test ve son test sonuçları: {"tarih", "maddeler": [{"id", "kod", "secilen", "dogru_cevap", "dogru_mu", "sure_ms"}], "dogru", "toplam"}.
var pretest: Dictionary = {}
var posttest: Dictionary = {}

var money: int = 0
var scores: Dictionary = {}

## "Devam Et" denince açılacak sahne.
var current_scene: String = ""


func _ready() -> void:
	reset()


## Yeni bir oyun için her şeyi sıfırlar.
func reset() -> void:
	participant_code = ""
	player = {}
	money = int(ContentDB.setting("start_money"))
	scores = {"hazirlik": 0, "planlama": 0, "bilgi": 0, "koruma": 0}
	asked_questions = []
	grade = 0
	question_stats = {}
	answer_log = []
	packing_log = []
	gates_passed = []
	game_scores = {}
	gate_pending = ""
	pretest = {}
	posttest = {}
	visited_sites = []
	completed_sites = []
	market_log = []
	suitcase = []
	suitcase_layout = []
	wardrobe_layout = []
	current_scene = ""
	reset_trip()
	stats_changed.emit()


## Yeni bir yolculuk planı: ülke, tarih, bavul sonucu ve araç silinir; para, puan ve bavul kalır.
func reset_trip() -> void:
	country_id = ""
	continent_id = ""
	atlas_continent_id = ""
	year = 0
	month = 0
	day = 0
	duration_days = 0
	packing = {}
	transport = {}
	trip_state = "planning"
	# Araştırmada her yolculuk boş bavulla başlar; yoksa önceki ülkenin eşyaları sonraki ölçümü etkiler.
	if ContentDB.is_research():
		suitcase = []
		suitcase_layout = []
		wardrobe_layout = []


func set_country(id: String) -> void:
	if id != country_id:
		packing = {}   # yer değişti: bavul yeniden kontrol edilmeli
		var fixed := ContentDB.fixed_month(id)
		if fixed != 0 and fixed != month:   # araştırma: her ülkenin gidiş ayı sabit, tarih yeniden seçilir
			year = 0
			month = 0
			day = 0
	country_id = id
	continent_id = str(ContentDB.get_country(id).get("continent", ""))


func set_date(y: int, m: int, d: int, days: int) -> void:
	if m != month:
		packing = {}
	year = y
	month = m
	day = d
	duration_days = days


func add_money(amount: int) -> void:
	money += amount
	stats_changed.emit()


func set_score(key: String, value: int) -> void:
	scores[key] = value
	stats_changed.emit()


func total_score() -> int:
	var total := 0
	for key in scores:
		total += int(scores[key])
	return total


## Seçilen ayın adı ("Temmuz"); ay seçilmediyse boş metin.
func month_name() -> String:
	if month < 1 or month > 12:
		return ""
	return MONTH_NAMES[month - 1]


## "14 Temmuz 2027" gibi; tarih seçilmediyse boş metin.
func date_text() -> String:
	if month == 0 or day == 0:
		return ""
	return "%d %s %d" % [day, month_name(), year]


func has_date() -> bool:
	return month != 0 and day != 0 and duration_days > 0


## Kaydetmek için tüm bilgileri tek bir sözlüğe koyar.
func to_dict() -> Dictionary:
	return {
		"participant_code": participant_code,
		"player": player,
		"country_id": country_id,
		"continent_id": continent_id,
		"year": year,
		"month": month,
		"day": day,
		"duration_days": duration_days,
		"suitcase": suitcase,
		"suitcase_layout": suitcase_layout,
		"wardrobe_layout": wardrobe_layout,
		"packing": packing,
		"transport": transport,
		"trip_state": trip_state,
		"asked_questions": asked_questions,
		"grade": grade,
		"question_stats": question_stats,
		"answer_log": answer_log,
		"packing_log": packing_log,
		"gates_passed": gates_passed,
		"game_scores": game_scores,
		"gate_pending": gate_pending,
		"pretest": pretest,
		"posttest": posttest,
		"visited_sites": visited_sites,
		"completed_sites": completed_sites,
		"market_log": market_log,
		"money": money,
		"scores": scores,
		"current_scene": current_scene,
	}


## Kayıttan okunan sözlüğü geri yükler. Eksik alan varsa varsayılan değer kalır.
func from_dict(data: Dictionary) -> void:
	reset()
	participant_code = str(data.get("participant_code", participant_code))
	player = data.get("player", player)
	country_id = str(data.get("country_id", country_id))
	continent_id = str(data.get("continent_id", continent_id))
	year = int(data.get("year", year))
	month = int(data.get("month", month))
	day = int(data.get("day", day))
	duration_days = int(data.get("duration_days", duration_days))
	suitcase = data.get("suitcase", suitcase)
	suitcase_layout = data.get("suitcase_layout", suitcase_layout)
	wardrobe_layout = data.get("wardrobe_layout", wardrobe_layout)
	packing = data.get("packing", packing)
	transport = data.get("transport", transport)
	trip_state = str(data.get("trip_state", trip_state))
	asked_questions = data.get("asked_questions", asked_questions)
	grade = int(data.get("grade", 0))
	question_stats = data.get("question_stats", {})
	answer_log = data.get("answer_log", [])
	packing_log = data.get("packing_log", [])
	gates_passed = data.get("gates_passed", [])
	game_scores = data.get("game_scores", {})
	gate_pending = str(data.get("gate_pending", ""))
	pretest = data.get("pretest", {})
	posttest = data.get("posttest", {})
	visited_sites = data.get("visited_sites", visited_sites)
	completed_sites = data.get("completed_sites", completed_sites)
	market_log = data.get("market_log", [])
	money = int(data.get("money", money))
	scores.merge(data.get("scores", {}), true)
	current_scene = str(data.get("current_scene", current_scene))
	stats_changed.emit()


## Miras alanını "görüldü" olarak işaretler (aynı alan iki kez yazılmaz).
func mark_site_visited(id: String) -> void:
	if id != "" and not visited_sites.has(id):
		visited_sites.append(id)


func is_site_completed(id: String) -> bool:
	return completed_sites.has(id)


func complete_site(id: String) -> void:
	if id != "" and not completed_sites.has(id):
		completed_sites.append(id)


func add_score(key: String, amount: int) -> void:
	scores[key] = int(scores.get(key, 0)) + amount
	stats_changed.emit()

func buy_market_item(id: String, cost: int) -> bool:
	if cost <= 0 or money < cost or market_log.has(id):
		return false
	market_log.append(id)
	add_money(-cost)
	return true


## Cevaplanan bir soruyu kaydeder (soru seçici ve araştırma raporu için).
## context: "ulke", "miras:<id>", "surpriz", "bolum_sonu:<ülke>", "on_test", "son_test".
func record_answer(q: Dictionary, chosen: String, correct: bool, context: String, ms: int = 0) -> void:
	var id := str(q.get("id", ""))
	if id == "":
		return
	var st: Dictionary = question_stats.get(id, {"seen": 0, "correct": 0, "kod": str(q.get("kazanim_kodu", ""))})
	if not context in ["on_test", "son_test"]:
		st["seen"] = int(st["seen"]) + 1
		if correct:
			st["correct"] = int(st["correct"]) + 1
		question_stats[id] = st
	answer_log.append({
		"zaman": Time.get_datetime_string_from_system(false, true),
		"baglam": context,
		"id": id,
		"kod": str(q.get("kazanim_kodu", "")),
		"secilen": chosen,
		"dogru_mu": correct,
		"sure_ms": ms,
	})


## Bavul kontrolünü kaydeder. result: Season.evaluate_packing'in döndürdüğü sözlük.
func record_packing(result: Dictionary, ms: int = 0) -> void:
	var country := str(result["country_id"])
	var attempt := 1 + packing_log.filter(func(e): return str(e["ulke"]) == country).size()
	var split := Season.split_always_good(result["correct"])
	packing_log.append({
		"zaman": Time.get_datetime_string_from_system(false, true),
		"ulke": country,
		"ay": int(result["month"]),
		"mevsim": str(result["season"]),
		"deneme": attempt,
		"uygun": split["mevsimlik"],
		"uygunsuz": result["wrong"].duplicate(),
		"her_mevsim": split["her_mevsim"],
		"sure_ms": ms,
	})


func pretest_ids() -> Array:
	var out: Array = []
	for item in pretest.get("maddeler", []):
		out.append(str(item["id"]))
	return out


func has_pretest() -> bool:
	return not pretest.is_empty()


## Bir ülkeye varınca çağrılır: o ülkeden ayrılmadan önce bölüm sonu soruları beklenir.
func arrive_in(country: String) -> void:
	if country != "" and not gates_passed.has(country):
		gate_pending = country


func pass_gate(country: String) -> void:
	if country != "" and not gates_passed.has(country):
		gates_passed.append(country)
	if gate_pending == country:
		gate_pending = ""
