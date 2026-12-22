# YZ desteğiyle oluşturuldu (OpenAI Codex).
# Miras alanlarının tanınabilir mimari ve peyzaj öğelerini minyatür ölçekte gösterir.
extends RefCounted

const STONE := Color("#c8bda8")
const SAND := Color("#c99566")
const WHITE := Color("#f2ebdb")
const BRICK := Color("#a76047")
const DARK := Color("#3e494e")
const TURF := Color("#748756")
const WATER := Color("#4b8a9b")


func build_ayasofya(b) -> void:
	var plaster := Color(0.86, 0.62, 0.50)
	var lead := Color(0.50, 0.55, 0.60)
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, STONE)
	b.box(Vector3(15.5, 3.6, 15), Vector3.ZERO, plaster.darkened(0.08), 0, true)       # yan nefler
	b.box(Vector3(11.5, 7.4, 10.5), Vector3.ZERO, plaster, 0, true)                     # ana gövde
	b.cornice(15.5, 15.0, 3.6, Vector3.ZERO, lead)
	b.cornice(11.5, 10.5, 7.4, Vector3.ZERO, lead)
	# Büyük kubbe: pencereli kasnak + geniş, basık kubbe
	b.cyl(4.9, 4.9, 1.3, Vector3(0, 7.4, 0), plaster)
	for k in 20:
		var a := TAU * k / 20.0
		b.box(Vector3(0.42, 0.85, 0.42), Vector3(cos(a) * 4.8, 7.65, sin(a) * 4.8), DARK, -rad_to_deg(a))
	b.dome(5.0, Vector3(0, 8.65, 0), lead, 0.66)
	b.cyl(0.10, 0.04, 1.5, Vector3(0, 11.9, 0), Color(0.92, 0.75, 0.30), 6)
	# Ön ve arka yarım kubbeler, yanlardaki dev payandalar
	for z in [-1.0, 1.0]:
		b.cyl(4.0, 4.0, 5.2, Vector3(0, 0, z * 5.2), plaster, 24, true)
		b.dome(4.1, Vector3(0, 5.2, z * 5.2), lead, 0.62)
		for x in [-5.0, 5.0]:
			b.box(Vector3(1.9, 8.6, 2.4), Vector3(x, 0, z * 4.6), plaster.lightened(0.10), 0, true)
			b.dome(1.0, Vector3(x, 8.6, z * 4.6), lead, 0.6)
	for x in [-10.2, 10.2]:
		for z in [-9.4, 9.4]:
			var p := Vector3(x, 0, z)
			var minaret := BRICK.lightened(0.12) if x > 0 and z < 0 else Color(0.93, 0.89, 0.80)   # bir minare tuğladır
			b.box(Vector3(2.0, 3.2, 2.0), p, minaret, 0, true)
			b.cyl(0.72, 0.58, 10.6, p + Vector3.UP * 3.2, minaret, 14)
			b.cyl(0.70, 1.05, 0.7, p + Vector3.UP * 10.2, minaret, 14)
			b.cyl(0.45, 0.40, 2.6, p + Vector3.UP * 13.4, minaret, 12)
			b.cone(0.62, 2.8, p + Vector3.UP * 15.9, lead)
	b.window_row(5, 6.2, 3.1, 0.6, 1.2, Vector3(0, 0, 0), 9.22)
	b.opening(1.5, 2.6, Vector3(0, 0, 9.24))
	for x in [-5.6, 5.6]:
		b.opening(1.1, 2.0, Vector3(x, 0, 7.54))


func build_goreme(b) -> void:
	b.floor_disc(13, SAND)
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(cos(a) * 7.6, 0, sin(a) * 6.4)
		var h := 3.9 + (i % 4) * 0.85
		b.cyl(2.1, 0.68, h, p, STONE.lerp(SAND, i / 10.0), 9, true)
		b.cyl(1.18, 0.46, 1.6, p + Vector3.UP * h, SAND.darkened(0.2), 8)
		b.opening(0.78, 1.6, p + Vector3(0, 0.18, 1.91))


func build_gobeklitepe(b) -> void:
	b.floor_disc(12, SAND.lightened(0.15))
	for i in 12:
		var angle := TAU * i / 12.0
		var p := Vector3(sin(angle) * 8.1, 0, cos(angle) * 8.1)
		b.box(Vector3(3.5, 0.72, 1.08), p, STONE.darkened(0.12), rad_to_deg(angle), true)
		_t_pillar(b, p * 0.82, 2.0)
	_t_pillar(b, Vector3(-2.0, 0, 0), 3.8)
	_t_pillar(b, Vector3(2.0, 0, 0), 3.8)


func _t_pillar(b, p: Vector3, height: float) -> void:
	b.box(Vector3(0.86, height, 0.48), p, STONE, 0, true)
	b.box(Vector3(1.82, 0.52, 0.62), p + Vector3.UP * height, STONE)


func build_akropolis(b) -> void:
	b.cyl(13, 11, 1.5, Vector3.ZERO, STONE.darkened(0.18), 10)
	for i in 3:
		b.box(Vector3(20 - i, 0.34, 12 - i), Vector3(0, 1.5 + i * 0.34, 0), STONE)
	for z in [-4.2, 4.2]:
		for i in 9:
			b.cyl(0.42, 0.31, 4.25, Vector3(-8 + i * 2, 2.52, z), WHITE, 14)
	for x in [-8, 8]:
		for z in [-2.1, 0.0, 2.1]:
			b.cyl(0.42, 0.31, 4.25, Vector3(x, 2.52, z), WHITE, 14)
	b.box(Vector3(17.5, 0.64, 9.4), Vector3(0, 6.77, 0), STONE)
	b.roof(Vector3(9.4, 1.65, 17.5), Vector3(0, 7.41, 0), WHITE, 90)
	b._collider_box(Vector3(19, 8.2, 10), Vector3(0, 4.1, 0))


func build_mont_saint_michel(b) -> void:
	b.cyl(13, 9, 2.9, Vector3.ZERO, STONE.darkened(0.12), 14, true)
	b.cyl(8.6, 4.4, 3.4, Vector3(0, 2.9, -1), TURF, 12)
	b.floor_rect(Vector2(3.3, 15), Vector3(0, 0, 13), STONE)
	for i in 9:
		var a := TAU * i / 9.0
		var p := Vector3(cos(a) * 7, 2.9, sin(a) * 6)
		b.box(Vector3(2.7, 2.7, 3.2), p, STONE, i * 40)
		b.roof(Vector3(3, 1.4, 3.4), p + Vector3.UP * 2.7, DARK, i * 40)
	b.box(Vector3(8, 4.8, 5), Vector3(0, 5.8, -1), STONE)
	b.roof(Vector3(5.5, 2, 8.6), Vector3(0, 10.6, -1), DARK, 90)
	b.box(Vector3(2.4, 7.1, 2.4), Vector3(0, 8, -1), STONE)
	b.cone(1.7, 4.5, Vector3(0, 15.1, -1), DARK, 4).rotation_degrees.y = 45


func build_giza(b) -> void:
	b.floor_rect(Vector2(26, 23), Vector3.ZERO, SAND.lightened(0.28))
	for spec in [Vector3(-4.5, 10.5, -4), Vector3(6, 7.5, 2), Vector3(-6, 3.5, 7)]:
		var p := Vector3(spec.x, 0, spec.z)
		b.cyl(spec.y * 0.82, 0, spec.y, p, SAND.lightened(0.24), 4).rotation_degrees.y = 45
		b._collider_box(Vector3(spec.y * 0.78, spec.y * 0.58, spec.y * 0.78), p + Vector3.UP * spec.y * 0.29)


func build_petra(b) -> void:
	b.floor_rect(Vector2(23, 18), Vector3.ZERO, SAND)
	var cliff := BRICK.lerp(SAND, 0.46)
	for i in 9:
		var x := (i - 4) * 2.7
		b.cyl(2.35, 1.85, 10.0 + (i % 3) * 1.6, Vector3(x, 0, -3.4), cliff.lightened(i * 0.015), 8, true)
	b.box(Vector3(11.8, 8.0, 1.2), Vector3(0, 0, -0.65), cliff)
	for x in [-5.0, -3.0, -1.0, 1.0, 3.0, 5.0]:
		b.cyl(0.31, 0.26, 5, Vector3(x, 0, 0.38), SAND, 12)
	b.box(Vector3(11.4, 0.45, 1.6), Vector3(0, 5, 0.1), SAND.lightened(0.15))
	b.roof(Vector3(10.9, 1.7, 1.6), Vector3(0, 5.45, 0.1), SAND)
	b.cyl(1.45, 1.45, 2.5, Vector3(0, 6.2, 0.4), SAND)
	b.cone(1.6, 1.4, Vector3(0, 8.7, 0.4), SAND)
	b.opening(1.7, 3.1, Vector3(0, 0, -0.01))


func build_tac_mahal(b) -> void:
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, STONE)
	b.box(Vector3(13.7, 0.62, 13.7), Vector3.ZERO, WHITE)
	b.box(Vector3(10.2, 6.0, 10.2), Vector3(0, 0.62, 0), WHITE, 0, true)
	b.cyl(3.6, 3.5, 0.85, Vector3(0, 6.62, 0), WHITE)
	b.dome(3.6, Vector3(0, 7.47, 0), WHITE, 1.25)
	b.cone(0.28, 1.3, Vector3(0, 11.95, 0), SAND)
	b.opening(2.55, 4.5, Vector3(0, 0.8, 5.12))
	for x in [-7.4, 7.4]:
		for z in [-7.4, 7.4]:
			var p := Vector3(x, 0, z)
			b.cyl(0.68, 0.51, 8.5, p, WHITE, 16, true)
			for y in [2.9, 5.8, 8.4]:
				b.cyl(0.81, 0.81, 0.19, p + Vector3.UP * y, STONE, 16)
			b.dome(0.71, p + Vector3.UP * 8.6, WHITE, 0.8)
	b.floor_rect(Vector2(1.7, 4), Vector3(0, 0.07, 10), WATER)


func build_cin_seddi(b) -> void:
	# Sırt çizgisini izleyen, inişli çıkışlı uzun duvar ve gözetleme kuleleri
	var brick := Color(0.74, 0.68, 0.58)
	var hill := Color(0.45, 0.62, 0.32)
	var pts := [Vector3(-15, 1.2, -6), Vector3(-9.5, 3.4, -2.5), Vector3(-3.5, 2.4, 0.5), Vector3(2.5, 3.8, -1.5), Vector3(8.5, 6.6, -5.0), Vector3(14.0, 8.4, -9.5)]
	for i in pts.size():
		var h: Vector3 = pts[i]
		b.cyl(7.6, 2.2, h.y + 0.2, Vector3(h.x, 0, h.z), hill.darkened(0.03 * (i % 3)), 14, true)
	for i in pts.size() - 1:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var steps := 6
		for k in steps:
			var c: Vector3 = p0.lerp(p1, (k + 0.5) / steps)
			var flat := Vector2(p1.x - p0.x, p1.z - p0.z)
			var turn := -rad_to_deg(atan2(flat.y, flat.x))
			var w: float = flat.length() / steps + 0.12
			b.box(Vector3(w, c.y + 2.2, 2.0), Vector3(c.x, 0, c.z), brick, turn)
			var side := Vector3(0, 0, 0.92).rotated(Vector3.UP, deg_to_rad(turn))
			for e in [-1.0, 1.0]:
				b.box(Vector3(w * 0.55, 0.62, 0.24), Vector3(c.x, c.y + 2.2, c.z) + side * e, brick.lightened(0.08), turn)
	for i in [1, 3, 5]:
		var t: Vector3 = pts[i]
		b.box(Vector3(3.4, t.y + 5.0, 3.4), Vector3(t.x, 0, t.z), brick.darkened(0.05), 0, true)
		b.cornice(3.4, 3.4, t.y + 3.4, Vector3(t.x, 0, t.z), brick.lightened(0.1), 0.0, 0.22)
		for z in [-1.55, 1.55]:
			b.crenels(3.4, t.y + 5.0, Vector3(t.x, 0, t.z + z), brick, 0.0, 0.3)
		for x in [-0.95, 0.0, 0.95]:
			b.opening(0.46, 0.95, Vector3(t.x + x, t.y + 3.75, t.z + 1.72))


func build_himeji(b) -> void:
	var plaster := Color(0.99, 0.98, 0.95)
	var tile := Color(0.56, 0.61, 0.66)
	b.floor_disc(14, Color(0.80, 0.76, 0.66))
	b.cyl(9.4, 7.2, 3.4, Vector3.ZERO, Color(0.72, 0.68, 0.60), 4, true).rotation_degrees.y = 45
	# Yukarı doğru küçülen beyaz sıvalı katlar; her katta geniş saçaklı kiremit çatı
	var y := 3.4
	for i in 5:
		var w := 9.4 - i * 1.55
		var d := 7.6 - i * 1.25
		var h := 2.3 - i * 0.12
		b.box(Vector3(w, h, d), Vector3(0, y, 0), plaster, 0, true)
		for side in [-1.0, 1.0]:
			for k in 4 - i / 2:
				var n := 4 - i / 2
				var x := (k - (n - 1) / 2.0) * w / (n + 0.4)
				b.box(Vector3(0.52, 0.72, 0.08), Vector3(x, y + 0.75, side * (d / 2.0 + 0.02)), DARK)
		y += h
		if i < 4:
			_flared_roof(b, w + 2.3, d + 2.3, w - 1.5, d - 1.2, 1.0, Vector3(0, y - 0.35, 0), tile)
			# Çatıların ortasındaki üçgen alınlıklar (chidori-hafu)
			for side in [-1.0, 1.0]:
				b.roof(Vector3(3.0 - i * 0.35, 1.35, 1.5), Vector3(0, y - 0.2, side * (d / 2.0 + 0.25)), tile)
				b.roof(Vector3(2.1 - i * 0.3, 0.95, 0.1), Vector3(0, y - 0.12, side * (d / 2.0 + 1.03)), plaster)
			y += 0.35
	_flared_roof(b, 5.6, 5.0, 3.4, 1.0, 1.3, Vector3(0, y - 0.3, 0), tile)
	b.roof(Vector3(1.6, 0.9, 3.6), Vector3(0, y + 0.85, 0), tile, 90)
	for x in [-1.7, 1.7]:
		b.cone(0.22, 0.9, Vector3(x, y + 1.6, 0), Color(0.86, 0.70, 0.32), 6)
	# Küçük kule ve beyaz sur
	b.box(Vector3(3.6, 6.2, 3.6), Vector3(-8.4, 0, -1.5), plaster, 0, true)
	_flared_roof(b, 5.2, 5.2, 1.4, 1.4, 1.6, Vector3(-8.4, 6.0, -1.5), tile)
	b.box(Vector3(9.0, 1.9, 0.6), Vector3(7.6, 0, 7.6), plaster, 0, true)
	b.roof(Vector3(1.3, 0.5, 9.2), Vector3(7.6, 1.9, 7.6), tile, 90)
	for p in [Vector3(-9.5, 0, 6.5), Vector3(10.5, 0, 3.5), Vector3(-5.8, 0, 9.0)]:   # kiraz ağaçları
		b.cyl(0.20, 0.14, 1.8, p, Color(0.42, 0.29, 0.22), 6)
		for q in [Vector3(0, 2.5, 0), Vector3(0.8, 2.1, 0.3), Vector3(-0.7, 2.2, -0.3)]:
			b.ball(1.05, p + q, Color(1.0, 0.74, 0.83))


func build_angkor(b) -> void:
	b.floor_rect(Vector2(24, 22), Vector3.ZERO, TURF)
	b.box(Vector3(20, 0.65, 17), Vector3.ZERO, STONE)
	b.box(Vector3(16, 0.65, 13), Vector3(0, 0.65, -1), STONE)
	b.arcade(18, 2.7, 1, 1.2, 0.35, 1.28, Vector3(0, 0.65, 5.8), STONE)
	for p in [Vector3(-5, 1.3, -5), Vector3(5, 1.3, -5), Vector3(-5, 1.3, 2), Vector3(5, 1.3, 2), Vector3(0, 1.3, -2)]:
		var h := 1.28 if p.x == 0 else 1.0
		b.box(Vector3(3.5, 2.9 * h, 3.5), p, STONE, 0, true)
		for i in 6:
			var r := 2.05 - i * 0.31
			b.cyl(r, r * 0.8, 0.77 * h, p + Vector3.UP * (2.9 + i * 0.57) * h, STONE.darkened(i * 0.035), 12)


func build_machu_picchu(b) -> void:
	b.cyl(11.6, 5.9, 10.5, Vector3(0, 0, -13.8), TURF.darkened(0.21), 6, true)
	for i in 5:
		var p := Vector3(0, 0, 8.8 - i * 3.0)
		var h := 0.62 + i * 0.65
		b.box(Vector3(21.5 - i, h, 3.25), p, STONE, 0, true)
		b.floor_rect(Vector2(21.5 - i, 3.25), p + Vector3.UP * h, TURF)
	for x in [-5.2, 0.0, 5.2]:
		b.box(Vector3(3.7, 1.65, 3.2), Vector3(x, 3.22, -3.4), STONE)
		b.roof(Vector3(3.7, 0.8, 0.35), Vector3(x, 4.87, -1.85), STONE)


func build_chichen_itza(b) -> void:
	b.floor_rect(Vector2(23, 23), Vector3.ZERO, TURF)
	for i in 9:
		var width := 15.6 - i * 1.38
		b.box(Vector3(width, 0.72, width), Vector3(0, i * 0.72, 0), STONE, 0, true)
	for i in 18:
		var extent := 8.4 - i * 0.354
		for side in [-1, 1]:
			b.box(Vector3(2.5, 0.36, extent), Vector3(0, i * 0.36, side * extent * 0.5), WHITE)
			b.box(Vector3(extent, 0.36, 2.5), Vector3(side * extent * 0.5, i * 0.36, 0), WHITE)
	b.box(Vector3(4.1, 2.15, 4.1), Vector3(0, 6.48, 0), STONE, 0, true)
	b.box(Vector3(4.4, 0.43, 4.4), Vector3(0, 8.63, 0), STONE)
	b.opening(0.85, 1.54, Vector3(0, 6.48, 2.06))


func build_sidney_opera(b) -> void:
	var tile := Color(0.98, 0.97, 0.93)
	b.floor_rect(Vector2(28, 26), Vector3.ZERO, WATER)
	b.box(Vector3(21, 1.3, 20), Vector3.ZERO, Color(0.86, 0.68, 0.56), 0, true)
	b.box(Vector3(17, 1.3, 15), Vector3(0, 1.3, -1.0), Color(0.90, 0.74, 0.62), 0, true)
	for k in 5:   # ön merdiven
		b.box(Vector3(15 - k * 0.4, 0.26, 0.9), Vector3(0, 1.3 + k * 0.26, 8.6 - k * 0.55), Color(0.92, 0.78, 0.66))
	# Yan yana iki salon: arkaya doğru küçülen, üst üste binen yelken kabuklar
	for hall in [[Vector3(0.6, 2.5, -4.2), 1.0, 68.0], [Vector3(-0.4, 2.5, 3.0), 0.84, 78.0]]:
		var g := Node3D.new()
		g.position = hall[0]
		g.rotation_degrees.y = hall[2]
		b.root.add_child(g)
		var k: float = hall[1]
		_sail(b, g, Vector3(0, 0, 4.6) * k, 3.5 * k, 8.2 * k, 5.6 * k, tile)
		_sail(b, g, Vector3(0, 0, 0.8) * k, 4.0 * k, 11.0 * k, 6.4 * k, tile)
		_sail(b, g, Vector3(0, 0, -3.2) * k, 3.3 * k, 7.6 * k, 5.2 * k, tile)


func build_kilimanjaro(b) -> void:
	b.cyl(12.7, 8.0, 4.4, Vector3.ZERO, TURF, 12, true)
	b.cyl(8.0, 4.6, 4.9, Vector3(0, 4.4, 0), STONE.darkened(0.27), 12)
	b.cyl(4.6, 3.3, 1.6, Vector3(0, 9.3, 0), WHITE, 12)
	b.cyl(2.1, 2.1, 0.03, Vector3(0, 10.9, 0), STONE, 12)
	b.cone(4.7, 7.1, Vector3(-7.4, 0, -3), STONE.darkened(0.32), 9)


func build_iguazu(b) -> void:
	# At nalı biçimli kayalık, birçok koldan dökülen beyaz su, pus, gökkuşağı ve yağmur ormanı
	var rock := Color(0.47, 0.38, 0.31)
	var forest := Color(0.30, 0.56, 0.27)
	b.floor_rect(Vector2(27, 25), Vector3.ZERO, WATER)
	for i in 15:
		var a := lerpf(PI * 1.12, PI * 1.88, i / 14.0)
		var p := Vector3(cos(a) * 12.0, 0, sin(a) * 9.5 + 3.5)
		var turn := -rad_to_deg(a) - 90.0
		var out := Vector3(cos(a), 0, sin(a))
		var h := 8.0 + (i * 5 % 4) * 0.35
		b._hint = "plain"
		b.box(Vector3(2.9, h, 5.2), p + out * 2.6, rock, turn, true)
		b._hint = ""
		b.box(Vector3(2.9, 0.5, 5.4), p + out * 2.6 + Vector3.UP * h, forest, turn)
		if i % 4 != 3:
			for s in 4:
				var x := (s - 1.5) * 0.62
				b.box(Vector3(0.56, h + 0.1 + 0.12 * (s % 2), 0.22), p - out * (0.12 + 0.1 * (s % 2)) + Vector3(x, 0, 0).rotated(Vector3.UP, deg_to_rad(turn)), WHITE.lerp(WATER, 0.10 + 0.13 * (s % 3)), turn)
			b.ball(1.0, p - out * 0.9 + Vector3.UP * 0.2, Color(1, 1, 1, 0.55))
			b.ball(0.7, p - out * 1.7 + Vector3(0.5, 0.2, 0), Color(1, 1, 1, 0.40))
		else:
			b.ball(1.1, p - out * 0.1 + Vector3.UP * (h * 0.35), forest.darkened(0.08))
			b.ball(0.8, p - out * 0.1 + Vector3.UP * (h * 0.7), forest)
		b.tree(p + out * (2.0 + i % 3) + Vector3.UP * (h + 0.4), 3.4 + (i % 3) * 0.5, forest.lightened(0.04 * (i % 4)))
	var bands := [Color("#e2543c"), Color("#f29a3f"), Color("#f7dc5a"), Color("#67b85c"), Color("#4b93d1")]
	for k in bands.size():
		var ring := TorusMesh.new()
		ring.inner_radius = 6.6 - k * 0.24
		ring.outer_radius = 6.82 - k * 0.24
		ring.rings = 40
		ring.ring_segments = 6
		var c: Color = bands[k]
		c.a = 0.34
		b._add(ring, Vector3(1.0, 0.0, 2.0), c, Vector3(90, 0, 0))


func build_geiranger(b) -> void:
	# Dik yamaçlı, karlı dorukları olan fiyort; şelaleler, kıyıda renkli evler ve gemi
	var slope := Color(0.36, 0.55, 0.32)
	var rock := Color(0.55, 0.55, 0.54)
	b.floor_rect(Vector2(30, 28), Vector3.ZERO, WATER.darkened(0.12))
	for side in [-1.0, 1.0]:
		for i in 4:
			var p := Vector3(side * (11.2 - i * 0.7), 0, 7.5 - i * 6.0)
			var h := 10.0 + i * 1.9 + (1.2 if side > 0 else 0.0)
			b.cyl(7.0, 4.2, h * 0.55, p, slope.lerp(rock, i * 0.12), 9, true).rotation_degrees.y = i * 23.0
			b.cyl(4.2, 1.9, h * 0.30, p + Vector3.UP * h * 0.55, rock, 9).rotation_degrees.y = i * 23.0
			b.cyl(1.95, 0.35, h * 0.22, p + Vector3.UP * h * 0.85, WHITE, 9).rotation_degrees.y = i * 23.0
	# Yedi Kız Kardeşler şelalesi
	for i in 7:
		b.box(Vector3(0.20, 6.4 - (i % 3) * 0.5, 0.22), Vector3(-5.3 - (i % 2) * 0.25, 0, 3.2 - i * 0.75), WHITE).rotation_degrees.z = 16
	var shades := [Color(0.76, 0.24, 0.18), Color(0.95, 0.78, 0.36), Color(0.93, 0.92, 0.88), Color(0.76, 0.24, 0.18)]
	for i in 4:
		var q := Vector3(3.4 + i * 1.7, 0.35, 10.6 - (i % 2) * 0.8)
		b.box(Vector3(1.3, 1.3, 1.6), q, shades[i], 0, true)
		b.roof(Vector3(1.6, 0.8, 1.8), q + Vector3.UP * 1.3, DARK)
	b.box(Vector3(8.0, 0.35, 4.0), Vector3(6.0, 0, 10.4), rock)
	b.box(Vector3(1.3, 0.7, 4.6), Vector3(-0.6, 0.05, 2.0), WHITE)
	b.box(Vector3(1.0, 0.6, 3.0), Vector3(-0.6, 0.75, 1.8), WHITE.darkened(0.04))
	b.cyl(0.25, 0.25, 0.7, Vector3(-0.6, 1.35, 1.2), Color(0.76, 0.24, 0.18), 10)


## Köşeleri hafif kalkık, dört yana eğimli Uzak Doğu çatısı. Alt ölçü w×d, üst ölçü tw×td.
func _flared_roof(b, w: float, d: float, tw: float, td: float, h: float, pos: Vector3, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rings: Array = []
	for r in 4:
		var t := r / 3.0
		var x := lerpf(w, tw, t) / 2.0
		var z := lerpf(d, td, t) / 2.0
		var y := h * pow(t, 1.45)
		var lift := 0.34 * pow(1.0 - t, 3.0)
		var ring: Array[Vector3] = []
		for c in [[-1, 1], [0, 1], [1, 1], [1, 0], [1, -1], [0, -1], [-1, -1], [-1, 0]]:
			ring.append(Vector3(c[0] * x, y + (lift if c[0] != 0 and c[1] != 0 else 0.0), c[1] * z))
		rings.append(ring)
	for r in 3:
		for k in 8:
			var a: Vector3 = rings[r][k]
			var e: Vector3 = rings[r][(k + 1) % 8]
			var f: Vector3 = rings[r + 1][(k + 1) % 8]
			var g: Vector3 = rings[r + 1][k]
			for v in [a, f, e, a, g, f, a, e, f, a, f, g]:   # iki yüzlü: saçağın altı da görünür
				st.add_vertex(v)
	st.generate_normals()
	b._hint = "roof"
	b._add(st.commit(), pos, color)
	b._hint = ""


## Sidney Opera Binası'nın yelken kabuğu: ağzı +Z'ye açık, arkaya doğru kapanan sivri tonoz; ağzı camlı.
func _sail(b, parent: Node3D, at: Vector3, half_w: float, height: float, length: float, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := 10
	var grid: Array = []
	for i in n + 1:
		var u := float(i) / n
		var row: Array[Vector3] = []
		for j in n + 1:
			var side := 2.0 * j / n - 1.0
			var arch := pow(1.0 - pow(absf(side), 1.75), 0.9)   # sivri kemer kesiti
			var reach := sin(u * PI / 2.0)
			var lean := length * 0.34 * u * u * arch            # tepe öne doğru uzanır
			row.append(Vector3(side * half_w * pow(reach, 0.8), height * reach * u * arch, (u - 1.0) * length + lean))
		grid.append(row)
	for i in n:
		for j in n:
			var a: Vector3 = grid[i][j]
			var c: Vector3 = grid[i][j + 1]
			var d: Vector3 = grid[i + 1][j + 1]
			var e: Vector3 = grid[i + 1][j]
			for v in [a, c, d, a, d, e, a, d, c, a, e, d]:
				st.add_vertex(v)
	st.generate_normals()
	b._hint = "plain"   # seramik kaplama düz beyaz görünür
	b._add(st.commit(), at, color, Vector3.ZERO, parent)
	b._hint = ""
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	glass.set_smooth_group(-1)
	var base := Vector3(0, 0, -0.5)
	for j in n:
		var p: Vector3 = grid[n - 1][j]
		var q: Vector3 = grid[n - 1][j + 1]
		for v in [base, p, q, base, q, p]:
			glass.add_vertex(v)
	glass.generate_normals()
	b._add(glass.commit(), at, Color(0.24, 0.38, 0.46), Vector3.ZERO, parent)
