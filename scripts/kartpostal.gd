# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Kartpostal: miras alanının kendi fotoğrafıyla çizilen hatıra kartpostalı.
# Hediyelik eşya dükkânında ve sırt çantasında "Miras kartpostalı" böyle görünür:
#   sol tarafta alanın fotoğrafı (beyaz çerçeve, altta alanın adı), sağda pul, posta damgası
#   ve adres satırları. Fotoğraf yoksa yerine sade bir parşömen deseni çizilir.
# Fotoğraf, miras_alanlari.csv'deki lisanslı görselin aynısıdır (ek bir dosya gerekmez).
class_name Kartpostal
extends Control

const PAPER := Color("#fbf4e4")
const EDGE := Color("#c9ad7f")
const INK := Color("#3b2c1e")
const INK_SOFT := Color("#7a6248")
const STAMP_RED := Color("#a8432c")
static var TITLE_FONT: Font:
	get: return JournalTheme.TITLE
static var BODY_FONT: Font:
	get: return JournalTheme.BODY

var photo: Texture2D:
	set(value):
		photo = value
		queue_redraw()
## Fotoğrafın altında büyük harfle yazılan alan adı (ör. KOLEZYUM).
var title: String = "":
	set(value):
		title = value
		queue_redraw()
## Şehir ve ülke (ör. Roma · İtalya).
var subtitle: String = "":
	set(value):
		subtitle = value
		queue_redraw()
## Pulun içinde yazan kısa metin (ülke adı).
var stamp_text: String = "":
	set(value):
		stamp_text = value
		queue_redraw()


## Bir miras alanı için hazır kartpostal oluşturur.
static func for_site(site: Dictionary) -> Kartpostal:
	var card := Kartpostal.new()
	card.photo = ContentDB.site_image(site)
	card.title = str(site.get("ad", "")).get_slice(" (", 0).get_slice(",", 0)
	var country := ContentDB.country_name(str(site.get("ulke_kodu", "")))
	var city := str(site.get("sehir", ""))
	card.subtitle = "%s · %s" % [city, country] if city != "" else country
	card.stamp_text = country
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	# Kartı kontrolün içine 3:2 oranında ortala, hafif eğik gölge ver.
	var avail := size - Vector2(8, 8)
	if avail.x <= 10 or avail.y <= 10:
		return
	var w := minf(avail.x, avail.y * 1.5)
	var h := w / 1.5
	var card := Rect2((size - Vector2(w, h)) / 2.0, Vector2(w, h))
	draw_rect(Rect2(card.position + Vector2(3, 4), card.size), Color(0.16, 0.1, 0.04, 0.28))
	draw_rect(card, PAPER)
	draw_rect(card, EDGE, false, 1.5)
	var small := w < 190.0
	var pad := maxf(4.0, w * 0.035)

	# Fotoğraf alanı (küçük boyda bütün kart, büyükte sol %62)
	var photo_rect := card.grow(-pad)
	if not small:
		photo_rect.size.x = card.size.x * 0.6 - pad
	_draw_photo(photo_rect)

	# Alan adı şeridi (fotoğrafın altında)
	if title != "":
		var fs := int(clampf(photo_rect.size.y * (0.2 if small else 0.13), 10, 30))
		var band_h := fs * 1.35 + (fs * 0.9 if subtitle != "" and not small else 0.0) + 6
		var band := Rect2(photo_rect.position.x, photo_rect.end.y - band_h, photo_rect.size.x, band_h)
		draw_rect(band, Color(0.1, 0.07, 0.04, 0.62))
		var shown := title.to_upper()
		var tw := TITLE_FONT.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		while tw > band.size.x - 10 and fs > 9:
			fs -= 1
			tw = TITLE_FONT.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(TITLE_FONT, Vector2(band.position.x + 7, band.position.y + 3 + TITLE_FONT.get_ascent(fs)), shown,
			HORIZONTAL_ALIGNMENT_LEFT, band.size.x - 10, fs, Color("#fff4dc"))
		if subtitle != "" and not small:
			var sfs := maxi(9, int(fs * 0.62))
			draw_string(BODY_FONT, Vector2(band.position.x + 8, band.end.y - 5), subtitle,
				HORIZONTAL_ALIGNMENT_LEFT, band.size.x - 12, sfs, Color("#f0dcb6"))

	if small:
		_draw_stamp(Rect2(card.end.x - pad - w * 0.2, card.position.y + pad * 0.6, w * 0.2, w * 0.24))
		return

	# Sağ taraf: pul, damga, adres satırları, ayırıcı çizgi
	var right := Rect2(photo_rect.end.x + pad, card.position.y + pad, card.end.x - photo_rect.end.x - pad * 2, card.size.y - pad * 2)
	draw_line(Vector2(right.position.x - pad * 0.5, right.position.y + 4), Vector2(right.position.x - pad * 0.5, right.end.y - 4), EDGE, 1.0)
	var stamp := Rect2(right.end.x - right.size.x * 0.46, right.position.y, right.size.x * 0.46, right.size.x * 0.56)
	_draw_stamp(stamp)
	_draw_postmark(stamp.position + Vector2(-stamp.size.x * 0.25, stamp.size.y * 0.72), stamp.size.x * 0.42)
	var lfs := int(clampf(w * 0.032, 9, 15))
	var tfs := lfs
	var room := stamp.position.x - right.position.x - 6.0
	while tfs > 8 and BODY_FONT.get_string_size("Mirasın İzinde", HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x > room:
		tfs -= 1
	draw_string(BODY_FONT, Vector2(right.position.x + 2, right.position.y + tfs + 2), "Mirasın İzinde",
		HORIZONTAL_ALIGNMENT_LEFT, -1, tfs, INK_SOFT)
	for i in 3:
		var y := right.position.y + right.size.y * (0.58 + i * 0.14)
		draw_line(Vector2(right.position.x + 4, y), Vector2(right.end.x - 2, y), Color(INK_SOFT, 0.55), 1.0)
	draw_string(BODY_FONT, Vector2(right.position.x + 6, right.position.y + right.size.y * 0.58 - 4), "Sevgiyle,",
		HORIZONTAL_ALIGNMENT_LEFT, right.size.x, lfs, INK)


func _draw_photo(rect: Rect2) -> void:
	draw_rect(rect.grow(2), Color.WHITE)
	if photo == null:
		draw_rect(rect, Color("#e5d4ae"))
		var c := rect.get_center()
		draw_arc(c, rect.size.y * 0.22, PI, TAU, 24, INK_SOFT, 2.0, true)
		draw_line(c + Vector2(-rect.size.y * 0.3, 0), c + Vector2(rect.size.y * 0.3, 0), INK_SOFT, 2.0)
		return
	# "Kapla" kırpması: fotoğraf oranını koruyarak alanı doldur.
	var tex := photo.get_size()
	var want := rect.size.x / rect.size.y
	var region := Rect2(Vector2.ZERO, tex)
	if tex.x / tex.y > want:
		region.size.x = tex.y * want
		region.position.x = (tex.x - region.size.x) / 2.0
	else:
		region.size.y = tex.x / want
		region.position.y = (tex.y - region.size.y) / 2.0
	draw_texture_rect_region(photo, rect, region)


func _draw_stamp(rect: Rect2) -> void:
	# Tırtıklı kenarlı pul: fotoğrafın küçük bir parçası + ülke adı
	draw_rect(rect, Color("#fffaf0"))
	var r := maxf(1.4, rect.size.x * 0.045)
	var step := r * 2.6
	var x := rect.position.x
	while x <= rect.end.x:
		draw_circle(Vector2(x, rect.position.y), r, PAPER)
		draw_circle(Vector2(x, rect.end.y), r, PAPER)
		x += step
	var y := rect.position.y
	while y <= rect.end.y:
		draw_circle(Vector2(rect.position.x, y), r, PAPER)
		draw_circle(Vector2(rect.end.x, y), r, PAPER)
		y += step
	var inner := rect.grow(-r * 2.2)
	if photo:
		_draw_photo_mini(inner)
	else:
		draw_rect(inner, Color("#d9b77a"))
	draw_rect(inner, STAMP_RED, false, 1.0)
	if stamp_text != "" and rect.size.x > 36:
		var fs := int(clampf(rect.size.x * 0.15, 7, 13))
		var band := Rect2(inner.position.x, inner.end.y - fs - 3, inner.size.x, fs + 3)
		draw_rect(band, Color(STAMP_RED, 0.88))
		draw_string(BODY_FONT, Vector2(band.position.x, band.end.y - 3), stamp_text.to_upper(),
			HORIZONTAL_ALIGNMENT_CENTER, band.size.x, fs, Color.WHITE)


func _draw_photo_mini(rect: Rect2) -> void:
	var tex := photo.get_size()
	var want := rect.size.x / rect.size.y
	var region := Rect2(Vector2.ZERO, tex)
	if tex.x / tex.y > want:
		region.size.x = tex.y * want
		region.position.x = (tex.x - region.size.x) / 2.0
	else:
		region.size.y = tex.x / want
		region.position.y = (tex.y - region.size.y) / 2.0
	draw_texture_rect_region(photo, rect, region, Color(1, 0.93, 0.85))


func _draw_postmark(center: Vector2, radius: float) -> void:
	var ink := Color(0.25, 0.2, 0.35, 0.55)
	draw_arc(center, radius, 0, TAU, 36, ink, 1.5, true)
	draw_arc(center, radius * 0.72, 0, TAU, 30, ink, 1.0, true)
	for i in 4:
		var y := center.y - radius * 0.45 + i * radius * 0.3
		var pts := PackedVector2Array()
		for k in 13:
			var t := float(k) / 12.0
			pts.append(Vector2(center.x + radius * 0.9 + t * radius * 2.2, y + sin(t * TAU * 1.5) * radius * 0.09))
		draw_polyline(pts, ink, 1.2, true)
