# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# PirincLevha: odadaki eşyaların üstündeki numaralı pirinç isim levhası.
# Adım tamamlanınca numaranın yerine onay işareti gelir; sıradaki adımın levhası parlar.
class_name PirincLevha
extends Control

@export var yazi := "Harita"
@export var numara := 1
@export var yazi_boyu := 21

const KENAR := Color("#6b4420")
const YAPILDI := Color("#205947")

var bitti := false:
	set(v):
		bitti = v
		queue_redraw()
var sirada := false:
	set(v):
		sirada = v
		set_process(v)
		queue_redraw()
var _zaman := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(sirada)


func _process(delta: float) -> void:
	_zaman += delta
	queue_redraw()


func _draw() -> void:
	var kutu := Rect2(Vector2.ZERO, size)
	var parla := 0.5 + 0.5 * sin(_zaman * 3.2) if sirada else 0.0
	var levha := StyleBoxFlat.new()
	levha.set_corner_radius_all(7)
	levha.set_border_width_all(2)
	levha.border_color = KENAR
	levha.bg_color = Color("#dcb46c").lerp(Color("#ffe6a8"), parla) if sirada else Color("#cfa765")
	levha.shadow_color = Color(1.0, 0.85, 0.5, 0.35 + 0.4 * parla) if sirada else Color(0, 0, 0, 0.4)
	levha.shadow_size = 9 if sirada else 4
	levha.shadow_offset = Vector2.ZERO if sirada else Vector2(0, 2)
	draw_style_box(levha, kutu)
	draw_line(Vector2(8, 4), Vector2(size.x - 8, 4), Color(1, 0.96, 0.82, 0.7), 1.5, true)
	var merkez := Vector2(size.y * 0.5 + 3, size.y * 0.5)
	adim_isareti(self, merkez, size.y * 0.34, numara, bitti)
	var f := JournalTheme.EMPHASIS
	var x := merkez.x + size.y * 0.34 + 6
	draw_string(f, Vector2(x, size.y * 0.5 + yazi_boyu * 0.32), yazi, HORIZONTAL_ALIGNMENT_CENTER, size.x - x - 8, yazi_boyu, JournalTheme.INK)


## Numaralı yuvarlak; adım bittiyse yeşil zeminde onay işareti. Plan panelinde de kullanılır.
static func adim_isareti(c: CanvasItem, merkez: Vector2, r: float, no: int, tamam: bool) -> void:
	c.draw_circle(merkez, r, YAPILDI if tamam else KENAR, true, -1.0, true)
	if tamam:
		c.draw_polyline(PackedVector2Array([merkez + Vector2(-0.5, 0.02) * r, merkez + Vector2(-0.12, 0.42) * r, merkez + Vector2(0.55, -0.4) * r]), JournalTheme.BRASS, maxf(2.0, r * 0.24), true)
	else:
		var boy := int(r * 1.5)
		c.draw_string(JournalTheme.EMPHASIS, merkez + Vector2(-r, boy * 0.33), str(no), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, boy, JournalTheme.BRASS)
