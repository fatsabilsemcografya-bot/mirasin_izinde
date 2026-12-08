# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# CalendarIcon: odadaki duvar takviminin çizimi. Seçilen ayı ve günü gösterir.
# Kendi takvim resminizi kullanmak için Inspector → Page Texture.
extends Control

@export var page_texture: Texture2D
@export var header_color: Color = Color(0.78, 0.24, 0.2)
@export var page_color: Color = Color(0.99, 0.98, 0.95)
@export var text_color: Color = Color(0.25, 0.18, 0.12)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var font := get_theme_default_font()
	# Asma çivisi ve ip
	draw_line(Vector2(w * 0.5, 0), Vector2(w * 0.25, 18), Color(0.3, 0.25, 0.2), 2.0)
	draw_line(Vector2(w * 0.5, 0), Vector2(w * 0.75, 18), Color(0.3, 0.25, 0.2), 2.0)
	draw_circle(Vector2(w * 0.5, 2), 4.0, Color(0.4, 0.4, 0.42))
	var page := Rect2(0, 18, w, h - 18)
	draw_rect(Rect2(page.position + Vector2(4, 4), page.size), Color(0, 0, 0, 0.18))
	if page_texture:
		draw_texture_rect(page_texture, page, false)
	else:
		draw_rect(page, page_color)
	var header := Rect2(page.position, Vector2(w, page.size.y * 0.28))
	draw_rect(header, header_color)
	for rx in [0.25, 0.5, 0.75]:
		draw_circle(Vector2(w * rx, page.position.y + 4), 5.0, Color(0.35, 0.35, 0.38))

	var month := GameState.month_name()
	var title := month if month != "" else "TAKVİM"
	var fs := 20
	draw_string(font, Vector2(0, header.position.y + header.size.y * 0.5 + font.get_ascent(fs) * 0.4),
			title, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color.WHITE)

	var big := str(GameState.day) if GameState.day > 0 else "?"
	var bfs := int(page.size.y * 0.38)
	var body_top := header.end.y
	draw_string(font, Vector2(0, body_top + (page.end.y - body_top) * 0.5 + font.get_ascent(bfs) * 0.4),
			big, HORIZONTAL_ALIGNMENT_CENTER, w, bfs, text_color)
	if GameState.year > 0:
		draw_string(font, Vector2(0, page.end.y - 8), str(GameState.year), HORIZONTAL_ALIGNMENT_CENTER, w, 14, text_color.lightened(0.3))
