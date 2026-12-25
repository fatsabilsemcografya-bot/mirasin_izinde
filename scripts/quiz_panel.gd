# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# QuizPanel: ön test, son test ve bölüm sonu soruları için parşömen görünümlü soru penceresi.
# Kullanım (herhangi bir sahneden):
#     var sonuc: Dictionary = await QuizPanel.run(self, "Ön Test", sorular, "test", "on_test", "Açıklama")
#     sonuc = {"dogru": 7, "toplam": 10, "maddeler": [...]}
# mode "test": doğru/yanlış GÖSTERİLMEZ (ölçme). mode "ogrenme": her sorudan sonra doğru cevap ve
# açıklama gösterilir. Her cevap GameState.record_answer ile kaydedilir.
class_name QuizPanel
extends CanvasLayer

signal _picked(index: int)

var _title: Label
var _progress: Label
var _bar: ProgressBar
var _question: Label
var _meta: Label
var _options: Array[Button] = []
var _feedback: Label
var _next: Button
var _card: PanelContainer
var _box: VBoxContainer
var _option_box: VBoxContainer
var _locked := false


static func run(host: Node, title: String, questions: Array, mode := "ogrenme", context := "", intro := "") -> Dictionary:
	var panel := QuizPanel.new()
	panel.layer = 95
	host.add_child(panel)
	panel._build(title)
	var prev_mouse := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if intro != "":
		await panel._show_message(intro, "Başla")
	var result := await panel._ask_all(questions, mode, context)
	Input.mouse_mode = prev_mouse
	panel.queue_free()
	return result


## Yalnızca bilgi kartı gösterir (ör. sonuç). Düğmeye basılınca döner; seçilen düğmenin sırası döner.
static func message(host: Node, title: String, text: String, buttons: Array = ["Tamam"]) -> int:
	var panel := QuizPanel.new()
	panel.layer = 95
	host.add_child(panel)
	panel._build(title)
	var prev_mouse := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var pick := await panel._show_choice(text, buttons)
	Input.mouse_mode = prev_mouse
	panel.queue_free()
	return pick


func _build(title: String) -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = JournalTheme.make_theme()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var veil := ColorRect.new()
	veil.color = Color(0.09, 0.06, 0.03, 0.72)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(veil)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(820, 0)
	var paper := JournalTheme.paper(36, 26)
	paper.set_border_width_all(4)
	paper.border_color = Color("#9c6738")
	paper.shadow_size = 18
	paper.shadow_color = Color(0, 0, 0, 0.45)
	_card.add_theme_stylebox_override("panel", paper)
	center.add_child(_card)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_card.add_child(_box)
	var head := HBoxContainer.new()
	_box.add_child(head)
	head.add_theme_constant_override("separation", 14)
	var muhur := TextureRect.new()
	muhur.texture = JournalTheme._res(Pusula.LOGO) as Texture2D
	muhur.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	muhur.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	muhur.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	muhur.custom_minimum_size = Vector2(54, 54)
	head.add_child(muhur)
	_title = _label(title, JournalTheme.TITLE, 32, JournalTheme.INK_RED)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_progress = _label("", JournalTheme.EMPHASIS, 20, JournalTheme.INK_SOFT)
	head.add_child(_progress)
	_bar = SeritCubuk.new(0, 26)
	_box.add_child(_bar)
	_question = _label("", JournalTheme.EMPHASIS, 24, JournalTheme.INK)
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_question.custom_minimum_size = Vector2(740, 0)
	_box.add_child(_question)
	_meta = _label("", JournalTheme.BODY, 15, JournalTheme.INK_SOFT)
	_box.add_child(_meta)
	_option_box = VBoxContainer.new()
	_option_box.add_theme_constant_override("separation", 8)
	_box.add_child(_option_box)
	for i in 4:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 60 if Dokunmatik.aktif else 50)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func(): if not _locked: _picked.emit(i))
		_option_box.add_child(b)
		_options.append(b)
	_feedback = _label("", JournalTheme.BODY, 19, JournalTheme.INK)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size = Vector2(740, 0)
	_box.add_child(_feedback)
	_next = Button.new()
	_next.custom_minimum_size = Vector2(260, 50)
	_next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_next.add_theme_font_size_override("font_size", 20)
	JournalTheme.style_primary(_next)
	_next.pressed.connect(func(): _picked.emit(-1))
	_box.add_child(_next)


func _label(text: String, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.keycode
	if k >= KEY_1 and k <= KEY_4 and _option_box.visible and not _locked:
		var i := k - KEY_1
		if i < _options.size() and _options[i].visible:
			get_viewport().set_input_as_handled()
			_picked.emit(i)
	elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and _next.visible:
		get_viewport().set_input_as_handled()
		_picked.emit(-1)


func _show_message(text: String, button: String) -> void:
	await _show_choice(text, [button])


func _show_choice(text: String, buttons: Array) -> int:
	_option_box.visible = false
	_meta.text = ""
	_progress.text = ""
	_bar.visible = false
	_question.text = ""
	_question.visible = false
	_feedback.text = text
	_feedback.visible = true
	_box.move_child(_feedback, _option_box.get_index())   # açıklama, seçeneklerin üstünde durur
	if buttons.size() <= 1:
		_next.text = str(buttons[0]) if buttons.size() == 1 else "Tamam"
		_next.visible = true
		_next.grab_focus.call_deferred()
		await _picked
		return 0
	# Birden çok seçenek: seçenek düğmelerini kullan.
	_next.visible = false
	_option_box.visible = true
	for i in _options.size():
		_options[i].visible = i < buttons.size()
		if i < buttons.size():
			_options[i].text = str(buttons[i])
			_options[i].remove_theme_stylebox_override("normal")
	_options[0].grab_focus.call_deferred()
	var pick: int = await _picked
	while pick < 0:
		pick = await _picked
	return pick


func _ask_all(questions: Array, mode: String, context: String) -> Dictionary:
	var items: Array = []
	var correct := 0
	_bar.visible = true
	_bar.max_value = questions.size()
	_box.move_child(_feedback, _next.get_index())   # soruda geri bildirim seçeneklerin altında
	for n in questions.size():
		var q: Dictionary = questions[n]
		_progress.text = "Soru %d / %d" % [n + 1, questions.size()]
		_bar.value = n
		_question.visible = true
		_question.text = str(q["soru"])
		var info := ContentDB.kazanim(str(q.get("kazanim_kodu", "")))
		_meta.text = ("Öğrenme çıktısı: %s" % q["kazanim_kodu"]) if not info.is_empty() else ""
		var opts: Array = [str(q["dogru_cevap"])]
		for w in q["yanlislar"]:
			opts.append(str(w))
		opts.shuffle()
		_option_box.visible = true
		for i in _options.size():
			var b := _options[i]
			b.visible = i < opts.size()
			if b.visible:
				b.text = "%s)  %s" % [["A", "B", "C", "D"][i], opts[i]]
				b.disabled = false
				b.remove_theme_stylebox_override("normal")
				b.remove_theme_stylebox_override("disabled")
				b.remove_theme_color_override("font_disabled_color")
		_feedback.visible = false
		_next.visible = false
		_locked = false
		_options[0].grab_focus.call_deferred()
		var started := Time.get_ticks_msec()
		var pick: int = await _picked
		while pick < 0:
			pick = await _picked
		_locked = true
		var ms := Time.get_ticks_msec() - started
		var chosen := str(opts[pick])
		var ok := chosen == str(q["dogru_cevap"])
		if ok:
			correct += 1
		GameState.record_answer(q, chosen, ok, context, ms)
		items.append({"id": q["id"], "kod": str(q.get("kazanim_kodu", "")), "secilen": chosen,
			"dogru_cevap": str(q["dogru_cevap"]), "dogru_mu": ok, "sure_ms": ms})
		if mode == "ogrenme":
			for i in _options.size():
				if not _options[i].visible:
					continue
				_options[i].disabled = true
				var right: bool = str(opts[i]) == str(q["dogru_cevap"])
				if right or i == pick:
					var st := StyleBoxFlat.new()
					st.bg_color = Color("#2f7a4f") if right else Color("#a8432c")
					st.set_corner_radius_all(6)
					st.set_content_margin_all(10)
					_options[i].add_theme_stylebox_override("disabled", st)
					_options[i].add_theme_color_override("font_disabled_color", Color.WHITE)
			_feedback.visible = true
			_feedback.text = ("Doğru! " if ok else "Doğru cevap: %s. " % q["dogru_cevap"]) + str(q.get("aciklama", ""))
			_next.text = "Sonraki soru" if n < questions.size() - 1 else "Sonucu gör"
			_next.visible = true
			_next.grab_focus.call_deferred()
			var p: int = await _picked
			while p >= 0:
				p = await _picked
	_bar.value = questions.size()
	SaveManager.save_game()
	return {"dogru": correct, "toplam": questions.size(), "maddeler": items,
		"tarih": Time.get_datetime_string_from_system(false, true)}
