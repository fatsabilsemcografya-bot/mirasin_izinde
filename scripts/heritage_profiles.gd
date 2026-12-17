# YZ desteğiyle oluşturuldu (OpenAI Codex).
# Öğrenci kataloğundaki alanların ayırt edici yapı ve peyzaj türleri için temsili maketler.
extends RefCounted

const PALE := Color("#e0cda6")
const ROCK := Color("#aa8164")
const WHITE := Color("#f2e9d7")
const BRICK := Color("#ad6850")
const GREEN := Color("#666f51")
const DARK := Color("#484a4e")
const WATER := Color("#579b9f")


static func build(b, profile: String, id: String) -> void:
	var tint := PALE.lerp(ROCK, float(absi(id.hash()) % 45) / 100.0)
	b.floor_disc(12.0, tint.lightened(0.16))
	match profile:
		"gotik", "katedral":
			_cathedral(b, tint, profile == "gotik")
		"saray":
			_palace(b, tint)
		"kale", "sur", "sekizgen":
			_fort(b, tint, profile)
		"kent", "medina", "sanayi":
			_town(b, tint, profile)
		"sutun", "arkeoloji":
			_ruins(b, tint, profile == "sutun")
		"kaya", "dag", "kiyi", "orman", "gol", "fosil":
			_landscape(b, tint, profile)
		"kopru", "demir":
			_bridge(b, tint, profile == "demir")
		"kubbe", "minare", "hirosima":
			_dome(b, tint, profile)
		"japon", "tapinak", "torii":
			_temple(b, tint, profile)
		"nemrut", "anit":
			_monument(b, tint, profile == "nemrut")
		"teras", "pamukkale", "ziggurat", "pasargad", "bazalt":
			_terraces(b, tint, profile)


static func _cathedral(b, tint: Color, gothic: bool) -> void:
	b.box(Vector3(8.2, 4.7, 11.0), Vector3.ZERO, tint, 0, true)
	b.roof(Vector3(8.7, 2.0, 11.2), Vector3.UP * 4.7, DARK)
	for side in [-1, 1]:
		var p := Vector3(side * 3.65, 0, 4.9)
		var h := 8.8 if gothic else 6.1
		b.box(Vector3(2.25, h, 2.25), p, tint, 0, true)
		b.cone(1.52, 3.7 if gothic else 1.5, p + Vector3.UP * h, DARK, 4)
		b.opening(0.62, 1.58, p + Vector3(0, h - 2.1, 1.135))
	b.opening(1.55, 3.0, Vector3(0, 0, 5.52))


static func _palace(b, tint: Color) -> void:
	b.floor_rect(Vector2(19, 4), Vector3(0, 0.03, 8), GREEN)
	b.box(Vector3(18, 4.9, 7.5), Vector3(0, 0, -2), tint, 0, true)
	b.box(Vector3(18.6, 0.5, 8), Vector3(0, 4.9, -2), DARK)
	b.box(Vector3(5, 5.8, 2.7), Vector3(0, 0, 1.8), tint.lightened(0.10), 0, true)
	b.roof(Vector3(5.3, 1.35, 2.9), Vector3(0, 5.8, 1.8), DARK)
	for x in range(-4, 5):
		b.opening(0.6, 1.1, Vector3(x * 1.86, 2.55, 1.77 if absi(x) > 1 else 3.17))


static func _fort(b, tint: Color, profile: String) -> void:
	if profile == "sekizgen":
		b.cyl(6.2, 6.2, 5.4, Vector3.ZERO, tint, 8, true)
		for i in 8:
			var angle := i * TAU / 8.0
			b.cyl(1.5, 1.5, 6.4, Vector3(cos(angle) * 6, 0, sin(angle) * 6), tint, 8, true)
		return
	b.box(Vector3(17.0, 3.35, 2.0), Vector3(0, 0, 0), tint, 0, true)
	for i in range(-7, 8):
		b.box(Vector3(0.53, 0.53, 0.78), Vector3(i * 1.07, 3.35, 0.53), tint)
	for x in [-7.25, 7.25]:
		b.cyl(1.73, 1.73, 5.0, Vector3(x, 0, 0), tint.darkened(0.09), 12, true)
	if profile == "kale":
		b.box(Vector3(9.0, 4.2, 6.0), Vector3(0, 0.02, -4.5), ROCK, 0, true)
		b.opening(1.8, 2.2, Vector3(0, 0, 1.02))


static func _town(b, tint: Color, profile: String) -> void:
	for side in [-1, 1]:
		for i in 4:
			var p := Vector3(side * 4.8, 0, -6.2 + i * 3.26)
			var h: float = 2.2 + ((i + side + 3) % 3) * 0.57
			var color := tint.lerp(BRICK, i * 0.16) if profile != "medina" else tint.darkened(i * 0.05)
			b.box(Vector3(3.0, h, 2.86), p, color, 0, true)
			if profile != "medina":
				b.roof(Vector3(3.45, 0.9, 3.1), p + Vector3.UP * h, DARK)
			b.opening(0.53, 1.32, p + Vector3(0, 0.16, 1.44))
	if profile in ["sanayi", "medina"]:
		b.cyl(0.74, 0.61, 6.2, Vector3(-2.6, 0, -7.1), BRICK, 8, true)


static func _ruins(b, tint: Color, classical: bool) -> void:
	b.box(Vector3(15, 0.24, 7.7), Vector3(0, 0, -1), tint, 0, true)
	for i in range(-3, 4):
		for side in [-1, 1]:
			var h := 4.1 if classical else 1.15 + (i * i % 4) * 0.46
			var p := Vector3(i * 2.04, 0.24, side * 3.28 - 1)
			b.cyl(0.38, 0.3, h, p, tint.lightened(0.07), 12, true)
			if classical:
				b.box(Vector3(0.94, 0.25, 0.92), p + Vector3.UP * h, tint)
	if classical:
		b.box(Vector3(14.4, 0.55, 7.1), Vector3(0, 4.59, -1), tint)
	else:
		b.arcade(7.0, 3.1, 1.2, 1.18, 0.38, 1.8, Vector3(0, 0.2, -4.9), tint.darkened(0.12))


static func _landscape(b, tint: Color, profile: String) -> void:
	if profile in ["gol", "kiyi"]:
		b.floor_disc(7.6, WATER, Vector3(0, 0.04, 0.7))
	for i in 7:
		var a := TAU * i / 7.0
		var p := Vector3(cos(a) * 7.5, 0, sin(a) * 6.3)
		match profile:
			"orman":
				b.tree(p, 4.1 + i % 3, GREEN)
			"gol":
				b.tree(p * 1.19, 2.9, GREEN)
			"fosil":
				var pebble: MeshInstance3D = b.ball(0.57, Vector3(i * 1.12 - 3.3, 0.34, -1.9) , WHITE)
				pebble.scale = Vector3(1.0, 0.34, 0.6)
			_:
				if p.z < 3.0:
					var height := 2.8 + (i * i % 5) * (1.1 if profile == "dag" else 0.58)
					b.cyl(2.55, 0.64, height, p, GREEN.lerp(tint, 0.39) if profile == "dag" else ROCK, 7, true)
					if profile == "kaya":
						b.opening(0.91, 1.48, p + Vector3(0, 0.21, 2.13))


static func _bridge(b, tint: Color, iron: bool) -> void:
	b.floor_rect(Vector2(7, 20), Vector3(0, 0.05, 0), WATER)
	if iron:
		b.arcade(16.0, 4.8, 1.4, 7.9, 0.47, 0.6, Vector3.ZERO, DARK)
		b.box(Vector3(16, 0.32, 2.0), Vector3(0, 4.8, 0), DARK)
	else:
		for row in 3:
			b.arcade(18, 2.6, 2.35 - row * 0.42, 2.5 if row < 2 else 1.35, 0.37, 1.09,
				Vector3(0, row * 2.6, 0), tint)


static func _dome(b, tint: Color, profile: String) -> void:
	b.box(Vector3(8.7, 4.3, 8.0), Vector3.ZERO, tint, 0, true)
	b.opening(1.23, 2.6, Vector3(0, 0, 4.02))
	match profile:
		"minare":
			b.cyl(0.72, 0.58, 6.8, Vector3(-4.15, 0, 1.0), tint, 12, true)
			b.cone(0.72, 1.7, Vector3(-4.15, 6.8, 1.0), DARK)
			b.box(Vector3(1.9, 3.2, 0.34), Vector3(0, 0, 4.13), tint.lightened(0.17))
			b.opening(1.11, 2.58, Vector3(0, 0, 4.31))
		"hirosima":
			b.cyl(2.2, 2.2, 1.4, Vector3(0, 4.3, 0), BRICK, 16)
			for i in 8:
				var a := TAU * i / 8.0
				b.box(Vector3(0.10, 1.9, 0.1), Vector3(cos(a) * 1.95, 5.7, sin(a) * 1.95), DARK)
			b.cyl(0.92, 0.88, 0.15, Vector3(0, 7.58, 0), DARK, 16)
		_:
			b.cyl(3.31, 3.15, 0.73, Vector3(0, 4.3, 0), tint, 20)
			b.dome(3.21, Vector3(0, 5.03, 0), Color("#427f86"), 1.25)


static func _temple(b, tint: Color, profile: String) -> void:
	if profile == "torii":
		b.floor_rect(Vector2(15, 14), Vector3(0, 0.07, 0), WATER)
		for x in [-2.9, 2.9]:
			b.cyl(0.47, 0.41, 5.2, Vector3(x, 0, 0.4), BRICK, 14, true)
		b.box(Vector3(7.3, 0.32, 0.54), Vector3(0, 3.58, 0.4), BRICK)
		b.box(Vector3(8.25, 0.43, 0.95), Vector3(0, 5.2, 0.4), DARK)
		return
	for level in 3:
		var w := 8.8 - level * 1.8
		var p := Vector3(0, level * 2.22, -0.5)
		b.box(Vector3(w, 2.2, w * 0.85), p, tint if profile == "tapinak" else BRICK, 0, true)
		if profile == "japon":
			b.roof(Vector3(w + 1.29, 1.15, w * 0.96), p + Vector3.UP * 1.88, DARK)
		else:
			b.cyl(w * 0.63, w * 0.53, 0.37, p + Vector3.UP * 2.04, tint.lightened(0.16), 8)
	b.opening(1.18, 1.83, Vector3(0, 0, 3.28))


static func _monument(b, tint: Color, nemrut: bool) -> void:
	if nemrut:
		b.cyl(7.6, 1.25, 6.45, Vector3(0, 0, -4.7), ROCK, 12, true)
	for i in 5:
		var x := (i - 2) * 2.31
		var p := Vector3(x, 0, 2.1 if nemrut else cos(i) * 1.9)
		b.box(Vector3(1.35, 0.49, 1.3), p, tint.darkened(0.16))
		if nemrut:
			b.ball(0.71, p + Vector3(0, 1.23, 0.0), tint).scale = Vector3(0.94, 1.13, 0.88)
			b.cone(0.61, 0.7, p + Vector3.UP * 1.64, tint, 6)
		else:
			b.cyl(0.56, 0.41, 2.39 + i % 2 * 0.6, p + Vector3.UP * 0.48, tint, 6, true)


static func _terraces(b, tint: Color, profile: String) -> void:
	if profile == "bazalt":
		for x in range(-5, 6):
			for z in range(-3, 4):
				var p := Vector3(x * 1.31, 0, z * 1.15)
				b.cyl(0.72, 0.72, 0.65 + absf(sin(x * 1.2 + z)) * 1.7, p, DARK.lightened(0.06 * (z % 3)), 6, true)
		return
	var levels := 6 if profile == "pasargad" else 5
	for i in levels:
		var w := 16.0 - i * 2.3
		var h := 0.51 if profile == "pasargad" else 1.02
		var p := Vector3(0, i * h, -0.38 * i)
		var color := WHITE if profile == "pamukkale" else (BRICK if profile == "ziggurat" else tint)
		b.box(Vector3(w, h, w * 0.78), p, color, 0, true)
		if profile in ["pamukkale", "teras"]:
			b.floor_rect(Vector2(w - 0.3, w * 0.17), p + Vector3(0, h + 0.02, w * 0.30), WATER if profile == "pamukkale" else GREEN)
	if profile == "pasargad":
		b.box(Vector3(4.3, 2.25, 3.4), Vector3.UP * 3.06, WHITE, 0, true)
		b.roof(Vector3(4.6, 1.1, 3.62), Vector3.UP * 5.31, WHITE)
