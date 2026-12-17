# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Pusula: yükleme ekranlarında dönen pusula çizimi ve pirinç renkli ilerleme çubuğu.
# Resim dosyası kullanmaz (kodla çizilir); bu yüzden oyun açılırken hiçbir şey beklemeden görünür.
class_name Pusula
extends RefCounted

const PIRINC := Color("#ffdfa0")
const KOYU := Color("#123634")
const KIRMIZI := Color("#c8553d")


## Verilen kontrolün ortasına pusula çizer. aci: iğnenin salınımı için zaman değeri.
static func ciz(c: Control, aci: float) -> void:
	var merkez := c.size / 2.0
	var r := minf(c.size.x, c.size.y) * 0.46
	c.draw_circle(merkez, r, KOYU)
	c.draw_arc(merkez, r, 0.0, TAU, 48, PIRINC, 3.0, true)
	c.draw_arc(merkez, r * 0.78, 0.0, TAU, 48, Color(PIRINC, 0.45), 1.5, true)
	for i in 8:
		var a := i * TAU / 8.0
		var uzun := i % 2 == 0
		var ic := merkez + Vector2.from_angle(a) * r * (0.66 if uzun else 0.74)
		var dis := merkez + Vector2.from_angle(a) * r * 0.9
		c.draw_line(ic, dis, PIRINC, 2.0 if uzun else 1.0, true)
	# İğne kuzeyi arar gibi salınır.
	var yon := -PI / 2.0 + sin(aci) * 0.55 + sin(aci * 0.37) * 0.25
	var uc := Vector2.from_angle(yon) * r * 0.7
	var yan := Vector2.from_angle(yon + PI / 2.0) * r * 0.13
	c.draw_colored_polygon(PackedVector2Array([merkez + uc, merkez + yan, merkez - yan]), KIRMIZI)
	c.draw_colored_polygon(PackedVector2Array([merkez - uc, merkez + yan, merkez - yan]), Color("#f3ead8"))
	c.draw_circle(merkez, r * 0.08, PIRINC)


## Deri-pirinç görünümlü ilerleme çubuğu.
static func cubuk(genislik := 360.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(genislik, 14)
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 100.0
	var arka := StyleBoxFlat.new()
	arka.bg_color = Color(0, 0, 0, 0.35)
	arka.border_color = PIRINC
	arka.set_border_width_all(2)
	arka.set_corner_radius_all(7)
	var dolu := StyleBoxFlat.new()
	dolu.bg_color = PIRINC
	dolu.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", arka)
	bar.add_theme_stylebox_override("fill", dolu)
	return bar
