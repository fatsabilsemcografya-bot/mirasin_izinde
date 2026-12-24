# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# DialogueBox: ekranın altında açılan konuşma kutusu (rehber konuşur, oyuncu cevap seçer).
# Kullanım (başka bir betikten):
#     await dialogue.say("Rehber Ada", "Merhaba!")              # tıklayınca / Boşluk'a basınca devam eder
#     var i := await dialogue.ask("Rehber Ada", "Soru?", ["A", "B", "C"])   # seçilen şıkkın sırası
# Yazılar harf harf belirir; tıklamak veya Boşluk/Enter yazıyı hemen tamamlar.
class_name DialogueBox
extends PanelContainer

signal _advanced
signal _chosen(index: int)

## Bir saniyede kaç harf yazılsın (0 = hemen hepsi).
@export var letters_per_second: float = 0.0

@onready var portrait: PersonArt = $Margin/HBox/Portrait
@onready var speaker_label: Label = $Margin/HBox/Box/Speaker
@onready var text_label: Label = $Margin/HBox/Box/Text
@onready var choices: VBoxContainer = $Margin/HBox/Box/Choices
@onready var hint_label: Label = $Margin/HBox/Box/Hint

var _tween: Tween
var _photo: TextureRect
var _default_look: Dictionary = {}
var _waiting_click: bool = false


func _ready() -> void:
	hide()
	speaker_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	speaker_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# Kişinin serbest lisanslı portresi varsa çizimin yerine gösterilir.
	_photo = TextureRect.new()
	_photo.custom_minimum_size = portrait.custom_minimum_size
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_photo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo.hide()
	portrait.add_sibling(_photo)
	_photo.add_child(caption(_photo.custom_minimum_size.x))
	_default_look = {"skin": portrait.skin, "hair": portrait.hair, "outfit": portrait.outfit, "hat": portrait.hat,
		"hat_style": portrait.hat_style, "beard": portrait.beard, "robe": portrait.robe}
	gui_input.connect(_on_gui_input)


## Portrenin altındaki küçük not: resim gerçek bir fotoğraf değil, temsilî bir çizimdir.
static func caption(width: float) -> Label:
	var l := Label.new()
	l.text = "temsilî çizim"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = width
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color("#fff4dc"))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.12, 0.09, 0.06, 0.72)
	l.add_theme_stylebox_override("normal", st)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return l


## Konuşma satırı gösterir; oyuncu devam edene kadar bekler.
func say(speaker: String, text: String) -> void:
	_show_line(speaker, text)
	_clear_choices()
	hint_label.text = Dokunmatik.metin("Devam etmek için tıkla veya Boşluk tuşuna bas  ›", "Devam etmek için dokun  ›")
	_waiting_click = true
	await _advanced
	_waiting_click = false


## Soru sorar, şıkları düğme olarak gösterir; seçilen şıkkın sırasını döndürür.
func ask(speaker: String, text: String, options: Array) -> int:
	_show_line(speaker, text)
	_clear_choices()
	hint_label.text = ""
	for i in options.size():
		var b := Button.new()
		b.text = "%d) %s" % [i + 1, options[i]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 19)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 56 if Dokunmatik.aktif else 42)
		b.pressed.connect(func(): _chosen.emit(i))
		choices.add_child(b)
	var index: int = await _chosen
	_clear_choices()
	return index


## Konuşan kişinin görünüşü: look (PersonArt.apply_look), varsa portre resmi. Boş look = rehber.
func set_look(look: Dictionary = {}, picture: Texture2D = null) -> void:
	portrait.apply_look(_default_look)
	if not look.is_empty():
		portrait.apply_look(look)
	_photo.texture = picture
	_photo.tooltip_text = "Temsilî karakter portresi"
	_photo.visible = picture != null
	portrait.visible = picture == null


func close() -> void:
	hide()


func _show_line(speaker: String, text: String) -> void:
	show()
	speaker_label.text = speaker
	speaker_label.tooltip_text = speaker
	text_label.text = text
	if _tween:
		_tween.kill()
	if letters_per_second > 0.0:
		text_label.visible_ratio = 0.0
		_tween = create_tween()
		_tween.tween_property(text_label, "visible_ratio", 1.0, text.length() / letters_per_second)
	else:
		text_label.visible_ratio = 1.0


func _clear_choices() -> void:
	for c in choices.get_children():
		c.queue_free()


func _advance() -> void:
	if text_label.visible_ratio < 1.0:
		if _tween:
			_tween.kill()
		text_label.visible_ratio = 1.0
		return
	if _waiting_click:
		_advanced.emit()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept"):
		_advance()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and choices.get_child_count() > 0:
		var n := int(event.keycode) - KEY_1
		if n >= 0 and n < choices.get_child_count():
			_chosen.emit(n)
			get_viewport().set_input_as_handled()
