# YZ desteğiyle oluşturuldu. Ekip tarafından incelenecek ve değiştirilecek.
#
# DinamikSoru: data/miras_alanlari.csv, kıtalar ve ülkelerden yüzde yüz tutarlı,
# değişken (dinamik) çoktan seçmeli sorular üretir.
# Üretilen her soru:
#   - Öğretilen miras listesi ve ülke verisiyle birebir aynı kaynaktan gelir (çelişki olmaz).
#   - TYMM kazanım koduyla (SB.5.2.1, SB.5.3.1, SB.6.2.1 vb.) etiketlenir.
#   - Aynı tohum (seed) verildiğinde aynı test grubundaki tüm öğrencilere aynı sırayla gelir;
#     farklı tohumlarda çeldiriciler ve sorular değişir.
class_name DinamikSoru
extends RefCounted


static func _short_name(site: Dictionary) -> String:
	return str(site.get("ad", "")).get_slice(" (", 0).strip_edges()


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t


static func _pick_distractors(pool: Array, correct: String, count: int, rng: RandomNumberGenerator) -> Array:
	var unique: Array = []
	var seen := {correct.strip_edges().to_lower(): true}
	for item in pool:
		var s := str(item).strip_edges()
		if s == "" or seen.has(s.to_lower()):
			continue
		seen[s.to_lower()] = true
		unique.append(s)
	_shuffle(unique, rng)
	return unique.slice(0, count)


## Miras alanı → ülke sorusu ("... hangi ülkede yer alır?")
static func site_country_question(site: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var sid := str(site.get("id", ""))
	var cid := str(site.get("ulke_kodu", "")).to_upper()
	var correct := ContentDB.country_name(cid)
	var continent := str(ContentDB.get_country(cid).get("continent", ""))
	if sid == "" or cid == "" or correct == "":
		return {}
	var same_cont: Array = []
	var other_cont: Array = []
	for other_cid in ContentDB.countries_with_sites():
		if str(other_cid) == cid:
			continue
		var cname := ContentDB.country_name(str(other_cid))
		if str(ContentDB.get_country(str(other_cid)).get("continent", "")) == continent:
			same_cont.append(cname)
		else:
			other_cont.append(cname)
	var distractors := _pick_distractors(same_cont, correct, 3, rng)
	if distractors.size() < 3:
		distractors.append_array(_pick_distractors(other_cont + distractors, correct, 3 - distractors.size(), rng))
	if distractors.size() < 3:
		return {}
	var sname := _short_name(site)
	var city := str(site.get("sehir", "")).strip_edges()
	var info := "%s, %s%s sınırları içinde yer alır." % [sname, correct, (" (%s)" % city) if city != "" else ""]
	var short_info := str(site.get("kisa_bilgi", "")).strip_edges()
	if short_info != "":
		info += " " + short_info
	return {
		"id": "dyn_ulke_" + sid,
		"kapsam": "miras",
		"ulke_kodu": cid,
		"miras_id": sid,
		"kita_id": continent,
		"kategori": "miras",
		"sinif": 5,
		"ogrenme_alani": "Ortak Mirasımız",
		"kazanim_kodu": "SB.5.3.1",
		"zorluk": 1,
		"test": "on_son",
		"dinamik": true,
		"soru": "UNESCO Dünya Mirası Listesi'ndeki %s hangi ülkede yer alır?" % sname,
		"dogru_cevap": correct,
		"yanlislar": distractors,
		"aciklama": info,
	}


## Ülke → kıta sorusu ("... hangi kıtada yer alır?")
static func country_continent_question(country_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var c := ContentDB.get_country(country_id)
	if c.is_empty():
		return {}
	var cont_id := str(c.get("continent", ""))
	var correct := ContentDB.continent_name(cont_id)
	if cont_id == "" or correct == "":
		return {}
	var pool: Array = []
	for cont in ContentDB.continents:
		if str(cont.get("id", "")) != cont_id:
			pool.append(str(cont.get("name", "")))
	var distractors := _pick_distractors(pool, correct, 3, rng)
	if distractors.size() < 3:
		return {}
	var cname := ContentDB.country_name(country_id)
	return {
		"id": "dyn_kita_" + country_id,
		"kapsam": "ulke",
		"ulke_kodu": country_id,
		"miras_id": "",
		"kita_id": cont_id,
		"kategori": "harita",
		"sinif": 5,
		"ogrenme_alani": "Evimiz Dünya",
		"kazanim_kodu": "SB.5.2.1",
		"zorluk": 1,
		"test": "on_son",
		"dinamik": true,
		"soru": "Dünya atlasında %s hangi kıtada yer alır?" % cname,
		"dogru_cevap": correct,
		"yanlislar": distractors,
		"aciklama": "%s, %s kıtasında yer alan bir ülkedir." % [cname, correct],
	}


## Miras alanı → tür (Kültürel / Doğal / Karma) sorusu
static func site_type_question(site: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var sid := str(site.get("id", ""))
	var cid := str(site.get("ulke_kodu", "")).to_upper()
	var tur := str(site.get("tur", "")).strip_edges()
	if sid == "" or not tur in ["Kültürel", "Doğal", "Karma"]:
		return {}
	var all_types := ["Kültürel", "Doğal", "Karma"]
	var distractors := _pick_distractors(all_types, tur, 2, rng)
	var extra := "Sadece denizel" if tur != "Karma" else "Yalnızca sözlü"
	distractors.append(extra)
	var sname := _short_name(site)
	var explanation := "%s, UNESCO Dünya Mirası Listesi'nde \"%s\" miras türünde yer alır." % [sname, tur]
	var short_info := str(site.get("kisa_bilgi", "")).strip_edges()
	if short_info != "":
		explanation += " " + short_info
	return {
		"id": "dyn_tur_" + sid,
		"kapsam": "miras",
		"ulke_kodu": cid,
		"miras_id": sid,
		"kita_id": str(ContentDB.get_country(cid).get("continent", "")),
		"kategori": "doga" if tur == "Doğal" else "miras",
		"sinif": 5,
		"ogrenme_alani": "Ortak Mirasımız",
		"kazanim_kodu": "SB.5.3.2",
		"zorluk": 1,
		"test": "on_son",
		"dinamik": true,
		"soru": "%s (%s), UNESCO Dünya Mirası Listesi'nde hangi türde sınıflandırılır?" % [sname, ContentDB.country_name(cid)],
		"dogru_cevap": tur,
		"yanlislar": distractors,
		"aciklama": explanation,
	}


## Miras alanı → şehir/bölge sorusu
static func site_city_question(site: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var sid := str(site.get("id", ""))
	var cid := str(site.get("ulke_kodu", "")).to_upper()
	var city := str(site.get("sehir", "")).strip_edges()
	if sid == "" or city == "":
		return {}
	var same_country: Array = []
	var other_cities: Array = []
	for other in ContentDB.heritage_sites:
		var oc := str(other.get("sehir", "")).strip_edges()
		if oc == "" or oc.to_lower() == city.to_lower():
			continue
		if str(other.get("ulke_kodu", "")).to_upper() == cid:
			same_country.append(oc)
		else:
			other_cities.append(oc)
	var distractors := _pick_distractors(same_country, city, 3, rng)
	if distractors.size() < 3:
		distractors.append_array(_pick_distractors(other_cities + distractors, city, 3 - distractors.size(), rng))
	if distractors.size() < 3:
		return {}
	var sname := _short_name(site)
	return {
		"id": "dyn_sehir_" + sid,
		"kapsam": "miras",
		"ulke_kodu": cid,
		"miras_id": sid,
		"kita_id": str(ContentDB.get_country(cid).get("continent", "")),
		"kategori": "miras",
		"sinif": 6,
		"ogrenme_alani": "Evimiz Dünya",
		"kazanim_kodu": "SB.6.2.1",
		"zorluk": 2,
		"test": "oyun",
		"dinamik": true,
		"soru": "%s ülkesinde bulunan %s hangi şehir ya da bölgededir?" % [ContentDB.country_name(cid), sname],
		"dogru_cevap": city,
		"yanlislar": distractors,
		"aciklama": "%s, %s ülkesinin %s şehrinde/bölgesinde yer almaktadır." % [sname, ContentDB.country_name(cid), city],
	}


## İpucu (kısa bilgi) → miras alanı sorusu
static func clue_to_site_question(site: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var sid := str(site.get("id", ""))
	var cid := str(site.get("ulke_kodu", "")).to_upper()
	var sname := _short_name(site)
	var info := str(site.get("kisa_bilgi", "")).strip_edges()
	if sid == "" or sname == "" or info.length() < 35:
		return {}
	# Cevap metninin ipucunda doğrudan geçmemesi için basit güvenlik kontrolü
	if info.to_lower().contains(sname.to_lower()):
		return {}
	var pool: Array = []
	for other in ContentDB.heritage_sites:
		if str(other.get("id", "")) != sid:
			pool.append(_short_name(other))
	var distractors := _pick_distractors(pool, sname, 3, rng)
	if distractors.size() < 3:
		return {}
	var first_sentence := info.get_slice(". ", 0).strip_edges()
	if not first_sentence.ends_with("."):
		first_sentence += "."
	return {
		"id": "dyn_ipucu_" + sid,
		"kapsam": "miras",
		"ulke_kodu": cid,
		"miras_id": sid,
		"kita_id": str(ContentDB.get_country(cid).get("continent", "")),
		"kategori": "miras",
		"sinif": 6,
		"ogrenme_alani": "Ortak Mirasımız",
		"kazanim_kodu": "SB.6.3.2",
		"zorluk": 2,
		"test": "on_son",
		"dinamik": true,
		"soru": "Aşağıda tanıtılan UNESCO Dünya Mirası alanı hangisidir?\n\"%s\"" % first_sentence,
		"dogru_cevap": sname,
		"yanlislar": distractors,
		"aciklama": "Bu özellikler %s (%s) alanına aittir." % [sname, ContentDB.country_name(cid)],
	}


## Kapsama göre (ülke, kıta veya tüm dünya) tutarlı ve değişken soru havuzu üretir.
## scope_type: "genel" | "kita" | "ulke"
## scope_value: "" | kıta id (ör. "avrupa") | ülke kodu (ör. "TUR")
## grade: 0 = karma, 5..8 = ilgili sınıf düzeyi
static func generate_pool(scope_type: String, scope_value: String, seed_text: String, max_count: int = 20) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_text)
	var sites: Array[Dictionary] = []
	var cids: Array[String] = []
	for s in ContentDB.heritage_sites:
		var cid := str(s.get("ulke_kodu", "")).to_upper()
		var cont := str(ContentDB.get_country(cid).get("continent", ""))
		if scope_type == "ulke" and cid != scope_value.to_upper():
			continue
		if scope_type == "kita" and cont != scope_value:
			continue
		sites.append(s)
		if not cids.has(cid):
			cids.append(cid)
	_shuffle(sites, rng)
	_shuffle(cids, rng)
	var out: Array = []
	var used_ids := {}
	for cid in cids:
		if out.size() >= max_count:
			break
		var q := country_continent_question(cid, rng)
		if not q.is_empty() and not used_ids.has(q["id"]):
			used_ids[q["id"]] = true
			out.append(q)
	for s in sites:
		if out.size() >= max_count * 2:
			break
		for candidate in [site_country_question(s, rng), site_type_question(s, rng), site_city_question(s, rng), clue_to_site_question(s, rng)]:
			if not candidate.is_empty() and not used_ids.has(candidate["id"]):
				used_ids[candidate["id"]] = true
				out.append(candidate)
	_shuffle(out, rng)
	return out.slice(0, max_count)
