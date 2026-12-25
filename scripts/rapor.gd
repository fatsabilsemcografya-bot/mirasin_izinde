# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Rapor: ön test, son test ve oyun içi cevapları araştırma için dışa aktarır.
# Dosyalar Belgeler\Mirasin_Izinde_Sonuclar klasörüne yazılır (yazılamazsa oyunun user:// klasörüne).
# Web (tarayıcı, itch.io) sürümünde dosya ayrıca tarayıcıya indirilir (İndirilenler klasörü).
# CSV: noktalı virgülle ayrılmış, UTF-8 (BOM'lu) → Excel'de Türkçe karakterlerle doğrudan açılır.
# İsim YAZILMAZ; yalnızca anonim katılımcı kodu kullanılır (etik kurul / KVKK).
class_name Rapor
extends RefCounted

const FOLDER_NAME := "Mirasin_Izinde_Sonuclar"


## Tarayıcıda mı çalışıyor? (itch.io / web sitesi)
static func is_web() -> bool:
	return OS.has_feature("web")


static func folder() -> String:
	if is_web():
		DirAccess.make_dir_recursive_absolute("user://sonuclar")
		return "user://sonuclar"
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs != "":
		var path := docs.path_join(FOLDER_NAME)
		if DirAccess.make_dir_recursive_absolute(path) == OK:
			return path
	var fallback := ProjectSettings.globalize_path("user://sonuclar")
	DirAccess.make_dir_recursive_absolute(fallback)
	return fallback


static func _base_name() -> String:
	var code := GameState.participant_code.strip_edges()
	if code == "":
		code = "kodsuz"
	var stamp := Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_")
	return "%s_%s" % [code.validate_filename(), stamp]


## Bir testin özet bilgisi: doğru sayısı, toplam, yüzde.
static func summary(test: Dictionary) -> Dictionary:
	var total := int(test.get("toplam", 0))
	var right := int(test.get("dogru", 0))
	return {"dogru": right, "toplam": total, "yuzde": (100.0 * right / total) if total > 0 else 0.0}


## Hem ön hem son testte bulunan maddelerin karşılaştırması.
static func common_items() -> Dictionary:
	var pre := {}
	for it in GameState.pretest.get("maddeler", []):
		pre[str(it["id"])] = bool(it["dogru_mu"])
	var n := 0
	var pre_ok := 0
	var post_ok := 0
	for it in GameState.posttest.get("maddeler", []):
		var id := str(it["id"])
		if pre.has(id):
			n += 1
			pre_ok += int(pre[id])
			post_ok += int(bool(it["dogru_mu"]))
	return {"madde": n, "on_dogru": pre_ok, "son_dogru": post_ok}


## Kazanım koduna göre doğru oranları (son test, yoksa ön test).
static func by_outcome(test: Dictionary) -> Array:
	var agg := {}
	for it in test.get("maddeler", []):
		var k := str(it.get("kod", ""))
		if not agg.has(k):
			agg[k] = [0, 0]
		agg[k][1] += 1
		if bool(it["dogru_mu"]):
			agg[k][0] += 1
	var out: Array = []
	var keys := agg.keys()
	keys.sort()
	for k in keys:
		out.append({"kod": k, "dogru": agg[k][0], "toplam": agg[k][1],
			"ogrenme_ciktisi": str(ContentDB.kazanim(k).get("ogrenme_ciktisi", ""))})
	return out


static func _csv_cell(v: Variant) -> String:
	var s := str(v)
	if s.contains(";") or s.contains("\"") or s.contains("\n"):
		s = "\"" + s.replace("\"", "\"\"") + "\""
	return s


static func _row(cells: Array) -> String:
	return ";".join(PackedStringArray(cells.map(_csv_cell)))


## Madde düzeyinde CSV yazar. Döndürdüğü değer dosyanın tam yolu (hata olursa boş metin).
static func export_csv() -> String:
	var lines: PackedStringArray = []
	lines.append(_row(["katilimci_kodu", "sinif", "olcum", "madde_no", "soru_id", "kapsam", "ulke", "miras_id",
		"kazanim_kodu", "ogrenme_alani", "soru", "secilen", "dogru_cevap", "dogru_mu", "sure_ms", "tarih",
		"bavul_ay", "bavul_mevsim", "bavul_deneme", "bavul_uygun", "bavul_uygunsuz", "bavul_uygunluk_orani"]))
	for pair in [["on_test", GameState.pretest], ["son_test", GameState.posttest]]:
		var test: Dictionary = pair[1]
		var i := 0
		for it in test.get("maddeler", []):
			i += 1
			lines.append(_item_row(str(pair[0]), i, it, str(test.get("tarih", ""))))
	var j := 0
	for it in GameState.answer_log:
		if str(it["baglam"]) in ["on_test", "son_test"]:
			continue
		j += 1
		lines.append(_item_row("oyun:" + str(it["baglam"]), j, it, str(it.get("zaman", ""))))
	var k := 0
	for e in GameState.packing_log:
		k += 1
		lines.append(_packing_row(k, e))
	return _write("%s.csv" % _base_name(), "\ufeff" + "\n".join(lines) + "\n", "text/csv")


static func _item_row(kind: String, n: int, it: Dictionary, date: String) -> String:
	var q := ContentDB.get_any_question(str(it["id"]))
	var kod := str(it.get("kod", q.get("kazanim_kodu", "")))
	return _row([GameState.participant_code, GameState.grade, kind, n, it["id"], q.get("kapsam", ""),
		q.get("ulke_kodu", ""), q.get("miras_id", ""), kod, ContentDB.kazanim(kod).get("ogrenme_alani", ""),
		q.get("soru", ""), it.get("secilen", ""), q.get("dogru_cevap", it.get("dogru_cevap", "")),
		1 if bool(it.get("dogru_mu", false)) else 0, int(it.get("sure_ms", 0)), date, "", "", "", "", "", ""])


## Mevsimlik eşyalarda uygunluk oranı (0-1); her mevsimde uygun eşyalar orana katılmaz. Mevsimlik eşya yoksa -1.
static func packing_ratio(e: Dictionary) -> float:
	var good: int = e["uygun"].size()
	var total: int = good + e["uygunsuz"].size()
	return float(good) / total if total > 0 else -1.0


## Bir bavul kontrolü = bir satır. Seçilen eşyalar "secilen", uygun olanlar "dogru_cevap" sütunundadır.
static func _packing_row(n: int, e: Dictionary) -> String:
	var names := func(ids: Array) -> String:
		return ", ".join(PackedStringArray(ids.map(func(id): return str(ContentDB.get_item(id).get("name", id)))))
	var ratio := packing_ratio(e)
	return _row([GameState.participant_code, GameState.grade, "bavul", n, "bavul_%s_%d" % [e["ulke"], int(e["deneme"])], "bavul",
		e["ulke"], "", "", "", "Bavul kontrolü", names.call(e["uygun"] + e["uygunsuz"] + e["her_mevsim"]), names.call(e["uygun"]),
		"", int(e["sure_ms"]), e["zaman"], int(e["ay"]), Season.season_name(e["mevsim"]), int(e["deneme"]),
		e["uygun"].size(), e["uygunsuz"].size(), ("%.2f" % ratio).replace(".", ",") if ratio >= 0.0 else ""])


## Özet + bütün kayıtlar JSON olarak.
static func export_json() -> String:
	var data := {
		"oyun": "Mirasın İzinde",
		"katilimci_kodu": GameState.participant_code,
		"sinif": GameState.grade,
		"disa_aktarma_tarihi": Time.get_datetime_string_from_system(false, true),
		"on_test": {"ozet": summary(GameState.pretest), "maddeler": GameState.pretest.get("maddeler", []),
			"tarih": GameState.pretest.get("tarih", "")},
		"son_test": {"ozet": summary(GameState.posttest), "maddeler": GameState.posttest.get("maddeler", []),
			"tarih": GameState.posttest.get("tarih", "")},
		"ortak_maddeler": common_items(),
		"kazanim_ozeti_son_test": by_outcome(GameState.posttest),
		"gecilen_ulkeler": GameState.gates_passed,
		"tamamlanan_alanlar": GameState.completed_sites.filter(func(s): return not str(s).contains(":")),
		"puanlar": GameState.scores,
		"cocuk_oyunlari_en_iyi_puan": GameState.game_scores,
		"oyun_ici_cevaplar": GameState.answer_log,
		"bavul_kontrolleri": GameState.packing_log,
	}
	return _write("%s.json" % _base_name(), JSON.stringify(data, "\t"), "application/json")


## Masaüstünde dosyanın tam yolunu, web'de indirilen dosyanın adını döndürür (hata olursa boş metin).
static func _write(file_name: String, text: String, mime := "text/plain") -> String:
	var path := folder().path_join(file_name)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()
	elif not is_web():
		push_error("Rapor yazılamadı: %s" % path)
		return ""
	if is_web():
		# Tarayıcı dosyayı İndirilenler klasörüne kaydeder.
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), file_name, mime + ";charset=utf-8")
		return file_name
	return path


## Kullanıcıya gösterilecek "nereye kaydedildi" metni.
static func saved_where(result: String) -> String:
	if result == "":
		return ""
	if is_web():
		return "tarayıcının İndirilenler klasörüne indirildi: %s" % result
	return result.get_base_dir()


static func open_folder() -> void:
	if is_web():
		return
	OS.shell_open(folder())
