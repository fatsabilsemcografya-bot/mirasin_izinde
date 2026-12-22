# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# SpeechBubble: karakterin başının üstünde çıkan çizgi roman konuşma balonu.
# Birinci şahıs keşifte karşılama karakterine yaklaşınca kim olduğunu ve kısa öyküsünü anlatır
# (data/kisiler.csv → oyku sütunu). Yazı harf harf belirir.
# Kullanım:  bubble.show_story("galileo", "Galileo Galilei", "Ben Galileo...", "E: konuş")
#            bubble.place(ekran_noktası)      # balonun ucu bu noktayı gösterir
#            bubble.hide()
class_name SpeechBubble
extends Control

@export var max_width: float = 520.0
@export var letters_per_second: float = 40.0
@export var fill: Color = Color(1, 1, 1, 0.97)
@export var border: Color = Color(0.2, 0.15, 0.1)

var _panel: PanelContainer
var _portrait: TextureRect
var _title: Label
var _text: Label
var _hint: Label
var _key: String = ""
var _tween: Tween
const TAIL := 22.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 6
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	_panel.add_child(row)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(88, 104)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.hide()
	row.add_child(_portrait)
	_portrait.add_child(preload("res://scripts/dialogue_box.gd").caption(88.0))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	row.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 19)
	_title.add_theme_color_override("font_color", Color(0.62, 0.3, 0.1))
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.custom_minimum_size.x = max_width - 32
	box.add_child(_title)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 18)
	_text.add_theme_color_override("font_color", Color(0.15, 0.1, 0.08))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = max_width - 32
	box.add_child(_text)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.2, 0.5, 0.45))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_hint)
	hide()


## Görünümü değiştirir (ör. JournalTheme parşömen balonu).
func set_style(sb: StyleBox, fill_color: Color, border_color: Color, title_color: Color, text_color: Color, hint_color: Color) -> void:
	fill = fill_color
	border = border_color
	_panel.add_theme_stylebox_override("panel", sb)
	_title.add_theme_color_override("font_color", title_color)
	_title.add_theme_font_override("font", JournalTheme.font("Bold"))
	_text.add_theme_color_override("font_color", text_color)
	_hint.add_theme_color_override("font_color", hint_color)
	_hint.add_theme_font_override("font", JournalTheme.font())
	queue_redraw()


## Öyküyü gösterir. key değişmedikçe yazı baştan başlamaz.
func show_story(key: String, title: String, text: String, hint := "", picture: Texture2D = null) -> void:
	_hint.text = hint
	_hint.visible = hint != ""
	if key != _key:
		_key = key
		_portrait.texture = picture
		_portrait.visible = picture != null
		_title.custom_minimum_size.x = max_width - (132 if picture else 32)
		_text.custom_minimum_size.x = _title.custom_minimum_size.x
		_title.text = title
		_text.text = text
		if _tween:
			_tween.kill()
		_text.visible_ratio = 0.0
		_tween = create_tween()
		_tween.tween_property(_text, "visible_ratio", 1.0, maxf(0.3, text.length() / letters_per_second))
	show()


func is_finished() -> bool:
	return _text.visible_ratio >= 1.0


func forget() -> void:
	_key = ""
	hide()


## Balonun ucunu ekrandaki noktaya getirir; balon ekranın dışına taşmaz.
func place(point: Vector2) -> void:
	var psize := _panel.get_combined_minimum_size()
	_panel.size = psize
	size = psize + Vector2(0, TAIL)
	var vp := get_viewport_rect().size
	var pos := point - Vector2(psize.x / 2.0, psize.y + TAIL)
	pos.x = clampf(pos.x, 8.0, vp.x - psize.x - 8.0)
	pos.y = clampf(pos.y, 60.0, vp.y - psize.y - TAIL - 8.0)
	position = pos
	_tail_x = clampf(point.x - pos.x, 26.0, psize.x - 26.0)
	queue_redraw()


var _tail_x: float = 0.0


func _draw() -> void:
	var h := _panel.size.y
	var pts := PackedVector2Array([Vector2(_tail_x - 14, h - 4), Vector2(_tail_x + 14, h - 4), Vector2(_tail_x - 4, h + TAIL)])
	draw_colored_polygon(pts, fill)
	draw_polyline(PackedVector2Array([pts[0], pts[2], pts[1]]), border, 3.0, true)
