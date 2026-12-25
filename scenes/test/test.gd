# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Ön test / son test sahnesi.
#   Ön test: yeni oyunda karakter oluşturulduktan sonra açılır (settings question_rules.require_pretest).
#            Sınıf seçilir, oyundaki sorulardan dengeli bir test çözülür. Doğru/yanlış gösterilmez.
#   Son test: odadaki "Son test" düğmesinden açılır. Oyuncunun ulaştığı ülke ve alanların konularından
#            sorular gelir; ön testteki ilgili maddeler tekrar sorulur (karşılaştırma için).
# Sonuçlar Rapor ile CSV/JSON olarak dışa aktarılabilir.
extends Control

const HOME := "res://scenes/home/home.tscn"

var _mode := "on"
var _status: Label
var _table: VBoxContainer


func _ready() -> void:
	Hud.show_bar(false)
	_mode = str(get_tree().get_meta("test_mode", "on")) if get_tree().has_meta("test_mode") else "on"
	if get_tree().has_meta("test_mode"):
		get_tree().remove_meta("test_mode")
	_build_background()
	await get_tree().process_frame
	if _mode == "son":
		await _run_post()
	elif _mode == "rapor":
		_show_report()
	else:
		await _run_pre()


func _build_background() -> void:
	theme = JournalTheme.make_theme()
	var bg := ColorRect.new()
	bg.color = Color("#3b2a1c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var tex: Texture2D = load("res://assets/ui/miras_giris.webp") if ResourceLoader.exists("res://assets/ui/miras_giris.webp") else null
	if tex:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.modulate = Color(0.6, 0.6, 0.6)
		add_child(pic)


func _run_pre() -> void:
	var grades := ["5. sınıf", "6. sınıf", "7. sınıf", "8. sınıf"]
	var g := await QuizPanel.message(self, "Ön Test",
		"Yolculuğa başlamadan önce ne bildiğini görelim. Bu bir sınav değil; puanın oyunu etkilemez.\n\nÖnce sınıfını seç:", grades)
	GameState.grade = 5 + g
	var items := ContentDB.pretest_items()
	var res := await QuizPanel.run(self, "Ön Test", items, "test", "on_test",
		"%d soru var. Her sorunun yalnızca bir doğru cevabı vardır. Bilmediğin soruda en uygun gördüğün seçeneği işaretle. Cevapların doğru mu yanlış mı, test bitince değil oyun sonunda göreceksin.\n\nKlavyede 1-4 tuşlarıyla da cevaplayabilirsin." % items.size())
	GameState.pretest = res
	SaveManager.save_game()
	var csv := Rapor.export_csv()
	var msg := "Ön testi tamamladın. Teşekkürler!\n\nŞimdi odana geçiyorsun: haritadan bir ülke seç, takvimden tarihini belirle ve bavulunu hazırla."
	if csv != "":
		msg += "\n\n(Öğretmen notu: sonuçlar kaydedildi → %s)" % Rapor.saved_where(csv)
	await QuizPanel.message(self, "Ön Test", msg, ["Odaya geç"])
	GameState.current_scene = HOME
	SaveManager.save_game()
	Gecis.git(HOME)


func _run_post() -> void:
	var items := ContentDB.posttest_items()
	if items.size() < 5:
		await QuizPanel.message(self, "Son Test",
			"Son test, oyunda ulaştığın konulardan oluşur. Şu ana kadar yeterli konu işlenmedi (en az bir ülkede miras alanlarını gezmelisin).", ["Odaya dön"])
		Gecis.git(HOME)
		return
	var res := await QuizPanel.run(self, "Son Test", items, "test", "son_test",
		"Yolculuğunda gördüğün yerlerden %d soru. Ön testteki gibi cevapla; sonunda iki testin karşılaştırmasını göreceksin." % items.size())
	GameState.posttest = res
	SaveManager.save_game()
	Rapor.export_csv()
	if not Rapor.is_web():  # Web'de art arda iki indirme tarayıcı uyarısı açar; JSON düğmeyle indirilir.
		Rapor.export_json()
	_show_report()


func _show_report() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(900, 560)
	card.add_theme_stylebox_override("panel", JournalTheme.paper(34, 24))
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	var title := Label.new()
	title.text = "Ön Test – Son Test Sonuçları"
	title.add_theme_font_override("font", JournalTheme.TITLE)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", JournalTheme.INK_RED)
	box.add_child(title)
	var pre := Rapor.summary(GameState.pretest)
	var post := Rapor.summary(GameState.posttest)
	var common := Rapor.common_items()
	var research := ContentDB.is_research()
	if research:
		title.text = "Oyun Kayıtları"
	var lines: PackedStringArray = []
	lines.append("Katılımcı: %s   •   Sınıf: %s" % [GameState.participant_code if GameState.participant_code != "" else "—",
		str(GameState.grade) if GameState.grade > 0 else "—"])
	if research:
		lines.append("Oyunda cevaplanan soru: %d   •   Bavul kontrolü: %d" % [GameState.answer_log.size(), GameState.packing_log.size()])
		lines.append("Oturum bitince \"CSV olarak kaydet\" düğmesine bas.")
	else:
		lines.append("Ön test: %d / %d doğru (%%%d)" % [pre["dogru"], pre["toplam"], roundi(pre["yuzde"])])
		if GameState.posttest.is_empty():
			lines.append("Son test: henüz çözülmedi.")
		else:
			lines.append("Son test: %d / %d doğru (%%%d)" % [post["dogru"], post["toplam"], roundi(post["yuzde"])])
			if int(common["madde"]) > 0:
				lines.append("İki testte de sorulan %d maddede: önce %d doğru → sonra %d doğru." % [common["madde"], common["on_dogru"], common["son_dogru"]])
	for l in lines:
		box.add_child(_text(l, 21))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 240)
	box.add_child(scroll)
	_table = VBoxContainer.new()
	_table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_table)
	var source := GameState.posttest if not GameState.posttest.is_empty() else GameState.pretest
	if not research:
		_table.add_child(_text("Öğrenme çıktılarına göre (%s):" % ("son test" if source == GameState.posttest else "ön test"), 18, true))
	for row in Rapor.by_outcome(source):
		_table.add_child(_text("%s  —  %d/%d   %s" % [row["kod"], row["dogru"], row["toplam"], row["ogrenme_ciktisi"]], 16))
	_status = _text("", 16)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(buttons)
	var specs := [["CSV olarak kaydet", _save_csv], ["JSON olarak kaydet", _save_json],
			["Klasörü aç", Rapor.open_folder], ["Odaya dön", func(): Gecis.git(HOME)]]
	if Rapor.is_web():
		# Tarayıcıda klasör açılamaz; dosyalar İndirilenler klasörüne iner.
		specs = [["CSV indir", _save_csv], ["JSON indir", _save_json], ["Odaya dön", func(): Gecis.git(HOME)]]
	for spec in specs:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(190, 46)
		b.pressed.connect(spec[1])
		buttons.add_child(b)
	JournalTheme.style_primary(buttons.get_child(0))


func _text(t: String, size: int, bold := false) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", JournalTheme.EMPHASIS if bold else JournalTheme.BODY)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", JournalTheme.INK)
	return l


func _save_csv() -> void:
	var p := Rapor.export_csv()
	_status.text = ("Kaydedildi: " + (Rapor.saved_where(p) if Rapor.is_web() else p)) if p != "" else "CSV dosyası yazılamadı."


func _save_json() -> void:
	var p := Rapor.export_json()
	_status.text = ("Kaydedildi: " + (Rapor.saved_where(p) if Rapor.is_web() else p)) if p != "" else "JSON dosyası yazılamadı."
