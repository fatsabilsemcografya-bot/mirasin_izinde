# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# JournalTheme: keşif ekranındaki yönerge çerçevelerini "gezgin günlüğü" havasına getirir:
# eski parşömen kâğıdı paneller, deri kaplı düğmeler ve şeritler, mürekkep rengi tırnaklı yazı
# (Liberation Serif, SIL Açık Yazı Tipi Lisansı 1.1 → assets/fonts/LIBERATION_OFL-1.1.txt).
# Görseller araclar/doku_uret.py ile üretildi: assets/ui/parsomen.png, serit.png, pano_parsomen.png,
# damga_cozuldu.png. Renkleri değiştirmek için aşağıdaki sabitlerle oynayın.
class_name JournalTheme
extends RefCounted

const INK := Color(0.29, 0.16, 0.07)          # koyu kahve mürekkep
const INK_SOFT := Color(0.45, 0.3, 0.17)
const INK_RED := Color(0.56, 0.15, 0.08)       # başlıklar, konuşan kişinin adı
const INK_GREEN := Color(0.18, 0.4, 0.2)
const BRASS := Color(0.97, 0.86, 0.6)          # deri üstündeki pirinç rengi yazı
const PAPER := Color(0.95, 0.89, 0.74)

static var _fonts: Dictionary = {}


## "Regular", "Bold" veya "Italic".
static func font(kind := "Regular") -> Font:
	if not _fonts.has(kind):
		var path := "res://assets/fonts/LiberationSerif-%s.ttf" % kind
		_fonts[kind] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[kind]


static func paper(pad_x := 22.0, pad_y := 16.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/parsomen.png")
	sb.set_texture_margin_all(36)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func leather(pad_x := 16.0, pad_y := 8.0, tint := Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/serit.png")
	sb.set_texture_margin_all(14)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.modulate_color = tint
	return sb


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font("Regular")
	t.default_font_size = 18
	t.set_stylebox("normal", "Button", leather(16, 8))
	t.set_stylebox("hover", "Button", leather(16, 8, Color(1.25, 1.18, 1.05)))
	t.set_stylebox("pressed", "Button", leather(16, 8, Color(0.8, 0.75, 0.7)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", leather(16, 8, Color(0.7, 0.7, 0.7, 0.7)))
	t.set_color("font_color", "Button", BRASS)
	t.set_color("font_hover_color", "Button", Color(1, 0.96, 0.85))
	t.set_color("font_pressed_color", "Button", Color(1, 0.9, 0.7))
	t.set_color("font_focus_color", "Button", BRASS)
	t.set_font("font", "Button", font("Bold"))
	t.set_stylebox("panel", "PanelContainer", paper())
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		t.set_stylebox(st, "CheckBox", StyleBoxEmpty.new())   # onay kutusu deri düğme olmasın
	t.set_color("font_color", "CheckBox", INK)
	t.set_color("font_hover_color", "CheckBox", INK_RED)
	t.set_color("font_pressed_color", "CheckBox", INK)
	t.set_color("font_focus_color", "CheckBox", INK)
	t.set_color("font_hover_pressed_color", "CheckBox", INK_RED)
	return t


## Keşif sahnesinin (explore.tscn) bütün çerçevelerini günlük havasına getirir.
static func apply_explore(scene: Control) -> void:
	scene.theme = make_theme()
	for path in ["TaskPanel", "PhotoCard", "Dialogue"]:
		var p := scene.get_node_or_null(path) as Control
		if p:
			p.add_theme_stylebox_override("panel", paper(28, 22))
	var task := scene.get_node_or_null("TaskPanel") as Control
	if task:
		# Görev panelinde iç kenar boşluğu zaten var; parşömen kenarına göre biraz açılır.
		var m := task.get_node_or_null("Margin") as MarginContainer
		if m:
			for side in ["left", "right", "top", "bottom"]:
				m.add_theme_constant_override("margin_" + side, 6)
	_style_label(scene, "TaskPanel/Margin/Box/Title", INK_RED, "Bold")
	_style_label(scene, "TaskPanel/Margin/Box/Progress", INK_SOFT, "Italic")
	_style_label(scene, "PhotoCard/Margin/Box/PhotoTitle", INK_RED, "Bold")
	_style_label(scene, "PhotoCard/Margin/Box/CreditLabel", INK_SOFT, "Italic")
	_style_label(scene, "Dialogue/Margin/HBox/Box/Speaker", INK_RED, "Bold")
	_style_label(scene, "Dialogue/Margin/HBox/Box/Text", INK, "Regular")
	_style_label(scene, "Dialogue/Margin/HBox/Box/Hint", INK_SOFT, "Italic")
	var compass := scene.get_node_or_null("Compass") as Control
	if compass:
		compass.add_theme_stylebox_override("panel", leather(22, 6))
		_style_label(scene, "Compass/Label", BRASS, "Bold")
	for path in ["HintLabel", "CaptureLabel"]:
		var l := scene.get_node_or_null(path) as Label
		if l:
			l.add_theme_stylebox_override("normal", leather(18, 5, Color(1, 1, 1, 0.92)))
			l.add_theme_color_override("font_color", BRASS)
			l.add_theme_constant_override("outline_size", 0)
			l.add_theme_font_size_override("font_size", 16 if path == "HintLabel" else 19)
			# Yazı genişliği kadar şerit: ortalanmış, tam genişlik değil
			l.anchor_left = 0.5
			l.anchor_right = 0.5
			l.offset_left = 0
			l.offset_right = 0
			l.grow_horizontal = Control.GROW_DIRECTION_BOTH
			l.reset_size.call_deferred()
	var bubble := scene.get_node_or_null("Bubble")
	if bubble and bubble.has_method("set_style"):
		bubble.set_style(paper(28, 24), PAPER.darkened(0.02), INK_SOFT, INK_RED, INK, INK_GREEN)


static func _style_label(scene: Node, path: String, color: Color, kind: String) -> void:
	var l := scene.get_node_or_null(path) as Label
	if l == null:
		return
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", font(kind))
