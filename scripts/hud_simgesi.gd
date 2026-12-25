# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# HudSimgesi: sağ üstteki barda para için eski sikke, puan için defne dallı yıldız çizer.
class_name HudSimgesi
extends Control

@export_enum("sikke", "yildiz") var tur := "sikke"

const ALTIN := Color("#e9b44c")
const KOYU := Color("#7a4d17")
const ACIK := Color("#fff0c2")


func _draw() -> void:
	var m := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	if tur == "sikke":
		draw_circle(m, r, KOYU, true, -1.0, true)
		draw_circle(m, r * 0.9, ALTIN, true, -1.0, true)
		draw_arc(m, r * 0.72, 0, TAU, 32, KOYU, 1.2, true)
		draw_arc(m, r * 0.86, PI * 1.05, PI * 1.6, 12, ACIK, 1.8, true)
		# Sikkenin ortasında küçük tapınak
		draw_colored_polygon(PackedVector2Array([m + Vector2(-0.48, -0.12) * r, m + Vector2(0, -0.5) * r, m + Vector2(0.48, -0.12) * r]), KOYU)
		for x in [-0.32, 0.0, 0.32]:
			draw_line(m + Vector2(x, -0.05) * r, m + Vector2(x, 0.3) * r, KOYU, r * 0.14)
		draw_line(m + Vector2(-0.48, 0.38) * r, m + Vector2(0.48, 0.38) * r, KOYU, r * 0.14)
	else:
		for yan in [-1.0, 1.0]:
			for i in 5:
				var a: float = PI / 2.0 - yan * (0.25 + i * 0.42)
				var p := m + Vector2.from_angle(a) * r * 0.86
				draw_set_transform(p, a - yan * 0.9, Vector2(1.0, 0.45))
				draw_circle(Vector2.ZERO, r * 0.24, Color("#9cc9a4"), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
		var noktalar := PackedVector2Array()
		for i in 10:
			noktalar.append(m + Vector2.from_angle(-PI / 2.0 + i * TAU / 10.0) * r * (0.62 if i % 2 == 0 else 0.27))
		draw_colored_polygon(noktalar, ALTIN)
		noktalar.append(noktalar[0])
		draw_polyline(noktalar, ACIK, 1.0, true)
