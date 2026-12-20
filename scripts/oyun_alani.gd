# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Keşif sahnesinde miras alanları arasındaki çocuk oyunu alanları. Her alan tam bir mahalle oyun
# alanı gibi kurulur: çimen + sıkıştırılmış toprak zemin, ahşap çit ve giriş kemeri, renkli bayrak
# dizisi, gölge ağaçları, banklar, fener direği, tabela ve oyunun kendi düzeneği (tebeşir seksek
# çizimi, bilye halkası, bocce sahası, ip, lastik, uçurtmalar, mangala tahtası...).
# Çocukların duracağı yerler "kids" meta verisiyle döner: [{p, look, act}] (yerel koordinat).
# act: "hop" (seksek), "jump" (ip), "throw" (atış), "turn" (ip çeviren), "sit" (oturan), "kite", "idle".
class_name OyunAlani
extends RefCounted

const R := 9.5          # oyun alanı yarıçapı
const EARTH := Color("#cdb183")
const GRASS := Color("#7fa65a")
const WOOD := Color("#8a5a2b")
const WOOD_LIGHT := Color("#b07c45")
const CHALK := Color(0.97, 0.97, 0.94)
const PENNANTS := [Color("#c0392b"), Color("#f1c40f"), Color("#2e86c1"), Color("#27ae60"), Color("#e67e22"), Color("#8e44ad")]


static func build(game: Dictionary, front: Vector3) -> Node3D:
	var root := Node3D.new()
	root.rotation.y = atan2(front.x, front.z)
	var kind := str(game.get("tur", "isabet"))
	var id := str(game.get("id", ""))
	var kids: Array = []
	_ground(root)
	_fence(root)
	_gate(root)
	_bunting(root)
	_park(root, hash(id))
	_sign(root, game)
	match kind:
		"seksek":
			_hopscotch(root, kids)
		"isabet":
			_throwing(root, id, kids)
		"ritim":
			_rhythm(root, id, kids)
		"ucurtma":
			_kites(root, kids)
		"mangala":
			_board(root, kids)
	root.set_meta("kids", kids)
	return root


# --- ortak parçalar -------------------------------------------------------------------------

static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, hint := "plain") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Landmarks.mat(color, 0.9, false, hint)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_y := 0.0, hint := "plain") -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi := _part(parent, m, pos, color, hint)
	mi.rotation.y = rot_y
	return mi


static func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, color: Color, seg := 16) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = seg
	return _part(parent, m, pos, color)


static func _ball(parent: Node3D, r: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return _part(parent, m, pos, color)


## İnce tebeşir/boya çizgisi (iki nokta arası, zemine yatık).
static func _line(parent: Node3D, a: Vector3, b: Vector3, color := CHALK, w := 0.09) -> void:
	var d := b - a
	var mi := _box(parent, Vector3(w, 0.015, d.length()), (a + b) * 0.5, color, atan2(d.x, d.z))
	mi.material_override = Landmarks.mat(color, 0.9, true)


static func _ring_line(parent: Node3D, c: Vector3, r: float, color := CHALK, seg := 28, from := 0.0, to := TAU) -> void:
	for k in seg:
		var a0 := lerpf(from, to, float(k) / seg)
		var a1 := lerpf(from, to, float(k + 1) / seg)
		_line(parent, c + Vector3(sin(a0), 0, cos(a0)) * r, c + Vector3(sin(a1), 0, cos(a1)) * r, color)


static func _rect(parent: Node3D, center: Vector3, size: Vector2, color := CHALK) -> void:
	var hx := size.x / 2.0
	var hz := size.y / 2.0
	var p := [center + Vector3(-hx, 0, -hz), center + Vector3(hx, 0, -hz), center + Vector3(hx, 0, hz), center + Vector3(-hx, 0, hz)]
	for k in 4:
		_line(parent, p[k], p[(k + 1) % 4], color)


static func _ground(root: Node3D) -> void:
	var grass := CylinderMesh.new()
	grass.top_radius = R + 1.6
	grass.bottom_radius = R + 1.8
	grass.height = 0.1
	grass.radial_segments = 48
	_part(root, grass, Vector3(0, 0.05, 0), GRASS, "floor")
	var earth := CylinderMesh.new()
	earth.top_radius = R - 1.0
	earth.bottom_radius = R - 0.9
	earth.height = 0.12
	earth.radial_segments = 48
	_part(root, earth, Vector3(0, 0.08, 0), EARTH, "path")
	# Girişten içeri taş yol
	for k in 4:
		_box(root, Vector3(1.1, 0.05, 0.7), Vector3(0, 0.12, R - 0.6 + k * 0.85), Color("#bdb2a0"), 0.0, "path")


static func _fence(root: Node3D) -> void:
	var n := 30
	for k in n:
		var a := TAU * k / n
		if absf(wrapf(a, -PI, PI)) < 0.22:
			continue   # giriş açıklığı (ön taraf)
		var p := Vector3(sin(a), 0, cos(a)) * R
		_box(root, Vector3(0.16, 1.0, 0.16), p + Vector3(0, 0.5, 0), WOOD)
		_box(root, Vector3(0.08, 0.14, 0.18), p + Vector3(0, 1.05, 0), WOOD_LIGHT)
		var a2 := a + TAU / n
		if absf(wrapf(a2, -PI, PI)) < 0.22:
			continue
		var q := Vector3(sin(a2), 0, cos(a2)) * R
		for y in [0.45, 0.82]:
			var mid := (p + q) * 0.5 + Vector3(0, y, 0)
			_box(root, Vector3(0.06, 0.1, p.distance_to(q)), mid, WOOD_LIGHT, atan2(q.x - p.x, q.z - p.z))


static func _gate(root: Node3D) -> void:
	for x in [-1.7, 1.7]:
		_box(root, Vector3(0.28, 3.0, 0.28), Vector3(x, 1.5, R), WOOD)
		_ball(root, 0.2, Vector3(x, 3.1, R), WOOD_LIGHT)
	_box(root, Vector3(4.0, 0.3, 0.34), Vector3(0, 2.75, R), WOOD)
	_box(root, Vector3(3.6, 0.12, 0.2), Vector3(0, 2.4, R), WOOD_LIGHT)


static func _bunting(root: Node3D) -> void:
	# Kemerden arkadaki direklere uzanan iki sıra bayrakçık
	for side in [-1.0, 1.0]:
		var a := Vector3(side * 1.7, 2.9, R)
		var b := Vector3(side * R * 0.8, 3.0, -R * 0.35)
		_box(root, Vector3(0.14, 3.2, 0.14), Vector3(b.x, 1.6, b.z), WOOD)
		var flags := 9
		for k in flags + 1:
			var t := float(k) / flags
			var p := a.lerp(b, t) - Vector3(0, sin(PI * t) * 0.55, 0)
			if k < flags:
				var q := a.lerp(b, float(k + 1) / flags) - Vector3(0, sin(PI * float(k + 1) / flags) * 0.55, 0)
				var d := q - p
				var cord := _box(root, Vector3(0.025, 0.025, d.length()), (p + q) * 0.5, Color("#f3ead6"), atan2(d.x, d.z))
				cord.rotation.x = -asin(clampf(d.y / maxf(d.length(), 0.001), -1, 1))
				var flag := PrismMesh.new()
				flag.size = Vector3(0.42, 0.5, 0.02)
				var f := _part(root, flag, (p + q) * 0.5 - Vector3(0, 0.28, 0), PENNANTS[k % PENNANTS.size()])
				f.rotation = Vector3(PI, atan2(d.x, d.z) + PI / 2.0, 0)
				f.material_override = Landmarks.mat(PENNANTS[k % PENNANTS.size()], 0.9, true)


static func _tree(root: Node3D, p: Vector3, s: float) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18 * s
	trunk.bottom_radius = 0.26 * s
	trunk.height = 2.4 * s
	_part(root, trunk, p + Vector3(0, 1.2 * s, 0), Color("#6b4a2e"))
	for k in 4:
		var off := Vector3(sin(k * 1.9) * 0.7, 2.6 + (k % 2) * 0.6, cos(k * 1.9) * 0.7) * s
		_ball(root, (1.1 - k * 0.08) * s, p + off, Color("#4f7f3a").lerp(Color("#6f9e45"), k / 4.0))


static func _bench(root: Node3D, p: Vector3, rot: float) -> void:
	var b := Node3D.new()
	b.position = p
	b.rotation.y = rot
	root.add_child(b)
	_box(b, Vector3(1.8, 0.08, 0.45), Vector3(0, 0.48, 0), WOOD_LIGHT)
	_box(b, Vector3(1.8, 0.4, 0.07), Vector3(0, 0.78, -0.22), WOOD_LIGHT)
	for x in [-0.75, 0.75]:
		_box(b, Vector3(0.08, 0.48, 0.4), Vector3(x, 0.24, 0), Color("#3d3a37"))


static func _lamp(root: Node3D, p: Vector3) -> void:
	_cyl(root, 0.07, 3.2, p + Vector3(0, 1.6, 0), Color("#2f3437"))
	_box(root, Vector3(0.36, 0.42, 0.36), p + Vector3(0, 3.35, 0), Color("#2f3437"))
	var glass := _box(root, Vector3(0.28, 0.32, 0.28), p + Vector3(0, 3.35, 0), Color("#f7e3a1"))
	glass.material_override = Landmarks.mat(Color("#f7e3a1"), 0.9, true)
	var cap := PrismMesh.new()
	cap.size = Vector3(0.5, 0.22, 0.5)
	_part(root, cap, p + Vector3(0, 3.67, 0), Color("#2f3437"))


static func _park(root: Node3D, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# Arka yayda gölge ağaçları, yanlarda bank ve fener
	for a in [2.35, 2.9, 3.45, 3.95]:
		var ang: float = a + rng.randf_range(-0.12, 0.12)
		_tree(root, Vector3(sin(ang), 0, cos(ang)) * (R + 0.9), rng.randf_range(0.9, 1.2))
	for side in [-1.0, 1.0]:
		var ang: float = side * 1.35
		_bench(root, Vector3(sin(ang), 0, cos(ang)) * (R - 1.6), ang + PI)
		var la: float = side * 0.75
		_lamp(root, Vector3(sin(la), 0, cos(la)) * (R - 0.7))
	# Su içme çeşmesi
	var fa := -2.0
	var fp := Vector3(sin(fa), 0, cos(fa)) * (R - 1.4)
	_box(root, Vector3(0.5, 0.95, 0.5), fp + Vector3(0, 0.48, 0), Color("#a8a39a"))
	_cyl(root, 0.32, 0.08, fp + Vector3(0, 1.0, 0), Color("#7d8a90"))


static func _sign(root: Node3D, game: Dictionary) -> void:
	var x := -4.8
	var z := R + 0.6
	_box(root, Vector3(0.16, 2.6, 0.16), Vector3(x - 1.4, 1.3, z), WOOD)
	_box(root, Vector3(0.16, 2.6, 0.16), Vector3(x + 1.4, 1.3, z), WOOD)
	var board := _box(root, Vector3(3.2, 1.2, 0.12), Vector3(x, 2.1, z + 0.05), Color("#f1e0b8"))
	board.material_override = Landmarks.mat(Color("#f1e0b8"), 0.9, true)
	var label := Label3D.new()
	var local_name := str(game.get("yerel_ad", ""))
	label.text = "Çocuk oyunu\n%s%s" % [str(game.get("ad", "")), ("\n(%s)" % local_name) if local_name != "" and not str(game.get("ad", "")).contains(local_name) else ""]
	label.font = JournalTheme.font("Bold")
	label.font_size = 56
	label.pixel_size = 0.0052
	label.modulate = Color("#30271d")
	label.outline_size = 0
	label.width = 580
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector3(x, 2.1, z + 0.13)
	root.add_child(label)


# --- oyun düzenekleri -----------------------------------------------------------------------

## Seksek: tebeşirle çizilmiş klasik plan (1-2-3, 4-5 çift, 6, 7-8 çift, yarım daire "cennet").
static func _hopscotch(root: Node3D, kids: Array) -> void:
	var s := 1.15
	var y := 0.155
	var z0 := 4.6
	var cells := [[0, 0], [0, 1], [0, 2], [-0.5, 3], [0.5, 3], [0, 4], [-0.5, 5], [0.5, 5]]
	for i in cells.size():
		var c := Vector3(cells[i][0] * s, y, z0 - cells[i][1] * s)
		_rect(root, c, Vector2(s, s))
		var n := Label3D.new()
		n.text = str(i + 1)
		n.font_size = 110
		n.pixel_size = 0.006
		n.modulate = CHALK
		n.outline_size = 0
		n.rotation_degrees.x = -90
		n.position = c + Vector3(0, 0.01, 0)
		root.add_child(n)
	_ring_line(root, Vector3(0, y, z0 - 5.5 * s), s, CHALK, 14, PI / 2.0, PI * 1.5)
	_line(root, Vector3(-0.8, y, z0 + 1.4), Vector3(0.8, y, z0 + 1.4))   # başlama çizgisi
	_ball(root, 0.16, Vector3(0.05, 0.22, z0 - 3 * s - 0.5 * s), Color("#6f6a66"))   # taş 4. karede
	_ball(root, 0.14, Vector3(1.6, 0.2, z0 + 1.8), Color("#8a837b"))
	# İkinci, renkli tebeşirle çizilmiş küçük seksek (oyun alanı dolu görünsün)
	for k in 6:
		_rect(root, Vector3(-4.2, y, 2.0 - k * 1.0), Vector2(1.0, 1.0), Color("#f4a6b8"))
	kids.append({"p": Vector3(0, 0, z0 - 2 * s), "look": Vector3(0, 0, -5), "act": "hop"})
	kids.append({"p": Vector3(1.1, 0, z0 + 1.6), "look": Vector3(0, 0, 0), "act": "idle"})
	kids.append({"p": Vector3(-1.2, 0, z0 + 1.7), "look": Vector3(0, 0, 0), "act": "idle"})
	kids.append({"p": Vector3(-4.2, 0, 0.0), "look": Vector3(-4.2, 0, -5), "act": "hop"})


## Atış/isabet oyunları: misket halkası, bocce/petank sahası, kestane, şişe kapağı pisti, gilli-danda, gena.
static func _throwing(root: Node3D, id: String, kids: Array) -> void:
	var y := 0.155
	var colors := [Color("#3b6d8f"), Color("#c0523e"), Color("#d8b13a"), Color("#3c7a55"), Color("#8e44ad"), Color("#e67e22")]
	if id.contains("bocce") or id.contains("petanque"):
		# Çakıllı dikdörtgen saha, tahta kenarlık, küçük hedef top ve iki takımın topları
		_box(root, Vector3(4.0, 0.06, 11.0), Vector3(0, 0.15, 0), Color("#d9cfb8"), 0.0, "path")
		for x in [-2.05, 2.05]:
			_box(root, Vector3(0.12, 0.25, 11.2), Vector3(x, 0.25, 0), WOOD_LIGHT)
		for z in [-5.55, 5.55]:
			_box(root, Vector3(4.2, 0.25, 0.12), Vector3(0, 0.25, z), WOOD_LIGHT)
		_ball(root, 0.07, Vector3(0.2, 0.25, -3.0), Color("#f2d04a"))
		for k in 6:
			_ball(root, 0.16, Vector3(-0.6 + (k % 3) * 0.5 + sin(k) * 0.3, 0.33, -3.4 + int(k / 3) * 0.9), Color("#b0392f") if k % 2 == 0 else Color("#2f5f8f"))
		_ring_line(root, Vector3(0, y + 0.04, 4.3), 0.35)
		kids.append({"p": Vector3(0, 0, 4.3), "look": Vector3(0, 0, -3), "act": "throw"})
		kids.append({"p": Vector3(1.4, 0, 3.6), "look": Vector3(0, 0, -3), "act": "idle"})
		kids.append({"p": Vector3(-1.5, 0, -3.8), "look": Vector3(0, 0, -3), "act": "idle"})
		kids.append({"p": Vector3(-3.2, 0, 1.0), "look": Vector3(0, 0, 0), "act": "sit"})
		return
	if id.contains("chapas"):
		# Tebeşirle çizilmiş kıvrımlı yarış pisti ve şişe kapakları
		var prev := Vector3.ZERO
		for k in 26:
			var t := float(k) / 25.0
			var c := Vector3(sin(t * TAU * 1.5) * 3.0, y, lerpf(4.5, -4.5, t))
			if k > 0:
				var side := Vector3(c.z - prev.z, 0, prev.x - c.x).normalized() * 0.6
				_line(root, prev + side, c + side)
				_line(root, prev - side, c - side)
			prev = c
		for k in 5:
			var cap := _cyl(root, 0.14, 0.05, Vector3(sin(k * 0.7) * 1.5, 0.19, 3.8 - k * 0.6), colors[k], 12)
			cap.rotation.y = k
		for side in [-1.0, 1.0]:
			kids.append({"p": Vector3(side * 1.2, 0, 4.4), "look": Vector3(0, 0, 3.5), "act": "throw"})
		kids.append({"p": Vector3(2.8, 0, 0.0), "look": Vector3(0, 0, 0), "act": "idle"})
		return
	if id.contains("conkers"):
		# İki çocuk iple kestane sallıyor; yerde kestane sepeti
		for side in [-1.0, 1.0]:
			kids.append({"p": Vector3(side * 0.9, 0, 0.0), "look": Vector3(-side, 0, 0), "act": "throw"})
			_ball(root, 0.12, Vector3(side * 0.35, 1.0, 0.0), Color("#7a3e1d"))
			_box(root, Vector3(0.02, 0.5, 0.02), Vector3(side * 0.35, 1.3, 0.0), Color("#efe6d2"))
		_cyl(root, 0.4, 0.4, Vector3(2.5, 0.35, 2.0), Color("#a8743d"))
		for k in 8:
			_ball(root, 0.1, Vector3(2.3 + (k % 3) * 0.18, 0.58, 1.85 + int(k / 3) * 0.16), Color("#7a3e1d"))
		_tree(root, Vector3(-3.5, 0, -3.5), 1.4)   # at kestanesi ağacı
		kids.append({"p": Vector3(0, 0, 2.2), "look": Vector3(0, 0, 0), "act": "idle"})
		return
	if id.contains("gillidanda") or id.contains("alakdolak"):
		# Yerde küçük çukur, üstünde kısa çubuk (gilli / alak), elde uzun sopa (danda / dolak)
		_box(root, Vector3(0.5, 0.02, 0.18), Vector3(0, 0.15, 2.5), Color("#4b3a28"))
		var gilli := _box(root, Vector3(0.06, 0.06, 0.32), Vector3(0, 0.24, 2.5), Color("#c79a5b"), PI / 2.0)
		gilli.rotation.z = 0.25
		_box(root, Vector3(0.06, 0.06, 1.1), Vector3(0.7, 0.18, 3.2), WOOD, 0.4)
		_ring_line(root, Vector3(0, y, 2.5), 1.6)
		for k in 4:
			_line(root, Vector3(-3 + k * 2, y, -4.0), Vector3(-2.4 + k * 2, y, -4.0))
		kids.append({"p": Vector3(0.4, 0, 3.1), "look": Vector3(0, 0, -4), "act": "throw"})
		kids.append({"p": Vector3(-2.0, 0, -4.5), "look": Vector3(0, 0, 3), "act": "idle"})
		kids.append({"p": Vector3(2.2, 0, -4.2), "look": Vector3(0, 0, 3), "act": "idle"})
		return
	if id.contains("gena"):
		# Gena (Etiyopya hokeyi): iki kale, kıvrık sopalar, tahta top
		for z in [-5.0, 5.0]:
			for x in [-1.0, 1.0]:
				_box(root, Vector3(0.12, 0.9, 0.12), Vector3(x, 0.45, z), WOOD)
			_box(root, Vector3(2.1, 0.1, 0.1), Vector3(0, 0.9, z), WOOD)
		_line(root, Vector3(-4, y, 0), Vector3(4, y, 0))
		_ball(root, 0.12, Vector3(0.2, 0.27, 0.3), Color("#c79a5b"))
		for side in [-1.0, 1.0]:
			var stick := _box(root, Vector3(0.06, 0.06, 1.2), Vector3(side * 0.8, 0.45, side * 0.6), WOOD, side * 0.5)
			stick.rotation.x = 0.9
			kids.append({"p": Vector3(side * 0.9, 0, side * 0.9), "look": Vector3(0, 0, 0), "act": "throw"})
		kids.append({"p": Vector3(0, 0, -4.4), "look": Vector3(0, 0, 0), "act": "idle"})
		kids.append({"p": Vector3(0, 0, 4.4), "look": Vector3(0, 0, 0), "act": "idle"})
		return
	# Varsayılan: misket (bilye). Tebeşir halka, içinde dizili bilyeler, atış çizgisi ve çukur (kale).
	var c := Vector3(0, y, -1.0)
	_ring_line(root, c, 2.0)
	_ring_line(root, c, 0.35, Color("#e8d7b0"), 12)
	for k in 9:
		var ang := TAU * k / 9.0
		_ball(root, 0.09, c + Vector3(sin(ang) * 1.1, 0.07, cos(ang) * 1.1), colors[k % colors.size()])
	_line(root, Vector3(-1.8, y, 3.6), Vector3(1.8, y, 3.6))
	_cyl(root, 0.22, 0.03, Vector3(3.0, 0.15, -3.0), Color("#5c432a"))
	kids.append({"p": Vector3(0.2, 0, 3.9), "look": c, "act": "throw"})
	kids.append({"p": Vector3(-2.6, 0, -0.6), "look": c, "act": "idle"})
	kids.append({"p": Vector3(2.5, 0, -1.6), "look": c, "act": "idle"})


## Ritim oyunları: uzun ip (iki çeviren + atlayan), lastik (Gummitwist) ya da tüylü top (Jianzi).
static func _rhythm(root: Node3D, id: String, kids: Array) -> void:
	if id.contains("gummitwist"):
		# İki çocuğun bacaklarına gerilmiş uzun lastik, ortada atlayan
		for x in [-2.0, 2.0]:
			kids.append({"p": Vector3(x, 0, 0), "look": Vector3(0, 0, 0), "act": "idle"})
		for z in [-0.18, 0.18]:
			_box(root, Vector3(3.8, 0.03, 0.03), Vector3(0, 0.45, z), Color("#e74c3c"))
		kids.append({"p": Vector3(0, 0, 0.0), "look": Vector3(0, 0, 4), "act": "jump"})
		kids.append({"p": Vector3(0.5, 0, 3.0), "look": Vector3(0, 0, 0), "act": "idle"})
		return
	if id.contains("jianzi"):
		# Halka şeklinde duran çocuklar, havada tüylü top
		for k in 4:
			var ang := TAU * k / 4.0 + 0.4
			kids.append({"p": Vector3(sin(ang), 0, cos(ang)) * 2.0, "look": Vector3.ZERO, "act": "jump" if k == 0 else "idle"})
		var shuttle := Node3D.new()
		shuttle.position = Vector3(0.2, 2.4, 0.1)
		root.add_child(shuttle)
		_cyl(shuttle, 0.1, 0.06, Vector3.ZERO, Color("#c0392b"))
		for k in 4:
			var f := _box(shuttle, Vector3(0.05, 0.35, 0.02), Vector3(sin(k * 1.57) * 0.05, 0.2, cos(k * 1.57) * 0.05), PENNANTS[k])
			f.rotation.z = 0.2 * (k - 1.5)
		_ring_line(root, Vector3(0, 0.155, 0), 2.6)
		return
	# Uzun ip: iki çocuk çeviriyor, ortada atlayan, sırada bekleyen
	for x in [-2.6, 2.6]:
		kids.append({"p": Vector3(x, 0, 0), "look": Vector3(0, 0, 0), "act": "turn"})
	var n := 26
	for i in n:
		var t := float(i) / (n - 1)
		var x := lerpf(-2.3, 2.3, t)
		var seg := SphereMesh.new()
		seg.radius = 0.05
		seg.height = 0.1
		seg.radial_segments = 8
		seg.rings = 4
		_part(root, seg, Vector3(x, 0.95 + sin(PI * t) * 1.5, -sin(PI * t) * 0.3), Color("#d8642c"))
	kids.append({"p": Vector3(0, 0, 0), "look": Vector3(0, 0, 4), "act": "jump"})
	kids.append({"p": Vector3(-0.6, 0, 2.6), "look": Vector3(0, 0, 0), "act": "idle"})
	kids.append({"p": Vector3(0.6, 0, 3.1), "look": Vector3(0, 0, 0), "act": "idle"})


## Uçurtma: açık çayır, gökte üç uçurtma ve elle tutulan ipler, yerde makara.
static func _kites(root: Node3D, kids: Array) -> void:
	var spots := [Vector3(-2.5, 0, 2.0), Vector3(0.5, 0, 3.0), Vector3(3.0, 0, 1.0)]
	for k in spots.size():
		var hand: Vector3 = spots[k] + Vector3(0, 1.0, 0)
		var sky := Vector3(spots[k].x * 1.6 + 1.0, 9.0 + k * 1.3, -6.0 - k * 1.5)
		kids.append({"p": spots[k], "look": sky, "act": "kite"})
		var kite := Node3D.new()
		kite.position = sky
		kite.rotation_degrees = Vector3(-20, 0, 45)
		root.add_child(kite)
		var cols := [PENNANTS[k], PENNANTS[(k + 2) % 6], PENNANTS[(k + 4) % 6], CHALK]
		for q in 4:
			var mi := _box(kite, Vector3(0.65, 0.65, 0.03), Vector3((q % 2 - 0.5) * 0.65, (int(q / 2) - 0.5) * 0.65, 0), cols[q])
			mi.material_override = Landmarks.mat(cols[q], 0.9, true)
		# İp (noktalarla) ve kuyruk
		var steps := 22
		for i in steps:
			var t := float(i) / steps
			var p := hand.lerp(sky, t) - Vector3(0, sin(PI * t) * 0.8, 0)
			_ball(root, 0.025, p, Color("#efe6d2"))
		for i in 6:
			_ball(root, 0.08, sky + Vector3(0.15 * i, -0.6 - i * 0.35, 0.1 * i), cols[i % 3])
	_cyl(root, 0.18, 0.3, Vector3(1.6, 0.25, 3.6), WOOD_LIGHT)
	kids.append({"p": Vector3(-4.0, 0, -1.0), "look": Vector3(0, 8, -8), "act": "idle"})


## Mangala ailesi (Mangala, Mankala, Gebeta, Bao, Pallanguzhi): hasır üstünde oyma tahta, taşlar dolu.
static func _board(root: Node3D, kids: Array) -> void:
	var mat_color := Color("#d6b46a")
	_box(root, Vector3(4.2, 0.03, 3.2), Vector3(0, 0.16, -0.5), mat_color, 0.0, "floor")
	for k in 6:
		_box(root, Vector3(4.2, 0.035, 0.08), Vector3(0, 0.17, -1.9 + k * 0.55), mat_color.darkened(0.2))
	_box(root, Vector3(3.0, 0.22, 1.2), Vector3(0, 0.29, -0.5), Color("#8b5a2b"))
	var stones := [Color("#e8e2d0"), Color("#7d8a90"), Color("#c0523e"), Color("#3b6d8f")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for row in 2:
		for i in 6:
			var c := Vector3(-1.05 + i * 0.42, 0.41, -0.74 + row * 0.48)
			_cyl(root, 0.16, 0.03, c, Color("#4a2d14"))
			for s in 4:
				_ball(root, 0.045, c + Vector3(rng.randf_range(-0.07, 0.07), 0.03, rng.randf_range(-0.07, 0.07)), stones[rng.randi() % 4])
	for x in [-1.33, 1.33]:
		_box(root, Vector3(0.24, 0.03, 0.86), Vector3(x, 0.41, -0.5), Color("#4a2d14"))
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.9, 0.12, 0.9), Vector3(0, 0.22, -0.5 + side * 1.25), Color("#b5523b"))   # minder
		kids.append({"p": Vector3(0, 0, -0.5 + side * 1.25), "look": Vector3(0, 0, -0.5), "act": "sit"})
	kids.append({"p": Vector3(1.9, 0, 1.0), "look": Vector3(0, 0, -0.5), "act": "idle"})
	# Yanda ikinci, boş tahta: oyuncu burada oynayacak
	_box(root, Vector3(2.4, 0.18, 1.0), Vector3(-0.2, 0.25, 3.2), Color("#8b5a2b"))
	for row in 2:
		for i in 6:
			_cyl(root, 0.13, 0.03, Vector3(-1.05 + i * 0.34, 0.35, 3.0 + row * 0.4), Color("#4a2d14"))
