# YZ desteğiyle oluşturuldu. Ekip tarafından incelenecek ve değiştirilecek.
#
# SupabaseClient: Test grubu odaları (öğretmen oda açma, öğrenci kodla/QR ile katılma,
# cevap kayıtları ve sonuç özetleri) için hafif REST istemcisi.
# Bağlantı ayarları user://supabase.cfg dosyasından (öncelikli) veya data/settings.json
# içindeki "supabase" bölümünden okunur. Yapılandırılmamışsa oyun çevrimdışı/yerel modda çalışır.
extends Node

const CFG_PATH := "user://supabase.cfg"

var supabase_url: String = ""
var supabase_anon_key: String = ""


func _ready() -> void:
	load_config()


func load_config() -> void:
	supabase_url = ""
	supabase_anon_key = ""
	# Araştırma sürümü internete hiçbir veri göndermez; kayıtlı bağlantı ayarı olsa da okunmaz.
	if ContentDB.is_research():
		return
	if FileAccess.file_exists(CFG_PATH):
		var cfg := ConfigFile.new()
		if cfg.load(CFG_PATH) == OK:
			supabase_url = str(cfg.get_value("supabase", "url", "")).strip_edges().trim_suffix("/")
			supabase_anon_key = str(cfg.get_value("supabase", "anon_key", "")).strip_edges()
	if supabase_url == "" or supabase_anon_key == "":
		var sb = ContentDB.settings.get("supabase", {})
		if typeof(sb) == TYPE_DICTIONARY:
			if supabase_url == "":
				supabase_url = str(sb.get("url", "")).strip_edges().trim_suffix("/")
			if supabase_anon_key == "":
				supabase_anon_key = str(sb.get("anon_key", "")).strip_edges()


func save_config(url: String, anon_key: String) -> bool:
	supabase_url = url.strip_edges().trim_suffix("/")
	supabase_anon_key = anon_key.strip_edges()
	var cfg := ConfigFile.new()
	cfg.set_value("supabase", "url", supabase_url)
	cfg.set_value("supabase", "anon_key", supabase_anon_key)
	return cfg.save(CFG_PATH) == OK


func is_configured() -> bool:
	return supabase_url != "" and supabase_anon_key != ""


func _headers(extra: Array[String] = []) -> PackedStringArray:
	var h := PackedStringArray([
		"apikey: " + supabase_anon_key,
		"Authorization: Bearer " + supabase_anon_key,
		"Content-Type: application/json",
	])
	for item in extra:
		h.append(item)
	return h


func _request(method: int, path: String, body: Variant = null, extra_headers: Array[String] = []) -> Dictionary:
	if not is_configured():
		return {"ok": false, "offline": true, "error": "Supabase yapılandırılmamış."}
	var req := HTTPRequest.new()
	req.timeout = 10.0
	add_child(req)
	var url := supabase_url + "/rest/v1/" + path
	var payload := "" if body == null else JSON.stringify(body)
	var err := req.request(url, _headers(extra_headers), method, payload)
	if err != OK:
		req.queue_free()
		return {"ok": false, "offline": false, "error": "İstek başlatılamadı (%s)." % error_string(err)}
	var res: Array = await req.request_completed
	req.queue_free()
	var result_code := int(res[0])
	var status := int(res[1])
	var raw := (res[3] as PackedByteArray).get_string_from_utf8()
	if result_code != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "offline": true, "status": status, "error": "Bağlantı hatası."}
	var parsed: Variant = null
	if raw.strip_edges() != "":
		parsed = JSON.parse_string(raw)
	if status >= 200 and status < 300:
		return {"ok": true, "status": status, "data": parsed}
	return {"ok": false, "status": status, "error": raw, "data": parsed}


## Öğretmen yeni bir test odası açar.
func create_room(room: Dictionary) -> Dictionary:
	return await _request(HTTPClient.METHOD_POST, "test_rooms", room, ["Prefer: return=representation"])


## Oda koduyla oda bilgisini getirir.
func get_room(room_code: String) -> Dictionary:
	var code := room_code.strip_edges().to_upper().uri_encode()
	var res := await _request(HTTPClient.METHOD_GET, "test_rooms?room_code=eq.%s&limit=1" % code)
	if not res.get("ok", false):
		return res
	var arr = res.get("data", [])
	if typeof(arr) == TYPE_ARRAY and not arr.is_empty():
		return {"ok": true, "room": arr[0]}
	return {"ok": false, "error": "Oda bulunamadı: " + room_code}


## Odanın durumunu günceller: "waiting" | "active" | "closed".
func update_room_status(room_code: String, status: String) -> Dictionary:
	var code := room_code.strip_edges().to_upper().uri_encode()
	return await _request(HTTPClient.METHOD_PATCH, "test_rooms?room_code=eq.%s" % code,
		{"status": status}, ["Prefer: return=representation"])


## Öğrenci odaya bağlanır.
func join_room(room_code: String, participant_code: String, grade: int) -> Dictionary:
	return await _request(HTTPClient.METHOD_POST, "room_participants", {
		"room_code": room_code.strip_edges().to_upper(),
		"participant_code": participant_code.strip_edges().to_upper(),
		"grade": grade,
	}, ["Prefer: return=minimal"])


## Test bitiminde öğrencinin cevaplarını Supabase'e kaydeder.
func submit_responses(room_code: String, participant_code: String, items: Array) -> Dictionary:
	var rows: Array = []
	var rc := room_code.strip_edges().to_upper()
	var pc := participant_code.strip_edges().to_upper()
	for it in items:
		rows.append({
			"room_code": rc,
			"participant_code": pc,
			"question_id": str(it.get("id", "")),
			"kazanim_kodu": str(it.get("kod", "")),
			"chosen_answer": str(it.get("secilen", "")),
			"correct_answer": str(it.get("dogru_cevap", "")),
			"is_correct": bool(it.get("dogru_mu", false)),
			"duration_ms": int(it.get("sure_ms", 0)),
		})
	if rows.is_empty():
		return {"ok": true, "data": []}
	return await _request(HTTPClient.METHOD_POST, "room_responses", rows, ["Prefer: return=minimal"])


## Odaya katılan öğrencileri ve cevap özetlerini getirir.
func fetch_room_results(room_code: String) -> Dictionary:
	var code := room_code.strip_edges().to_upper().uri_encode()
	var parts := await _request(HTTPClient.METHOD_GET, "room_participants?room_code=eq.%s&order=joined_at.asc" % code)
	if not parts.get("ok", false):
		return parts
	var resps := await _request(HTTPClient.METHOD_GET, "room_responses?room_code=eq.%s" % code)
	if not resps.get("ok", false):
		return resps
	return {
		"ok": true,
		"participants": parts.get("data", []),
		"responses": resps.get("data", []),
	}
