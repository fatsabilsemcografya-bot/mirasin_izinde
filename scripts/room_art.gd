# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# RoomArt: odanın yer tutucu çizimi (duvar, duvar kâğıdı çizgileri, süpürgelik, parke, halı).
# Kendi oda resminizi kullanmak için: bu düğüme tıklayın → Inspector → Background Texture'a resmi sürükleyin.
# Resim verilince çizgiler çizilmez, sadece resim gösterilir.
@tool
extends Control

@export var background_texture: Texture2D:
	set(value):
		background_texture = value
		queue_redraw()
@export var wall_color: Color = Color(0.96, 0.89, 0.78):
	set(value):
		wall_color = value
		queue_redraw()
@export var stripe_color: Color = Color(0.93, 0.84, 0.72):
	set(value):
		stripe_color = value
		queue_redraw()
@export var floor_color: Color = Color(0.7, 0.52, 0.36):
	set(value):
		floor_color = value
		queue_redraw()
@export var rug_color: Color = Color(0.62, 0.25, 0.22):
	set(value):
		rug_color = value
		queue_redraw()
## Zeminin başladığı yükseklik (0 = üst, 1 = alt).
@export_range(0.3, 0.95) var floor_line: float = 0.74:
	set(value):
		floor_line = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if background_texture:
		draw_texture_rect(background_texture, Rect2(Vector2.ZERO, size), false)
		return
	var fy := h * floor_line
	draw_rect(Rect2(0, 0, w, fy), wall_color)
	var x := 0.0
	while x < w:
		draw_rect(Rect2(x, 0, 18, fy), stripe_color)
		x += 64.0
	# Süpürgelik
	draw_rect(Rect2(0, fy - 16, w, 16), floor_color.darkened(0.35))
	# Parke
	draw_rect(Rect2(0, fy, w, h - fy), floor_color)
	var row := 0
	var y := fy
	while y < h:
		draw_line(Vector2(0, y), Vector2(w, y), floor_color.darkened(0.2), 2.0)
		var px := -60.0 if row % 2 == 0 else -120.0
		while px < w:
			draw_line(Vector2(px, y), Vector2(px, y + 34), floor_color.darkened(0.2), 2.0)
			px += 180.0
		y += 34.0
		row += 1
	# Halı
	var rug_center := Vector2(w * 0.52, fy + (h - fy) * 0.55)
	var points := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		points.append(rug_center + Vector2(cos(a) * w * 0.2, sin(a) * (h - fy) * 0.38))
	draw_colored_polygon(points, rug_color)
	var inner := PackedVector2Array()
	for p in points:
		inner.append(rug_center + (p - rug_center) * 0.85)
	inner.append(inner[0])
	draw_polyline(inner, rug_color.lightened(0.35), 3.0)
