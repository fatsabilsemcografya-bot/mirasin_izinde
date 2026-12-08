# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# TiltedGround: düz haritayı (SubViewport içinde çizilen WorldMap) masaya yatırılmış gibi,
# perspektifle (2.5D) gösterir. Uzak kenar (kuzey) daha dar ve küçük, yakın kenar (güney) büyük görünür.
# Oyun mantığı düz harita koordinatlarında çalışır; ekrana çizerken project(), tıklamada unproject() kullanılır.
class_name TiltedGround
extends Control

## Haritanın çizildiği SubViewport (düz harita).
@export var source: SubViewport
## Uzak kenarın genişliği / yakın kenarın genişliği (1 = eğim yok, 0.6 = belirgin perspektif).
@export_range(0.3, 1.0) var far_ratio: float = 0.62
## Yakın kenarın ekran genişliğine oranı.
@export_range(0.5, 1.0) var near_width: float = 0.98
## Üstte gökyüzüne ayrılan pay (ekran yüksekliğinin oranı).
@export_range(0.0, 0.4) var sky: float = 0.1
## Harita tablasının kalınlığı (piksel).
@export var thickness: float = 16.0
@export var sky_top: Color = Color(0.55, 0.75, 0.95)
@export var sky_bottom: Color = Color(0.93, 0.95, 0.97)
@export var slab_color: Color = Color(0.45, 0.32, 0.2)

const GRID := 24

var _c: float = 0.6     # derinlik katsayısı
var _k: float = 1.0
var _yh: float = 0.0
var _top: float = 0.0
var _bottom: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(func(): _recalc(); queue_redraw())
	_recalc()


func _recalc() -> void:
	_c = 1.0 / far_ratio - 1.0
	_top = size.y * sky
	_bottom = size.y - thickness - 2.0
	_k = (_bottom - _top) * (1.0 + _c) / _c
	_yh = _bottom - _k


func flat_size() -> Vector2:
	return Vector2(source.size) if source else size


func _z(t: float) -> float:
	return 1.0 + _c * (1.0 - t)


## Düz harita noktası → ekran noktası.
func project(p: Vector2) -> Vector2:
	var fs := flat_size()
	var t := clampf(p.y / fs.y, -0.5, 1.5)
	var z := _z(t)
	var sx := size.x * near_width / fs.x
	return Vector2(size.x / 2.0 + (p.x - fs.x / 2.0) * sx / z, _yh + _k / z)


## Ekran noktası → düz harita noktası.
func unproject(s: Vector2) -> Vector2:
	var fs := flat_size()
	var z := _k / maxf(s.y - _yh, 0.001)
	var t := 1.0 - (z - 1.0) / _c
	var sx := size.x * near_width / fs.x
	return Vector2(fs.x / 2.0 + (s.x - size.x / 2.0) * z / sx, t * fs.y)


## Bu noktada duran bir şeyin ölçeği (yakında 1, uzakta küçük).
func depth_scale(p: Vector2) -> float:
	return 1.0 / _z(clampf(p.y / flat_size().y, -0.5, 1.5))


func _draw() -> void:
	# Gökyüzü
	var sky_rect := Rect2(0, 0, size.x, size.y)
	draw_polygon(PackedVector2Array([sky_rect.position, Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(0, size.y)]),
		PackedColorArray([sky_top, sky_top, sky_bottom, sky_bottom]))
	if source == null:
		return
	var fs := flat_size()
	# Tablanın kalınlığı (ön yüz ve yan yüzler)
	var bl := project(Vector2(0, fs.y))
	var br := project(fs)
	var tl := project(Vector2.ZERO)
	var tr := project(Vector2(fs.x, 0))
	var down := Vector2(0, thickness)
	draw_colored_polygon(PackedVector2Array([bl, br, br + down, bl + down]), slab_color)
	draw_colored_polygon(PackedVector2Array([tl, bl, bl + down, tl + down]), slab_color.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([tr, br, br + down, tr + down]), slab_color.darkened(0.25))
	# Harita: ızgara hâlinde perspektifle çizilir
	var tex := source.get_texture()
	for j in GRID:
		var v0 := float(j) / GRID
		var v1 := float(j + 1) / GRID
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in GRID + 1:
			var u := float(i) / GRID
			pts.append(project(Vector2(u * fs.x, v0 * fs.y)))
			uvs.append(Vector2(u, v0))
		for i in range(GRID, -1, -1):
			var u := float(i) / GRID
			pts.append(project(Vector2(u * fs.x, v1 * fs.y)))
			uvs.append(Vector2(u, v1))
		draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)
	# Uzak kenara hafif sis (derinlik hissi)
	var fog := Color(sky_bottom, 0.0)
	var fog2 := Color(sky_bottom, 0.45)
	var mid_l := project(Vector2(0, fs.y * 0.35))
	var mid_r := project(Vector2(fs.x, fs.y * 0.35))
	draw_polygon(PackedVector2Array([tl, tr, mid_r, mid_l]), PackedColorArray([fog2, fog2, fog, fog]))
	draw_polyline(PackedVector2Array([tl, tr, br, bl, tl]), slab_color.darkened(0.3), 2.0)
