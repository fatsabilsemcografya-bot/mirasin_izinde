# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Season: gidilen yerde hangi mevsimin yaşandığını bulur ve bavulu puanlar.
# Kurallar ve puanlar kodda değil, data/packing_rules.json dosyasındadır.
class_name Season
extends RefCounted


## Enlem ve aydan mevsim anahtarı: "kis", "ilkbahar", "yaz", "sonbahar", "tropikal" veya "kutup".
static func season_for(latitude: float, month: int) -> String:
	var rules := ContentDB.packing_rules
	if absf(latitude) < float(rules.get("tropic_latitude", 23.44)):
		return "tropikal"
	if absf(latitude) > float(rules.get("polar_latitude", 66.56)):
		return "kutup"
	var months: Array = rules.get("northern_months", [])
	if month < 1 or month > months.size():
		return ""
	var northern := str(months[month - 1])
	if latitude >= 0.0:
		return northern
	return str(rules.get("opposite", {}).get(northern, northern))


## Mevsimin ekranda görünen adı ("Kış").
static func season_name(key: String) -> String:
	return str(ContentDB.packing_rules.get("seasons", {}).get(key, {}).get("name", key))


## "kuzey" veya "güney".
static func hemisphere_name(latitude: float) -> String:
	return "kuzey" if latitude >= 0.0 else "güney"


## Bir eşya bu mevsimde doğru mu?
static func item_fits(item_id: String, season_key: String) -> bool:
	var rules := ContentDB.packing_rules
	var good: Array = rules.get("seasons", {}).get(season_key, {}).get("good_tags", [])
	var always: Array = rules.get("always_good_tags", [])
	for tag in ContentDB.get_item(item_id).get("tags", []):
		if good.has(tag) or always.has(tag):
			return true
	return false


## Bavulu gidilen ülke ve aya göre puanlar. Döndürdüğü sözlük GameState.packing'e yazılır:
## season, correct (id listesi), wrong (id listesi), points, hemisphere_error (bool), rating.
static func evaluate_packing(country_id: String, month: int, suitcase: Array) -> Dictionary:
	var rules := ContentDB.packing_rules
	var points_cfg: Dictionary = rules.get("points", {})
	var lat := ContentDB.country_latitude(country_id)
	var season := season_for(lat, month)

	var correct: Array = []
	var wrong: Array = []
	for id in suitcase:
		if item_fits(id, season):
			correct.append(id)
		else:
			wrong.append(id)

	var points := correct.size() * int(points_cfg.get("correct_item", 10))
	points += wrong.size() * int(points_cfg.get("wrong_item", -5))
	var perfect: bool = wrong.is_empty() and correct.size() >= int(points_cfg.get("min_items_for_bonus", 4))
	if perfect:
		points += int(points_cfg.get("perfect_bonus", 20))
	points = maxi(points, 0)

	# Yarım küre hatası: güney yarım kürede (veya tersi) eşyaların çoğu "ters" mevsime göre seçilmişse.
	# Araştırmada ayrı kaydedilir; oyuncuya da uyarı olarak gösterilir.
	var opposite := str(rules.get("opposite", {}).get(season, ""))
	var opposite_count := 0
	if opposite != "":
		for id in wrong:
			if item_fits(id, opposite):
				opposite_count += 1
	var hemisphere_error: bool = opposite_count > 0 and opposite_count > correct.size()

	var rating := "bad"
	if perfect:
		rating = "perfect"
	elif correct.size() > wrong.size():
		rating = "good"

	return {
		"country_id": country_id,
		"month": month,
		"latitude": lat,
		"season": season,
		"correct": correct,
		"wrong": wrong,
		"points": points,
		"hemisphere_error": hemisphere_error,
		"rating": rating,
	}
