# YZ desteğiyle oluşturuldu. Ekip tarafından incelenecek ve değiştirilecek.
#
# Test Grubu Girişi sahnesi:
#   - Öğretmen Girişi: ülke, kıta veya tüm dünya kapsamında ve sınıf düzeyinde (5-8 / karma)
#     bir test odası açar. Oda kodu ve gerçek QR kod üretilir. Supabase yapılandırılmışsa
#     oda veritabanına kaydedilir ve sonuçlar canlı izlenir; yapılandırılmamışsa QR/yerel
#     modda da eksiksiz çalışır.
#   - Öğrenci Girişi: oda kodu veya QR kod içeriğiyle odaya bağlanır, öğretmenin seçtiği
#     kapsamdaki tutarlı ve dinamik TYMM sorularını çözer.
#   - Supabase Ayarları: bağlantı URL ve anon anahtarını user://supabase.cfg içine kaydeder.
extends Control

const INTRO := "res://scenes/intro/intro.tscn"
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var _tabs: TabContainer
var _status_label: Label

# Öğretmen kontrolleri
var _t_name: LineEdit
var _t_scope_type: OptionButton
var _t_scope_value: OptionButton
var _t_grade: OptionButton
var _t_mode: OptionButton
var _t_count: OptionButton
var _t_room_panel: PanelContainer
var _t_room_code_lbl: Label
var _t_room_meta_lbl: Label
var _t_qr_rect: TextureRect
var _t_results_lbl: RichTextLabel
var _t_start_btn: Button
var _t_close_btn: Button
var _active_room: Dictionary = {}

# Öğrenci kontrolleri
var _s_participant: LineEdit
var _s_grade: OptionButton
var _s_room_input: LineEdit
var _s_info: Label

# Supabase ayarları
var _sb_url: LineEdit
var _sb_key: LineEdit
var _sb_badge: Label


func _ready() -> void:
	Hud.show_bar(false)
	theme = JournalTheme.make_theme()
	_build_ui()
	_refresh_supabase_badge()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#1e4c4a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var pic_path := "res://assets/ui/miras_giris.webp"
	if ResourceLoader.exists(pic_path):
		var pic := TextureRect.new()
		pic.texture = load(pic_path)
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.modulate = Color(0.45, 0.45, 0.45, 0.55)
		add_child(pic)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1040, 620)
	card.add_theme_stylebox_override("panel", JournalTheme.paper(28, 20))
	center.add_child(card)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	card.add_child(root)

	# Üst başlık satırı
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root.add_child(header)

	var title := Label.new()
	title.text = "Test Grubu Girişi"
	title.add_theme_font_override("font", JournalTheme.TITLE)
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", JournalTheme.INK_RED)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_sb_badge = Label.new()
	_sb_badge.add_theme_font_size_override("font_size", 14)
	header.add_child(_sb_badge)

	var back_btn := Button.new()
	back_btn.text = "‹ Ana menüye dön"
	back_btn.pressed.connect(func(): Gecis.git(INTRO))
	header.add_child(back_btn)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_tabs()
	root.add_child(_tabs)

	_tabs.add_child(_build_teacher_tab())
	_tabs.set_tab_title(0, "Öğretmen Girişi (Oda Aç)")
	_tabs.add_child(_build_student_tab())
	_tabs.set_tab_title(1, "Öğrenci Girişi (Koda / QR ile Katıl)")
	_tabs.add_child(_build_settings_tab())
	_tabs.set_tab_title(2, "Supabase Ayarları")

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", JournalTheme.INK_SOFT)
	_status_label.add_theme_font_size_override("font_size", 15)
	root.add_child(_status_label)


func _label(text: String, size := 17, bold := false, col: Color = JournalTheme.INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", JournalTheme.EMPHASIS if bold else JournalTheme.BODY)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _build_teacher_tab() -> Control:
	var pad := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + s, 12)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 20)
	pad.add_child(hbox)

	# Sol sütun: Oda ayarları
	var form := VBoxContainer.new()
	form.custom_minimum_size = Vector2(440, 0)
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_theme_constant_override("separation", 8)
	hbox.add_child(form)

	form.add_child(_label("Öğretmen Adı / Sınıf Etiketi:", 16, true))
	_t_name = LineEdit.new()
	_t_name.placeholder_text = "Örn. Ayşe Öğretmen — 6/A"
	form.add_child(_t_name)

	form.add_child(_label("Test Kapsamı (Ülke / Kıta / Genel):", 16, true))
	var scope_row := HBoxContainer.new()
	scope_row.add_theme_constant_override("separation", 8)
	form.add_child(scope_row)

	_t_scope_type = OptionButton.new()
	_t_scope_type.add_item("Tüm Dünya (Genel)", 0)
	_t_scope_type.add_item("Kıta Seç", 1)
	_t_scope_type.add_item("Ülke Seç", 2)
	_t_scope_type.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_t_scope_type.item_selected.connect(_on_scope_type_changed)
	scope_row.add_child(_t_scope_type)

	_t_scope_value = OptionButton.new()
	_t_scope_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scope_row.add_child(_t_scope_value)
	_on_scope_type_changed(0)

	var opt_row := HBoxContainer.new()
	opt_row.add_theme_constant_override("separation", 10)
	form.add_child(opt_row)

	var g_box := VBoxContainer.new()
	g_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_box.add_child(_label("Sınıf Düzeyi:", 15, true))
	_t_grade = OptionButton.new()
	_t_grade.add_item("Karma (5-8)", 0)
	_t_grade.add_item("5. sınıf", 5)
	_t_grade.add_item("6. sınıf", 6)
	_t_grade.add_item("7. sınıf", 7)
	_t_grade.add_item("8. sınıf", 8)
	g_box.add_child(_t_grade)
	opt_row.add_child(g_box)

	var m_box := VBoxContainer.new()
	m_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_box.add_child(_label("Test Türü:", 15, true))
	_t_mode = OptionButton.new()
	_t_mode.add_item("Ön Test", 0)
	_t_mode.add_item("Son Test", 1)
	_t_mode.add_item("Uygulama", 2)
	m_box.add_child(_t_mode)
	opt_row.add_child(m_box)

	var c_box := VBoxContainer.new()
	c_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_box.add_child(_label("Soru Sayısı:", 15, true))
	_t_count = OptionButton.new()
	for n in [5, 10, 15, 20]:
		_t_count.add_item("%d soru" % n, n)
	_t_count.select(1) # Varsayılan: 10 soru
	c_box.add_child(_t_count)
	opt_row.add_child(c_box)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	form.add_child(btn_row)

	var open_btn := Button.new()
	open_btn.text = "Oda Aç ve QR Oluştur"
	open_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_btn.pressed.connect(_on_open_room)
	JournalTheme.style_primary(open_btn)
	btn_row.add_child(open_btn)

	var preview_btn := Button.new()
	preview_btn.text = "Testi Önizle"
	preview_btn.pressed.connect(_on_preview_room_test)
	btn_row.add_child(preview_btn)

	_t_results_lbl = RichTextLabel.new()
	_t_results_lbl.bbcode_enabled = false
	_t_results_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_t_results_lbl.custom_minimum_size = Vector2(0, 120)
	_t_results_lbl.add_theme_color_override("default_color", JournalTheme.INK)
	_t_results_lbl.text = "Oda açtığınızda öğrenci bağlantıları ve sonuç özetleri burada görünecektir."
	form.add_child(_t_results_lbl)

	# Sağ sütun: Oda kodu ve QR
	_t_room_panel = PanelContainer.new()
	_t_room_panel.custom_minimum_size = Vector2(360, 0)
	_t_room_panel.add_theme_stylebox_override("panel", JournalTheme.table(16, 14))
	hbox.add_child(_t_room_panel)

	var rbox := VBoxContainer.new()
	rbox.alignment = BoxContainer.ALIGNMENT_CENTER
	rbox.add_theme_constant_override("separation", 8)
	_t_room_panel.add_child(rbox)

	rbox.add_child(_label("Oda Kodu & QR", 18, true, JournalTheme.INK_RED))
	_t_room_code_lbl = _label("— — — — — —", 32, true, JournalTheme.INK_GREEN)
	_t_room_code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rbox.add_child(_t_room_code_lbl)

	var qr_center := CenterContainer.new()
	_t_qr_rect = TextureRect.new()
	_t_qr_rect.custom_minimum_size = Vector2(210, 210)
	_t_qr_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_t_qr_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	qr_center.add_child(_t_qr_rect)
	rbox.add_child(qr_center)

	_t_room_meta_lbl = _label("Henüz oda açılmadı.", 14, false, JournalTheme.INK_SOFT)
	_t_room_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_t_room_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rbox.add_child(_t_room_meta_lbl)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rbox.add_child(act_row)

	var copy_btn := Button.new()
	copy_btn.text = "Kodu Kopyala"
	copy_btn.pressed.connect(_on_copy_room_code)
	act_row.add_child(copy_btn)

	_t_start_btn = Button.new()
	_t_start_btn.text = "Testi Başlat"
	_t_start_btn.disabled = true
	_t_start_btn.pressed.connect(_on_change_room_status.bind("active"))
	act_row.add_child(_t_start_btn)

	_t_close_btn = Button.new()
	_t_close_btn.text = "Odayı Kapat"
	_t_close_btn.disabled = true
	_t_close_btn.pressed.connect(_on_change_room_status.bind("closed"))
	act_row.add_child(_t_close_btn)

	var refresh_btn := Button.new()
	refresh_btn.text = "Sonuçları Yenile"
	refresh_btn.pressed.connect(_on_refresh_results)
	rbox.add_child(refresh_btn)

	return pad


func _build_student_tab() -> Control:
	var pad := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + s, 24)
	var center := CenterContainer.new()
	pad.add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(540, 0)
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	box.add_child(_label("Öğretmeninin verdiği 6 haneli oda kodunu gir veya QR kod metnini yapıştır.", 17))

	box.add_child(_label("Anonim Katılımcı Kodun (isim yazma):", 16, true))
	_s_participant = LineEdit.new()
	_s_participant.placeholder_text = "Örn. A07"
	_s_participant.text = GameState.participant_code
	box.add_child(_s_participant)

	box.add_child(_label("Sınıfın:", 16, true))
	_s_grade = OptionButton.new()
	for g in [5, 6, 7, 8]:
		_s_grade.add_item("%d. sınıf" % g, g)
	if GameState.grade >= 5 and GameState.grade <= 8:
		_s_grade.select(GameState.grade - 5)
	box.add_child(_s_grade)

	box.add_child(_label("Oda Kodu veya QR Metni:", 16, true))
	_s_room_input = LineEdit.new()
	_s_room_input.placeholder_text = "Örn. M7K4P2  veya  MI1|M7K4P2|..."
	box.add_child(_s_room_input)

	var join_btn := Button.new()
	join_btn.text = "Odaya Bağlan ve Teste Başla"
	join_btn.custom_minimum_size = Vector2(0, 50)
	join_btn.pressed.connect(_on_student_join)
	JournalTheme.style_primary(join_btn)
	box.add_child(join_btn)

	_s_info = _label("", 15, false, JournalTheme.INK_SOFT)
	_s_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_s_info)

	return pad


func _build_settings_tab() -> Control:
	var pad := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + s, 24)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	pad.add_child(box)

	box.add_child(_label("Supabase Bağlantı Ayarları (İsteğe Bağlı)", 20, true, JournalTheme.INK_RED))
	var note := _label("Supabase Project URL ve Anon Key girerseniz öğretmen odaları ve öğrenci cevapları bulutta eşitlenir. Ayarlar yalnızca bu bilgisayara (user://supabase.cfg) kaydedilir. Boş bırakırsanız oyun QR/yerel modda çalışmaya devam eder.", 15, false, JournalTheme.INK_SOFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)

	box.add_child(_label("Supabase Project URL:", 16, true))
	_sb_url = LineEdit.new()
	_sb_url.placeholder_text = "https://xxxxx.supabase.co"
	_sb_url.text = SupabaseClient.supabase_url
	box.add_child(_sb_url)

	box.add_child(_label("Supabase Anon Key:", 16, true))
	_sb_key = LineEdit.new()
	_sb_key.secret = true
	_sb_key.placeholder_text = "eyJhbGciOi..."
	_sb_key.text = SupabaseClient.supabase_anon_key
	box.add_child(_sb_key)

	var save_btn := Button.new()
	save_btn.text = "Ayarları Kaydet"
	save_btn.custom_minimum_size = Vector2(220, 44)
	save_btn.pressed.connect(func():
		if SupabaseClient.save_config(_sb_url.text, _sb_key.text):
			_refresh_supabase_badge()
			_set_status("Supabase ayarları kaydedildi (user://supabase.cfg).")
		else:
			_set_status("Ayarlar kaydedilemedi.")
	)
	JournalTheme.style_primary(save_btn)
	box.add_child(save_btn)

	return pad


func _on_scope_type_changed(index: int) -> void:
	_t_scope_value.clear()
	match index:
		0:
			_t_scope_value.add_item("Tüm Dünya")
			_t_scope_value.set_item_metadata(0, "")
			_t_scope_value.disabled = true
		1:
			_t_scope_value.disabled = false
			var i := 0
			for cont in ContentDB.continents:
				if not bool(cont.get("open", true)):
					continue
				_t_scope_value.add_item(str(cont.get("name", cont.get("id", ""))))
				_t_scope_value.set_item_metadata(i, str(cont.get("id", "")))
				i += 1
		2:
			_t_scope_value.disabled = false
			var cids := ContentDB.countries_with_sites()
			cids.sort_custom(func(a, b): return ContentDB.country_name(str(a)) < ContentDB.country_name(str(b)))
			for i in cids.size():
				var cid := str(cids[i])
				_t_scope_value.add_item("%s (%s)" % [ContentDB.country_name(cid), cid])
				_t_scope_value.set_item_metadata(i, cid)


func _generate_room_code() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var code := ""
	for i in 6:
		code += CODE_CHARS[rng.randi() % CODE_CHARS.length()]
	return code


func _scope_type_id(idx: int) -> String:
	return ["genel", "kita", "ulke"][clampi(idx, 0, 2)]


func _test_mode_id(idx: int) -> String:
	return ["on_test", "son_test", "uygulama"][clampi(idx, 0, 2)]


func _scope_label(stype: String, sval: String) -> String:
	if stype == "ulke":
		return "Ülke: " + ContentDB.country_name(sval)
	if stype == "kita":
		return "Kıta: " + ContentDB.continent_name(sval)
	return "Tüm Dünya (Genel)"


func _qr_payload(room: Dictionary) -> String:
	# Çevrimdışı QR taramasında bile oda ayarlarının tamamını taşır (<= 53 bayt!).
	return "MI1|%s|%s|%s|%d|%d|%s" % [
		str(room["room_code"]),
		str(room["scope_type"]),
		str(room["scope_value"]),
		int(room["grade"]),
		int(room["question_count"]),
		str(room["test_mode"]),
	]


func _parse_qr_payload(raw: String) -> Dictionary:
	var text := raw.strip_edges()
	if not text.begins_with("MI1|"):
		return {}
	var parts := text.split("|")
	if parts.size() < 7:
		return {}
	return {
		"room_code": parts[1].to_upper(),
		"scope_type": parts[2],
		"scope_value": parts[3],
		"grade": int(parts[4]),
		"question_count": int(parts[5]),
		"test_mode": parts[6],
		"seed_text": parts[1].to_upper(),
		"status": "active",
	}


func _on_open_room() -> void:
	var code := _generate_room_code()
	var stype := _scope_type_id(_t_scope_type.selected)
	var sval := str(_t_scope_value.get_item_metadata(_t_scope_value.selected)) if _t_scope_value.item_count > 0 else ""
	var grade := _t_grade.get_selected_id()
	var qcount := _t_count.get_selected_id()
	var mode := _test_mode_id(_t_mode.selected)
	var room := {
		"room_code": code,
		"teacher_name": _t_name.text.strip_edges(),
		"scope_type": stype,
		"scope_value": sval,
		"grade": grade,
		"question_count": qcount,
		"test_mode": mode,
		"seed_text": code,
		"status": "waiting",
	}
	_active_room = room
	_t_room_code_lbl.text = code
	var payload := _qr_payload(room)
	_t_qr_rect.texture = QrCode.make_texture(payload, 8, 3)
	var grade_txt := "Karma (5-8)" if grade == 0 else "%d. sınıf" % grade
	_t_room_meta_lbl.text = "%s  •  %s  •  %d soru\nDurum: Bekliyor (QR hazır)" % [_scope_label(stype, sval), grade_txt, qcount]
	_t_start_btn.disabled = false
	_t_close_btn.disabled = false

	if SupabaseClient.is_configured():
		_set_status("Oda Supabase veritabanına kaydediliyor…")
		var res := await SupabaseClient.create_room(room)
		if res.get("ok", false):
			_set_status("Oda açıldı ve Supabase'e kaydedildi: %s" % code)
		else:
			_set_status("Oda yerel olarak açıldı (Supabase hatası: %s). QR metni çevrimdışı da çalışır." % str(res.get("error", "")))
	else:
		_set_status("Oda yerel/QR modda açıldı: %s. Canlı eşitleme için 'Supabase Ayarları' sekmesinden bağlantıyı girebilirsiniz." % code)


func _on_copy_room_code() -> void:
	if _active_room.is_empty():
		return
	var payload := _qr_payload(_active_room)
	DisplayServer.clipboard_set(payload)
	_set_status("QR oda metni panoya kopyalandı: " + payload)


func _on_change_room_status(new_status: String) -> void:
	if _active_room.is_empty():
		return
	_active_room["status"] = new_status
	var label_txt := "Başladı" if new_status == "active" else "Kapalı"
	_t_room_meta_lbl.text = "%s  •  %d soru\nDurum: %s" % [
		_scope_label(str(_active_room["scope_type"]), str(_active_room["scope_value"])),
		int(_active_room["question_count"]),
		label_txt,
	]
	if SupabaseClient.is_configured():
		var res := await SupabaseClient.update_room_status(str(_active_room["room_code"]), new_status)
		if res.get("ok", false):
			_set_status("Oda durumu güncellendi: %s" % label_txt)
		else:
			_set_status("Yerel durum güncellendi, Supabase erişilemedi.")
	else:
		_set_status("Oda durumu yerel olarak güncellendi: %s" % label_txt)


func _on_refresh_results() -> void:
	if _active_room.is_empty():
		_set_status("Önce bir oda açın.")
		return
	if not SupabaseClient.is_configured():
		_t_results_lbl.text = "Supabase bağlı değil. Canlı öğrenci listesi için 'Supabase Ayarları' sekmesinden URL ve anon key girin.\nÖğrenciler QR metniyle testi yerel olarak çözüp CSV/JSON raporu alabilir."
		return
	_set_status("Sonuçlar alınıyor…")
	var res := await SupabaseClient.fetch_room_results(str(_active_room["room_code"]))
	if not res.get("ok", false):
		_set_status("Sonuçlar alınamadı: " + str(res.get("error", "")))
		return
	var parts: Array = res.get("participants", [])
	var resps: Array = res.get("responses", [])
	var score_by_p := {}
	for r in resps:
		var pc := str(r.get("participant_code", ""))
		if not score_by_p.has(pc):
			score_by_p[pc] = {"dogru": 0, "toplam": 0}
		score_by_p[pc]["toplam"] = int(score_by_p[pc]["toplam"]) + 1
		if bool(r.get("is_correct", false)):
			score_by_p[pc]["dogru"] = int(score_by_p[pc]["dogru"]) + 1
	var lines: PackedStringArray = ["Katılımcı sayısı: %d   •   Toplam cevap: %d" % [parts.size(), resps.size()]]
	for p in parts:
		var pc := str(p.get("participant_code", "?"))
		var sc: Dictionary = score_by_p.get(pc, {"dogru": 0, "toplam": 0})
		lines.append("• %s (%s. sınıf): %d / %d doğru" % [pc, str(p.get("grade", "?")), int(sc["dogru"]), int(sc["toplam"])])
	_t_results_lbl.text = "\n".join(lines)
	_set_status("Sonuçlar güncellendi.")


func _on_preview_room_test() -> void:
	var stype := _scope_type_id(_t_scope_type.selected)
	var sval := str(_t_scope_value.get_item_metadata(_t_scope_value.selected)) if _t_scope_value.item_count > 0 else ""
	var grade := _t_grade.get_selected_id()
	var qcount := _t_count.get_selected_id()
	var seed_txt := str(_active_room.get("room_code", "ONIZLEME"))
	var items := ContentDB.room_test_items(stype, sval, grade, qcount, seed_txt)
	if items.is_empty():
		_set_status("Bu seçim için soru bulunamadı.")
		return
	var title := "Önizleme — " + _scope_label(stype, sval)
	await QuizPanel.run(self, title, items, "practice", "test_grubu_onizleme",
		"%d soru hazırlandı (dinamik ve TYMM kazanım kodlu)." % items.size())


func _on_student_join() -> void:
	var pcode := _s_participant.text.strip_edges().to_upper()
	if pcode == "":
		_s_info.text = "Lütfen anonim bir katılımcı kodu yaz (ör. A07)."
		return
	var raw_input := _s_room_input.text.strip_edges()
	if raw_input == "":
		_s_info.text = "Lütfen öğretmeninin verdiği oda kodunu veya QR metnini gir."
		return
	var grade := _s_grade.get_selected_id()
	GameState.participant_code = pcode
	GameState.grade = grade

	var room := _parse_qr_payload(raw_input)
	if room.is_empty():
		var code := raw_input.to_upper()
		if not _active_room.is_empty() and str(_active_room.get("room_code", "")) == code:
			room = _active_room.duplicate()
		elif SupabaseClient.is_configured():
			_s_info.text = "Oda aranıyor…"
			var res := await SupabaseClient.get_room(code)
			if not res.get("ok", false):
				_s_info.text = "Oda bulunamadı: %s (%s)" % [code, str(res.get("error", ""))]
				return
			room = res["room"]
		else:
			_s_info.text = "Supabase bağlı değil; çevrimdışı modda öğretmenin 'Kodu Kopyala' veya QR metnini (MI1|...) gir."
			return

	if str(room.get("status", "waiting")) == "closed":
		_s_info.text = "Bu test odası öğretmen tarafından kapatılmış."
		return

	var rcode := str(room.get("room_code", ""))
	if SupabaseClient.is_configured():
		await SupabaseClient.join_room(rcode, pcode, grade)

	var stype := str(room.get("scope_type", "genel"))
	var sval := str(room.get("scope_value", ""))
	var rgrade := int(room.get("grade", 0))
	if rgrade == 0:
		rgrade = grade
	var qcount := int(room.get("question_count", 10))
	var mode := str(room.get("test_mode", "uygulama"))
	var seed_txt := str(room.get("seed_text", rcode))
	var items := ContentDB.room_test_items(stype, sval, rgrade, qcount, seed_txt)
	if items.is_empty():
		_s_info.text = "Bu oda için soru bulunamadı."
		return

	var quiz_kind := "test" if mode in ["on_test", "son_test"] else "practice"
	var title := "Test Grubu (%s) — %s" % [rcode, _scope_label(stype, sval)]
	var result := await QuizPanel.run(self, title, items, quiz_kind, "oda_" + rcode,
		Dokunmatik.uyarla("Oda: %s  •  %d soru  •  Klavyede 1-4 tuşlarıyla da cevaplayabilirsin." % [rcode, items.size()]))

	if mode == "on_test":
		GameState.pretest = result
	elif mode == "son_test":
		GameState.posttest = result
	SaveManager.save_game()
	var csv := Rapor.export_csv()
	var msg := "Tebrikler! %d sorudan %d doğru cevap verdin." % [int(result.get("toplam", items.size())), int(result.get("dogru", 0))]
	if SupabaseClient.is_configured():
		var sent := await SupabaseClient.submit_responses(rcode, pcode, result.get("maddeler", []))
		msg += "\n\nSonuçların öğretmeninin ekranına gönderildi." if sent.get("ok", false) else "\n\nSonuçlar bilgisayara kaydedildi (Supabase'e gönderilemedi)."
	if csv != "":
		msg += "\n\nYerel kayıt: " + csv.get_base_dir()
	await QuizPanel.message(self, title, msg, ["Tamam"])


func _refresh_supabase_badge() -> void:
	if SupabaseClient.is_configured():
		_sb_badge.text = "● Supabase bağlı"
		_sb_badge.add_theme_color_override("font_color", JournalTheme.INK_GREEN)
	else:
		_sb_badge.text = "○ Yerel / QR modu"
		_sb_badge.add_theme_color_override("font_color", JournalTheme.INK_SOFT)


func _set_status(msg: String) -> void:
	_status_label.text = msg


## Sekmeler: gri varsayılan görünüm yerine parşömen sayfa ve deri sekme.
func _style_tabs() -> void:
	_tabs.add_theme_stylebox_override("panel", JournalTheme.table(16, 14))
	for state in ["tab_selected", "tab_unselected", "tab_hovered", "tab_focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = {"tab_selected": JournalTheme.INK_GREEN, "tab_hovered": Color("#f0d9a8")}.get(state, Color("#e6d2ab"))
		if state == "tab_focus":
			st.draw_center = false
			st.set_border_width_all(2)
		st.border_color = Color("#9c6738")
		st.corner_radius_top_left = 8
		st.corner_radius_top_right = 8
		st.content_margin_left = 16
		st.content_margin_right = 16
		st.content_margin_top = 8
		st.content_margin_bottom = 8
		_tabs.add_theme_stylebox_override(state, st)
	_tabs.add_theme_color_override("font_selected_color", Color("#fff4dc"))
	_tabs.add_theme_color_override("font_unselected_color", JournalTheme.INK)
	_tabs.add_theme_color_override("font_hovered_color", JournalTheme.INK)
	_tabs.add_theme_font_size_override("font_size", 18)
