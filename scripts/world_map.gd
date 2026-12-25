# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# WorldMap: data/world_countries.geojson dosyasındaki ülkeleri renkli olarak çizer.
# interactive açıksa ülkelerin üstüne gelince adı görünür, tıklanınca country_clicked yayınlanır,
# fare tekerleğiyle yakınlaşır, basılı tutup sürükleyince harita kayar.
# Renkleri Inspector'dan veya data/settings.json içindeki map_colors'tan değiştirebilirsiniz.
# Haritanın çizimi: eş dikdörtgen (boylam → x, enlem → y) izdüşüm.
class_name WorldMap
extends Control

signal country_clicked(id: String)
signal country_hovered(id: String)

## Tıklanabilir mi? Kapalıysa harita sadece resim gibi görünür (odadaki duvar haritası).
@export var interactive: bool = true
@export var atlas_style := false
@export var atlas_art := false
@export var atlas_texture: Texture2D
## Yüksek çözünürlüklü harita resmi (ör. 8K). Sahne açılırken beklenmez: önce küçük harita
## görünür, büyük resim arka planda yüklenince harita kendiliğinden keskinleşir.
@export_file("*.webp", "*.png", "*.jpg") var atlas_hd_path: String = ""
@export var show_country_labels := false
@export var inset := false
@export var ocean_color: Color = Color(0.55, 0.75, 0.88)
@export var border_color: Color = Color(0.25, 0.22, 0.2, 0.8)
@export var hover_color: Color = Color(1.0, 1.0, 0.75)
@export var selected_color: Color = Color(0.9, 0.25, 0.2)
@export var disabled_color: Color = Color(0.8, 0.8, 0.78)
## Ülke sınır çizgisinin kalınlığı (piksel). 0 = ince çizgi.
## Tıklanmayan haritaya da ahşap çerçeve çizilsin mi (kıta seçimi).
@export var cerceve := false
@export var border_width: float = 0.0
@export var max_zoom: float = 10.0
## Haritanın gösterdiği enlem aralığı (üst, alt). Antarktika görünmesin isterseniz alt sınırı -60 yapın.
@export var lat_top: float = 84.0
@export var lat_bottom: float = -90.0
## Üstüne gelinen ülkenin adı fare yanında yazılsın mı?
@export var show_hover_label: bool = true
## Seçili ülkenin üstüne iğne konsun mu? (Miras haritasında kendi iğnelerimiz var.)
@export var show_selected_pin: bool = true

static var ATLAS: Texture2D:
	get: return JournalTheme._res("res://assets/ui/dunya_atlasi.webp") as Texture2D
const BADGE_FONT_SIZE := 17
static var ATLAS_TITLE: Font:
	get: return JournalTheme.EMPHASIS
const CONTINENT_FRAMES := {
	"kuzey_amerika": Rect2(-169, 5, 118, 78),
	"guney_amerika": Rect2(-90, -59, 59, 76),
	"avrupa": Rect2(-25, 30, 72, 50),
	"afrika": Rect2(-22, -37, 76, 76),
	"asya": Rect2(22, -12, 155, 91),
	"okyanusya": Rect2(103, -51, 77, 54),
	"antarktika": Rect2(-180, -90, 360, 31),
}


var continent_scope := "":
	set(value):
		continent_scope = value
		queue_redraw()

## Seçili ülke (kırmızı çizilir ve üstüne iğne konur).
var selected_id: String = "":
	set(value):
		selected_id = value
		queue_redraw()

## Haritaya konacak işaretler: {"lonlat": Vector2(boylam, enlem), "color": Color, "text": "Ankara"}.
var markers: Array = []:
	set(value):
		markers = value
		queue_redraw()

## Yolculuk çizgisi (boylam-enlem noktaları) ve üstünde hareket eden araç.
var route: PackedVector2Array = PackedVector2Array():
	set(value):
		route = value
		queue_redraw()
var traveler_lonlat: Vector2 = Vector2.INF:
	set(value):
		traveler_lonlat = value
		_redraw_traveler()
var traveler_text: String = "":
	set(value):
		traveler_text = value
		_redraw_traveler()
var traveler_direction := Vector2.UP:
	set(value):
		traveler_direction = value
		_redraw_traveler()

var _traveler_layer: Control

var zoom: float = 1.0
var view_center: Vector2 = Vector2.ZERO   # dünya koordinatı (x = boylam, y = -enlem)

var _hover_id: String = ""
var _mouse_pos: Vector2 = Vector2.INF
var _dragging: bool = false
var _drag_moved: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _fingers: Dictionary = {}   # dokunan parmaklar: sıra → konum
var _palette: Array[Color] = []
var _country_badges: Dictionary = {}
## Her ülke için önceden hesaplanmış üçgenler: id → Array of {points, indices}.
var _meshes: Dictionary = {}


static var _atlas_hd_cache: Dictionary = {}
static var _tag_styles: Dictionary = {}
var _color_buf := PackedColorArray()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	_palette = ContentDB.color_list("map_colors")
	view_center = _world_bounds().get_center()
	_build_meshes()
	set_process(false)
	# Web sürümünde 8K harita yüklenmez: tarayıcı belleğini (WebGL) aşabilir ve iş parçacığı
	# olmadan ana döngüyü dondurur. 4K harita (ATLAS) yeterince keskin görünür.
	if atlas_art and atlas_texture == null and atlas_hd_path != "" and not OS.has_feature("web"):
		if _atlas_hd_cache.has(atlas_hd_path):
			atlas_texture = _atlas_hd_cache[atlas_hd_path]
		else:
			Gecis.yukle(atlas_hd_path)
			set_process(true)
	_traveler_layer = Control.new()
	_traveler_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_traveler_layer.draw.connect(_draw_traveler)
	add_child(_traveler_layer)
	resized.connect(queue_redraw)


func _process(_delta: float) -> void:
	# Arka planda yüklenen yüksek çözünürlüklü harita hazır olunca bir kez yerine konur.
	if Gecis.ilerleme(atlas_hd_path) >= 1.0:
		set_process(false)
		var tex := Gecis.al(atlas_hd_path) as Texture2D
		if tex:
			_atlas_hd_cache[atlas_hd_path] = tex
			atlas_texture = tex
			queue_redraw()


## Boylam-enlemi bu kontrolün içindeki piksel konumuna çevirir.
func lonlat_to_local(lonlat: Vector2) -> Vector2:
	return (Vector2(lonlat.x, -lonlat.y) - view_center) * _scale() + size / 2.0


## Piksel konumunu boylam-enleme çevirir.
func local_to_lonlat(pos: Vector2) -> Vector2:
	var w := (pos - size / 2.0) / _scale() + view_center
	return Vector2(w.x, -w.y)


func zoom_by(factor: float, around: Vector2 = Vector2.INF) -> void:
	if around == Vector2.INF:
		around = size / 2.0
	var before := local_to_lonlat(around)
	zoom = clampf(zoom * factor, 1.0, max_zoom)
	var after := local_to_lonlat(around)
	view_center -= Vector2(after.x - before.x, -(after.y - before.y))
	_clamp_view()
	queue_redraw()


func reset_view() -> void:
	zoom = 1.0
	view_center = _world_bounds().get_center()
	queue_redraw()


## Haritayı verilen boylam-enlem dikdörtgenine sığdırır (fill: ekranın ne kadarını kaplasın).
func focus_rect(lonlat_rect: Rect2, fill: float = 0.85) -> void:
	var base := _base_scale()
	var w := maxf(lonlat_rect.size.x, 0.5)
	var h := maxf(lonlat_rect.size.y, 0.5)
	zoom = clampf(minf(size.x / w, size.y / h) * fill / base, 1.0, max_zoom)
	var c := lonlat_rect.get_center()
	view_center = Vector2(c.x, -c.y)
	_clamp_view()
	queue_redraw()


## Haritayı bir ülkeye yakınlaştırır.
func focus_country(id: String) -> void:
	var c := ContentDB.get_country(id)
	if c.is_empty():
		return
	var b: Rect2 = c["bounds"]
	var base := _base_scale()
	var fit := minf(size.x / maxf(b.size.x, 1.0), size.y / maxf(b.size.y, 1.0)) / base
	zoom = clampf(fit * 0.6, 1.0, max_zoom)
	var label: Vector2 = c["label"]
	view_center = Vector2(label.x, -label.y)
	_clamp_view()
	queue_redraw()


func focus_continent(id: String) -> void:
	var bounds: Rect2 = CONTINENT_FRAMES.get(id, Rect2())
	if bounds.has_area():
		focus_rect(bounds, 0.93)
	else:
		reset_view()


# --- Çizim -----------------------------------------------------------------

func _draw() -> void:
	_country_badges.clear()
	if atlas_style and not atlas_art:
		_draw_ocean()
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#527f7d") if atlas_art else ocean_color)
	if atlas_style and not atlas_art and not inset:
		_draw_susler()
	if atlas_art:
		var world_rect := Rect2(lonlat_to_local(Vector2(-180.0, 90.0)), Vector2(360.0, 180.0) * _scale())
		draw_texture_rect(atlas_texture if atlas_texture else ATLAS, world_rect, false)
		if continent_scope != "":
			draw_rect(Rect2(Vector2.ZERO, size), Color("#2f5f5e14"))
	if atlas_style and not inset:
		_draw_graticule()
	var item := get_canvas_item()
	var s := _scale()
	var offset := size / 2.0 - view_center * s
	var view_rect := Rect2(Vector2.ZERO, size)

	for c in ContentDB.countries:
		var id: String = c["id"]
		if atlas_art and id != selected_id and id != _hover_id and (continent_scope == "" or c["continent"] != continent_scope):
			continue
		var b: Rect2 = c["bounds"]
		var screen_b := Rect2(Vector2(b.position.x, -b.end.y) * s + offset, b.size * s)
		if not view_rect.intersects(screen_b):
			continue
		var color := _country_color(c)
		var outside: bool = continent_scope != "" and c["continent"] != continent_scope and id != selected_id
		if outside and not atlas_art:
			color = color.lerp(Color("#c9bb98"), 0.74)
		if atlas_art:
			color.a = 0.58 if id == selected_id or id == _hover_id else 0.12
		for mesh in _meshes.get(id, []):
			# Ekranın dışında kalan ya da bir noktadan küçük görünen adacıklar çizilmez (binlerce çizim çağrısı kazandırır).
			if not mesh.has("rect"):
				mesh["rect"] = _ring_rect(mesh["points"])
			var ring: Rect2 = mesh["rect"]
			var on_screen := Rect2(ring.position * s + offset, ring.size * s)
			if not view_rect.intersects(on_screen.grow(3.0)):
				continue
			if maxf(on_screen.size.x, on_screen.size.y) < 1.5 and _meshes[id].size() > 1:
				continue
			var pts := _transform(mesh["points"], s, offset)
			if not mesh["indices"].is_empty():
				if _color_buf.size() != pts.size():
					_color_buf.resize(pts.size())
				_color_buf.fill(color)
				RenderingServer.canvas_item_add_triangle_array(item, mesh["indices"], pts, _color_buf)
			if pts.is_empty():
				continue
			pts.append(pts[0])
			# Kıyı gölgesi: eski atlaslardaki gibi, komşusu denizse dışarıdan açık bir şerit görünür.
			if atlas_style and not inset and not atlas_art and on_screen.size.length() > 60.0:
				draw_polyline(pts, Color("#5a3d1e", 0.13), 3.6)
			var width := border_width
			var line_color := border_color
			if atlas_style:
				width = 1.0 if not inset else 0.8
				line_color = Color("#5b4a35", 0.75) if not inset else Color("#7d6d52", 0.8)
				if outside:
					line_color.a = 0.35
			if id == selected_id:
				width = 2.4
				line_color = (Color("#7a4f1d") if inset else Color("#fffaf0")) if atlas_style else selected_color.darkened(0.5)
			draw_polyline(pts, line_color, width, true)

	if route.size() >= 2:
		var line := PackedVector2Array()
		for p in route:
			line.append(lonlat_to_local(p))
		if atlas_art:
			draw_polyline(line, Color("#3b2a1a"), 5.0, true)
			draw_polyline(line, Color("#f7d297"), 2.4, true)
		else:
			_draw_dashed(line, Color("#f6d391") if atlas_style else Color(0.2, 0.15, 0.1, 0.9))
	if atlas_style and not inset:
		_draw_kagit()
	var heritage_country_points: Dictionary = {}
	var occupied: Array[Rect2] = []
	var hovered_site := ""
	var nearest := 9.0
	# Numaralı duraklar önce, sıradaki hedef en üstte çizilsin.
	var ordered: Array = []
	for m in markers:
		if m.has("number") and str(m.get("state", "")) != "hedef":
			ordered.append(m)
	for m in markers:
		if m.has("number") and str(m.get("state", "")) == "hedef":
			ordered.append(m)
	for m in markers:
		if not m.has("number"):
			ordered.append(m)
	for m in ordered:
		var point := lonlat_to_local(m.get("lonlat", Vector2.ZERO))
		var marker_color: Color = m.get("color", selected_color)
		if m.has("number"):
			_draw_numbered(point, int(m["number"]), str(m.get("state", "acik")))
			continue
		if m.has("name"):
			var country_id := str(m.get("country", ""))
			if country_id != "":
				if not heritage_country_points.has(country_id):
					heritage_country_points[country_id] = []
				heritage_country_points[country_id].append(point)
				occupied.append(Rect2(point - Vector2(8, 8), Vector2(16, 16)))
			var radius := 3.0 if inset else (4.8 if zoom >= 2.0 else 3.9)
			draw_circle(point, radius + 2.1, Color("#263445"), true, -1.0, true)
			draw_circle(point, radius, marker_color, true, -1.0, true)
			if country_id != "" and not inset:
				draw_circle(point, 1.5, Color("#fff7d5"), true, -1.0, true)
			var distance := point.distance_to(_mouse_pos)
			if interactive and not _dragging and Rect2(Vector2.ZERO, size).has_point(_mouse_pos) and distance < nearest:
				nearest = distance
				hovered_site = str(m["name"])
		else:
			_draw_pin(point, marker_color, str(m.get("text", "")))

	var shown_countries: Array[String] = []
	if show_country_labels and continent_scope != "":
		shown_countries = _draw_country_labels(view_rect, heritage_country_points, occupied)
	if show_selected_pin and selected_id != "" and ContentDB.has_country(selected_id):
		_draw_pin(lonlat_to_local(ContentDB.get_country(selected_id)["label"]), selected_color, "")


	if hovered_site != "":
		_draw_tag(_mouse_pos + Vector2(14, 18), hovered_site, null, "site")
	elif interactive and show_hover_label and _hover_id != "" and not _dragging:
		if not shown_countries.has(_hover_id):
			var kind := "heritage" if heritage_country_points.has(_hover_id) else "default"
			_draw_tag(_mouse_pos + Vector2(14, 18), ContentDB.country_name(_hover_id), null, kind)

	if inset:
		draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("#9c6738"), false, 3.0)
	_redraw_traveler()


static func _ring_rect(points: PackedVector2Array) -> Rect2:
	if points.is_empty():
		return Rect2()
	var r := Rect2(points[0], Vector2.ZERO)
	for p in points:
		r = r.expand(p)
	return r


func _redraw_traveler() -> void:
	if is_instance_valid(_traveler_layer):
		_traveler_layer.queue_redraw()


func _draw_traveler() -> void:
	if traveler_lonlat == Vector2.INF:
		return
	var point := lonlat_to_local(traveler_lonlat)
	if inset:
		var direction := traveler_direction.normalized()
		var wing := direction.orthogonal() * 4.5
		_traveler_layer.draw_circle(point, 8.5, Color("#173746"), true, -1.0, true)
		_traveler_layer.draw_colored_polygon(PackedVector2Array([
			point + direction * 7.4, point - direction * 3.3 + wing,
			point - direction * 2.1, point - direction * 3.3 - wing
		]), Color("#f6ffff"))
	elif atlas_art:
		_traveler_layer.draw_circle(point, 6.0, Color("#f9dca6"), true, -1.0, true)
		_traveler_layer.draw_circle(point, 3.0, Color("#254456"), true, -1.0, true)
	else:
		_traveler_layer.draw_circle(point, 13.0, Color.WHITE)
		_traveler_layer.draw_circle(point, 10.0, Color("#225971"))
		if traveler_text != "":
			_draw_tag(point + Vector2(16, -10), traveler_text, _traveler_layer)


## Okyanus: üstten alta koyulaşan mavi + ince enlem/boylam ağı (atlas görünümü).
func _draw_ocean() -> void:
	var okyanus := JournalTheme._res("res://assets/ui/harita_okyanus.jpg") as Texture2D
	if okyanus:
		draw_texture_rect(okyanus, Rect2(Vector2.ZERO, size), false, Color.WHITE if not inset else Color(1.06, 1.04, 1.0))
		return
	var top := Color("#5f918d")
	var bottom := Color("#3f6f70")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([top, top, bottom, bottom]))


## Açık denizlere eski atlas süsleri: [resim, boylam-enlem, genişlik (derece)].
const SUSLER := [
	["harita_pusula", Vector2(-126, -34), 44.0], ["harita_gemi", Vector2(-34, 22), 21.0],
	["harita_gemi", Vector2(76, -34), 22.0], ["harita_gemi", Vector2(-146, 24), 18.0],
	["harita_gemi", Vector2(-17, 45.5), 8.0], ["harita_gemi", Vector2(155, 22), 13.0],
]


func _draw_susler() -> void:
	var s := _scale()
	for sus in SUSLER:
		var doku := JournalTheme._res("res://assets/ui/%s.png" % sus[0]) as Texture2D
		var en: float = sus[2] * s
		if doku == null or en < 34.0 or en > 420.0:
			continue
		var boy := Vector2(en, en * doku.get_height() / doku.get_width())
		draw_texture_rect(doku, Rect2(lonlat_to_local(sus[1]) - boy / 2.0, boy), false, Color(1, 1, 1, 0.8))


## Bütün haritanın üstüne kâğıt lekesi, kenarlarına hafif karartma ve (tıklanan haritalarda) ahşap çerçeve.
func _draw_kagit() -> void:
	var leke := JournalTheme._res("res://assets/ui/doku_parsomen.png") as Texture2D
	if leke:
		draw_texture_rect(leke, Rect2(Vector2.ZERO, size), true, Color(1, 1, 1, 0.9))
	if atlas_art:
		return
	for i in 10:
		draw_rect(Rect2(Vector2.ONE * (i * 3 + 1.5), size - Vector2.ONE * (i * 6 + 3)), Color(0.22, 0.13, 0.05, 0.16 - i * 0.015), false, 3.0)
	if interactive or cerceve:
		draw_rect(Rect2(Vector2.ONE * 3, size - Vector2.ONE * 6), Color("#6b4420"), false, 6.0)
		draw_rect(Rect2(Vector2.ONE * 7, size - Vector2.ONE * 14), Color("#e0ba78"), false, 1.5)


## Numaralı durak işareti (keşif haritası): hedef altın, çözülen yeşil, açık krem, kilitli gri.
func _draw_numbered(p: Vector2, number: int, state: String) -> void:
	var big := size.x >= 500.0
	var r := 13.0 if big else (8.5 if inset else 14.0)
	if state.begins_with("oyun") or state == "gar" or state == "otogar":
		r *= 0.8
	var fill: Color = {"hedef": Color("#f2b632"), "bitti": Color("#3f8a5a"), "acik": Color("#fff4dc"), "kilitli": Color("#a59c8c"), "giris": Color("#4fb3bf"), "oyun": Color("#d9722e"), "oyunbitti": Color("#3f8a5a"), "gar": Color("#2e6da4"), "otogar": Color("#2e6da4")}.get(state, Color("#fff4dc"))
	var ink: Color = Color("#2b1d10") if state in ["hedef", "acik"] else Color.WHITE
	# Küçük haritada oyun alanı ve istasyonlar yalnızca renkli noktadır; harfler büyük haritada görünür.
	if inset and not big:
		r = 7.5
		if state.begins_with("oyun") or state == "gar" or state == "otogar":
			draw_circle(p, 4.2, Color("#3b2a1a"), true, -1.0, true)
			draw_circle(p, 3.0, fill, true, -1.0, true)
			return
	if state == "hedef":
		draw_circle(p, r + 5.0, Color(1.0, 0.8, 0.25, 0.35), true, -1.0, true)
	draw_circle(p + Vector2(0, 1.5), r + 1.5, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_circle(p, r + 1.5, Color("#3b2a1a"), true, -1.0, true)
	draw_circle(p, r, fill, true, -1.0, true)
	var font := ATLAS_TITLE
	var fs := 16 if big else (11 if inset else 17)
	var text := "✓" if state == "bitti" and inset and not big else ("G" if state == "giris" else ("Ç" if state.begins_with("oyun") else ("T" if state == "gar" else ("O" if state == "otogar" else str(number)))))
	if text == "✓":
		draw_polyline(PackedVector2Array([p + Vector2(-r * 0.45, 0), p + Vector2(-r * 0.1, r * 0.4), p + Vector2(r * 0.5, -r * 0.4)]), Color.WHITE, 2.0, true)
		return
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, p + Vector2(-w / 2.0, font.get_ascent(fs) * 0.5 - 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


func _draw_graticule() -> void:
	var ink := Color(0.24, 0.15, 0.06, 0.16)
	var step := 30 if zoom < 2.2 else (10 if zoom < 7.0 else 2)
	for lon in range(-180, 181, step):
		var x := lonlat_to_local(Vector2(lon, 0)).x
		if x >= 0.0 and x <= size.x:
			draw_line(Vector2(x, 0), Vector2(x, size.y), ink, 1.0)
	for lat in range(-80, 81, step):
		var y := lonlat_to_local(Vector2(0, lat)).y
		if y >= 0.0 and y <= size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), ink, 1.0)


func _country_color(c: Dictionary) -> Color:
	var id: String = c["id"]
	if id == selected_id:
		if inset:
			return Color("#f3e3b3")
		return Color("#f4c44e") if atlas_style else selected_color
	if inset:
		return Color("#cfc4a6")
	if not ContentDB.is_country_enabled(id):
		return disabled_color
	var base := _palette[(int(c["color_group"]) - 1) % _palette.size()] if not _palette.is_empty() else Color.BEIGE
	if atlas_style:
		# Eski atlas tonları: canlı renkler parşömene doğru yumuşatılır, sınırlar daha net okunur.
		base = base.lerp(Color("#f4ead2"), 0.16)
	if id == _hover_id and interactive:
		return base.lerp(Color("#eafffb") if atlas_style else hover_color, 0.65)
	return base


func _draw_country_labels(view: Rect2, heritage_points: Dictionary, occupied: Array[Rect2]) -> Array[String]:
	var ids := heritage_points.keys()
	if selected_id != "":
		ids.erase(selected_id)
		ids.push_front(selected_id)
	var shown: Array[String] = []
	for id in ids:
		var country := ContentDB.get_country(id)
		if country.is_empty() or country["continent"] != continent_scope:
			continue
		var marker_points: Array = heritage_points.get(id, [])
		var visible_points := marker_points.filter(func(point): return view.grow(-8.0).has_point(point))
		var anchor := lonlat_to_local(country["label"])
		if not visible_points.is_empty():
			visible_points.sort_custom(func(a, b): return a.distance_squared_to(anchor) < b.distance_squared_to(anchor))
			anchor = visible_points[0]
		elif id != selected_id or not view.has_point(anchor):
			continue

		var label: String = country["name"]
		var width := ATLAS_TITLE.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, BADGE_FONT_SIZE).x + 26.0
		var extent := Vector2(width, ATLAS_TITLE.get_height(BADGE_FONT_SIZE) + 8.0)
		var offsets: Array[Vector2] = [
			Vector2(-width / 2, -extent.y - 13), Vector2(13, -extent.y / 2),
			Vector2(-width / 2, 13), Vector2(-width - 13, -extent.y / 2),
			Vector2(11, 16), Vector2(-width - 11, -extent.y - 16),
			Vector2(-width / 2, -extent.y - 35), Vector2(-width / 2, 34),
			Vector2(26, -extent.y - 17), Vector2(-width - 26, -extent.y - 17),
			Vector2(26, 26), Vector2(-width - 26, 26),
			Vector2(-width / 2, -extent.y - 62), Vector2(-width / 2, 57),
		]
		for offset in offsets:
			var badge_rect := Rect2(anchor + offset, extent)
			if not view.grow(-4.0).encloses(badge_rect) or occupied.any(func(old): return old.intersects(badge_rect.grow(3.0))):
				continue
			var edge := anchor.clamp(badge_rect.position, badge_rect.end)
			draw_line(anchor, edge, Color("#5b4a35"), 1.4, true)
			var style := "selected" if id == selected_id else "heritage"
			_draw_tag(badge_rect.position, label, null, style)
			occupied.append(badge_rect.grow(3.0))
			_country_badges[id] = badge_rect
			shown.append(id)
			break
		if shown.size() >= 9:
			break
	return shown


func _draw_pin(p: Vector2, color: Color, text_value: String) -> void:
	draw_line(p, p + Vector2(0, -18), Color(0.2, 0.2, 0.2), 2.0)
	draw_circle(p + Vector2(0, -22), 7.0, color)
	draw_circle(p + Vector2(0, -22), 7.0, Color(0.1, 0.1, 0.1), false, 1.5)
	if text_value != "":
		_draw_tag(p + Vector2(10, -34), text_value)


## Etiketin türü miras, aktif ülke ve alan adını görsel olarak ayırır.
func _draw_tag(pos: Vector2, text_value: String, canvas: CanvasItem = null, kind := "default") -> void:
	var target: CanvasItem = self if canvas == null else canvas
	var font: Font = ATLAS_TITLE if atlas_art else get_theme_default_font()
	var fs := BADGE_FONT_SIZE if atlas_art else 16
	var tsize := font.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var rect := Rect2(pos, tsize + Vector2(26, 8))
	rect.position.x = clampf(rect.position.x, 2.0, maxf(2.0, size.x - rect.size.x - 2.0))
	rect.position.y = clampf(rect.position.y, 2.0, maxf(2.0, size.y - rect.size.y - 2.0))
	var ink := Color("#ffffff")
	var accent := Color("#f7e2b8")
	match kind:
		"heritage":
			ink = Color("#30271d")
			accent = Color("#823c28")
		"selected":
			ink = Color("#ffffff")
			accent = Color("#b7ffed")
		"site":
			ink = Color("#ffffff")
			accent = Color("#ffe6b0")
	var badge: StyleBoxFlat = _tag_styles.get(kind)
	if badge == null:
		badge = StyleBoxFlat.new()
		match kind:
			"heritage":
				badge.bg_color = Color("#f6dc9a")
				badge.border_color = Color("#9c6738")
			"selected":
				badge.bg_color = Color("#00686d")
				badge.border_color = Color("#d1fff4")
			"site":
				badge.bg_color = Color("#8a3f26")
				badge.border_color = Color("#f7d297")
			_:
				badge.bg_color = Color("#1e4c4af2")
				badge.border_color = Color("#c79a5c")
		badge.set_border_width_all(1)
		badge.set_corner_radius_all(10)
		badge.shadow_color = Color("#2b1d1055")
		badge.shadow_size = 2
		badge.shadow_offset = Vector2(0, 2)
		_tag_styles[kind] = badge
	target.draw_style_box(badge, rect)
	var icon := rect.position + Vector2(8, rect.size.y * 0.5)
	if kind == "heritage" or kind == "site":
		target.draw_colored_polygon(PackedVector2Array([icon + Vector2(0, -4), icon + Vector2(4, 0), icon + Vector2(0, 4), icon + Vector2(-4, 0)]), accent)
	else:
		target.draw_circle(icon, 3.0, accent, true, -1.0, true)
	target.draw_string(font, rect.position + Vector2(14, 4 + font.get_ascent(fs)), text_value,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


func _draw_dashed(points: PackedVector2Array, color: Color) -> void:
	for i in points.size() - 1:
		draw_dashed_line(points[i], points[i + 1], color, 3.0, 10.0)


func _transform(points: PackedVector2Array, s: float, offset: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(points.size())
	for i in points.size():
		out[i] = points[i] * s + offset
	return out


# --- Fare ------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_pinch(event)
	elif event is InputEventMouseMotion:
		_mouse_pos = event.position
		if _dragging and _fingers.size() < 2:
			if event.position.distance_to(_drag_start) > (16.0 if Dokunmatik.aktif else 6.0):
				_drag_moved = true
			if _drag_moved:
				view_center -= event.relative / _scale()
				_clamp_view()
		_update_hover()
		queue_redraw()
	elif event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					zoom_by(1.2, event.position)
				accept_event()
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					zoom_by(1.0 / 1.2, event.position)
				accept_event()
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_dragging = true
					_drag_moved = false
					_drag_start = event.position
				else:
					var was_click := _dragging and not _drag_moved
					_dragging = false
					if was_click:
						_mouse_pos = event.position
						_update_hover()
						var id := _hover_id
						var nearest := 22.0 if Dokunmatik.aktif else 7.0   # parmak fareden kalındır
						for marker in markers:
							if not marker.has("country"):
								continue
							var distance := lonlat_to_local(marker["lonlat"]).distance_to(_mouse_pos)
							if distance < nearest:
								nearest = distance
								id = marker["country"]
						if id != "" and ContentDB.is_country_enabled(id):
							country_clicked.emit(id)
					queue_redraw()


## İki parmakla yakınlaştırma. (Tek parmak, fare gibi sürükler ve seçer.)
func _pinch(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		_fingers.erase(event.index)
		return
	var before := _fingers.duplicate()
	_fingers[event.index] = event.position
	if _fingers.size() != 2:
		return
	_drag_moved = true   # iki parmak kalkınca ülke seçilmesin
	if before.size() == 2:
		var a: Array = before.values()
		var b: Array = _fingers.values()
		var old_gap: float = a[0].distance_to(a[1])
		if old_gap > 10.0:
			zoom_by(b[0].distance_to(b[1]) / old_gap, (b[0] + b[1]) / 2.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_mouse_pos = Vector2.INF
		_dragging = false
		if _hover_id != "":
			_hover_id = ""
			country_hovered.emit("")
		queue_redraw()


func _update_hover() -> void:
	var id := country_at(local_to_lonlat(_mouse_pos))
	for badge_id in _country_badges:
		if (_country_badges[badge_id] as Rect2).has_point(_mouse_pos):
			id = badge_id
			break
	if id != _hover_id:
		_hover_id = id
		country_hovered.emit(id)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if id != "" else Control.CURSOR_ARROW


## Verilen boylam-enlemdeki ülkenin id'si (deniz ise boş metin).
func country_at(lonlat: Vector2) -> String:
	for i in range(ContentDB.countries.size() - 1, -1, -1):
		var c: Dictionary = ContentDB.countries[i]
		if continent_scope != "" and c["continent"] != continent_scope:
			continue
		var b: Rect2 = c["bounds"]
		if not b.grow(0.01).has_point(lonlat):
			continue
		for ring in c["polygons"]:
			if Geometry2D.is_point_in_polygon(lonlat, ring):
				return c["id"]
	return ""


# --- Yardımcılar -----------------------------------------------------------

func _world_bounds() -> Rect2:
	return Rect2(-180.0, -lat_top, 360.0, lat_top - lat_bottom)


func _base_scale() -> float:
	var wb := _world_bounds()
	if size.x <= 0.0 or size.y <= 0.0:
		return 1.0
	return minf(size.x / wb.size.x, size.y / wb.size.y)


func _scale() -> float:
	return _base_scale() * zoom


## Harita ekrandan tamamen kaçmasın.
func _clamp_view() -> void:
	var wb := _world_bounds()
	var half := size / 2.0 / _scale()
	var min_c := wb.position + half
	var max_c := wb.end - half
	view_center.x = clampf(view_center.x, minf(min_c.x, wb.get_center().x), maxf(max_c.x, wb.get_center().x))
	view_center.y = clampf(view_center.y, minf(min_c.y, wb.get_center().y), maxf(max_c.y, wb.get_center().y))


## Ülke çokgenlerinin üçgenleri ContentDB'de bir kez hesaplanır ve önbellekten gelir;
## her harita (giriş, oda, kıta, ülke, yolculuk...) aynı veriyi paylaşır.
func _build_meshes() -> void:
	_meshes = ContentDB.country_meshes()


## Kendine değen sınırları olan çokgenler için yedek yöntem: Delaunay üçgenlerinden
## ortası çokgenin içinde kalanları tutar.
static func fallback_triangulate(pts: PackedVector2Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var tri := Geometry2D.triangulate_delaunay(pts)
	for i in range(0, tri.size(), 3):
		var center := (pts[tri[i]] + pts[tri[i + 1]] + pts[tri[i + 2]]) / 3.0
		if Geometry2D.is_point_in_polygon(center, pts):
			out.append_array([tri[i], tri[i + 1], tri[i + 2]])
	return out
