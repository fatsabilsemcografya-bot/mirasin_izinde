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
	b.floor_rect(Vector2(23, 23), Vector3.ZERO, STONE)
	b.box(Vector3(12, 7, 12), Vector3.ZERO, BRICK, 0, true)
	b.cyl(4.8, 4.8, 1.0, Vector3(0, 7, 0), STONE)
	b.dome(4.8, Vector3(0, 8, 0), DARK, 0.67)
	for z in [-5.5, 5.5]:
		b.box(Vector3(7.6, 4.8, 4.5), Vector3(0, 0, z), BRICK, 0, true)
		b.dome(3.8, Vector3(0, 4.8, z * 1.23), DARK, 0.65)
		for x in [-8.0, 8.0]:
			var p := Vector3(x, 0, z * 1.4)
			b.cyl(0.65, 0.50, 12.5, p, STONE, 12, true)
			b.cyl(0.88, 0.80, 0.45, p + Vector3.UP * 9.4, WHITE, 12)
			b.cone(0.61, 2.4, p + Vector3.UP * 12.5, DARK)
	for x in [-3.5, 0.0, 3.5]:
		b.opening(0.85, 2.3, Vector3(x, 2, 7.76))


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
	b.cyl(13, 10, 1.05, Vector3.ZERO, TURF, 14)
	for i in 3:
		var x := (i - 1) * 7.2
		var p := Vector3(x, 0.5, absf(x) * 0.29 - 2)
		var turn := -16.0 * (i - 1)
		b.box(Vector3(8.3, 3.2, 2.3), p, STONE, turn, true)
		b.crenels(7.6, 3.7, Vector3(x, 0, p.z + 0.7), STONE, turn, 0.6)
		if i != 1:
			b.box(Vector3(3.6, 5.4, 3.6), p, STONE, 0, true)
			b.roof(Vector3(4.1, 1.3, 4.1), p + Vector3.UP * 5.4, DARK)
			b.opening(0.64, 1.2, p + Vector3(0, 3.2, 1.81))


func build_himeji(b) -> void:
	b.floor_disc(12, TURF)
	b.cyl(8.1, 6.3, 2.0, Vector3.ZERO, STONE, 8, true)
	for i in 5:
		var width := 10.0 - i * 1.37
		var p := Vector3(0, 2.0 + i * 1.93, -1)
		b.box(Vector3(width, 1.66, width * 0.78), p, WHITE, 0, true)
		b.roof(Vector3(width + 1.6, 1.32, width * 0.78 + 1.3), p + Vector3.UP * 1.31, DARK, 90)
		for x in [-width * 0.22, width * 0.22]:
			b.box(Vector3(0.47, 0.55, 0.09), p + Vector3(x, 0.64, width * 0.39), DARK)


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
	b.floor_rect(Vector2(22, 22), Vector3.ZERO, STONE)
	b.box(Vector3(16, 1.25, 16), Vector3.ZERO, SAND, 0, true)
	for row in 2:
		for i in 3:
			var p := Vector3(-3.9 + row * 7.5, 2.0, 4.4 - i * 3.7)
			var sail := b.dome(3.25 - i * 0.37, p, WHITE, 1.65 + row * 0.27) as MeshInstance3D
			sail.scale.z = 0.74
			sail.rotation_degrees.x = -44.0
			sail.rotation_degrees.y = 15.0
	b.box(Vector3(14, 1.8, 11), Vector3(0, 1.22, 0), DARK, 0, true)


func build_kilimanjaro(b) -> void:
	b.cyl(12.7, 8.0, 4.4, Vector3.ZERO, TURF, 12, true)
	b.cyl(8.0, 4.6, 4.9, Vector3(0, 4.4, 0), STONE.darkened(0.27), 12)
	b.cyl(4.6, 3.3, 1.6, Vector3(0, 9.3, 0), WHITE, 12)
	b.cyl(2.1, 2.1, 0.03, Vector3(0, 10.9, 0), STONE, 12)
	b.cone(4.7, 7.1, Vector3(-7.4, 0, -3), STONE.darkened(0.32), 9)


func build_iguazu(b) -> void:
	b.floor_rect(Vector2(25, 23), Vector3.ZERO, WATER)
	for i in 11:
		var x := (i - 5) * 2.05
		var z := -2.5 + absf(x) * 0.47
		var h := 4.5 + (i % 3) * 0.48
		b.box(Vector3(2.2, h, 6.8), Vector3(x, 0, z - 3.45), TURF, 0, true)
		b.box(Vector3(1.7, h, 0.12), Vector3(x, 0, z), WATER.lerp(WHITE, 0.57 + (i % 3) * 0.15))
		b.floor_disc(0.85, WHITE.lerp(WATER, 0.33), Vector3(x, 0.06, z + 0.48))


func build_geiranger(b) -> void:
	b.floor_rect(Vector2(25, 24), Vector3.ZERO, WATER)
	for side in [-1, 1]:
		for i in 3:
			var p := Vector3(side * (8.5 + i * 0.65), 0, 3.4 - i * 5.2)
			var color := TURF.lerp(STONE, i * 0.26)
			b.cyl(5.6, 3.0, 7.8 + i * 1.6, p, color, 7, true)
			b.cyl(3.0, 0.7, 3.1, p + Vector3.UP * (7.8 + i * 1.6), STONE, 7)
	for i in 7:
		b.box(Vector3(0.16, 4.4 - i * 0.16, 0.21), Vector3(-4.44 - i * 0.11, 0, -1.8 - i * 0.25), WHITE)
