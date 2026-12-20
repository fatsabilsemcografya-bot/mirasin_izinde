# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# MirasKit: alana özgü miras modellerinde (landmark_sites_*.gd) kullanılan hazır parçalar.
# Katedral, saray, tapınak, antik tiyatro, sur, minare, pagoda, dağ, orman, kasaba, teras gibi
# yapılar parametreyle kurulur. b = Landmarks nesnesi (box, cyl, cone, dome, roof, opening...).
# Ölçek: 1 birim = 1 metre ama modeller minyatürdür; bir alan yaklaşık 24 x 24 birime sığar, ön yüz +Z.
class_name MirasKit
extends RefCounted

const STONE := Color("#c8bda8")
const PALE := Color("#e4dccb")
const SAND := Color("#c99566")
const WHITE := Color("#f2ebdb")
const LIME := Color("#f6f3ea")
const BRICK := Color("#a76047")
const RED_BRICK := Color("#8f4632")
const DARK := Color("#3e494e")
const SLATE := Color("#4f5a63")
const TILE := Color("#b5563a")
const TURF := Color("#748756")
const GRASS := Color("#6f9a4a")
const WATER := Color("#3f86a6")
const LEAF := Color("#3f6b36")
const PINE := Color("#2c5434")
const SNOW := Color("#f4f6f8")
const EARTH := Color("#a8774d")
const ADOBE := Color("#b9835a")
const BASALT := Color("#3b3a3c")
const GOLD := Color("#d7aa4a")
const COPPER := Color("#5f9e8a")
const VERMILION := Color("#c2412d")
const BLUE_TILE := Color("#2f6f9f")
const TURQUOISE := Color("#3aa3a0")
const WOOD := Color("#7a5232")


static func rng_for(id: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("miras:" + id)
	return r


static func water(b: Landmarks, size: Vector2, pos: Vector3, color := WATER) -> void:
	var m := BoxMesh.new()
	m.size = Vector3(size.x, 0.06, size.y)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.15
	mat.metallic = 0.1
	mi.material_override = mat
	mi.position = pos + Vector3(0, 0.05, 0)
	b.root.add_child(mi)


static func water_disc(b: Landmarks, r: float, pos: Vector3, color := WATER) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.06
	m.radial_segments = 32
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.15
	mi.material_override = mat
	mi.position = pos + Vector3(0, 0.05, 0)
	b.root.add_child(mi)


# --- Doğa ---------------------------------------------------------------------

static func mountain(b: Landmarks, pos: Vector3, r: float, h: float, color: Color, snow := false, seg := 7) -> void:
	b.cyl(r, r * 0.28, h * 0.72, pos, color, seg, true)
	b.cyl(r * 0.28, 0.0, h * 0.28, pos + Vector3.UP * h * 0.72, SNOW if snow else color.darkened(0.08), seg)


static func rock(b: Landmarks, pos: Vector3, r: float, h: float, color: Color, seg := 6, solid := true) -> void:
	b.cyl(r, r * 0.62, h, pos, color, seg, solid)


static func pine(b: Landmarks, pos: Vector3, h := 4.0, color := PINE) -> void:
	b.cyl(0.14, 0.1, h * 0.3, pos, WOOD, 6)
	b.cone(h * 0.24, h * 0.75, pos + Vector3.UP * h * 0.25, color, 8)


static func palm(b: Landmarks, pos: Vector3, h := 4.5) -> void:
	b.cyl(0.16, 0.12, h, pos, Color("#8a6a45"), 6)
	for k in 6:
		var leaf := b.box(Vector3(0.35, 0.06, 1.8), pos + Vector3(0, h - 0.1, 0), Color("#4f7f34"))
		leaf.rotation_degrees = Vector3(-25, k * 60.0, 0)
		leaf.position += Vector3(sin(deg_to_rad(k * 60.0)), 0, cos(deg_to_rad(k * 60.0))) * 0.75


static func forest(b: Landmarks, r: RandomNumberGenerator, n: int, center: Vector3, size: Vector2, kind := "yuvarlak",
		h_min := 2.5, h_max := 4.5, keep_clear := Rect2()) -> void:
	var placed := 0
	var tries := 0
	while placed < n and tries < n * 8:
		tries += 1
		var p := center + Vector3(r.randf_range(-size.x, size.x) * 0.5, 0, r.randf_range(-size.y, size.y) * 0.5)
		if keep_clear.size != Vector2.ZERO and keep_clear.has_point(Vector2(p.x, p.z)):
			continue
		var h := r.randf_range(h_min, h_max)
		match kind:
			"cam":
				pine(b, p, h)
			"palmiye":
				palm(b, p, h)
			"servi":
				b.cypress(p, h)
			"akasya":
				b.cyl(0.12, 0.1, h * 0.6, p, WOOD, 6)
				var crown := b.cyl(h * 0.42, h * 0.5, h * 0.18, p + Vector3.UP * h * 0.6, LEAF.lightened(0.1), 10)
				crown.scale = Vector3(1, 1, 0.8)
			_:
				b.tree(p, h, LEAF.lerp(GRASS, r.randf() * 0.4))
		placed += 1


# --- Kasaba ve yapı parçaları ------------------------------------------------------

static func house(b: Landmarks, pos: Vector3, size: Vector3, wall: Color, roof_col: Color, flat := false, rot := 0.0, windows := true) -> void:
	b.box(size, pos, wall, rot, true)
	if flat:
		b.box(Vector3(size.x + 0.15, 0.18, size.z + 0.15), pos + Vector3.UP * size.y, wall.darkened(0.1), rot)
	else:
		b.roof(Vector3(size.x + 0.3, size.x * 0.45, size.z + 0.3), pos + Vector3.UP * size.y, roof_col, rot)
	if windows and size.y > 1.6:
		var face := Vector3(0, 0, size.z * 0.5 + 0.04).rotated(Vector3.UP, deg_to_rad(rot))
		b.box(Vector3(size.x * 0.22, size.y * 0.25, 0.06), pos + face + Vector3.UP * size.y * 0.55, DARK, rot)


static func town(b: Landmarks, r: RandomNumberGenerator, n: int, center: Vector3, area: Vector2, wall: Color, roof_col: Color,
		flat := false, h_min := 1.6, h_max := 3.4, keep_clear := Rect2(), jitter := 0.12) -> void:
	var placed := 0
	var tries := 0
	var used: Array[Rect2] = []
	while placed < n and tries < n * 12:
		tries += 1
		var w := r.randf_range(1.6, 3.0)
		var d := r.randf_range(1.6, 3.0)
		var p := center + Vector3(r.randf_range(-area.x, area.x) * 0.5, 0, r.randf_range(-area.y, area.y) * 0.5)
		var rect := Rect2(p.x - w * 0.6, p.z - d * 0.6, w * 1.2, d * 1.2)
		if keep_clear.size != Vector2.ZERO and keep_clear.intersects(rect):
			continue
		var clash := false
		for u in used:
			if u.intersects(rect):
				clash = true
				break
		if clash:
			continue
		used.append(rect)
		var tint := wall.lerp(wall.lightened(0.2), r.randf()).lerp(wall.darkened(0.15), r.randf() * jitter * 4.0)
		house(b, p, Vector3(w, r.randf_range(h_min, h_max), d), tint, roof_col.lerp(roof_col.darkened(0.2), r.randf()), flat, r.randf_range(-6, 6))
		placed += 1


static func tower(b: Landmarks, pos: Vector3, w: float, h: float, col: Color, cap := "spire", cap_col := SLATE, solid := true) -> void:
	b.box(Vector3(w, h, w), pos, col, 0.0, solid)
	match cap:
		"spire":
			b.cyl(w * 0.62, 0.0, w * 2.6, pos + Vector3.UP * h, cap_col, 8).rotation_degrees.y = 22.5
		"pyramid":
			b.cyl(w * 0.72, 0.0, w * 0.9, pos + Vector3.UP * h, cap_col, 4).rotation_degrees.y = 45
		"crenel":
			for k in 4:
				var off := Vector3(w * 0.5 - 0.2, 0, 0).rotated(Vector3.UP, k * PI / 2.0)
				b.box(Vector3(0.4, 0.5, w * 0.35), pos + Vector3.UP * h + off, col, k * 90.0)
		"dome":
			b.dome(w * 0.5, pos + Vector3.UP * h, cap_col)
		"onion":
			b.dome(w * 0.55, pos + Vector3.UP * h, cap_col, 1.5)
			b.cone(0.12, w * 0.6, pos + Vector3.UP * (h + w * 0.8), cap_col)


static func round_tower(b: Landmarks, pos: Vector3, r: float, h: float, col: Color, cap := "cone", cap_col := SLATE) -> void:
	b.cyl(r, r * 0.95, h, pos, col, 16, true)
	match cap:
		"cone":
			b.cone(r * 1.12, r * 2.0, pos + Vector3.UP * h, cap_col, 16)
		"dome":
			b.dome(r, pos + Vector3.UP * h, cap_col)
		"crenel":
			for k in 8:
				var a := TAU * k / 8.0
				b.box(Vector3(0.45, 0.5, 0.35), pos + Vector3(cos(a) * r * 0.92, h, sin(a) * r * 0.92), col, -rad_to_deg(a))


## Katedral: uzun gövde (nef) Z ekseninde, cephe +Z ucunda; cephede kuleler ve gül pencere, arkada apsis.
static func cathedral(b: Landmarks, pos: Vector3, length: float, width: float, height: float, wall: Color, roof_col: Color,
		towers := 2, cap := "spire", tower_h := 1.7, rose := true, gothic := true, transept := true) -> void:
	var front := pos + Vector3(0, 0, length * 0.5)
	b.box(Vector3(width, height, length), pos - Vector3(0, 0, 0), wall, 0.0, true)
	b.roof(Vector3(width + 0.4, height * (0.55 if gothic else 0.35), length + 0.2), pos + Vector3.UP * height, roof_col)
	# Yan nefler
	for side in [-1.0, 1.0]:
		b.box(Vector3(width * 0.35, height * 0.55, length * 0.9), pos + Vector3(side * width * 0.66, 0, 0), wall.darkened(0.04), 0.0, true)
		for k in 5:
			var z := -length * 0.4 + k * length * 0.2
			b.opening(0.55, height * 0.35, pos + Vector3(side * (width * 0.84 + 0.02), height * 0.1, z), side * 90.0)
			if gothic:
				b.box(Vector3(0.35, height * 0.75, 0.35), pos + Vector3(side * width * 0.86, 0, z + length * 0.1), wall.darkened(0.08))
	if transept:
		b.box(Vector3(width * 2.1, height * 0.92, width * 0.8), pos + Vector3(0, 0, -length * 0.15), wall, 0.0, true)
		b.roof(Vector3(width * 0.8 + 0.3, height * 0.45, width * 2.1), pos + Vector3(0, height * 0.92, -length * 0.15), roof_col, 90.0)
	b.cyl(width * 0.5, width * 0.5, height * 0.85, pos - Vector3(0, 0, length * 0.5), wall, 12, true)
	b.cone(width * 0.55, height * 0.4, pos + Vector3(0, height * 0.85, -length * 0.5), roof_col, 12)
	# Cephe
	if towers == 2:
		for side in [-1.0, 1.0]:
			tower(b, front + Vector3(side * width * 0.55, 0, -0.6), width * 0.48, height * tower_h, wall, cap, roof_col)
	elif towers == 1:
		tower(b, front + Vector3(0, 0, -0.6), width * 0.55, height * tower_h, wall, cap, roof_col)
	if rose:
		b.rose(width * 0.22, front + Vector3(0, height * 0.68, 0.05))
	for x in [-width * 0.25, 0.0, width * 0.25]:
		b.opening(0.9 if x == 0.0 else 0.6, height * (0.38 if x == 0.0 else 0.28), front + Vector3(x, 0, 0.06))


## Saray: uzun cephe, iki yan kanat, düzenli pencereler, önde bahçe ve havuz.
static func palace(b: Landmarks, pos: Vector3, w: float, d: float, h: float, wall: Color, roof_col: Color,
		wings := true, garden := true, dome_r := 0.0, mansard := true) -> void:
	b.box(Vector3(w, h, d), pos, wall, 0.0, true)
	if mansard:
		b.box(Vector3(w - 0.4, h * 0.25, d - 0.4), pos + Vector3.UP * h, roof_col)
	else:
		b.roof(Vector3(d + 0.3, h * 0.3, w + 0.3), pos + Vector3.UP * h, roof_col, 90.0)
	b.window_row(int(w / 1.3), w - 1.0, h * 0.45, 0.45, h * 0.3, pos, d * 0.5, 0.0, DARK, false)
	b.window_row(int(w / 1.3), w - 1.0, h * 0.12, 0.45, h * 0.28, pos, d * 0.5, 0.0, DARK, true)
	if wings:
		for side in [-1.0, 1.0]:
			var wp := pos + Vector3(side * (w * 0.5 - d * 0.4), 0, d * 0.5 + d * 0.9)
			b.box(Vector3(d * 0.8, h * 0.92, d * 1.8), wp, wall, 0.0, true)
			if mansard:
				b.box(Vector3(d * 0.8 - 0.3, h * 0.22, d * 1.8 - 0.3), wp + Vector3.UP * h * 0.92, roof_col)
	if dome_r > 0.0:
		b.cyl(dome_r, dome_r, 1.0, pos + Vector3.UP * h, wall)
		b.dome(dome_r, pos + Vector3.UP * (h + 1.0), roof_col)
	if garden:
		var gz := pos.z + d * 0.5 + (d * 2.0 if wings else 1.5)
		b.floor_rect(Vector2(w * 0.9, 6.0), Vector3(pos.x, 0, gz + 3.0), GRASS)
		water_disc(b, 1.4, Vector3(pos.x, 0.02, gz + 3.0))
		for x in [-w * 0.3, -w * 0.15, w * 0.15, w * 0.3]:
			b.cone(0.5, 1.6, Vector3(pos.x + x, 0, gz + 1.5), PINE, 8)
			b.cone(0.5, 1.6, Vector3(pos.x + x, 0, gz + 4.5), PINE, 8)


## Yunan/Roma tapınağı: basamaklı taban, çevresinde sütunlar, alınlık (üçgen çatı).
static func temple(b: Landmarks, pos: Vector3, w: float, d: float, h: float, col: Color, cols_front := 6, cols_side := 11,
		roof := true, ruined := 0.0, r: RandomNumberGenerator = null) -> void:
	b.box(Vector3(w + 1.0, 0.4, d + 1.0), pos, col.darkened(0.06), 0.0, true)
	b.box(Vector3(w + 0.5, 0.35, d + 0.5), pos + Vector3.UP * 0.4, col)
	var base := pos + Vector3.UP * 0.75
	var cr := minf(w / cols_front, d / cols_side) * 0.28
	var pts: Array[Vector3] = []
	for i in cols_front:
		var x := -w * 0.5 + w * (i + 0.5) / cols_front
		pts.append(Vector3(x, 0, d * 0.5 - cr))
		pts.append(Vector3(x, 0, -d * 0.5 + cr))
	for j in range(1, cols_side - 1):
		var z := -d * 0.5 + d * (j + 0.5) / cols_side
		pts.append(Vector3(-w * 0.5 + cr, 0, z))
		pts.append(Vector3(w * 0.5 - cr, 0, z))
	for p in pts:
		var hh := h
		if ruined > 0.0 and r != null and r.randf() < ruined:
			hh = h * r.randf_range(0.15, 0.6)
		b.cyl(cr, cr * 0.85, hh, base + p, col, 10, true)
		if hh == h:
			b.box(Vector3(cr * 2.4, 0.18, cr * 2.4), base + p + Vector3.UP * h, col.lightened(0.05))
	if ruined < 0.5:
		b.box(Vector3(w, h * 0.16, d), base + Vector3.UP * (h + 0.18), col.lightened(0.04))
		if roof:
			b.roof(Vector3(w + 0.2, h * 0.3, d + 0.2), base + Vector3.UP * (h + 0.18 + h * 0.16), col.darkened(0.04))
	b.box(Vector3(w * 0.55, h * 0.85, d * 0.6), base, col.darkened(0.1), 0.0, true)


static func ruins(b: Landmarks, r: RandomNumberGenerator, n: int, center: Vector3, area: Vector2, col: Color, keep_clear := Rect2()) -> void:
	var placed := 0
	var tries := 0
	while placed < n and tries < n * 8:
		tries += 1
		var p := center + Vector3(r.randf_range(-area.x, area.x) * 0.5, 0, r.randf_range(-area.y, area.y) * 0.5)
		if keep_clear.size != Vector2.ZERO and keep_clear.has_point(Vector2(p.x, p.z)):
			continue
		if r.randf() < 0.55:
			b.cyl(0.32, 0.28, r.randf_range(0.6, 3.6), p, col.lerp(col.darkened(0.15), r.randf()), 10, true)
		else:
			b.box(Vector3(r.randf_range(1.5, 4.0), r.randf_range(0.4, 1.6), 0.6), p, col.darkened(0.08), r.randf_range(0, 180), true)
		placed += 1


## Zafer takı: iki ayak, kemer ve üstte yazıt bloğu (attika).
static func triumphal_arch(b: Landmarks, pos: Vector3, w: float, h: float, d: float, col: Color, rot := 0.0, three := false) -> void:
	var g := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(rot))
	var pier := w * (0.22 if three else 0.28)
	for s in [-1.0, 1.0]:
		b.box(Vector3(pier, h, d), pos + g * s * (w * 0.5 - pier * 0.5), col, rot, true)
	b.box(Vector3(w, h * 0.22, d), pos + Vector3.UP * h * 0.78, col, rot)
	b.box(Vector3(w * 1.02, h * 0.25, d * 1.02), pos + Vector3.UP * h, col.lightened(0.05), rot)


## Antik tiyatro: yarım daire basamaklı oturma (cavea), önde sahne binası.
static func theatre(b: Landmarks, pos: Vector3, r: float, col: Color, tiers := 6, stage := true, rot := 0.0) -> void:
	for t in tiers:
		var rr := r * (0.45 + 0.55 * t / maxf(1.0, tiers - 1.0))
		var n := 14 + t * 2
		for k in n + 1:
			var a := PI * k / n
			var p := Vector3(cos(a) * rr, 0, -sin(a) * rr).rotated(Vector3.UP, deg_to_rad(rot))
			b.box(Vector3(rr * PI / n + 0.15, 0.4 + t * 0.4, 0.9), pos + p, col.darkened(t * 0.02), rad_to_deg(-a) + 90.0 + rot, t == tiers - 1)
	if stage:
		var front := Vector3(0, 0, r * 0.12).rotated(Vector3.UP, deg_to_rad(rot))
		b.box(Vector3(r * 1.5, r * 0.3, 0.8), pos + front + Vector3(0, 0, 0.8).rotated(Vector3.UP, deg_to_rad(rot)), col.lightened(0.04), rot, true)


static func amphitheatre(b: Landmarks, pos: Vector3, rx: float, rz: float, h: float, col: Color, segs := 26) -> void:
	for k in segs:
		var a := TAU * k / segs
		var p := Vector3(cos(a) * rx, 0, sin(a) * rz)
		var seg := b.box(Vector3(TAU * (rx + rz) * 0.5 / segs + 0.1, h, 1.2), pos + p, col.darkened((k % 2) * 0.03), 0.0, true)
		seg.rotation.y = -a + PI / 2.0
		b.opening(0.8, h * 0.6, pos + p * 1.04 + Vector3.UP * 0.2, rad_to_deg(-a) + 90.0)
	b.floor_disc(minf(rx, rz) - 1.0, SAND.lightened(0.2), pos)


static func wall_line(b: Landmarks, a: Vector3, c: Vector3, h: float, t: float, col: Color, crenel := true, tower_every := 0.0, tower_w := 1.6) -> void:
	var dir := c - a
	var len := dir.length()
	var rot := rad_to_deg(atan2(dir.x, dir.z)) - 90.0
	var mid := (a + c) * 0.5
	b.box(Vector3(len, h, t), mid, col, rot, true)
	if crenel:
		b.crenels(len, h, mid, col, rot, t)
	if tower_every > 0.0:
		var n := int(len / tower_every)
		for k in n + 1:
			tower(b, a.lerp(c, float(k) / maxf(1.0, n)), tower_w, h * 1.35, col, "crenel", col, true)


static func minaret(b: Landmarks, pos: Vector3, h: float, col: Color, square := false, cap_col := SLATE, r := 0.45) -> void:
	if square:
		b.box(Vector3(r * 2.2, h, r * 2.2), pos, col, 0.0, true)
		b.box(Vector3(r * 2.6, 0.25, r * 2.6), pos + Vector3.UP * h * 0.82, col.lightened(0.08))
		b.box(Vector3(r * 1.3, h * 0.16, r * 1.3), pos + Vector3.UP * h, col)
		b.dome(r * 0.7, pos + Vector3.UP * h * 1.16, cap_col)
	else:
		b.cyl(r, r * 0.85, h, pos, col, 12, true)
		b.cyl(r * 1.35, r * 1.35, 0.22, pos + Vector3.UP * h * 0.78, col.lightened(0.08), 12)
		b.cone(r * 0.95, h * 0.28, pos + Vector3.UP * h, cap_col, 12)


static func pagoda(b: Landmarks, pos: Vector3, levels: int, base: float, col: Color, roof_col: Color, h_level := 1.5) -> void:
	var y := 0.0
	for k in levels:
		var s := base * (1.0 - 0.1 * k)
		b.box(Vector3(s * 0.7, h_level, s * 0.7), pos + Vector3.UP * y, col, 0.0, k == 0)
		y += h_level
		var eave := b.cyl(s * 0.75, s * 0.4, h_level * 0.35, pos + Vector3.UP * y, roof_col, 4)
		eave.rotation_degrees.y = 45
		y += h_level * 0.3
	b.cyl(0.08, 0.04, h_level * 1.6, pos + Vector3.UP * y, GOLD, 6)


static func torii(b: Landmarks, pos: Vector3, s: float, col := VERMILION, rot := 0.0) -> void:
	var g := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(rot))
	for side in [-1.0, 1.0]:
		b.cyl(0.22 * s, 0.2 * s, 3.4 * s, pos + g * side * 1.5 * s, col, 10, true)
	b.box(Vector3(4.4 * s, 0.3 * s, 0.4 * s), pos + Vector3.UP * 3.4 * s, BASALT, rot)
	b.box(Vector3(3.6 * s, 0.22 * s, 0.3 * s), pos + Vector3.UP * 2.8 * s, col, rot)


static func obelisk(b: Landmarks, pos: Vector3, h: float, col: Color, w := 0.0) -> void:
	var ww := w if w > 0.0 else h * 0.1
	b.cyl(ww * 0.72, ww * 0.5, h, pos, col, 4, true).rotation_degrees.y = 45
	b.cyl(ww * 0.36, 0.0, ww * 0.6, pos + Vector3.UP * h, col.lightened(0.1), 4).rotation_degrees.y = 45


## Basamaklı teraslar: halka hâlinde iç içe (r0'dan küçülerek). water = traverten havuzlu teraslar.
static func terraces(b: Landmarks, pos: Vector3, levels: int, r0: float, dr: float, step_h: float, col: Color, water_col := Color(0, 0, 0, 0)) -> void:
	for k in levels:
		var rr := r0 - dr * k
		b.cyl(rr, rr, step_h, pos + Vector3.UP * step_h * k, col.lerp(col.lightened(0.1), float(k) / levels), 24, true)
		if water_col.a > 0.0:
			water_disc(b, rr - 0.4, pos + Vector3.UP * (step_h * (k + 1) - 0.04), water_col)


## Kubbeli yapı (cami, türbe): kare gövde, kasnak, kubbe.
static func domed(b: Landmarks, pos: Vector3, w: float, h: float, dome_r: float, wall: Color, dome_col: Color, tall := 1.0) -> void:
	b.box(Vector3(w, h, w), pos, wall, 0.0, true)
	b.cyl(dome_r, dome_r, h * 0.2, pos + Vector3.UP * h, wall.lightened(0.05), 16)
	b.dome(dome_r, pos + Vector3.UP * h * 1.2, dome_col, tall)


## İran / Orta Asya taçkapısı (eyvan): yüksek dikdörtgen cephe, sivri kemerli derin niş, çinili kenar.
static func iwan(b: Landmarks, pos: Vector3, w: float, h: float, wall: Color, tile: Color, rot := 0.0) -> void:
	b.box(Vector3(w, h, 1.6), pos, wall, rot, true)
	var face := Vector3(0, 0, 0.83).rotated(Vector3.UP, deg_to_rad(rot))
	b.box(Vector3(w * 0.92, h * 0.94, 0.06), pos + face, tile, rot)
	b.opening(w * 0.55, h * 0.78, pos + face * 1.05, rot, DARK)


static func stairs(b: Landmarks, a: Vector3, c: Vector3, width: float, steps: int, col: Color) -> void:
	var dir := c - a
	var rot := rad_to_deg(atan2(dir.x, dir.z))
	for k in steps:
		var t := float(k) / steps
		var p := a.lerp(c, t)
		b.box(Vector3(width, maxf(0.15, (c.y - a.y) / steps), dir.length() / steps + 0.05), Vector3(p.x, a.y + (c.y - a.y) * t, p.z), col, rot)


## Kayalık yamaç: üst üste binmiş düzensiz bloklar (mağara ve kaya kiliseleri için).
static func cliff(b: Landmarks, pos: Vector3, w: float, h: float, d: float, col: Color, r: RandomNumberGenerator) -> void:
	var n := int(w / 2.2)
	for k in n:
		var x := -w * 0.5 + w * (k + 0.5) / n
		var hh := h * r.randf_range(0.85, 1.12)
		b.box(Vector3(w / n + 0.4, hh, d * r.randf_range(0.85, 1.1)), pos + Vector3(x, 0, r.randf_range(-0.3, 0.3)), col.lerp(col.darkened(0.12), r.randf()), r.randf_range(-4, 4), true)


static func figure(b: Landmarks, pos: Vector3, h: float, col: Color, seated := false) -> void:
	if seated:
		b.box(Vector3(h * 0.45, h * 0.45, h * 0.5), pos, col, 0.0, true)
		b.box(Vector3(h * 0.35, h * 0.4, h * 0.25), pos + Vector3(0, h * 0.45, -h * 0.1), col)
		b.ball(h * 0.11, pos + Vector3(0, h * 0.95, -h * 0.1), col)
	else:
		b.cyl(h * 0.14, h * 0.12, h * 0.75, pos, col, 8, true)
		b.ball(h * 0.12, pos + Vector3.UP * h * 0.86, col)
