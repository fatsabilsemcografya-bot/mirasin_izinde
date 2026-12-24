# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# EkranKlavyesi: telefonda yazı kutusuna dokununca açılan Türkçe Q klavye.
# Yazılan, üstteki şeritte de görünür; böylece klavyenin arkasında kalan kutu için kaydırma gerekmez.
# "Tamam" kutuda Enter'a basmak gibidir (ör. addan sonra koda geçer). Kutuda "klavye_yalniz_kapat"
# bilgisi (set_meta) varsa yalnızca klavyeyi kapatır. Klavyenin dışına dokunmak da kapatır.
class_name EkranKlavyesi
extends Control

const HARFLER := ["1234567890", "qwertyuıopğü", "asdfghjklşi", "zxcvbnmöç"]
const ISARETLER := ["1234567890", "@.:/-_?=&+#%", "()!',;\"*[]", "$€<>{}|~"]
const BUYUK := "Büyük"
const SIL := "Sil"
const TUS_Y := 70.0

var _kutu: LineEdit
var _panel: PanelContainer
var _yazi: Label
var _satirlar: VBoxContainer
var _tuslar: Array[Button] = []
var _buyuk := false
var _isaret := false
var _sil_parmak := -1
var _sil_sure := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = JournalTheme.make_theme()
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", JournalTheme.table(16, 12))
	_panel.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = GROW_DIRECTION_BEGIN
	var kutu := VBoxContainer.new()
	kutu.add_theme_constant_override("separation", 8)
	kutu.mouse_filter = MOUSE_FILTER_IGNORE
	_panel.add_child(kutu)
	_yazi = Label.new()
	_yazi.add_theme_font_override("font", JournalTheme.EMPHASIS)
	_yazi.add_theme_font_size_override("font_size", 34)
	_yazi.custom_minimum_size.y = 50
	_yazi.clip_text = true
	kutu.add_child(_yazi)
	_satirlar = VBoxContainer.new()
	_satirlar.add_theme_constant_override("separation", 7)
	_satirlar.mouse_filter = MOUSE_FILTER_IGNORE
	kutu.add_child(_satirlar)
	hide()


func ac(kutu: LineEdit) -> void:
	_kutu = kutu
	_isaret = false
	_buyuk = kutu.text == ""
	kutu.caret_column = kutu.text.length()
	_kur()
	_goster()
	show()


func kapat() -> void:
	_sil_parmak = -1
	hide()


func _kur() -> void:
	for c in _satirlar.get_children():
		_satirlar.remove_child(c)
		c.queue_free()
	_tuslar.clear()
	var duzen: Array = ISARETLER if _isaret else HARFLER
	for i in duzen.size():
		var satir := _satir()
		if i == 3:
			_tus(satir, BUYUK, 1.6)
		for harf in str(duzen[i]):
			_tus(satir, _buyut(harf) if _buyuk and not _isaret else harf)
		if i == 3:
			_tus(satir, SIL, 1.6)
	var son := _satir()
	_tus(son, "abc" if _isaret else "?.@", 1.4)
	_tus(son, "Boşluk", 5.0)
	_tus(son, "Tamam", 2.2, true)


func _satir() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	_satirlar.add_child(h)
	return h


func _tus(satir: HBoxContainer, yazi: String, oran := 1.0, ana := false) -> void:
	var b := Button.new()
	b.text = yazi
	b.focus_mode = FOCUS_NONE
	b.mouse_filter = MOUSE_FILTER_IGNORE   # dokunuşu _input okur: iki parmakla hızlı yazılabilsin
	b.custom_minimum_size.y = TUS_Y
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = oran
	b.add_theme_font_size_override("font_size", 32 if yazi.length() == 1 else 26)
	if ana or (yazi == BUYUK and _buyuk):
		JournalTheme.style_primary(b)
	satir.add_child(b)
	_tuslar.append(b)


static func _buyut(harf: String) -> String:
	return {"i": "İ", "ı": "I"}.get(harf, harf.to_upper())


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventScreenTouch:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed:
		if event.index == _sil_parmak:
			_sil_parmak = -1
		return
	for b in _tuslar:
		if b.get_global_rect().grow(4).has_point(event.position):
			b.modulate = Color(1.5, 1.4, 1.1)
			b.create_tween().tween_property(b, "modulate", Color.WHITE, 0.2)
			if b.text == SIL:
				_sil_parmak = event.index
				_sil_sure = 0.45
			_bas(b.text)
			return
	if not _panel.get_global_rect().has_point(event.position):
		kapat()


func _process(delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(_kutu) or not _kutu.is_visible_in_tree() or not Dokunmatik.aktif:
		kapat()
		return
	if _sil_parmak >= 0:   # basılı tutunca silmeye devam eder
		_sil_sure -= delta
		if _sil_sure <= 0.0:
			_sil_sure = 0.08
			_bas(SIL)


func _bas(tus: String) -> void:
	if not is_instance_valid(_kutu):
		kapat()
		return
	match tus:
		"abc", "?.@":
			_isaret = not _isaret
			_kur()
		BUYUK:
			_buyuk = not _buyuk
			_kur()
		SIL:
			if _kutu.caret_column > 0:
				var c := _kutu.caret_column
				_yaz(_kutu.text.erase(c - 1), c - 1)
		"Tamam":
			_tamam()
		_:
			var ek := " " if tus == "Boşluk" else tus
			if _kutu.max_length > 0 and _kutu.text.length() >= _kutu.max_length:
				return
			_yaz(_kutu.text.insert(_kutu.caret_column, ek), _kutu.caret_column + 1)
			if _buyuk and not _isaret and ek != " ":
				_buyuk = false
				_kur()


func _yaz(yeni: String, imlec: int) -> void:
	_kutu.text = yeni
	_kutu.caret_column = imlec
	_kutu.text_changed.emit(yeni)
	_goster()


func _goster() -> void:
	var t := "•".repeat(_kutu.text.length()) if _kutu.secret else _kutu.text
	_yazi.text = t + "|" if t != "" else _kutu.placeholder_text
	_yazi.add_theme_color_override("font_color", JournalTheme.INK if t != "" else Color(JournalTheme.INK_SOFT, 0.7))


func _tamam() -> void:
	var eski := _kutu
	kapat()
	if eski.has_meta("klavye_yalniz_kapat"):
		return
	eski.text_submitted.emit(eski.text)
	# Enter başka bir kutuya geçirdiyse klavye onun için açık kalır.
	var yeni := get_viewport().gui_get_focus_owner() as LineEdit
	if yeni != null and yeni != eski and yeni.is_visible_in_tree():
		ac(yeni)
