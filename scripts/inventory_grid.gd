# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# InventoryGrid: kare kare bölünmüş envanter (dolap veya bavul).
# Her eşya ızgarada size kadar kare kaplar (data/items.json → size). Eşyalar üst üste binemez.
# Bu düğüm sadece ızgarayı tutar ve çizer; eşyayı alıp bırakma işini sahne yapar (wardrobe.gd).
class_name InventoryGrid
extends Control

## Bir kareye tıklanınca veya fare bir karenin üstüne gelince yayınlanır.
## cell: ızgaradaki kare (sütun, satır). button: MOUSE_BUTTON_LEFT veya MOUSE_BUTTON_RIGHT.
signal cell_clicked(grid: InventoryGrid, cell: Vector2i, button: int)
signal cell_hovered(grid: InventoryGrid, cell: Vector2i)

@export var columns: int = 8:
	set(value):
		columns = maxi(1, value)
		_update_min_size()
@export var rows: int = 5:
	set(value):
		rows = maxi(1, value)
		_update_min_size()
@export var cell_size: int = 52:
	set(value):
		cell_size = maxi(16, value)
		_update_min_size()
@export var background_color: Color = Color(0.32, 0.22, 0.14)
@export var cell_color: Color = Color(0.45, 0.32, 0.21)
@export var line_color: Color = Color(0.25, 0.17, 0.1)
## Izgaranın zeminine serilen saydam doku (ör. doku_ahsap.png, doku_kumas.png).
@export var doku: Texture2D
@export var text_color: Color = Color(0.1, 0.08, 0.06)

## Izgaradaki eşyalar: her biri {"id": String, "cell": Vector2i, "rotated": bool}.
var placements: Array = []

## Taşınan eşyanın nereye düşeceğini gösteren gölge: boyut, konum ve sığıyor mu.
var _preview_size: Vector2i = Vector2i.ZERO
var _preview_cell: Vector2i = Vector2i(-1, -1)
var _preview_ok: bool = false
var _hover_cell: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	_update_min_size()
	mouse_exited.connect(func():
		_hover_cell = Vector2i(-1, -1)
		queue_redraw())


func _update_min_size() -> void:
	custom_minimum_size = Vector2(columns * cell_size, rows * cell_size)
	queue_redraw()


# --- Yerleştirme -----------------------------------------------------------

func size_of(p: Dictionary) -> Vector2i:
	return ContentDB.item_size(p["id"], p["rotated"])


func is_inside(cell: Vector2i, item_size: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x + item_size.x <= columns and cell.y + item_size.y <= rows


## Bu boyuttaki eşya bu kareye sığar mı? (ignore: çakışma kontrolünde yok sayılacak eşya)
func can_place(item_size: Vector2i, cell: Vector2i, ignore: Dictionary = {}) -> bool:
	if not is_inside(cell, item_size):
		return false
	var rect := Rect2i(cell, item_size)
	for p in placements:
		if p == ignore:
			continue
		if rect.intersects(Rect2i(p["cell"], size_of(p))):
			return false
	return true


func place(id: String, cell: Vector2i, rotated: bool) -> bool:
	if not can_place(ContentDB.item_size(id, rotated), cell):
		return false
	placements.append({"id": id, "cell": cell, "rotated": rotated})
	queue_redraw()
	return true


func remove(p: Dictionary) -> void:
	placements.erase(p)
	queue_redraw()


func clear() -> void:
	placements.clear()
	queue_redraw()


## Bu karede duran eşya (yoksa boş sözlük).
func placement_at(cell: Vector2i) -> Dictionary:
	for p in placements:
		if Rect2i(p["cell"], size_of(p)).has_point(cell):
			return p
	return {}


## Eşyanın sığacağı ilk boş kare; yoksa (-1, -1).
func find_free(item_size: Vector2i) -> Vector2i:
	for y in rows:
		for x in columns:
			if can_place(item_size, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Eşyayı ilk boş yere koyar; düz sığmazsa döndürüp dener.
func auto_place(id: String) -> bool:
	for rotated in [false, true]:
		var cell := find_free(ContentDB.item_size(id, rotated))
		if cell.x >= 0:
			return place(id, cell, rotated)
	return false


func item_ids() -> Array:
	return placements.map(func(p): return p["id"])


## Kaydetmek için: [{"id", "x", "y", "r"}, ...]
func to_layout() -> Array:
	return placements.map(func(p): return {"id": p["id"], "x": p["cell"].x, "y": p["cell"].y, "r": p["rotated"]})


## Kayıttan geri yükler. Sığmayan veya artık olmayan eşyaların id'lerini döndürür.
func load_layout(layout: Array) -> Array:
	clear()
	var failed: Array = []
	for entry in layout:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var id := str(entry.get("id", ""))
		if not ContentDB.has_item(id):
			continue
		var cell := Vector2i(int(entry.get("x", -1)), int(entry.get("y", -1)))
		if not place(id, cell, bool(entry.get("r", false))):
			failed.append(id)
	return failed


# --- Gölge (önizleme) ------------------------------------------------------

func set_preview(item_size: Vector2i, cell: Vector2i, ok: bool) -> void:
	_preview_size = item_size
	_preview_cell = cell
	_preview_ok = ok
	queue_redraw()


func clear_preview() -> void:
	if _preview_size != Vector2i.ZERO:
		_preview_size = Vector2i.ZERO
		queue_redraw()


# --- Fare ------------------------------------------------------------------

## Ekrandaki (global) konuma karşılık gelen kare. Izgaranın dışında da değer döner.
func cell_at_global(global_pos: Vector2) -> Vector2i:
	var local := get_global_transform().affine_inverse() * global_pos
	return Vector2i(floori(local.x / cell_size), floori(local.y / cell_size))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var cell := Vector2i(floori(event.position.x / cell_size), floori(event.position.y / cell_size))
		if cell != _hover_cell:
			_hover_cell = cell
			queue_redraw()
		cell_hovered.emit(self, cell)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			var cell := Vector2i(floori(event.position.x / cell_size), floori(event.position.y / cell_size))
			cell_clicked.emit(self, cell, event.button_index)
			accept_event()


# --- Çizim -----------------------------------------------------------------

func _draw() -> void:
	var cs := float(cell_size)
	draw_rect(Rect2(Vector2.ZERO, Vector2(columns, rows) * cs), background_color)
	for y in rows:
		for x in columns:
			var goz := Rect2(Vector2(x, y) * cs + Vector2(2, 2), Vector2(cs - 4, cs - 4))
			draw_rect(goz, cell_color)
			# Gözün içi hafif çukur görünsün: üst ve sol kenar gölgeli.
			draw_rect(Rect2(goz.position, Vector2(goz.size.x, 3)), Color(0, 0, 0, 0.16))
			draw_rect(Rect2(goz.position, Vector2(3, goz.size.y)), Color(0, 0, 0, 0.12))
	if doku:
		draw_texture_rect(doku, Rect2(Vector2.ZERO, Vector2(columns, rows) * cs), true, Color(1, 1, 1, 0.6))

	var hovered := placement_at(_hover_cell) if _preview_size == Vector2i.ZERO else {}
	for p in placements:
		draw_item(self, p["id"], Vector2(p["cell"]) * cs, size_of(p), cs, p == hovered)

	if _preview_size != Vector2i.ZERO:
		var color := Color(0.3, 0.9, 0.3, 0.45) if _preview_ok else Color(0.95, 0.25, 0.2, 0.45)
		var r := Rect2(Vector2(_preview_cell) * cs, Vector2(_preview_size) * cs).intersection(Rect2(Vector2.ZERO, Vector2(columns, rows) * cs))
		if r.has_area():
			draw_rect(r, color)


## Bir eşyayı kutu olarak çizer (resmi varsa resmini). Taşınan eşyayı çizmek için de kullanılır.
static func draw_item(canvas: CanvasItem, id: String, pos: Vector2, item_size: Vector2i, cs: float, highlight: bool = false) -> void:
	var rect := Rect2(pos + Vector2(3, 3), Vector2(item_size) * cs - Vector2(6, 6))
	var color := ContentDB.item_color(id)
	if highlight:
		color = color.lightened(0.25)
	var icon := ContentDB.item_icon(id)
	if icon:
		# Fotoğraflı eşya: açık zemin, kenarı eşyanın rengi.
		var tile := StyleBoxFlat.new()
		tile.bg_color = Color("#fcf0da") if not highlight else Color("#ffe6a4")
		tile.border_color = color.darkened(0.2)
		tile.set_border_width_all(2)
		tile.set_corner_radius_all(7)
		canvas.draw_style_box(tile, rect)
		# Resim kutuya oranı bozulmadan sığdırılır; kutu yatay, resim dikse (ya da tersi) 90° döndürülür.
		var area := rect.grow(-5)
		var tex_size := Vector2(icon.get_width(), icon.get_height())
		var k := minf(area.size.x / tex_size.x, area.size.y / tex_size.y)
		var k_rot := minf(area.size.x / tex_size.y, area.size.y / tex_size.x)
		if k_rot > k * 1.25:
			var draw_size := tex_size * k_rot
			canvas.draw_set_transform(area.get_center(), PI / 2.0, Vector2.ONE)
			canvas.draw_texture_rect(icon, Rect2(-draw_size / 2.0, draw_size), false)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var draw_size := tex_size * k
			canvas.draw_texture_rect(icon, Rect2(area.get_center() - draw_size / 2.0, draw_size), false)
		return
	canvas.draw_rect(rect, color)
	canvas.draw_rect(rect, color.darkened(0.55), false, 2.0)
	var font := JournalTheme.EMPHASIS
	var fs := 14 if item_size.x > 1 else 10
	var text_value := str(ContentDB.get_item(id).get("name", id))
	var text_col := Color(0.08, 0.06, 0.05) if color.get_luminance() > 0.45 else Color(1, 0.98, 0.94)
	canvas.draw_multiline_string(font, rect.position + Vector2(4, 4 + font.get_ascent(fs)), text_value,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, fs, -1, text_col)
