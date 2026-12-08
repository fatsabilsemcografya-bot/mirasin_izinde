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
@export var ocean_color: Color = Color(0.55, 0.75, 0.88)
@export var border_color: Color = Color(0.25, 0.22, 0.2, 0.8)
@export var hover_color: Color = Color(1.0, 1.0, 0.75)
@export var selected_color: Color = Color(0.9, 0.25, 0.2)
@export var disabled_color: Color = Color(0.8, 0.8, 0.78)
## Ülke sınır çizgisinin kalınlığı (piksel). 0 = ince çizgi.
@export var border_width: float = 0.0
@export var max_zoom: float = 10.0
## Haritanın gösterdiği enlem aralığı (üst, alt). Antarktika görünmesin isterseniz alt sınırı -60 yapın.
@export var lat_top: float = 84.0
@export var lat_bottom: float = -90.0
## Üstüne gelinen ülkenin adı fare yanında yazılsın mı?
@export var show_hover_label: bool = true
## Seçili ülkenin üstüne iğne konsun mu? (Miras haritasında kendi iğnelerimiz var.)
@export var show_selected_pin: bool = true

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
var traveler_lonlat: Vector2 = Vector2.INF
var traveler_text: String = ""

var zoom: float = 1.0
var view_center: Vector2 = Vector2.ZERO   # dünya koordinatı (x = boylam, y = -enlem)

var _hover_id: String = ""
var _mouse_pos: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _drag_moved: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _palette: Array[Color] = []
## Her ülke için önceden hesaplanmış üçgenler: id → Array of {points, indices}.
var _meshes: Dictionary = {}


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	_palette = ContentDB.color_list("map_colors")
	view_center = _world_bounds().get_center()
	_build_meshes()
	resized.connect(queue_redraw)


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


# --- Çizim -----------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), ocean_color)
	var item := get_canvas_item()
	var s := _scale()
	var offset := size / 2.0 - view_center * s
	var view_rect := Rect2(Vector2.ZERO, size)

	for c in ContentDB.countries:
		var id: String = c["id"]
		var b: Rect2 = c["bounds"]
		var screen_b := Rect2(Vector2(b.position.x, -b.end.y) * s + offset, b.size * s)
		if not view_rect.intersects(screen_b):
			continue
		var color := _country_color(c)
		for mesh in _meshes.get(id, []):
			var pts := _transform(mesh["points"], s, offset)
			if mesh["indices"].is_empty():
				continue
			var colors := PackedColorArray()
			colors.resize(pts.size())
			colors.fill(color)
			RenderingServer.canvas_item_add_triangle_array(item, mesh["indices"], pts, colors)
		for mesh in _meshes.get(id, []):
			var outline := _transform(mesh["points"], s, offset)
			outline.append(outline[0])
			var width := border_width
			var line_color := border_color
			if id == selected_id:
				width = 2.5
				line_color = selected_color.darkened(0.5)
			draw_polyline(outline, line_color, width)

	if route.size() >= 2:
		var line := PackedVector2Array()
		for p in route:
			line.append(lonlat_to_local(p))
		_draw_dashed(line, Color(0.2, 0.15, 0.1, 0.9))

	for m in markers:
		_draw_pin(lonlat_to_local(m.get("lonlat", Vector2.ZERO)), m.get("color", selected_color), str(m.get("text", "")))

	if show_selected_pin and selected_id != "" and ContentDB.has_country(selected_id):
		_draw_pin(lonlat_to_local(ContentDB.get_country(selected_id)["label"]), selected_color, "")

	if traveler_lonlat != Vector2.INF:
		var p := lonlat_to_local(traveler_lonlat)
		draw_circle(p, 13.0, Color(1, 1, 1))
		draw_circle(p, 10.0, Color(0.15, 0.3, 0.6))
		if traveler_text != "":
			_draw_tag(p + Vector2(16, -10), traveler_text)

	if interactive and show_hover_label and _hover_id != "" and not _dragging:
		_draw_tag(_mouse_pos + Vector2(14, 18), ContentDB.country_name(_hover_id))


func _country_color(c: Dictionary) -> Color:
	var id: String = c["id"]
	if id == selected_id:
		return selected_color
	if not ContentDB.is_country_enabled(id):
		return disabled_color
	var base := _palette[(int(c["color_group"]) - 1) % _palette.size()] if not _palette.is_empty() else Color.BEIGE
	if id == _hover_id and interactive:
		return base.lerp(hover_color, 0.6)
	return base


func _draw_pin(p: Vector2, color: Color, text_value: String) -> void:
	draw_line(p, p + Vector2(0, -18), Color(0.2, 0.2, 0.2), 2.0)
	draw_circle(p + Vector2(0, -22), 7.0, color)
	draw_circle(p + Vector2(0, -22), 7.0, Color(0.1, 0.1, 0.1), false, 1.5)
	if text_value != "":
		_draw_tag(p + Vector2(10, -34), text_value)


## Siyah çerçeveli, krem zeminli küçük yazı etiketi.
func _draw_tag(pos: Vector2, text_value: String) -> void:
	var font := get_theme_default_font()
	var fs := 16
	var tsize := font.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var rect := Rect2(pos, tsize + Vector2(12, 6))
	if rect.end.x > size.x:
		rect.position.x = size.x - rect.size.x - 2
	if rect.end.y > size.y:
		rect.position.y = size.y - rect.size.y - 2
	draw_rect(rect, Color(1, 0.98, 0.9, 0.95))
	draw_rect(rect, Color(0.2, 0.15, 0.1), false, 1.0)
	draw_string(font, rect.position + Vector2(6, 3 + font.get_ascent(fs)), text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.15, 0.1, 0.05))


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
	if event is InputEventMouseMotion:
		_mouse_pos = event.position
		if _dragging:
			if event.position.distance_to(_drag_start) > 6.0:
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
						if _hover_id != "" and ContentDB.is_country_enabled(_hover_id):
							country_clicked.emit(_hover_id)
					queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover_id != "":
		_hover_id = ""
		_dragging = false
		country_hovered.emit("")
		queue_redraw()


func _update_hover() -> void:
	var id := country_at(local_to_lonlat(_mouse_pos))
	if id != _hover_id:
		_hover_id = id
		country_hovered.emit(id)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if id != "" else Control.CURSOR_ARROW


## Verilen boylam-enlemdeki ülkenin id'si (deniz ise boş metin).
func country_at(lonlat: Vector2) -> String:
	for i in range(ContentDB.countries.size() - 1, -1, -1):
		var c: Dictionary = ContentDB.countries[i]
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


## Ülke çokgenlerini bir kez üçgenlere böler (her çizimde tekrar hesaplanmasın).
func _build_meshes() -> void:
	_meshes.clear()
	for c in ContentDB.countries:
		var list: Array = []
		for ring in c["polygons"]:
			var pts := PackedVector2Array()
			pts.resize(ring.size())
			for i in ring.size():
				pts[i] = Vector2(ring[i].x, -ring[i].y)
			var indices := Geometry2D.triangulate_polygon(pts)
			if indices.is_empty():
				indices = _fallback_triangulate(pts)
			list.append({"points": pts, "indices": indices})
		_meshes[c["id"]] = list


## Kendine değen sınırları olan çokgenler için yedek yöntem: Delaunay üçgenlerinden
## ortası çokgenin içinde kalanları tutar.
func _fallback_triangulate(pts: PackedVector2Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var tri := Geometry2D.triangulate_delaunay(pts)
	for i in range(0, tri.size(), 3):
		var center := (pts[tri[i]] + pts[tri[i + 1]] + pts[tri[i + 2]]) / 3.0
		if Geometry2D.is_point_in_polygon(center, pts):
			out.append_array([tri[i], tri[i + 1], tri[i + 2]])
	return out
