# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# JournalTheme: keşif ekranındaki yönerge çerçevelerini "gezgin günlüğü" havasına getirir:
# Kâğıt tonlu bilgi panelleri, yeşil yön şeridi ve Instrument yazı tipleri.
class_name JournalTheme
extends RefCounted

const INK := Color("#30271d")
const INK_SOFT := Color("#574839")
const INK_RED := Color("#823c28")
const INK_GREEN := Color("#205947")
const BRASS := Color("#ffdfa0")
const PAPER := Color("#fff2d7")

# Yazı tipleri ve tema "preload" yerine gerektiğinde yüklenir. Böylece proje Godot'ta ilk kez
# açılırken (yazı tipleri henüz içe aktarılmamışken) "Parse Error" hataları çıkmaz.
const BODY_PATH := "res://assets/fonts/Alegreya-Regular.ttf"
const EMPHASIS_PATH := "res://assets/fonts/Alegreya-Semibold.ttf"
const TITLE_PATH := "res://assets/fonts/CormorantGaramond-Semibold.ttf"
const ATLAS_PATH := "res://ui/atlas_theme.tres"

static var BODY: Font:
	get: return _res(BODY_PATH) as Font
static var EMPHASIS: Font:
	get: return _res(EMPHASIS_PATH) as Font
static var TITLE: Font:
	get: return _res(TITLE_PATH) as Font
static var ATLAS: Theme:
	get: return _res(ATLAS_PATH) as Theme

static var _cache: Dictionary = {}


## Kaynağı bir kez yükler, sonra bellekten verir. Dosya yoksa null döner (oyun çökmez).
static func _res(path: String) -> Resource:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


static func font(kind := "Regular") -> Font:
	match kind:
		"Bold":
			return EMPHASIS
		_:
			return BODY


static func _panel(fill: Color, edge: Color, pad_x: float, pad_y: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.shadow_color = Color("#39221961")
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	style.set_corner_radius_all(15)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	return style


static func paper(pad_x := 22.0, pad_y := 16.0) -> StyleBoxFlat:
	return _panel(PAPER, Color("#9c6738"), pad_x, pad_y)


static func leather(pad_x := 16.0, pad_y := 8.0, tint := Color.WHITE) -> StyleBoxFlat:
	return _panel(Color("#1e4c4a") * tint, Color("#bd8c51"), pad_x, pad_y)


## Ana eylem düğmesi: pirinç/altın zemin, koyu mürekkep yazı (her ekranda aynı görünür).
static func style_primary(button: Button) -> void:
	var normal := _panel(Color("#f0c776"), Color("#8a5a2b"), 22, 10)
	normal.shadow_color = Color("#6b3f1a99")
	var hover := _panel(Color("#f7d690"), Color("#8a5a2b"), 22, 10)
	var pressed := _panel(Color("#dcae5c"), Color("#6b4420"), 22, 10)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", _focus_ring())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, INK)
	button.add_theme_font_override("font", EMPHASIS)


static func _focus_ring() -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(3)
	ring.border_color = Color("#2f8f83")
	ring.set_corner_radius_all(15)
	ring.expand_margin_left = 3
	ring.expand_margin_right = 3
	ring.expand_margin_top = 3
	ring.expand_margin_bottom = 3
	return ring


## Okunaklı tablo/çerçeve: "Keşif Haritası" görev panosuyla aynı parşömen, koyu mürekkep yazı.
## Ekranlardaki bütün bilgi tablolarına aynı görünüşü vermek için kullanılır.
static func table(pad_x := 20.0, pad_y := 14.0) -> StyleBoxFlat:
	var style := paper(pad_x, pad_y)
	style.set_border_width_all(3)
	style.border_color = Color("#9c6738")
	style.shadow_size = 8
	style.shadow_color = Color("#2a170a55")
	return style


## Bir kapsayıcının içindeki bütün yazıları tablo mürekkebine çevirir (açık zeminde okunaklı).
static func ink_labels(root: Node, title_color := INK_RED) -> void:
	for child in root.get_children():
		if child is Label:
			var l := child as Label
			if not l.has_theme_color_override("font_color") or l.get_theme_color("font_color").get_luminance() > 0.55:
				l.add_theme_color_override("font_color", INK)
			l.remove_theme_constant_override("outline_size")
		elif child is RichTextLabel:
			(child as RichTextLabel).add_theme_color_override("default_color", INK)
		if not (child is Button):
			ink_labels(child, title_color)


## Sahnedeki açık zeminli bütün çerçeveleri "Keşif Haritası" tablosuyla aynı parşömen görünüşe
## getirir; içlerindeki lacivert/soluk yazıları koyu mürekkebe çevirir. Koyu (deri, ahşap) çerçevelere
## dokunmaz. Her sahnenin _ready() fonksiyonunda bir kez çağrılır.
static func apply_tables(root: Node) -> void:
	for child in root.get_children():
		if child is PanelContainer or child is Panel:
			var c := child as Control
			var key := "panel"
			var box := c.get_theme_stylebox(key) as StyleBoxFlat
			if box and box.bg_color.a > 0.5 and box.bg_color.get_luminance() > 0.72:
				var t := table(maxf(box.content_margin_left, 14.0), maxf(box.content_margin_top, 10.0))
				t.content_margin_right = maxf(box.content_margin_right, 14.0)
				t.content_margin_bottom = maxf(box.content_margin_bottom, 10.0)
				t.set_corner_radius_all(maxi(box.corner_radius_top_left, 10))
				c.add_theme_stylebox_override(key, t)
				_ink_inside(c)
		apply_tables(child)


static func _ink_inside(root: Node) -> void:
	for child in root.get_children():
		if child is Button or child is LineEdit:
			continue
		if child is Label:
			var l := child as Label
			var col := l.get_theme_color("font_color")
			# Lacivert, gri ya da soluk yazılar koyu mürekkep olur; kırmızı/yeşil vurgular kalır.
			if col.get_luminance() > 0.55 or col.b > col.r + 0.08 or absf(col.r - col.g) < 0.04:
				l.add_theme_color_override("font_color", INK if col.get_luminance() < 0.5 or col.get_luminance() > 0.55 else INK_SOFT)
		elif child is RichTextLabel:
			(child as RichTextLabel).add_theme_color_override("default_color", INK)
		_ink_inside(child)


static var _shared_theme: Theme = null


static func make_theme() -> Theme:
	if _shared_theme != null:
		return _shared_theme
	var theme := ATLAS.duplicate() as Theme
	theme.set_stylebox("panel", "PanelContainer", paper())
	theme.set_stylebox("normal", "Button", leather())
	theme.set_stylebox("hover", "Button", _panel(Color("#286760"), Color("#d1a76b"), 16, 8))
	theme.set_stylebox("pressed", "Button", _panel(Color("#19413e"), Color("#ffdfa0"), 16, 8))
	for state in ["font_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "CheckBox", INK)
	theme.set_color("font_hover_color", "CheckBox", INK_RED)
	# Onay kutusu düğmenin koyu deri zeminini almasın; koyu yazı okunmuyordu.
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		theme.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	_shared_theme = theme
	return _shared_theme


## Keşif sahnesinin (explore.tscn) bütün çerçevelerini günlük havasına getirir.
static func apply_explore(scene: Control) -> void:
	scene.theme = make_theme()
	for path in ["TaskPanel", "SidePanel", "PhotoCard", "Dialogue"]:
		var p := scene.get_node_or_null(path) as Control
		if p:
			p.add_theme_stylebox_override("panel", paper(18, 14))
	var task := scene.get_node_or_null("TaskPanel") as Control
	if task:
		# Görev panelinde iç kenar boşluğu zaten var; parşömen kenarına göre biraz açılır.
		var m := task.get_node_or_null("Margin") as MarginContainer
		if m:
			for side in ["left", "right", "top", "bottom"]:
				m.add_theme_constant_override("margin_" + side, 6)
	_style_label(scene, "TaskPanel/Margin/Box/Title", INK_RED, "Bold")
	_style_label(scene, "TaskPanel/Margin/Box/Progress", INK_SOFT, "Note")
	_style_label(scene, "PhotoCard/Margin/Box/PhotoTitle", INK_RED, "Bold")
	_style_label(scene, "PhotoCard/Margin/Box/CreditLabel", INK_SOFT, "Note")
	_style_label(scene, "Dialogue/Margin/HBox/Box/Speaker", INK_RED, "Bold")
	_style_label(scene, "Dialogue/Margin/HBox/Box/Text", INK, "Regular")
	_style_label(scene, "Dialogue/Margin/HBox/Box/Hint", INK_SOFT, "Note")
	var compass := scene.get_node_or_null("Compass") as Control
	if compass:
		compass.add_theme_stylebox_override("panel", leather(22, 6))
		_style_label(scene, "Compass/Row/Label", BRASS, "Bold")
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
		bubble.set_style(paper(28, 24), PAPER, Color("#9c6738"), INK_RED, INK, INK_GREEN)


static func _style_label(scene: Node, path: String, color: Color, kind: String) -> void:
	var l := scene.get_node_or_null(path) as Label
	if l == null:
		return
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", font(kind))
