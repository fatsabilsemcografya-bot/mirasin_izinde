# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Pusula: yükleme ekranlarındaki bronz madalyon (oyunun logosu) ve tarihî ilerleme şeridi.
class_name Pusula
extends RefCounted

const PIRINC := Color("#ffdfa0")
const LOGO := "res://assets/ui/logo_madalyon.png"


## Verilen kontrolün ortasına madalyonu çizer. aci: hafif salınım ve parıltı için zaman değeri.
static func ciz(c: Control, aci: float) -> void:
	var logo := JournalTheme._res(LOGO) as Texture2D
	if logo == null:
		return
	var merkez := c.size / 2.0
	var r := minf(c.size.x, c.size.y) * 0.5
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw_circle(merkez + Vector2(0, r * 0.05), r * 0.98, Color(0, 0, 0, 0.28), true, -1.0, true)
	c.draw_set_transform(merkez, sin(aci * 0.6) * 0.05)
	c.draw_texture_rect(logo, Rect2(-r, -r, r * 2.0, r * 2.0), false)
	c.draw_set_transform(Vector2.ZERO)
	# Kenarda dolaşan ışık: oyunun donmadığını gösterir.
	c.draw_arc(merkez, r * 0.94, aci, aci + 0.9, 24, Color(1, 0.97, 0.85, 0.55), r * 0.035, true)


## Tarihî şerit görünümlü ilerleme çubuğu (scripts/serit_cubuk.gd).
static func cubuk(genislik := 420.0) -> ProgressBar:
	return SeritCubuk.new(genislik)


## Yükleme ekranlarının ortak zemini: deri yeşili, kenarları kilim bordürlü.
static func zemin() -> TextureRect:
	var t := TextureRect.new()
	t.texture = JournalTheme._res("res://assets/ui/acilis_zemin.jpg") as Texture2D
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
