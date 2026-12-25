# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# ContentDB: oyunun içeriğini data/ klasöründeki JSON dosyalarından okur:
#   items.json (eşyalar), continents.json (kıtalar), world_countries.geojson (ülke haritası),
#   packing_rules.json (mevsim puanı), questions.json (sıralama soruları), vehicles.json (ulaşım araçları),
#   settings.json (genel ayarlar), texts.json (uzun metinler),
#   miras_alanlari.csv (miras alanları ve fotoğrafları; Excel'den "CSV UTF-8" olarak kaydedilir),
#   miras_sorulari.csv (her miras alanının dedektif soruları),
#   ulke_sorulari.csv (varışta rehberin sorduğu ülke soruları),
#   giris_noktalari.csv (ülkeye giriş yerleri: havalimanı, sınır kapısı, gar, liman),
#   gorsel_kaynaklari.csv (öteki resimlerin kaynak ve lisans bilgisi).
# Yeni içerik eklemek için kod değil, sadece data/ dosyaları değişir.
# Dosyada hatalı bir satır varsa oyun çökmez; Godot'nun Çıktı panelinde uyarı görünür.
extends Node

const ITEMS_PATH := "res://data/items.json"
const CONTINENTS_PATH := "res://data/continents.json"
const COUNTRIES_PATH := "res://data/world_countries.geojson"
const RULES_PATH := "res://data/packing_rules.json"
const QUESTIONS_PATH := "res://data/questions.json"
const VEHICLES_PATH := "res://data/vehicles.json"
const SETTINGS_PATH := "res://data/settings.json"
const TEXTS_PATH := "res://data/texts.json"
const SITES_PATH := "res://data/miras_alanlari.csv"
const IMAGE_CREDITS_PATH := "res://data/gorsel_kaynaklari.csv"
const SITE_QUESTIONS_PATH := "res://data/miras_sorulari.csv"
const COUNTRY_QUESTIONS_PATH := "res://data/ulke_sorulari.csv"
const ENTRY_POINTS_PATH := "res://data/giris_noktalari.csv"
const PEOPLE_PATH := "res://data/kisiler.csv"
const GAMES_PATH := "res://data/cocuk_oyunlari.csv"
## Giriş yeri türleri ve ekranda görünen adları.
const ENTRY_TYPES := {"havalimani": "havalimanı", "sinir_kapisi": "sınır kapısı", "gar": "gar", "liman": "liman"}
## Gidilen ülkede aracın giriş yeri yoksa sırayla denenecek yerler (ör. adaya otobüsle: feribotla limana).
const ENTRY_FALLBACK := {
	"havalimani": ["havalimani", "liman", "sinir_kapisi", "gar"],
	"sinir_kapisi": ["sinir_kapisi", "liman", "havalimani", "gar"],
	"gar": ["gar", "sinir_kapisi", "liman", "havalimani"],
	"liman": ["liman", "havalimani", "sinir_kapisi", "gar"],
}
## miras_alanlari.csv'nin "gorsel" sütununa sadece dosya adı yazılırsa resim bu klasörde aranır.
const SITE_IMAGE_DIR := "res://assets/miras/"
## Oyunda kullanılabilecek lisanslar (büyük/küçük harf fark etmez, sürüm numarası serbest).
## Bunların dışındaki resimler (ör. "tüm hakları saklıdır", CC BY-NC, CC BY-ND) yarışma projesinde kullanılmaz.
const ALLOWED_LICENSES := ["CC0", "KAMU MALI", "PUBLIC DOMAIN", "PD", "CC BY", "CC BY-SA"]

## settings.json'da bir ayar eksikse bu değerler kullanılır.
const DEFAULT_SETTINGS := {
	"start_money": 1000,
	"currency": "Gezi Parası",
	"start_country": "TUR",
	"enabled_countries": [],
	"enabled_sites": [],
	"research_version": "",
	"country_months": {},
	"packing_min_items": 0,
	"first_year": 2027,
	"trip_lengths": [7, 14, 21],
	"max_weight": 10,
	"suitcase_grid": [8, 5],
	"wardrobe_grid": [10, 7],
	"map_colors": ["#f4c26b", "#a8d08d", "#f29e8e", "#c7a5e0", "#f7e08a", "#e8a7c8", "#b9c98a"],
	"heritage_rules": {
		"pass_ratio": 0.5,
		"points_per_correct": 10,
		"money_per_correct": 50,
		"score_key": "bilgi",
		"unlock_in_order": true,
		"guide_name": "Rehber Ada",
		"player_model": "character-male-a",
		"view": "birinci_sahis",
		"coin_count": 20,
		"coin_value": 20,
		"surprise_count": 6,
		"surprise_points": 15,
		"surprise_money": 40,
		"realistic_textures": true,
		"guide_model": "character-female-b",
	},
	"question_rules": {
		"country_count": 3,
		"site_count": 3,
		"gate_count": 6,
		"gate_pass_ratio": 0.67,
		"gate_points": 30,
		"gate_money": 150,
		"pretest_count": 20,
		"posttest_count": 20,
		"require_pretest": true,
	},
}

var items: Array[Dictionary] = []
var continents: Array[Dictionary] = []
var questions: Array[Dictionary] = []
var vehicles: Array[Dictionary] = []
## Miras alanları (miras_alanlari.csv). Her biri sütun adı → değer sözlüğü.
var heritage_sites: Array[Dictionary] = []
## Öteki resimlerin kaynakları (gorsel_kaynaklari.csv).
var image_credits: Array[Dictionary] = []
## Miras alanı soruları (miras_sorulari.csv): miras_id → soru listesi.
var site_questions: Dictionary = {}
## Ülke soruları (ulke_sorulari.csv): ülke kodu → soru listesi.
var country_questions: Dictionary = {}
## Giriş yerleri (giris_noktalari.csv).
var entry_points: Array[Dictionary] = []
## Geleneksel çocuk oyunları (data/cocuk_oyunlari.csv).
var children_games: Array[Dictionary] = []
## Ülkeyle / miras alanıyla özdeşleşmiş kişiler (data/kisiler.csv): soruları onlar sorar.
var people: Array[Dictionary] = []

## Ülkeler. Her biri: id, name, continent, label (Vector2: boylam, enlem), color_group,
## polygons (Array[PackedVector2Array], boylam-enlem), bounds (Rect2, boylam-enlem).
var countries: Array[Dictionary] = []

var settings: Dictionary = {}
var packing_rules: Dictionary = {}
var texts: Dictionary = {}

var _items_by_id: Dictionary = {}
var _continents_by_id: Dictionary = {}
var _countries_by_id: Dictionary = {}
var _questions_by_id: Dictionary = {}
var _vehicles_by_id: Dictionary = {}
var _sites_by_id: Dictionary = {}
var _image_cache: Dictionary = {}


func _ready() -> void:
	load_all()


func load_all() -> void:
	_load_table(ITEMS_PATH, "items", ["id", "name", "weight", "tags", "size"], items, _items_by_id, _check_item)
	_load_table(CONTINENTS_PATH, "continents", ["id", "name", "map_pos"], continents, _continents_by_id, _check_continent)
	_load_table(QUESTIONS_PATH, "questions", ["id", "prompt", "items"], questions, _questions_by_id, _check_question)
	_load_table(VEHICLES_PATH, "vehicles", ["id", "name", "min_ratio", "days", "cost"], vehicles, _vehicles_by_id, _check_vehicle)
	vehicles.sort_custom(func(a, b): return float(a["min_ratio"]) < float(b["min_ratio"]))

	settings = DEFAULT_SETTINGS.duplicate(true)
	settings.merge(_read_dict(SETTINGS_PATH), true)
	packing_rules = _read_dict(RULES_PATH)
	texts = _read_dict(TEXTS_PATH).get("texts", {})
	_load_countries()
	_load_sites()
	image_credits = read_csv(IMAGE_CREDITS_PATH)
	_load_site_questions()
	country_questions = _load_questions(COUNTRY_QUESTIONS_PATH, "ulke_kodu")
	_load_school_questions()
	entry_points = read_csv(ENTRY_POINTS_PATH)
	children_games = read_csv(GAMES_PATH)
	people = _load_people()


# --- Eşyalar ---------------------------------------------------------------

func has_item(id: String) -> bool:
	return _items_by_id.has(id)


func get_item(id: String) -> Dictionary:
	return _items_by_id.get(id, {})


## Eşyanın ızgarada kapladığı alan (sütun, satır). rotated: döndürülmüşse en ve boy yer değiştirir.
func item_size(id: String, rotated: bool = false) -> Vector2i:
	var s: Array = get_item(id).get("size", [1, 1])
	var size := Vector2i(int(s[0]), int(s[1]))
	return Vector2i(size.y, size.x) if rotated else size


func item_color(id: String) -> Color:
	var text_color := str(get_item(id).get("color", ""))
	return Color.from_string(text_color, Color(0.6, 0.6, 0.65))


## Eşyanın resmi (icon alanı boşsa veya dosya yoksa null).
## Resimler önbellekte tutulur: _draw() içinde her seferinde yeniden yüklenen resim
## çizimden hemen sonra bellekten silinip beyaz kutu olarak görünebiliyordu.
func item_icon(id: String) -> Texture2D:
	var path := str(get_item(id).get("icon", ""))
	if path == "":
		return null
	return load_image(path)


## Verilen eşyaların toplam ağırlığı (kg).
func total_weight(ids: Array) -> float:
	var total := 0.0
	for id in ids:
		total += float(get_item(id).get("weight", 0.0))
	return total


## Ağırlığı ekranda yazmak için: 8.0 → "8", 2.5 → "2.5".
func format_kg(value: float) -> String:
	var rounded := snappedf(value, 0.1)
	if is_equal_approx(rounded, roundf(rounded)):
		return str(int(roundf(rounded)))
	return str(rounded)


# --- Kıtalar ve ülkeler ----------------------------------------------------

func get_continent(id: String) -> Dictionary:
	return _continents_by_id.get(id, {})


## Kıtanın ekranda görünen adı ("Avrupa"); bulunamazsa id'nin kendisi.
func continent_name(id: String) -> String:
	return str(get_continent(id).get("name", id))


func has_country(id: String) -> bool:
	return _countries_by_id.has(id)


func get_country(id: String) -> Dictionary:
	return _countries_by_id.get(id, {})


func country_name(id: String) -> String:
	return str(get_country(id).get("name", id))


## Ülkenin enlemi (mevsim hesabı için). Kuzey yarım küre artı, güney eksi.
func country_latitude(id: String) -> float:
	return get_country(id).get("label", Vector2.ZERO).y


## settings.json'daki enabled_countries boşsa bütün ülkeler seçilebilir.
func is_country_enabled(id: String) -> bool:
	var enabled: Array = settings.get("enabled_countries", [])
	return enabled.is_empty() or enabled.has(id)


## Türkçe harf ve büyük/küçük harf farkını yok sayarak ülke arar; ilk uyan ülkenin id'si.
func find_country(query: String) -> String:
	var q := _fold(query.strip_edges())
	if q == "":
		return ""
	var contains := ""
	for c in countries:
		var folded := _fold(str(c["name"]))
		if folded.begins_with(q):
			return c["id"]
		if contains == "" and folded.contains(q):
			contains = c["id"]
	return contains


# --- Sorular, araçlar, ayarlar, metinler ------------------------------------

func get_question(id: String) -> Dictionary:
	return _questions_by_id.get(id, {})


func get_vehicle(id: String) -> Dictionary:
	return _vehicles_by_id.get(id, {})


func setting(key: String) -> Variant:
	return settings.get(key, DEFAULT_SETTINGS.get(key))


## texts.json'daki metni getirir ve {ad} yerlerini values ile doldurur.
func text(key: String, values: Dictionary = {}) -> String:
	var t := str(texts.get(key, key))
	for k in values:
		t = t.replace("{%s}" % k, str(values[k]))
	return t


## settings.json'daki "#e8b86d" gibi renk listesini Color listesine çevirir.
func color_list(key: String) -> Array[Color]:
	var out: Array[Color] = []
	for c in setting(key):
		out.append(Color.from_string(str(c), Color.GRAY))
	return out


## settings.json'daki [sütun, satır] ayarını Vector2i olarak verir.
func grid_size(key: String) -> Vector2i:
	var v: Array = setting(key)
	return Vector2i(maxi(1, int(v[0])), maxi(1, int(v[1])))


# --- Miras alanları ve resimler ---------------------------------------------

func get_site(id: String) -> Dictionary:
	return _sites_by_id.get(id, {})


## Ülkedeki miras alanları (miras_alanlari.csv'deki sırayla).
func sites_for_country(country_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for site in heritage_sites:
		if site["ulke_kodu"] == country_id and is_site_enabled(str(site["id"])):
			out.append(site)
	return out


## settings.json'daki enabled_sites boşsa ülkedeki bütün miras alanları gezilir.
func is_site_enabled(id: String) -> bool:
	var enabled: Array = settings.get("enabled_sites", [])
	return enabled.is_empty() or enabled.has(id)


## Araştırma sürümünün numarası (settings.json → research_version). Boş metin = normal oyun.
## Doluysa: test grubu, oyun içi ön/son test ve internet bağlantısı kapalıdır.
func research_version() -> String:
	return str(settings.get("research_version", "")).strip_edges()


func is_research() -> bool:
	return research_version() != ""


## Bir ülkeye gidilecek sabit ay (settings.json → country_months). 0 = ayı oyuncu seçer.
func fixed_month(country: String) -> int:
	return int(settings.get("country_months", {}).get(country, 0))


## Gidiş ayları sabit mi? (araştırmada herkes aynı ülkeye aynı ayda gider)
func has_fixed_months() -> bool:
	return not settings.get("country_months", {}).is_empty()


## En az bir miras alanı olan ülkelerin kodları.
func countries_with_sites() -> Array:
	var out := []
	for site in heritage_sites:
		if not out.has(site["ulke_kodu"]):
			out.append(site["ulke_kodu"])
	return out


## Miras alanının haritadaki yeri (boylam, enlem). Koordinat yazılmamışsa Vector2.INF.
## Excel'in Türkçe sürümü ondalık için virgül kullanır (41,0086); ikisi de okunur.
func site_lonlat(site: Dictionary) -> Vector2:
	var lat_text := str(site.get("enlem", "")).replace(",", ".").strip_edges()
	var lon_text := str(site.get("boylam", "")).replace(",", ".").strip_edges()
	if not lat_text.is_valid_float() or not lon_text.is_valid_float():
		return Vector2.INF
	return Vector2(lon_text.to_float(), lat_text.to_float())


## Miras alanının bütün soruları (miras_sorulari.csv). Her biri: id, soru, dogru_cevap, yanlislar,
## aciklama, sinif, kazanim_kodu, zorluk, test, kapsam, kaynak (miras_id).
func questions_for_site(site_id: String) -> Array:
	return site_questions.get(site_id, [])


## Sürpriz sorular ve bölüm sonu için: ülke soruları + o ülkedeki bütün miras alanı soruları.
func questions_for_country(country_id: String) -> Array:
	var pool: Array = country_questions.get(country_id, []).duplicate()
	for site in sites_for_country(country_id):
		pool.append_array(questions_for_site(str(site["id"])))
	return pool


## Varışta rehberin sorduğu sorular: ülke sorularından (settings.question_rules.country_count, 3) +
## oyuncunun sınıf düzeyine uygun bir genel Maarif sorusu. Daha önce sorulanlar sona kalır.
func country_quiz(country_id: String) -> Array:
	var n := int(question_rule("country_count"))
	var out := _pretest_for("ulke", country_id).slice(0, n)
	out.append_array(pick(country_questions.get(country_id, []), n - out.size(), out))
	out.append_array(pick(general_for_grade(["harita", "toplum"]), 1, out))
	if out.size() < n + 1:
		out.append_array(pick(general_for_grade([]), n + 1 - out.size(), out))
	return out


## Miras alanında sorulan sorular (settings.question_rules.site_count, 3). Alanın soruları yetmezse
## "Ortak Mirasımız" öğrenme alanından genel sorularla tamamlanır.
func site_quiz(site_id: String) -> Array:
	var n := int(question_rule("site_count"))
	var out := _pretest_for("miras", site_id).slice(0, n)
	out.append_array(pick(questions_for_site(site_id), n - out.size(), out))
	if out.size() < n:
		var area := "doga" if str(get_site(site_id).get("tur", "")) == "Doğal" else "miras"
		out.append_array(pick(general_for_grade([area]), n - out.size(), out))
	return out


## Bölüm sonu (ülkeden ayrılma) soruları: ülke + o ülkede GEZİLEN alanların soruları.
## Önce hiç sorulmamış ya da yanlış cevaplanmış sorular gelir.
func gate_quiz(country_id: String) -> Array:
	var pool: Array = country_questions.get(country_id, []).duplicate()
	for site in sites_for_country(country_id):
		var sid := str(site["id"])
		if GameState.visited_sites.has(sid) or GameState.is_site_completed(sid):
			pool.append_array(questions_for_site(sid))
	return pick(pool, int(question_rule("gate_count")))


func question_rule(key: String) -> Variant:
	var rules: Dictionary = settings.get("question_rules", {})
	return rules.get(key, DEFAULT_SETTINGS["question_rules"].get(key))


## Oyuncunun sınıfına (ön testte seçilir) uygun genel sorular; areas boşsa hepsi.
func general_for_grade(areas: Array) -> Array:
	var grade := GameState.grade
	var out: Array = []
	for q in school_questions:
		if not areas.is_empty() and not areas.has(q["kategori"]):
			continue
		if grade > 0 and int(q["sinif"]) > grade:
			continue
		out.append(q)
	if out.is_empty() and not areas.is_empty():
		return general_for_grade([])
	return out


## Havuzdan n soru seçer. Hiç sorulmamış sorular önce, sonra en az sorulanlar; doğru bilinenler
## yanlış bilinenlerden sonra gelir. Eşitlikte rastgele. exclude: zaten seçilmiş sorular.
func pick(pool: Array, n: int, exclude: Array = []) -> Array:
	var ids := {}
	for q in exclude:
		ids[q["id"]] = true
	var cands: Array = []
	for q in pool:
		if ids.has(q["id"]):
			continue
		ids[q["id"]] = true
		var st: Dictionary = GameState.question_stats.get(q["id"], {})
		var seen := int(st.get("seen", 0))
		var right := int(st.get("correct", 0))
		var score := seen * 10.0 + (5.0 if right > 0 and right >= seen else 0.0) + randf() * 3.0
		cands.append([score, q])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	for c in cands.slice(0, n):
		out.append(c[1])
	return out


## Bir sorunun kimliği (CSV'de id sütunu yoksa sorudan üretilir).
func question_id(row: Dictionary, prefix: String) -> String:
	var id := str(row.get("id", "")).strip_edges()
	if id != "":
		return id
	return "%s_%s" % [prefix, str(hash(str(row.get("soru", "")))).replace("-", "n")]


## Ön test: OYUNDA SORULAN ülke ve miras alanı sorularından (test sütunu "on_son").
## Ana ülkelerin (en az 5 miras alanı olan ülkeler; öğrenci listesindeki 15 ülke) her birinden 1 ülke
## sorusu + kalan sayı kadar ilk açılan alanların miras sorularından. Bu maddeler oyunda o ülkeye/alana
## gelindiğinde ilk sırada sorulur (country_quiz / site_quiz), son testte de aynen tekrar edilir.
## Katılımcı koduna göre karıştırılır: aynı kodla yeniden başlanırsa aynı test gelir.
func pretest_items() -> Array:
	var n := int(question_rule("pretest_count"))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("on_test:" + GameState.participant_code)
	var by_country := {}
	var by_site := {}
	for q in _test_eligible():
		match str(q["kapsam"]):
			"ulke":
				var c := str(q.get("ulke_kodu", ""))
				if not by_country.has(c):
					by_country[c] = []
				by_country[c].append(q)
			"miras":
				var sid := str(q.get("miras_id", ""))
				if not by_site.has(sid):
					by_site[sid] = []
				by_site[sid].append(q)
	var main: Array = []
	for c in countries_with_sites():
		if sites_for_country(c).size() >= 5 and by_country.has(c):
			main.append(c)
	main.sort()
	_shuffle(main, rng)
	var out: Array = []
	for c in main:
		if out.size() >= n:
			break
		var list: Array = by_country[c]
		list.sort_custom(func(x, y): return str(x["id"]) < str(y["id"]))
		out.append(list[rng.randi() % list.size()])
	# Kalan maddeler: her ana ülkenin ilk üç alanından (oyuncunun büyük olasılıkla göreceği yerler).
	var site_pool: Array = []
	for c in main:
		var sites := sites_for_country(c)
		for k in mini(3, sites.size()):
			var sid := str(sites[k]["id"])
			if by_site.has(sid):
				var list: Array = by_site[sid]
				list.sort_custom(func(x, y): return str(x["id"]) < str(y["id"]))
				site_pool.append(list[rng.randi() % list.size()])
	_shuffle(site_pool, rng)
	var used_countries := {}
	for q in site_pool:
		if out.size() >= n:
			break
		var c := str(q.get("ulke_kodu", ""))
		if used_countries.has(c):
			continue
		used_countries[c] = true
		out.append(q)
	# Dinamik, miras listesi ve ülkelerle birebir tutarlı değişken sorular ekle
	var used_ids := {}
	for q in out:
		used_ids[str(q.get("id", ""))] = true
	var dyn_pool := DinamikSoru.generate_pool("genel", "", "on_test_dyn:" + GameState.participant_code, n)
	for dq in dyn_pool:
		if out.size() >= n:
			break
		var did := str(dq.get("id", ""))
		if used_ids.has(did):
			continue
		used_ids[did] = true
		_all_questions_by_id[did] = dq
		out.append(dq)
	return out


## Öğretmen test grubu odası için kapsama (ülke / kıta / genel) ve sınıf düzeyine göre
## tutarlı, değişken ve TYMM kazanım kodlu soru seti hazırlar.
## Aynı oda kodu (room_seed) ile bağlanan tüm öğrenciler aynı soruları görür.
func room_test_items(scope_type: String, scope_value: String, grade: int, count: int, room_seed: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("room:%s:%s:%s:%d" % [room_seed, scope_type, scope_value, grade])
	var static_pool: Array = []
	var general_pool: Array = []
	for q in _all_questions_by_id.values():
		var q_grade := int(q.get("sinif", 0))
		if grade > 0 and q_grade > grade:
			continue
		var kapsam := str(q.get("kapsam", ""))
		if kapsam == "genel":
			general_pool.append(q)
			continue
		var cid := str(q.get("ulke_kodu", "")).to_upper()
		var cont := str(get_country(cid).get("continent", ""))
		if scope_type == "ulke" and cid != scope_value.to_upper():
			continue
		if scope_type == "kita" and cont != scope_value:
			continue
		static_pool.append(q)
	static_pool.sort_custom(func(a, b): return str(a["id"]) < str(b["id"]))
	general_pool.sort_custom(func(a, b): return str(a["id"]) < str(b["id"]))
	_shuffle(static_pool, rng)
	_shuffle(general_pool, rng)
	var dyn_pool := DinamikSoru.generate_pool(scope_type, scope_value, "room_dyn:%s:%s:%s" % [room_seed, scope_type, scope_value], count)
	var out: Array = []
	var used := {}
	var dyn_quota := maxi(2, count / 3)
	for q in static_pool:
		if out.size() >= count - dyn_quota:
			break
		var id := str(q.get("id", ""))
		if not used.has(id):
			used[id] = true
			out.append(q)
	for dq in dyn_pool:
		if out.size() >= count:
			break
		var did := str(dq.get("id", ""))
		if not used.has(did):
			used[did] = true
			_all_questions_by_id[did] = dq
			out.append(dq)
	for q in general_pool:
		if out.size() >= count:
			break
		var id := str(q.get("id", ""))
		if not used.has(id):
			used[id] = true
			out.append(q)
	_shuffle(out, rng)
	return out


## Ön testte sorulmuş ve henüz oyunda sorulmamış maddeler (ülke ya da alan için): oyunda önce bunlar sorulur.
func _pretest_for(kapsam: String, key: String) -> Array:
	var out: Array = []
	for id in GameState.pretest_ids():
		var q: Dictionary = _all_questions_by_id.get(id, {})
		if q.is_empty() or str(q.get("kapsam", "")) != kapsam:
			continue
		if (kapsam == "ulke" and str(q.get("ulke_kodu", "")) == key) or (kapsam == "miras" and str(q.get("miras_id", "")) == key):
			if not GameState.question_stats.has(id):
				out.append(q)
	return out


## Son test: ön testteki maddelerin konusu işlenmiş olanları (AYNI sorular; ön-son karşılaştırması
## bunlarla yapılır) + oyunda gerçekten sorulmuş ülke/alan soruları + gerekirse gezilen yerlerin
## diğer test maddeleri.
func posttest_items() -> Array:
	var n := int(question_rule("posttest_count"))
	var covered_countries := {}
	for c in GameState.gates_passed:
		covered_countries[c] = true
	var covered_sites := {}
	for s in GameState.visited_sites + GameState.completed_sites:
		covered_sites[s] = true
		var site := get_site(str(s))
		if not site.is_empty():
			covered_countries[site["ulke_kodu"]] = true
	var out: Array = []
	var used := {}
	for id in GameState.pretest_ids():
		var q: Dictionary = _all_questions_by_id.get(id, {})
		if q.is_empty():
			continue
		var ok := false
		match str(q["kapsam"]):
			"ulke":
				ok = covered_countries.has(q.get("ulke_kodu", ""))
			"miras":
				ok = covered_sites.has(q.get("miras_id", "")) or GameState.question_stats.has(id)
			_:
				ok = GameState.question_stats.has(id)
		if ok:
			out.append(q)
			used[id] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("son_test:" + GameState.participant_code + str(GameState.gates_passed.size()))
	# Oyunda sorulmuş sorular (ülke/miras önce), sonra gezilen yerlerin diğer test maddeleri.
	var asked: Array = []
	var others: Array = []
	for id in GameState.question_stats:
		if used.has(id):
			continue
		var q: Dictionary = _all_questions_by_id.get(id, {})
		if q.is_empty():
			continue
		if str(q["kapsam"]) in ["ulke", "miras"]:
			asked.append(q)
		else:
			others.append(q)
	_shuffle(asked, rng)
	_shuffle(others, rng)
	var content: Array = []
	for q in _test_eligible():
		if used.has(q["id"]) or GameState.question_stats.has(q["id"]):
			continue
		match str(q["kapsam"]):
			"ulke":
				if covered_countries.has(q["ulke_kodu"]):
					content.append(q)
			"miras":
				if covered_sites.has(q["miras_id"]):
					content.append(q)
	_shuffle(content, rng)
	for list in [asked, content]:
		for q in list:
			if out.size() >= n:
				break
			out.append(q)
	var max_general := n / 4
	for q in others:
		if out.size() >= n or max_general <= 0:
			break
		out.append(q)
		max_general -= 1
	return out


func _test_eligible() -> Array:
	var out: Array = []
	for q in _all_questions_by_id.values():
		if str(q.get("test", "")) == "on_son":
			out.append(q)
	return out


func get_any_question(id: String) -> Dictionary:
	return _all_questions_by_id.get(id, {})


func kazanim(code: String) -> Dictionary:
	return kazanimlar.get(code, {})


func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t


var school_questions: Array = []
## Bütün sorular (genel, ülke, miras): id → soru. Ön/son test ve dışa aktarma için.
var _all_questions_by_id: Dictionary = {}
## Öğrenme çıktıları (data/kazanimlar.csv): kod → {kod, sinif, ders, ogrenme_alani, ogrenme_ciktisi}.
var kazanimlar: Dictionary = {}


func _load_school_questions() -> void:
	for row in read_csv("res://data/kazanimlar.csv"):
		kazanimlar[str(row["kod"])] = row
	for row in read_csv("res://data/sosyal_bilgiler_sorulari.csv"):
		var q := {
			"id": question_id(row, "g"),
			"kapsam": "genel",
			"kategori": str(row["kategori"]),
			"soru": str(row["soru"]),
			"dogru_cevap": str(row["dogru_cevap"]),
			"yanlislar": [row["yanlis_1"], row["yanlis_2"], row["yanlis_3"]],
			"aciklama": str(row["aciklama"]),
			"sinif": int(row["sinif"]),
			"ogrenme_alani": str(row["ogrenme_alani"]),
			"kazanim_kodu": str(row.get("kazanim_kodu", "")),
			"zorluk": int(row.get("zorluk", "1")),
			"test": str(row.get("test", "oyun")),
		}
		school_questions.append(q)
		_all_questions_by_id[q["id"]] = q
	for group in [site_questions, country_questions]:
		for key in group:
			for q in group[key]:
				_all_questions_by_id[q["id"]] = q


## Ülkeye bu araçla gelinince başlanacak yer: {"tur", "ad", "lonlat", "yedek"}.
## yedek = true ise aracın kendi giriş yeri bu ülkede yok (ör. Japonya'ya otobüsle → liman).
## Hiç giriş yeri yazılmamışsa ülkenin ortası ("Şehir merkezi") kullanılır.
func entry_point(country_id: String, vehicle_id: String) -> Dictionary:
	var wanted := str(get_vehicle(vehicle_id).get("giris", "havalimani"))
	var order: Array = ENTRY_FALLBACK.get(wanted, ENTRY_FALLBACK["havalimani"])
	for kind in order:
		for e in entry_points:
			if str(e.get("ulke_kodu", "")).to_upper() == country_id and str(e.get("tur", "")) == kind:
				var p := site_lonlat(e)
				if p == Vector2.INF:
					continue
				return {"tur": kind, "ad": str(e.get("ad", "")), "lonlat": p, "yedek": kind != wanted, "istenen": wanted}
	return {"tur": "", "ad": "Şehir merkezi", "lonlat": get_country(country_id).get("label", Vector2.ZERO),
			"yedek": true, "istenen": wanted}


## Ülkenin geleneksel çocuk oyunları (dosyadaki sırayla).
func games_for_country(country_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g in children_games:
		if str(g.get("ulke_kodu", "")).to_upper() == country_id and str(g.get("id", "")) != "":
			out.append(g)
	return out


## Yolculuğun bittiği yer: iki araçlı rotada son aracın vardığı yer (GameState.transport.arrival),
## yoksa aracın giriş yeri.
func arrival_entry(country_id: String) -> Dictionary:
	var a = GameState.transport.get("arrival", {})
	if typeof(a) == TYPE_DICTIONARY and a.has("lon") and str(a.get("tur", "")) != "":
		return {"tur": str(a["tur"]), "ad": str(a.get("ad", "")), "lonlat": Vector2(float(a["lon"]), float(a["lat"])),
			"yedek": false, "istenen": str(a["tur"])}
	return entry_point(country_id, str(GameState.transport.get("vehicle_id", "ucak")))


## Miras alanı kuralları (settings.json → heritage_rules); eksik ayar varsa varsayılan kullanılır.
func heritage_rule(key: String) -> Variant:
	var rules: Dictionary = DEFAULT_SETTINGS["heritage_rules"].duplicate()
	var custom = settings.get("heritage_rules", {})
	if typeof(custom) == TYPE_DICTIONARY:
		rules.merge(custom, true)
	return rules.get(key)


## Miras alanının fotoğrafı (gorsel sütunu boşsa veya dosya yoksa null).
func site_image(site: Dictionary) -> Texture2D:
	var path := str(site.get("gorsel", "")).strip_edges()
	if path == "":
		return null
	if not path.begins_with("res://"):
		path = SITE_IMAGE_DIR + path
	return load_image(path)


## Resmi yükler. Godot editörü resmi henüz içe aktarmadıysa (editör kapalıyken klasöre
## yeni resim atıldıysa) dosyayı doğrudan okumayı da dener.
func load_image(path: String) -> Texture2D:
	if _image_cache.has(path):
		return _image_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img:
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		push_warning("Resim bulunamadı: %s" % path)
	_image_cache[path] = tex
	return tex


## Fotoğrafın altına yazılacak kaynak satırı: "Fotoğraf: Yazar • CC BY-SA 4.0 • Wikimedia Commons".
func site_credit_line(site: Dictionary) -> String:
	if str(site.get("gorsel", "")) == "":
		return ""
	var parts: PackedStringArray = []
	var author := str(site.get("gorsel_yazar", ""))
	parts.append("Fotoğraf: " + (author if author != "" else "yazar bilinmiyor"))
	var lic := str(site.get("gorsel_lisans", ""))
	parts.append(lic if lic != "" else "LİSANS BİLGİSİ EKSİK")
	var src := str(site.get("gorsel_kaynak", ""))
	if src != "":
		parts.append(source_name(src))
	var change := str(site.get("gorsel_degisiklik", ""))
	if change != "":
		parts.append(change)
	return " • ".join(parts)


## Bağlantıdan kısa kaynak adı: commons.wikimedia.org → "Wikimedia Commons".
func source_name(url: String) -> String:
	if url.contains("commons.wikimedia.org"):
		return "Wikimedia Commons"
	if url.contains("openmoji.org"):
		return "OpenMoji"
	var host := url.replace("https://", "").replace("http://", "").get_slice("/", 0)
	return host if host != "" else url


func is_license_allowed(license: String) -> bool:
	var l := license.strip_edges().to_upper()
	if l == "":
		return false
	var dashed := l.replace(" ", "-")
	if dashed.contains("-NC") or dashed.contains("-ND"):
		return false   # ticari olmayan / türetilemez lisanslar oyunda kullanılmaz
	for ok in ALLOWED_LICENSES:
		if l.begins_with(ok):
			return true
	return false


## CSV dosyasını okur: ilk satır sütun adları, sonraki her satır bir sözlük.
## Excel'in Türkçe sürümü noktalı virgül (;) kullanır, İngilizce sürümü virgül (,); ikisi de olur.
## Dosya Excel'de "CSV UTF-8 (Virgülle ayrılmış)" seçilerek kaydedilmeli; yoksa Türkçe harfler bozulur.
func read_csv(path: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		push_warning("İçerik dosyası bulunamadı: %s" % path)
		return rows
	var file := FileAccess.open(path, FileAccess.READ)
	var first := file.get_line()
	var delim := ";" if first.count(";") >= first.count(",") else ","
	file.seek(0)
	var header := file.get_csv_line(delim)
	if header.is_empty():
		return rows
	for i in header.size():
		header[i] = header[i].replace("\ufeff", "").strip_edges().to_lower()
	var line_no := 1
	while not file.eof_reached():
		var cells := file.get_csv_line(delim)
		line_no += 1
		if cells.size() == 1 and cells[0].strip_edges() == "":
			continue   # boş satır
		var row := {"_satir": line_no}
		var empty := true
		for i in header.size():
			var v := cells[i].strip_edges() if i < cells.size() else ""
			if v.contains("\ufffd"):
				push_warning("%s satır %d: Türkçe harfler bozuk görünüyor. Dosyayı Excel'de \"CSV UTF-8\" olarak kaydedin." % [path.get_file(), line_no])
			if v != "":
				empty = false
			row[header[i]] = v
		if not empty:
			rows.append(row)
	return rows


func _load_sites() -> void:
	heritage_sites.clear()
	_sites_by_id.clear()
	_image_cache.clear()
	var file_name := SITES_PATH.get_file()
	for row in read_csv(SITES_PATH):
		var where := "%s satır %d" % [file_name, row["_satir"]]
		var id := str(row.get("id", ""))
		var country := str(row.get("ulke_kodu", "")).to_upper()
		if id == "" or country == "" or str(row.get("ad", "")) == "":
			push_warning("%s: id, ulke_kodu ve ad dolu olmalı." % where)
			continue
		if _sites_by_id.has(id):
			push_warning("%s: aynı id iki kez kullanılmış: %s" % [where, id])
			continue
		if not countries.is_empty() and not has_country(country):
			push_warning("%s: ülke kodu bulunamadı: %s (world_countries.geojson içindeki id olmalı, ör. TUR)" % [where, country])
		row["ulke_kodu"] = country
		if site_lonlat(row) == Vector2.INF:
			push_warning("%s (%s): enlem/boylam yok veya hatalı; alan haritada ülkenin ortasında gösterilecek." % [where, id])
		if str(row.get("gorsel", "")) != "":
			if not is_license_allowed(str(row.get("gorsel_lisans", ""))):
				push_warning("%s (%s): fotoğrafın lisansı yok veya izin verilenlerden değil: \"%s\". Fotoğraf gösterilmeyecek." % [where, id, row.get("gorsel_lisans", "")])
				row["gorsel"] = ""
			elif str(row.get("gorsel_kaynak", "")) == "" or str(row.get("gorsel_yazar", "")) == "":
				push_warning("%s (%s): fotoğrafın kaynağı veya yazarı eksik." % [where, id])
		heritage_sites.append(row)
		_sites_by_id[id] = row


func _load_site_questions() -> void:
	site_questions = _load_questions(SITE_QUESTIONS_PATH, "miras_id")


## Soru dosyasını okur; key_column'a göre (miras_id veya ulke_kodu) gruplar.
func _load_questions(path: String, key_column: String) -> Dictionary:
	var out := {}
	var file_name := path.get_file()
	for row in read_csv(path):
		var where := "%s satır %d" % [file_name, row["_satir"]]
		var site_id := str(row.get(key_column, ""))
		if key_column == "ulke_kodu":
			site_id = site_id.to_upper()
			if not countries.is_empty() and not has_country(site_id):
				push_warning("%s: ülke kodu bulunamadı: \"%s\"" % [where, site_id])
				continue
		elif not _sites_by_id.has(site_id):
			push_warning("%s: miras_id bulunamadı: \"%s\" (miras_alanlari.csv'deki id olmalı)" % [where, site_id])
			continue
		var wrong := []
		for key in ["yanlis_1", "yanlis_2", "yanlis_3"]:
			if str(row.get(key, "")) != "":
				wrong.append(str(row[key]))
		if str(row.get("soru", "")) == "" or str(row.get("dogru_cevap", "")) == "" or wrong.is_empty():
			push_warning("%s: soru, dogru_cevap ve en az bir yanlis_ cevap dolu olmalı." % where)
			continue
		var kapsam := "ulke" if key_column == "ulke_kodu" else "miras"
		var q := {
			"id": question_id(row, kapsam + "_" + site_id),
			"kapsam": kapsam,
			"ulke_kodu": site_id if kapsam == "ulke" else str(_sites_by_id[site_id].get("ulke_kodu", "")),
			"miras_id": site_id if kapsam == "miras" else "",
			"soru": str(row["soru"]),
			"dogru_cevap": str(row["dogru_cevap"]),
			"yanlislar": wrong,
			"aciklama": str(row.get("aciklama", "")),
			"durum": str(row.get("durum", "")),
			"kategori": str(row.get("kategori", "genel")),
			"sinif": int(str(row.get("sinif", "0"))),
			"kazanim_kodu": str(row.get("kazanim_kodu", "")),
			"zorluk": int(str(row.get("zorluk", "1"))),
			"test": str(row.get("test", "oyun")),
		}
		if not out.has(site_id):
			out[site_id] = []
		out[site_id].append(q)
	return out


# --- Kontroller ------------------------------------------------------------

func _check_item(entry: Dictionary) -> String:
	if typeof(entry["weight"]) != TYPE_FLOAT or entry["weight"] <= 0:
		return "weight 0'dan büyük bir sayı olmalı"
	var s = entry["size"]
	if typeof(s) != TYPE_ARRAY or s.size() != 2 or int(s[0]) < 1 or int(s[1]) < 1:
		return "size [genişlik, yükseklik] biçiminde olmalı, ör. [2, 1]"
	if typeof(entry["tags"]) != TYPE_ARRAY:
		return "tags bir liste olmalı, ör. [\"kis\"]"
	return ""


func _check_continent(entry: Dictionary) -> String:
	var pos = entry["map_pos"]
	if typeof(pos) != TYPE_ARRAY or pos.size() != 2:
		return "map_pos [x, y] biçiminde olmalı (0 ile 1 arası iki sayı)"
	return ""


func _check_question(entry: Dictionary) -> String:
	if typeof(entry["items"]) != TYPE_ARRAY or entry["items"].size() < 3:
		return "items en az 3 karttan oluşan bir liste olmalı"
	return ""


func _check_vehicle(entry: Dictionary) -> String:
	var r = entry["min_ratio"]
	if typeof(r) != TYPE_FLOAT or r < 0.0 or r > 1.0:
		return "min_ratio 0 ile 1 arasında bir sayı olmalı"
	return ""


# --- Dosya okuma -----------------------------------------------------------

## Harita önbelleği: 2 MB'lık GeoJSON her açılışta yeniden okunup çözülmesin diye,
## ilk açılışta hazırlanan ülke sınırları ve üçgenlenmiş harita şekilleri bilgisayara
## (user:// klasörüne) küçük bir ikili dosya olarak kaydedilir. Sonraki açılışlarda bu dosya
## milisaniyeler içinde okunur. world_countries.geojson değişirse (MD5 parmak izi tutmaz)
## önbellek kendiliğinden yenilenir; elle silmeye gerek yoktur.
const MAP_CACHE_PATH := "user://harita_onbellegi.bin"
const MAP_CACHE_VERSION := 1
var _country_meshes: Dictionary = {}


## Ülkelerin çizime hazır üçgenleri (WorldMap kullanır). Bir kez hesaplanır, tüm haritalar paylaşır.
func country_meshes() -> Dictionary:
	if _country_meshes.is_empty() and not countries.is_empty():
		_build_country_meshes()
	return _country_meshes


func _build_country_meshes() -> void:
	_country_meshes.clear()
	for c in countries:
		var list: Array = []
		for ring in c["polygons"]:
			var pts := PackedVector2Array()
			pts.resize(ring.size())
			for i in ring.size():
				pts[i] = Vector2(ring[i].x, -ring[i].y)
			var indices := Geometry2D.triangulate_polygon(pts)
			if indices.is_empty():
				indices = WorldMap.fallback_triangulate(pts)
			list.append({"points": pts, "indices": indices})
		_country_meshes[c["id"]] = list


func _map_cache_key() -> String:
	return "%d|%s" % [MAP_CACHE_VERSION, FileAccess.get_md5(COUNTRIES_PATH)]


func _read_map_cache(key: String) -> bool:
	if not FileAccess.file_exists(MAP_CACHE_PATH):
		return false
	var bytes := FileAccess.get_file_as_bytes(MAP_CACHE_PATH)
	if bytes.is_empty():
		return false
	var data: Variant = bytes_to_var(bytes)
	if typeof(data) != TYPE_DICTIONARY or str(data.get("key", "")) != key:
		return false
	var list: Array = data.get("countries", [])
	if list.is_empty():
		return false
	for c in list:
		var polys: Array[PackedVector2Array] = []
		polys.assign(c["polygons"])
		c["polygons"] = polys
		countries.append(c)
		_countries_by_id[c["id"]] = c
	_country_meshes = data.get("meshes", {})
	return true


func _write_map_cache(key: String) -> void:
	var file := FileAccess.open(MAP_CACHE_PATH, FileAccess.WRITE)
	if file == null:
		return  # Yazılamazsa sorun değil: oyun önbelleksiz de çalışır.
	file.store_buffer(var_to_bytes({"key": key, "countries": countries, "meshes": _country_meshes}))


## GeoJSON'daki ülkeleri okur. Sadece dış sınırlar kullanılır (iç halkalar atlanır).
func _load_countries() -> void:
	countries.clear()
	_countries_by_id.clear()
	_country_meshes.clear()
	var cache_key := _map_cache_key()
	if _read_map_cache(cache_key):
		return
	var data := _read_dict(COUNTRIES_PATH)
	for feature in data.get("features", []):
		if typeof(feature) != TYPE_DICTIONARY:
			continue
		var props: Dictionary = feature.get("properties", {})
		var geom: Dictionary = feature.get("geometry", {})
		var id := str(props.get("id", ""))
		if id == "" or _countries_by_id.has(id):
			push_warning("world_countries.geojson: id eksik veya tekrar: %s" % str(props.get("name", "")))
			continue
		var raw_polys: Array = []
		match str(geom.get("type", "")):
			"Polygon":
				raw_polys = [geom.get("coordinates", [])]
			"MultiPolygon":
				raw_polys = geom.get("coordinates", [])
		var polygons: Array[PackedVector2Array] = []
		var bounds := Rect2()
		for poly in raw_polys:
			if typeof(poly) != TYPE_ARRAY or poly.is_empty():
				continue
			var ring := PackedVector2Array()
			for pt in poly[0]:
				ring.append(Vector2(float(pt[0]), float(pt[1])))
			if ring.size() > 3 and ring[0] == ring[ring.size() - 1]:
				ring.remove_at(ring.size() - 1)  # GeoJSON halkası ilk noktayı sonda tekrarlar
			if ring.size() < 3:
				continue
			polygons.append(ring)
			var r := _ring_bounds(ring)
			bounds = r if polygons.size() == 1 else bounds.merge(r)
		if polygons.is_empty():
			continue
		var label: Array = props.get("label", [bounds.get_center().x, bounds.get_center().y])
		var country := {
			"id": id,
			"name": str(props.get("name", id)),
			"continent": str(props.get("continent", "")),
			"label": Vector2(float(label[0]), float(label[1])),
			"color_group": int(props.get("color_group", 1)),
			"polygons": polygons,
			"bounds": bounds,
		}
		countries.append(country)
		_countries_by_id[id] = country
	if countries.is_empty():
		push_error("Ülke haritası boş: %s okunamadı." % COUNTRIES_PATH)
		return
	_build_country_meshes()
	_write_map_cache(cache_key)


func _ring_bounds(ring: PackedVector2Array) -> Rect2:
	var r := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		r = r.expand(p)
	return r


## Aramada büyük/küçük harf ve Türkçe harf farkını yok sayar (İ→i, Ş→s ...).
func _fold(s: String) -> String:
	s = s.replace("İ", "i").replace("I", "ı").to_lower()
	var from := "çğıöşüâî"
	var to := "cgiosuai"
	for i in from.length():
		s = s.replace(from[i], to[i])
	return s


## JSON dosyasındaki listeyi okur; geçerli satırları out_list'e, id'lerine göre index'e koyar.
## check: satıra özel kontrol; sorun varsa açıklamasını, yoksa boş metin döndürür.
func _load_table(path: String, list_key: String, required: Array, out_list: Array[Dictionary],
		index: Dictionary, check: Callable) -> void:
	out_list.clear()
	index.clear()
	var file_name := path.get_file()
	var list = _read_dict(path).get(list_key)
	if typeof(list) != TYPE_ARRAY:
		push_error("%s içinde \"%s\": [ ... ] listesi olmalı." % [path, list_key])
		return
	for entry in list:
		if typeof(entry) != TYPE_DICTIONARY:
			push_warning("%s: her satır bir { } nesnesi olmalı: %s" % [file_name, str(entry)])
			continue
		var missing := required.filter(func(key): return not entry.has(key))
		if not missing.is_empty():
			push_warning("%s: %s alanı eksik: %s" % [file_name, ", ".join(missing), str(entry)])
			continue
		if index.has(entry["id"]):
			push_warning("%s: aynı id iki kez kullanılmış: %s" % [file_name, entry["id"]])
			continue
		var problem: String = check.call(entry)
		if problem != "":
			push_warning("%s: %s (%s)" % [file_name, problem, entry["id"]])
			continue
		out_list.append(entry)
		index[entry["id"]] = entry


## JSON dosyasını açar ve içindeki sözlüğü döndürür. Dosya yoksa veya bozuksa boş sözlük.
func _read_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("İçerik dosyası bulunamadı: %s" % path)
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		push_error("%s satır %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	if typeof(json.data) != TYPE_DICTIONARY:
		push_error("%s bir { } nesnesi olmalı." % path)
		return {}
	return json.data


# --- Kişiler (data/kisiler.csv) -----------------------------------------------

func _load_people() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(PEOPLE_PATH):
		return out
	for row in read_csv(PEOPLE_PATH):
		var where := "kisiler.csv satır %d" % row["_satir"]
		if str(row.get("ad", "")) == "":
			push_warning("%s: ad boş." % where)
			continue
		var code := str(row.get("ulke_kodu", "")).to_upper()
		row["ulke_kodu"] = code
		var site_id := str(row.get("miras_id", ""))
		if site_id != "" and not _sites_by_id.has(site_id):
			push_warning("%s: miras_id bulunamadı: \"%s\"" % [where, site_id])
		if str(row.get("gorsel", "")) != "" and not is_license_allowed(str(row.get("gorsel_lisans", ""))):
			push_warning("%s: görselin lisansı izinli değil (%s); çizim kullanılacak." % [where, row.get("gorsel_lisans", "")])
			row["gorsel"] = ""
		out.append(row)
	return out


## Miras alanında soruları soracak kişi (yoksa boş sözlük).
func person_for_site(site_id: String) -> Dictionary:
	for p in people:
		if str(p.get("miras_id", "")) == site_id:
			return p
	return HeritageGuide.fictional(get_site(site_id))


## Ülke sorularını soracak kişi: miras_id'si boş, ülke kodu tutan satır (yoksa boş).
func person_for_country(code: String) -> Dictionary:
	for p in people:
		if str(p.get("miras_id", "")) == "" and str(p["ulke_kodu"]) == code:
			return p
	return {}


## Kişinin görünüşü: PersonArt.apply_look() ile kullanılır.
func person_look(p: Dictionary) -> Dictionary:
	var look := {"hat_style": str(p.get("sapka_bicimi", "")), "robe": str(p.get("uzun_giysi", "")).to_lower() in ["evet", "1", "true", "e"],
		"model": model_path(str(p.get("model", "")))}
	for pair in [["ten", "skin"], ["sac", "hair"], ["kiyafet", "outfit"], ["sapka", "hat"], ["sakal", "beard"]]:
		var v := str(p.get(pair[0], "")).strip_edges()
		if v != "" and Color.html_is_valid(v):
			look[pair[1]] = Color.html(v)
		elif pair[0] in ["sapka", "sakal"]:
			look[pair[1]] = Color(0, 0, 0, 0)
	if not str(p.get("miras_id", "")).is_empty() and look["robe"]:
		look["model"] = ""
		look["heritage_trim"] = Color("#d3b479")
	return look


## Kişinin konuşma adı: "Mimar Sinan" veya "Mimar Sinan (Osmanlı baş mimarı)".
func person_title(p: Dictionary) -> String:
	var t := str(p.get("ad", ""))
	var u := str(p.get("unvan", ""))
	return t + (" — " + u if u != "" else "")


func person_image(p: Dictionary) -> Texture2D:
	var file := str(p.get("gorsel", ""))
	if file == "":
		return HeritageGuide.image(p)
	return load_image(file if file.begins_with("res://") else "res://assets/kisiler/" + file)


## 3D karakter modeli: dosya adı (ör. "Mage" veya "character-female-b") ya da res:// yolu.
## Ad verilirse assets/modeller/ altındaki iki pakette aranır. Bulunamazsa "" (çizim karakter).
const MODEL_FOLDERS := [
	"res://assets/modeller/kaykit_adventurers/Characters/gltf/",
	"res://assets/modeller/kenney_mini_characters/Models/GLB format/",
]


func model_path(name: String) -> String:
	name = name.strip_edges()
	if name == "":
		return ""
	if name.begins_with("res://"):
		return name if ResourceLoader.exists(name) else ""
	for folder in MODEL_FOLDERS:
		for ext in [".glb", ".gltf"]:
			var path: String = folder + name + ("" if name.ends_with(ext) else ext)
			if ResourceLoader.exists(path):
				return path
	return ""


func person_life_heading(person: Dictionary) -> String:
	var name := str(person.get("ad", ""))
	var life := str(person.get("yasam", ""))
	return name if life.is_empty() else "%s · %s" % [name, life]


var _heritage_photos: Dictionary = {}
var _heritage_photos_loaded := false


func photos_for_site(site_id: String) -> Array:
	if not _heritage_photos_loaded:
		_heritage_photos_loaded = true
		var path := "res://data/miras_galerileri.json"
		if FileAccess.file_exists(path):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if data is Dictionary:
				_heritage_photos = data
	return _heritage_photos.get(site_id, [])
