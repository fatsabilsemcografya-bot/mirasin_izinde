# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# PersonArt: haritada yürüyen gezgini, rehberi ve diyalog kutusundaki yüzleri çizen yer tutucu.
# Renkler Gezgin Pasaportu'nda seçilenlerden gelir (GameState.player). Ekip kendi karakter
# çizimini yaptığında bu düğümün yerine bir Sprite2D / AnimatedSprite2D koyabilir.
class_name PersonArt
extends Control

## Pasaport ekranındaki renk listeleriyle aynı sırada (character.gd).
const SKIN := [Color(0.98, 0.87, 0.75), Color(0.95, 0.8, 0.65), Color(0.85, 0.65, 0.48), Color(0.65, 0.45, 0.3), Color(0.45, 0.3, 0.2)]
const HAIR := [Color(0.1, 0.07, 0.05), Color(0.25, 0.15, 0.08), Color(0.55, 0.35, 0.15), Color(0.85, 0.7, 0.4), Color(0.7, 0.3, 0.15)]
const OUTFIT := [Color(0.2, 0.5, 0.7), Color(0.75, 0.25, 0.2), Color(0.3, 0.6, 0.35), Color(0.95, 0.7, 0.2), Color(0.5, 0.35, 0.65)]

@export var skin: Color = SKIN[1]
@export var hair: Color = HAIR[1]
@export var outfit: Color = OUTFIT[0]
## Şapka rengi (rehber için); saydam ise şapka çizilmez.
@export var hat: Color = Color(0, 0, 0, 0)
## true: sadece baş ve omuzlar (diyalog kutusu için büyük yüz).
@export var portrait: bool = false
## Başlık biçimi: "sapka" (silindir), "sarik" (sarık), "bere", "tac" (taç), "kask" (miğfer), "" (yok). Renk: hat.
@export var hat_style: String = "sapka"
## Sakal rengi (saydam = sakal yok).
@export var beard: Color = Color(0, 0, 0, 0)
## Uzun giysi (kaftan, toga, cüppe): gövde dizlere kadar iner.
@export var robe: bool = false
## Sırt çantası (gezgin için).
@export var backpack: bool = true
## Yürürken hafif zıplama.
var walking: bool = false:
	set(v):
		walking = v
		set_process(v)
		if not v:
			_t = 0.0
			queue_redraw()
## -1 sola, 1 sağa bakıyor.
var facing: int = 1:
	set(v):
		if v != facing:
			facing = v
			queue_redraw()

var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Pasaportta seçilen renkleri uygular.
func use_player_colors() -> void:
	var p := GameState.player
	skin = SKIN[int(p.get("skin", 1)) % SKIN.size()]
	hair = HAIR[int(p.get("hair", 1)) % HAIR.size()]
	outfit = OUTFIT[int(p.get("outfit", 0)) % OUTFIT.size()]
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var bob := absf(sin(_t * 12.0)) * h * 0.05 if walking else 0.0
	if portrait:
		# Çerçeve, omuzlar ve baş (büst)
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color(0.85, 0.93, 0.9)
		frame.set_corner_radius_all(int(minf(w, h) * 0.18))
		frame.border_color = outfit.darkened(0.3)
		frame.set_border_width_all(3)
		draw_style_box(frame, Rect2(Vector2.ZERO, size))
		draw_circle(Vector2(w * 0.5, h * 1.02), w * 0.36, outfit)
		draw_rect(Rect2(w * 0.43, h * 0.55, w * 0.14, h * 0.15), skin)
		_draw_head(Vector2(w * 0.5, h * 0.44), minf(w, h) * 0.24)
		return
	# Gölge
	draw_set_transform(Vector2(w * 0.5, h * 0.95), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, w * 0.4, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Bacaklar
	var step := sin(_t * 12.0) * w * 0.12 if walking else 0.0
	draw_line(Vector2(w * 0.42, h * 0.72 - bob), Vector2(w * 0.42 + step, h * 0.93), Color(0.2, 0.18, 0.2), w * 0.12)
	draw_line(Vector2(w * 0.58, h * 0.72 - bob), Vector2(w * 0.58 - step, h * 0.93), Color(0.2, 0.18, 0.2), w * 0.12)
	# Gövde
	var body := Rect2(w * 0.25, h * 0.42 - bob, w * 0.5, h * (0.46 if robe else 0.33))
	draw_rect(body, outfit)
	draw_rect(body, outfit.darkened(0.45), false, 1.5)
	# Sırt çantası (gezgin)
	if backpack:
		draw_rect(Rect2(w * (0.5 - 0.32 * facing) - w * 0.08, h * 0.45 - bob, w * 0.16, h * 0.22), outfit.darkened(0.35))
	_draw_head(Vector2(w * 0.5, h * 0.27 - bob), w * 0.24)


func _draw_head(c: Vector2, r: float) -> void:
	draw_circle(c, r, skin)
	draw_circle(c, r, skin.darkened(0.4), false, 1.5)
	# Saç
	draw_arc(c, r * 0.92, PI * 1.05, PI * 1.95, 16, hair, r * 0.45)
	# Gözler (baktığı yöne kayık)
	var eye := Color(0.12, 0.08, 0.06)
	var dx := r * 0.15 * facing
	draw_circle(c + Vector2(-r * 0.35 + dx, r * 0.05), r * 0.1, eye)
	draw_circle(c + Vector2(r * 0.35 + dx, r * 0.05), r * 0.1, eye)
	draw_arc(c + Vector2(dx, r * 0.35), r * 0.25, 0.3, PI - 0.3, 8, eye, maxf(1.0, r * 0.08))
	if beard.a > 0.0:
		draw_arc(c + Vector2(0, r * 0.1), r * 0.9, 0.15, PI - 0.15, 16, beard, r * 0.45)
		draw_arc(c + Vector2(dx, r * 0.35), r * 0.25, 0.3, PI - 0.3, 8, eye, maxf(1.0, r * 0.08))
	if hat.a <= 0.0:
		return
	match hat_style:
		"sarik":
			_draw_ellipse(c + Vector2(0, -r * 0.85), Vector2(r * 1.15, r * 0.75), hat)
			_draw_ellipse(c + Vector2(0, -r * 0.85), Vector2(r * 1.15, r * 0.75), hat.darkened(0.25), false)
			draw_line(c + Vector2(-r, -r * 0.7), c + Vector2(r, -r * 1.05), hat.darkened(0.2), maxf(1.0, r * 0.12))
		"bere":
			_draw_ellipse(c + Vector2(r * 0.2, -r * 0.8), Vector2(r * 1.1, r * 0.4), hat)
		"tac":
			var base := c.y - r * 0.8
			var pts := PackedVector2Array([Vector2(c.x - r, base), Vector2(c.x - r, base - r * 0.6), Vector2(c.x - r * 0.5, base - r * 0.25),
				Vector2(c.x, base - r * 0.75), Vector2(c.x + r * 0.5, base - r * 0.25), Vector2(c.x + r, base - r * 0.6), Vector2(c.x + r, base)])
			draw_colored_polygon(pts, hat)
		"kask":
			draw_circle(c + Vector2(0, -r * 0.2), r * 1.02, hat)
			draw_rect(Rect2(c.x - r * 0.75, c.y - r * 0.35, r * 1.5, r * 0.65), skin)
			draw_line(c + Vector2(0, -r * 1.25), c + Vector2(0, -r * 1.8), hat.darkened(0.3), r * 0.35)
		_:
			draw_rect(Rect2(c.x - r * 1.2, c.y - r * 0.85, r * 2.4, r * 0.25), hat)
			draw_rect(Rect2(c.x - r * 0.7, c.y - r * 1.45, r * 1.4, r * 0.65), hat)


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color, filled := true) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	if filled:
		draw_colored_polygon(pts, color)
	else:
		pts.append(pts[0])
		draw_polyline(pts, color, 1.5)


## Kişinin görünüşünü sözlükten uygular (data/kisiler.csv: ten, sac, kiyafet, sapka, sapka_bicimi, sakal, uzun_giysi).
func apply_look(look: Dictionary) -> void:
	for key in ["skin", "hair", "outfit", "hat", "beard"]:
		if look.has(key):
			set(key, look[key])
	hat_style = str(look.get("hat_style", hat_style))
	robe = bool(look.get("robe", robe))
	queue_redraw()
