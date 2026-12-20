# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Landmarks: miras alanlarının basit 3D modelleri (minyatür park ölçeğinde, 1 birim = 1 metre).
# Modeller hazır dosya değil; kutu, silindir, koni, kubbe gibi parçalardan kodla kurulur.
# Böylece lisans sorunu yoktur ve ekip parçaları değiştirerek modeli geliştirebilir.
#
# Kullanım:  var node := Landmarks.build("pisa")      # alanın kimliği (data/miras_alanlari.csv → id)
#   - Model, zemin ortası (0,0,0) olacak şekilde kurulur; ön yüzü +Z yönüne bakar.
#   - Modeli olmayan alanlara genel bir anıt (dikili taş + sütunlar) konur.
#   - Yeni bir model eklemek için aşağıya  func _m_<id>() -> void:  yazın.
#   - Giriş yapıları: Landmarks.build_entry("havalimani" | "sinir_kapisi" | "gar" | "liman").
# Modeller gerçeğin sadeleştirilmiş, küçültülmüş hâlidir; oranlar birebir değildir.
class_name Landmarks
extends RefCounted

static var _regional_models := preload("res://scripts/landmark_regions.gd").new()
## Öğrenci listesindeki alanların alana özgü modelleri (Faz 5, 2026-12-20).
static var _site_models: Array = [
	load("res://scripts/landmark_sites_avrupa.gd").new(),
	load("res://scripts/landmark_sites_afrika_asya.gd").new(),
]

static var _mats: Dictionary = {}

var root: Node3D
var _body: StaticBody3D
var _hint := ""   # _add için doku ipucu (roof/floor)

# Sık kullanılan renkler
const ROME_TOWNHOUSE := preload("res://scenes/explore/props/rome_townhouse.tscn")
const TRAVERTEN := Color(0.86, 0.79, 0.64)
const MERMER := Color(0.95, 0.93, 0.88)
const TUGLA := Color(0.72, 0.39, 0.27)
const KIREMIT := Color(0.78, 0.36, 0.22)
const KOYU := Color(0.16, 0.13, 0.12)
const TAS := Color(0.68, 0.64, 0.58)
const KUMTASI := Color(0.8, 0.69, 0.5)
const SU := Color(0.22, 0.52, 0.72)
const CIMEN := Color(0.42, 0.66, 0.32)
const YAPRAK := Color(0.22, 0.45, 0.22)


static func has_model(id: String) -> bool:
	return Landmarks.new().has_method("_m_" + id) or _regional_models.has_method("build_" + id) or _site_model(id) != null


static func build(id: String, profile := "") -> Node3D:
	var b := Landmarks.new()
	b._begin("Model_" + id)
	if b.has_method("_m_" + id):
		b.call("_m_" + id)
		if b.has_method("_d_" + id):   # ayrıntılar (saçak, pencere, sütun başlığı…)
			b.call("_d_" + id)
	elif _regional_models.has_method("build_" + id):
		_regional_models.call("build_" + id, b)
	elif _site_model(id) != null:
		_site_model(id).call("build_" + id, b)
	elif profile != "":
		preload("res://scripts/heritage_profiles.gd").build(b, profile, id)
	else:
		b._m_genel()
	return b.root


static func _site_model(id: String) -> Object:
	for m in _site_models:
		if m != null and m.has_method("build_" + id):
			return m
	return null


static func build_entry(kind: String, vehicle_id := "") -> Node3D:
	var b := Landmarks.new()
	b._begin("Giris_" + kind)
	if b.has_method("_e_" + kind):
		b.call("_e_" + kind)
	else:
		b._e_havalimani()
	match kind:
		"liman":
			b._arrival_vehicle("gemi", Vector3(7.9, -0.32, 9.0), 0.0, 2.1, Vector3(4.7, 5.0, 16.6))
		"gar":
			var rail_id := "hizli_tren" if vehicle_id == "hizli_tren" else "tren"
			b._arrival_vehicle(rail_id, Vector3(0, 0.13, 0.5), 90.0, 2.4, Vector3(3.3, 4.1, 18.5))
		"sinir_kapisi":
			b._arrival_vehicle("otobus", Vector3(3.1, 0.1, -7.5), 0.0, 1.4, Vector3(2.6, 3, 10))
		_:
			b._arrival_vehicle("ucak", Vector3(-7.0, 0.15, 3.0), 82.0, 1.7, Vector3(2.4, 2.6, 11.0))
	return b.root


func _arrival_vehicle(id: String, at: Vector3, yaw: float, scale_factor: float, collision_size: Vector3) -> void:
	var vehicle := TravelModels.build(id)
	vehicle.position = at
	vehicle.scale = Vector3.ONE * scale_factor
	vehicle.rotation_degrees.y = yaw
	root.add_child(vehicle)
	_collider_box(collision_size, at + Vector3.UP * (collision_size.y * 0.5), yaw)


func _begin(name: String) -> void:
	root = Node3D.new()
	root.name = name
	_body = StaticBody3D.new()
	_body.name = "Carpisma"
	root.add_child(_body)


# --- Yardımcı parçalar ---------------------------------------------------------------

## hint: "roof" (çatı, kubbe, külah), "floor" (meydan), "path" (patika) → doku seçimine yardım eder.
static func mat(c: Color, rough := 0.85, unshaded := false, hint := "") -> StandardMaterial3D:
	var key := c.to_html() + str(rough) + str(unshaded) + hint
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if not unshaded:
			Dokular.apply(m, Dokular.kind_for(c, hint))
		_mats[key] = m
	return _mats[key]


func _add(mesh: Mesh, pos: Vector3, color: Color, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, 0.85, false, _hint)
	mi.position = pos
	mi.rotation_degrees = rot
	(parent if parent else root).add_child(mi)
	return mi


## Kutu. pos = kutunun TABAN ortası. solid = içinden geçilemez.
func box(size: Vector3, pos: Vector3, color: Color, rot_y := 0.0, solid := false, parent: Node3D = null) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi := _add(m, pos + Vector3(0, size.y / 2.0, 0), color, Vector3(0, rot_y, 0), parent)
	if solid:
		_collider_box(size, mi.position, rot_y)
	return mi


func _collider_box(size: Vector3, center: Vector3, rot_y := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = center
	cs.rotation_degrees.y = rot_y
	_body.add_child(cs)


## Silindir (alt yarıçap, üst yarıçap). pos = taban ortası.
func cyl(r_bottom: float, r_top: float, h: float, pos: Vector3, color: Color, seg := 24, solid := false, parent: Node3D = null) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r_bottom
	m.top_radius = r_top
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	var mi := _add(m, pos + Vector3(0, h / 2.0, 0), color, Vector3.ZERO, parent)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = maxf(r_bottom, r_top)
		sh.height = h
		cs.shape = sh
		cs.position = mi.position
		_body.add_child(cs)
	return mi


func cone(r: float, h: float, pos: Vector3, color: Color, seg := 16, parent: Node3D = null) -> MeshInstance3D:
	_hint = "roof"
	var mi := cyl(r, 0.0, h, pos, color, seg, false, parent)
	_hint = ""
	return mi


## Yarım küre kubbe. pos = kubbenin oturduğu daire ortası. tall > 1 sivri kubbe.
func dome(r: float, pos: Vector3, color: Color, tall := 1.0, parent: Node3D = null) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.is_hemisphere = true
	m.radial_segments = 32
	m.rings = 14
	_hint = "roof"
	var mi := _add(m, pos, color, Vector3.ZERO, parent)
	_hint = ""
	mi.scale = Vector3(1, tall, 1)
	return mi


func ball(r: float, pos: Vector3, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return _add(m, pos, color, Vector3.ZERO, parent)


## Beşik çatı (üçgen prizma). size.x = genişlik (eğimli yön), size.z = uzunluk.
func roof(size: Vector3, pos: Vector3, color: Color, rot_y := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var m := PrismMesh.new()
	m.size = size
	_hint = "roof"
	var mi := _add(m, pos + Vector3(0, size.y / 2.0, 0), color, Vector3(0, rot_y, 0), parent)
	_hint = ""
	return mi


## Kemerli duvar: ayaklar arasında yarım daire kemerler. Duvar X ekseni boyunca uzanır, ortası pos.
## Kemerin üstündeki dolgu ince dilimlerle yapılır. solid = ayaklar içinden geçilemez.
func arcade(length: float, height: float, depth: float, span: float, pier: float, spring: float,
		pos: Vector3, color: Color, rot_y := 0.0, solid := true) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y
	root.add_child(g)
	var n := maxi(1, int(round((length - pier) / (span + pier))))
	var step := (length - pier) / n
	var real_span := step - pier
	var r := real_span / 2.0
	var x0 := -length / 2.0
	for i in n + 1:
		var px := x0 + pier / 2.0 + i * step
		box(Vector3(pier, height, depth), Vector3(px, 0, 0), color, 0.0, false, g)
		if solid:
			var c := g.position + Vector3(px, height / 2.0, 0).rotated(Vector3.UP, deg_to_rad(rot_y))
			_collider_box(Vector3(pier, height, depth), c, rot_y)
		if i == n:
			break
		var cx := px + pier / 2.0 + r
		var slices := 8
		for s in slices:
			var sx := -r + (s + 0.5) * real_span / slices
			var under := spring + sqrt(maxf(0.0, r * r - sx * sx))
			if under < height:
				box(Vector3(real_span / slices + 0.02, height - under, depth), Vector3(cx + sx, under, 0), color, 0.0, false, g)
	return g


## Ağaç (yuvarlak taçlı) ve servi.
func tree(pos: Vector3, h := 3.0, color := YAPRAK) -> void:
	cyl(0.15, 0.12, h * 0.45, pos, Color(0.42, 0.29, 0.17), 6)
	ball(h * 0.32, pos + Vector3(0, h * 0.62, 0), color)


func cypress(pos: Vector3, h := 6.0) -> void:
	cyl(0.12, 0.1, 0.6, pos, Color(0.4, 0.28, 0.16), 6)
	var m := SphereMesh.new()
	m.radius = 0.6
	m.height = h
	m.radial_segments = 10
	m.rings = 6
	_add(m, pos + Vector3(0, h / 2.0 + 0.3, 0), Color(0.16, 0.32, 0.18))


## Taş zemin (meydan).
func floor_disc(r: float, color: Color, pos := Vector3.ZERO) -> void:
	_hint = "floor"
	cyl(r, r, 0.06, pos + Vector3(0, 0.01, 0), color, 40)
	_hint = ""


func floor_rect(size: Vector2, pos: Vector3, color: Color, rot_y := 0.0) -> void:
	_hint = "floor"
	box(Vector3(size.x, 0.06, size.y), pos + Vector3(0, 0.01, 0), color, rot_y)
	_hint = ""


## Bir duvarın önüne koyu pencere / kapı açıklığı (yarım daire kemerli).
func opening(w: float, h: float, pos: Vector3, rot_y := 0.0, color := KOYU, parent: Node3D = null) -> void:
	box(Vector3(w, h - w / 2.0, 0.08), pos, color, rot_y, false, parent)
	var m := CylinderMesh.new()
	m.top_radius = w / 2.0
	m.bottom_radius = w / 2.0
	m.height = 0.08
	m.radial_segments = 12
	var mi := _add(m, pos + Vector3(0, h - w / 2.0, 0), color, Vector3(90, rot_y, 0), parent)


# --- Ayrıntı yardımcıları ------------------------------------------------------------------

## Yerel bir düzen içinde (merkez c, Y ekseninde rot derece) kutu.
func lbox(size: Vector3, c: Vector3, local: Vector3, color: Color, rot := 0.0) -> MeshInstance3D:
	return box(size, c + local.rotated(Vector3.UP, deg_to_rad(rot)), color, rot)


## Saçak / silme: duvar yüzünden hafif taşan ince bant.
func cornice(width: float, depth: float, y: float, c: Vector3, color: Color, rot := 0.0, t := 0.3) -> void:
	lbox(Vector3(width + 0.3, t, depth + 0.3), c, Vector3(0, y, 0), color, rot)


## Bir duvar yüzüne (yüz normali yerel +Z) pencere dizisi. face = yüzün merkezden uzaklığı.
func window_row(n: int, span: float, y: float, w: float, h: float, c: Vector3, face: float, rot := 0.0, color := KOYU, arched := true) -> void:
	for k in n:
		var x := -span / 2.0 + span * (k + 0.5) / n
		var p := c + Vector3(x, y, face + 0.03).rotated(Vector3.UP, deg_to_rad(rot))
		if arched:
			opening(w, h, p, rot, color)
		else:
			box(Vector3(w, h, 0.08), p, color, rot)
		# pencere pervazı
		box(Vector3(w + 0.25, 0.12, 0.2), c + Vector3(x, y - 0.06, face + 0.06).rotated(Vector3.UP, deg_to_rad(rot)), MERMER, rot)


## Yüze yaslanmış yarım sütun (pilaster) dizisi.
func pilasters(n: int, span: float, h: float, y: float, c: Vector3, face: float, color: Color, rot := 0.0, r := 0.18) -> void:
	for k in n:
		var x := -span / 2.0 + span * k / maxf(1.0, n - 1.0)
		cyl(r, r, h, c + Vector3(x, y, face).rotated(Vector3.UP, deg_to_rad(rot)), color, 12)
		cyl(r * 1.5, r * 1.3, 0.2, c + Vector3(x, y + h - 0.2, face).rotated(Vector3.UP, deg_to_rad(rot)), color.lightened(0.08), 12)


## Mazgal dizisi (sur dişleri) bir duvarın üstüne.
func crenels(length: float, y: float, c: Vector3, color: Color, rot := 0.0, depth := 1.0) -> void:
	var n := int(length / 1.2)
	for k in n:
		var x := -length / 2.0 + (k + 0.5) * length / n
		lbox(Vector3(0.6, 0.7, depth), c, Vector3(x, y, 0), color, rot)


## Yuvarlak pencere (gül pencere): renkli cam, taş çerçeve.
func rose(r: float, pos: Vector3, rot := 0.0, glass := Color(0.35, 0.42, 0.62)) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.1
	m.radial_segments = 24
	_add(m, pos, MERMER, Vector3(90, rot, 0))
	var g := CylinderMesh.new()
	g.top_radius = r * 0.8
	g.bottom_radius = r * 0.8
	g.height = 0.12
	g.radial_segments = 24
	_add(g, pos + Vector3(0, 0, 0.02).rotated(Vector3.UP, deg_to_rad(rot)), glass, Vector3(90, rot, 0))


# --- İTALYA ----------------------------------------------------------------------------

## Kolezyum: üç katlı kemerli elips; bir yanı yıkık; önden içeri girilebilir.
func _m_kolezyum() -> void:
	floor_disc(17.0, Color(0.76, 0.72, 0.64))
	var a := 13.0
	var b := 10.5
	var segs := 40
	for i in segs:
		var t0 := TAU * i / segs
		var t1 := TAU * (i + 1) / segs
		var p0 := Vector2(sin(t0) * a, cos(t0) * b)
		var p1 := Vector2(sin(t1) * a, cos(t1) * b)
		var mid := (p0 + p1) / 2.0
		var len := p0.distance_to(p1) + 0.05
		var ang := rad_to_deg(atan2(p1.y - p0.y, p1.x - p0.x))
		var rot := -ang
		var deg := rad_to_deg(t0)
		var gate := i == 0 or i == segs - 1        # ön giriş (+Z)
		var ruined := deg > 120.0 and deg < 200.0  # yıkık bölüm
		var tiers := 2 if ruined else 4
		var c := Vector3(mid.x, 0, mid.y)
		var out := Vector3(mid.x, 0, mid.y).normalized()
		for tier in tiers:
			var th := 3.0 if tier < 3 else 1.8
			var y := tier * 3.0
			if gate and tier == 0:
				continue
			var shade := TRAVERTEN.darkened(0.04 * tier) if not ruined or tier == 0 else TRAVERTEN.darkened(0.12)
			if ruined and tier == 1:
				th = 1.4 + 1.2 * absf(sin(deg * 0.3))
			box(Vector3(len, th, 2.0), c + Vector3(0, y, 0), shade, rot, tier == 0)
			if tier < 3 and not (ruined and tier == 1):
				opening(len * 0.55, 2.3, c + out * 1.02 + Vector3(0, y + 0.3, 0), rot)
	# Arena zemini
	var arena := CylinderMesh.new()
	arena.top_radius = 1.0
	arena.bottom_radius = 1.0
	arena.height = 0.08
	arena.radial_segments = 32
	var mi := _add(arena, Vector3(0, 0.05, 0), Color(0.86, 0.75, 0.55))
	mi.scale = Vector3(a - 4.5, 1, b - 4.5)
	# Basamaklı oturma yeri (alçak halkalar; üstünden yürünür)
	for k in 3:
		var ring := CylinderMesh.new()
		ring.top_radius = 1.0
		ring.bottom_radius = 1.0
		ring.height = 0.25 + k * 0.25
		ring.radial_segments = 32
		var s := _add(ring, Vector3(0, ring.height / 2.0, 0), TRAVERTEN.darkened(0.15 + k * 0.04))
		s.scale = Vector3(a - 1.2 - (2 - k) * 1.1, 1, b - 1.2 - (2 - k) * 1.1)
	mi.position.y = 0.3
	mi.scale = Vector3(a - 4.6, 1, b - 4.6)


## Pisa: eğik kule (8 kat, sütun sıraları) ve katedral.
func _m_pisa() -> void:
	floor_disc(17.0, CIMEN)
	var tower := Node3D.new()
	tower.position = Vector3(6.0, 0, -2.0)
	tower.rotation_degrees.z = -5.5
	root.add_child(tower)
	cyl(2.6, 2.6, 2.6, Vector3.ZERO, MERMER, 24, false, tower)
	for k in 6:
		var y := 2.6 + k * 2.3
		cyl(2.3, 2.3, 2.3, Vector3(0, y, 0), MERMER.darkened(0.03), 24, false, tower)
		cyl(2.75, 2.75, 0.18, Vector3(0, y, 0), MERMER, 24, false, tower)
		for c in 14:
			var a := TAU * c / 14.0
			cyl(0.11, 0.11, 2.1, Vector3(cos(a) * 2.6, y + 0.18, sin(a) * 2.6), MERMER.lightened(0.2), 6, false, tower)
	cyl(1.7, 1.7, 2.2, Vector3(0, 16.4, 0), MERMER, 20, false, tower)
	cyl(2.0, 2.0, 0.2, Vector3(0, 18.6, 0), MERMER, 20, false, tower)
	_collider_box(Vector3(5.2, 18, 5.2), Vector3(6.8, 9, -2.0))
	# Katedral (Duomo)
	var d := Vector3(-5.0, 0, -1.0)
	box(Vector3(6.5, 7.0, 15.0), d, MERMER, 0, true)
	roof(Vector3(6.6, 2.0, 15.0), d + Vector3(0, 7.0, 0), Color(0.55, 0.5, 0.46))
	box(Vector3(12.0, 4.5, 4.0), d + Vector3(0, 0, -2.0), MERMER.darkened(0.04), 0, true)
	cyl(2.2, 2.2, 1.5, d + Vector3(0, 7.0, -2.0), MERMER, 16)
	dome(2.2, d + Vector3(0, 8.5, -2.0), Color(0.6, 0.58, 0.55), 0.8)
	for row in 4:
		for c in 5:
			box(Vector3(0.18, 1.2, 0.1), d + Vector3(-2.4 + c * 1.2, 1.0 + row * 1.5, 7.52), MERMER.lightened(0.3))
	opening(1.4, 2.6, d + Vector3(0, 0, 7.53))


## Floransa: katedral, sekizgen kasnak, kiremit renkli dev kubbe, çan kulesi.
func _m_floransa() -> void:
	floor_disc(17.0, Color(0.74, 0.7, 0.64))
	var stripe := Color(0.3, 0.5, 0.36)
	var pink := Color(0.88, 0.7, 0.66)
	var nave := Vector3(0, 0, 3.0)
	box(Vector3(7.0, 7.5, 13.0), nave, MERMER, 0, true)
	roof(Vector3(7.1, 2.0, 13.0), nave + Vector3(0, 7.5, 0), Color(0.72, 0.38, 0.26))
	for k in 4:
		box(Vector3(7.06, 0.25, 13.06), nave + Vector3(0, 1.4 + k * 1.7, 0), stripe if k % 2 == 0 else pink)
	for side in [-1, 1]:
		for k in 5:
			box(Vector3(0.2, 7.5, 0.3), nave + Vector3(side * 3.55, 0, -5.5 + k * 2.7), stripe)
	opening(1.6, 3.2, nave + Vector3(0, 0, 6.53))
	box(Vector3(7.2, 0.6, 0.2), nave + Vector3(0, 7.0, 6.55), pink)
	# Kubbe bölümü
	var c := Vector3(0, 0, -6.5)
	cyl(5.5, 5.5, 7.5, c, MERMER, 8, true)
	cyl(4.4, 4.4, 3.0, c + Vector3(0, 7.5, 0), MERMER.darkened(0.03), 8)
	for k in 8:
		var a := TAU * k / 8.0 + PI / 8.0
		ball(0.6, c + Vector3(cos(a) * 4.42, 9.0, sin(a) * 4.42), KOYU)
	dome(4.3, c + Vector3(0, 10.5, 0), KIREMIT, 1.12)
	for k in 8:
		var a := TAU * k / 8.0 + PI / 8.0
		var rib := box(Vector3(0.25, 0.25, 4.6), c + Vector3(cos(a) * 2.2, 13.2, sin(a) * 2.2), MERMER)
		rib.rotation = Vector3(0, -a + PI / 2.0, 0)
		rib.rotate_object_local(Vector3.RIGHT, deg_to_rad(48))
	cyl(0.7, 0.6, 1.6, c + Vector3(0, 16.2, 0), MERMER, 8)
	cone(0.5, 1.2, c + Vector3(0, 17.8, 0), MERMER, 8)
	ball(0.25, c + Vector3(0, 19.1, 0), Color(0.85, 0.7, 0.3))
	# Giotto'nun çan kulesi
	var t := Vector3(6.2, 0, 7.5)
	box(Vector3(2.6, 17.0, 2.6), t, MERMER, 0, true)
	for k in 6:
		box(Vector3(2.66, 0.35, 2.66), t + Vector3(0, 2.0 + k * 2.6, 0), stripe if k % 2 == 0 else pink)
	for k in 2:
		for side in 4:
			var dir := Vector3(0, 0, 1.33).rotated(Vector3.UP, side * PI / 2.0)
			opening(0.8, 2.0, t + dir + Vector3(0, 11.5 + k * 2.8, 0), rad_to_deg(side * PI / 2.0))
	box(Vector3(3.0, 0.4, 3.0), t + Vector3(0, 17.0, 0), MERMER)


## Venedik: kanal, kemerli köprü, gondol, San Marco çan kulesi, Doçlar Sarayı.
func _m_venedik() -> void:
	floor_disc(17.0, Color(0.78, 0.74, 0.66))
	box(Vector3(5.0, 0.1, 34.0), Vector3(-1.0, 0.0, 0), SU, 0)
	for side in [-1, 1]:
		box(Vector3(0.4, 0.4, 34.0), Vector3(-1.0 + side * 2.7, 0, 0), TAS)
	# Köprü (Rialto benzeri kemer)
	var steps := 10
	for k in steps:
		var x := -3.6 + k * 7.2 / (steps - 1)
		var y := 1.8 * (1.0 - pow(x / 3.6, 2))
		box(Vector3(0.82, 0.35, 3.2), Vector3(x - 1.0, y, 3.0), MERMER)
	box(Vector3(2.6, 1.6, 3.4), Vector3(-1.0, 1.9, 3.0), MERMER.darkened(0.04))
	roof(Vector3(2.8, 1.0, 3.4), Vector3(-1.0, 3.5, 3.0), KIREMIT, 90)
	# Gondol
	var g := Node3D.new()
	g.position = Vector3(-1.0, 0.15, -6.0)
	root.add_child(g)
	box(Vector3(0.9, 0.35, 6.0), Vector3.ZERO, KOYU, 0, false, g)
	for e in [-1, 1]:
		var tip := box(Vector3(0.5, 0.25, 1.2), Vector3(0, 0.25, e * 3.2), KOYU, 0, false, g)
		tip.rotation_degrees.x = e * -25
	box(Vector3(0.06, 1.4, 0.06), Vector3(0, 0.35, -2.4), Color(0.6, 0.45, 0.3), 0, false, g)
	# Çan kulesi (Campanile)
	var t := Vector3(6.0, 0, -7.0)
	box(Vector3(3.0, 14.0, 3.0), t, TUGLA, 0, true)
	box(Vector3(3.3, 2.4, 3.3), t + Vector3(0, 14.0, 0), MERMER)
	for side in 4:
		var dir := Vector3(0, 0, 1.66).rotated(Vector3.UP, side * PI / 2.0)
		opening(1.0, 1.9, dir + t + Vector3(0, 14.25, 0), rad_to_deg(side * PI / 2.0))
	box(Vector3(3.0, 1.6, 3.0), t + Vector3(0, 16.4, 0), MERMER.darkened(0.05))
	cone(2.1, 4.5, t + Vector3(0, 18.0, 0), Color(0.36, 0.55, 0.45), 4).rotation_degrees.y = 45
	ball(0.3, t + Vector3(0, 22.6, 0), Color(0.9, 0.75, 0.3))
	# Doçlar Sarayı: alt katta kemerler, üstte pembe duvar
	var p := Vector3(8.5, 0, 4.0)
	box(Vector3(5.0, 3.2, 12.0), p, MERMER, 0, false)
	_collider_box(Vector3(5.0, 8.4, 12.0), p + Vector3(0, 4.2, 0))
	for k in 6:
		opening(1.3, 2.7, p + Vector3(-2.53, 0, -5.0 + k * 2.0), -90)
	box(Vector3(5.0, 5.2, 12.0), p + Vector3(0, 3.2, 0), Color(0.93, 0.78, 0.72))
	for row in 2:
		for k in 5:
			opening(0.7, 1.4, p + Vector3(-2.53, 4.0 + row * 2.0, -4.0 + k * 2.0), -90, Color(0.3, 0.22, 0.2))
	for k in 12:
		box(Vector3(0.3, 0.5, 0.3), p + Vector3(-2.35, 8.4, -5.5 + k * 1.0), MERMER)
	# Kubbe (San Marco Bazilikası'nı anımsatan)
	dome(2.0, Vector3(9.5, 8.4, -2.0), Color(0.55, 0.58, 0.6), 1.2)


## Pompeii: yıkık sütunlar, duvarlar, tapınak kaidesi, arkada Vezüv yanardağı.
func _m_pompeii() -> void:
	floor_disc(17.0, Color(0.72, 0.66, 0.56))
	var rng := RandomNumberGenerator.new()
	rng.seed = 79
	# Tapınak (Jüpiter Tapınağı)
	var t := Vector3(0, 0, -4.0)
	box(Vector3(9.0, 1.6, 12.0), t, TAS, 0, true)
	for k in 5:
		box(Vector3(4.0 - k * 0.1, 0.32, 0.6), t + Vector3(0, k * 0.32, 6.3 + (4 - k) * 0.55), TAS.darkened(0.05), 0, false)
	for row in 2:
		for c in 6:
			var h := rng.randf_range(2.0, 6.0) if row == 1 else rng.randf_range(4.0, 6.5)
			cyl(0.42, 0.38, h, t + Vector3(-3.6 + c * 1.45, 1.6, 4.8 - row * 2.2), MERMER.darkened(0.06), 12)
	# Forum sütunları ve yıkık duvarlar
	for c in 9:
		var h := rng.randf_range(0.6, 4.2)
		cyl(0.35, 0.33, h, Vector3(-11.0 + c * 0.5, 0, 6.0 - c * 1.4), TRAVERTEN, 10, true)
	for k in 7:
		var pos := Vector3(rng.randf_range(4, 13), 0, rng.randf_range(-6, 10))
		box(Vector3(rng.randf_range(2, 5), rng.randf_range(0.8, 3.0), 0.5), pos, Color(0.66, 0.5, 0.4), rng.randf_range(0, 90), true)
	# Taş döşeli yol
	floor_rect(Vector2(3.0, 30.0), Vector3(-6.5, 0.02, 0), Color(0.5, 0.48, 0.45), 25)
	# Vezüv (arkada, uzakta)
	var v := Vector3(-45.0, 0, -95.0)
	cyl(48.0, 8.0, 30.0, v, Color(0.45, 0.42, 0.38), 28)
	cyl(8.0, 5.0, 1.5, v + Vector3(0, 30.0, 0), Color(0.32, 0.28, 0.26), 20)
	cyl(49.0, 30.0, 8.0, v, Color(0.42, 0.55, 0.32), 28)


## Alberobello: beyaz badanalı, koni çatılı trullo evleri.
func _m_alberobello() -> void:
	floor_disc(17.0, Color(0.8, 0.76, 0.68))
	var spots := [Vector3(-7, 0, -5), Vector3(-3, 0, -7), Vector3(1.5, 0, -6.5), Vector3(6, 0, -5),
		Vector3(-8, 0, 1), Vector3(7.5, 0, 0.5), Vector3(-4.5, 0, 6), Vector3(4, 0, 6.5), Vector3(9.5, 0, -9),
		Vector3(-10, 0, -9.5)]
	var gray := Color(0.52, 0.5, 0.48)
	for i in spots.size():
		var p: Vector3 = spots[i]
		var r := 1.6 + (i % 3) * 0.25
		cyl(r, r, 2.3, p, Color(0.97, 0.96, 0.93), 20, true)
		cone(r + 0.2, 2.6 + (i % 2) * 0.6, p + Vector3(0, 2.3, 0), gray, 20)
		ball(0.28, p + Vector3(0, 5.0 + (i % 2) * 0.6, 0), Color(0.97, 0.96, 0.93))
		opening(0.8, 1.7, p + Vector3(0, 0, r - 0.02))
		if i % 3 == 0:   # çatıdaki beyaz simge
			box(Vector3(0.5, 0.5, 0.06), p + Vector3(0, 3.0, r - 0.38), Color(0.97, 0.96, 0.93))
	for k in 4:
		tree(Vector3(-12 + k * 7.5, 0, 11), 3.0, Color(0.45, 0.55, 0.35))


## Milano: tuğla kilise, arkada sekizgen kubbe kasnağı (tiburio), yanında manastır yemekhanesi.
func _m_milano_grazie() -> void:
	floor_disc(17.0, Color(0.74, 0.7, 0.64))
	var n := Vector3(0, 0, 3.0)
	box(Vector3(8.0, 6.5, 12.0), n, TUGLA, 0, true)
	roof(Vector3(8.1, 2.4, 12.0), n + Vector3(0, 6.5, 0), Color(0.6, 0.32, 0.22))
	for k in 4:
		ball(0.45, n + Vector3(-2.4 + k * 1.6, 4.6, 6.02), MERMER)
	opening(1.6, 3.0, n + Vector3(0, 0, 6.03))
	box(Vector3(2.4, 0.3, 0.2), n + Vector3(0, 3.1, 6.06), MERMER)
	var c := Vector3(0, 0, -5.0)
	box(Vector3(11.0, 8.0, 7.0), c, TUGLA.lightened(0.04), 0, true)
	cyl(4.8, 4.8, 3.0, c + Vector3(0, 8.0, 0), TUGLA, 16)
	for k in 16:
		var a := TAU * k / 16.0
		opening(0.6, 1.5, c + Vector3(cos(a) * 4.82, 8.7, sin(a) * 4.82), rad_to_deg(-a) + 90)
	cyl(3.6, 3.6, 2.0, c + Vector3(0, 11.0, 0), TUGLA.darkened(0.05), 16)
	cone(4.0, 1.6, c + Vector3(0, 13.0, 0), Color(0.55, 0.55, 0.55), 16)
	cyl(0.8, 0.8, 1.2, c + Vector3(0, 14.4, 0), TUGLA, 8)
	cone(0.9, 0.8, c + Vector3(0, 15.6, 0), Color(0.55, 0.55, 0.55), 8)
	for side in [-1, 1]:
		dome(2.0, c + Vector3(side * 5.5, 8.0, 0), TUGLA.darkened(0.05), 0.6)
	# Yemekhane (Son Akşam Yemeği'nin bulunduğu bina)
	var r := Vector3(10.0, 0, 0)
	box(Vector3(4.5, 5.0, 14.0), r, Color(0.86, 0.8, 0.7), 0, true)
	roof(Vector3(4.6, 1.6, 14.0), r + Vector3(0, 5.0, 0), Color(0.6, 0.32, 0.22))
	for k in 5:
		opening(0.9, 1.8, r + Vector3(-2.27, 2.6, -5.0 + k * 2.5), -90)


# --- İSPANYA ---------------------------------------------------------------------------

## Sagrada Família: kum rengi gövde, ucu meyve süslü sivri kuleler, inşaat vinci.
func _m_sagrada_familia() -> void:
	floor_disc(17.0, Color(0.78, 0.74, 0.66))
	var stone := Color(0.78, 0.68, 0.52)
	box(Vector3(16.0, 9.0, 9.0), Vector3(0, 0, -2.0), stone, 0, true)
	roof(Vector3(9.0, 3.0, 16.0), Vector3(0, 9.0, -2.0), stone.darkened(0.08), 90)
	for k in 3:
		var x := -4.0 + k * 4.0
		opening(2.2, 5.0 + (k % 2) * 1.5, Vector3(x, 0, 2.53))
		cone(1.4, 3.0, Vector3(x, 5.6 + (k % 2) * 1.5, 2.6), stone.darkened(0.1), 8)
	var tops := [Color(0.95, 0.55, 0.2), Color(0.85, 0.2, 0.2), Color(0.95, 0.85, 0.3), Color(0.9, 0.9, 0.9)]
	var spires := [[-6.5, 2.0, 17.0], [-3.0, 2.0, 20.0], [3.0, 2.0, 20.0], [6.5, 2.0, 17.0],
		[-6.5, -6.0, 15.0], [6.5, -6.0, 15.0], [-2.5, -5.5, 24.0], [2.5, -5.5, 24.0]]
	for i in spires.size():
		var s: Array = spires[i]
		var base := Vector3(s[0], 0, s[1])
		var h: float = s[2]
		cyl(1.3, 0.35, h, base, stone, 12, false)
		for k in int(h / 3.0):   # kulelerdeki delikler (pencere dizisi)
			ball(0.22, base + Vector3(0, 3.0 + k * 2.6, 1.2 - k * 0.07), KOYU)
		ball(0.7, base + Vector3(0, h + 0.4, 0), tops[i % tops.size()])
	# Orta kule (İsa Kulesi) ve yıldız
	cyl(2.2, 0.5, 30.0, Vector3(0, 0, -4.0), stone.lightened(0.05), 16)
	ball(0.9, Vector3(0, 30.6, -4.0), Color(0.98, 0.98, 1.0))
	# İnşaat vinci (yapım yüzyılı aşkın sürdü)
	var y := Color(0.95, 0.75, 0.1)
	box(Vector3(0.6, 26.0, 0.6), Vector3(-11.0, 0, -8.0), y, 0, true)
	box(Vector3(16.0, 0.5, 0.5), Vector3(-6.0, 26.0, -8.0), y)
	box(Vector3(0.05, 8.0, 0.05), Vector3(-1.5, 18.0, -8.0), KOYU)


## Alhambra: kırmızımsı surlar ve kuleler, havuzlu avlu, beyaz kemerli revak, serviler.
func _m_alhambra() -> void:
	floor_disc(17.0, Color(0.74, 0.62, 0.48))
	var red := Color(0.74, 0.44, 0.3)
	var w := 22.0
	var d := 16.0
	# Surlar: ön duvar ortasında kapı boşluğu
	box(Vector3(w, 5.0, 1.0), Vector3(0, 0, -d / 2.0), red, 0, true)
	box(Vector3(1.0, 5.0, d), Vector3(-w / 2.0, 0, 0), red, 0, true)
	box(Vector3(1.0, 5.0, d), Vector3(w / 2.0, 0, 0), red, 0, true)
	for side in [-1, 1]:
		box(Vector3(w / 2.0 - 2.0, 5.0, 1.0), Vector3(side * (w / 4.0 + 1.0), 0, d / 2.0), red, 0, true)
	box(Vector3(4.2, 1.2, 1.0), Vector3(0, 3.8, d / 2.0), red)
	for k in 12:   # mazgallar
		box(Vector3(0.7, 0.7, 1.0), Vector3(-w / 2.0 + 1.0 + k * (w - 2.0) / 11.0, 5.0, -d / 2.0), red)
	# Kuleler (Comares Kulesi en büyüğü)
	box(Vector3(6.0, 12.0, 6.0), Vector3(0, 0, -d / 2.0 - 1.0), red.darkened(0.05), 0, true)
	for k in 3:
		opening(0.8, 1.8, Vector3(-1.5 + k * 1.5, 8.5, -d / 2.0 + 2.02))
	for corner in [Vector3(-w / 2.0, 0, -d / 2.0), Vector3(w / 2.0, 0, -d / 2.0), Vector3(-w / 2.0, 0, d / 2.0), Vector3(w / 2.0, 0, d / 2.0)]:
		box(Vector3(3.2, 8.0, 3.2), corner, red.darkened(0.08), 0, true)
	# Mersinli Avlu: uzun havuz ve mersin çitleri
	box(Vector3(3.0, 0.12, 9.0), Vector3(0, 0.02, 0), SU)
	for side in [-1, 1]:
		box(Vector3(0.9, 0.9, 9.0), Vector3(side * 2.4, 0, 0), Color(0.2, 0.42, 0.22))
	# Beyaz revak (kemerli sütunlar)
	for k in 7:
		cyl(0.18, 0.18, 3.0, Vector3(-4.5 + k * 1.5, 0, -5.4), MERMER, 8)
	box(Vector3(10.0, 1.6, 0.8), Vector3(0, 3.0, -5.4), MERMER)
	for k in 6:
		opening(1.2, 1.2, Vector3(-3.75 + k * 1.5, 2.6, -4.98), 0, Color(0.6, 0.52, 0.42))
	for k in 4:
		cypress(Vector3(-13.5 + (k % 2) * 27.0, 0, -4.0 + (k / 2) * 9.0))


## Kurtuba (Córdoba): kırmızı-beyaz çizgili çift kemerli sütun ormanı (Mezquita), çan kulesi, portakal ağaçları.
func _m_cordoba() -> void:
	floor_disc(17.0, Color(0.8, 0.72, 0.58))
	var sand := Color(0.85, 0.74, 0.55)
	var red := Color(0.72, 0.22, 0.16)
	var cream := Color(0.96, 0.9, 0.78)
	var hall := Vector3(0, 0, -3.0)
	var cols := 6
	var rows := 5
	var sp := 2.6
	# Arka ve yan duvarlar
	box(Vector3(cols * sp + 1.0, 6.0, 0.8), hall + Vector3(0, 0, -rows * sp / 2.0 - 0.6), sand, 0, true)
	for side in [-1, 1]:
		box(Vector3(0.8, 6.0, rows * sp + 1.0), hall + Vector3(side * (cols * sp / 2.0 + 0.6), 0, 0), sand, 0, true)
	# Sütunlar ve çizgili kemerler
	for r in rows:
		for c in cols:
			var p := hall + Vector3(-cols * sp / 2.0 + sp / 2.0 + c * sp, 0, -rows * sp / 2.0 + sp / 2.0 + r * sp)
			cyl(0.2, 0.2, 3.2, p, Color(0.5, 0.42, 0.38), 8, true)
			if c < cols - 1:
				for s in 6:   # kemer taşları kırmızı/krem sırayla
					var sx := -1.0 + s * 0.4 + 0.2
					var y := 3.2 + sqrt(maxf(0.0, 1.3 * 1.3 - pow(sx, 2))) * 0.9
					box(Vector3(0.4, 0.5, 0.3), p + Vector3(sp / 2.0 + sx, y - 0.6, 0), red if s % 2 == 0 else cream)
				box(Vector3(sp, 0.6, 0.3), p + Vector3(sp / 2.0, 4.4, 0), cream)
	box(Vector3(cols * sp + 1.0, 0.5, rows * sp + 1.0), hall + Vector3(0, 6.0, 0), sand.darkened(0.06))
	roof(Vector3(rows * sp + 1.0, 1.5, cols * sp + 1.0), hall + Vector3(0, 6.5, 0), KIREMIT, 90)
	# Çan kulesi (eski minare)
	var t := Vector3(10.5, 0, 6.0)
	box(Vector3(3.2, 12.0, 3.2), t, sand, 0, true)
	box(Vector3(2.6, 3.0, 2.6), t + Vector3(0, 12.0, 0), sand.lightened(0.05))
	for side in 4:
		var dir := Vector3(0, 0, 1.32).rotated(Vector3.UP, side * PI / 2.0)
		opening(0.9, 1.9, t + dir + Vector3(0, 12.4, 0), rad_to_deg(side * PI / 2.0))
	box(Vector3(1.8, 2.0, 1.8), t + Vector3(0, 15.0, 0), sand)
	dome(0.9, t + Vector3(0, 17.0, 0), cream)
	# Portakal Ağaçları Avlusu
	for k in 6:
		var p := Vector3(-7.5 + (k % 3) * 5.0, 0, 8.0 + (k / 3) * 3.5)
		tree(p, 2.6, Color(0.2, 0.42, 0.2))
		for f in 3:
			ball(0.12, p + Vector3(cos(f * 2.1) * 0.6, 1.6, sin(f * 2.1) * 0.6), Color(0.98, 0.55, 0.1))


## Segovia: iki katlı Roma su kemeri. Kemerlerin altından geçilebilir.
func _m_segovia() -> void:
	floor_disc(17.0, Color(0.7, 0.68, 0.62))
	var stone := Color(0.68, 0.62, 0.52)
	arcade(34.0, 8.0, 1.8, 3.2, 1.4, 5.4, Vector3(0, 0, -2.0), stone, 0, true)
	box(Vector3(34.0, 0.6, 1.9), Vector3(0, 8.0, -2.0), stone.darkened(0.05))
	var upper := arcade(34.0, 4.6, 1.4, 2.0, 1.0, 3.5, Vector3(0, 8.6, -2.0), stone, 0, false)
	upper.name = "UstKemerler"
	box(Vector3(34.0, 0.9, 1.5), Vector3(0, 13.2, -2.0), stone.darkened(0.04))
	box(Vector3(34.0, 0.2, 0.5), Vector3(0, 14.1, -2.0), SU)
	# Kent: birkaç ev ve kiremit çatı
	for k in 5:
		var p := Vector3(-12.0 + k * 6.0, 0, -9.0 - (k % 2) * 2.0)
		box(Vector3(4.0, 4.0 + (k % 3), 4.0), p, Color(0.9, 0.84, 0.72), 0, true)
		roof(Vector3(4.2, 1.4, 4.2), p + Vector3(0, 4.0 + (k % 3), 0), KIREMIT)


## Sevilla: gotik katedral (payandalar, sivri kuleler) ve Giralda çan kulesi.
func _m_sevilla() -> void:
	floor_disc(17.0, Color(0.82, 0.76, 0.64))
	var stone := Color(0.84, 0.76, 0.6)
	var c := Vector3(-3.0, 0, -2.0)
	box(Vector3(12.0, 9.0, 17.0), c, stone, 0, true)
	box(Vector3(6.0, 3.0, 17.0), c + Vector3(0, 9.0, 0), stone.lightened(0.04))
	for side in [-1, 1]:
		for k in 6:
			var p := c + Vector3(side * 6.4, 0, -7.0 + k * 2.8)
			box(Vector3(0.9, 7.0, 0.7), p, stone.darkened(0.06))
			cone(0.35, 2.0, p + Vector3(0, 7.0, 0), stone.darkened(0.06), 6)
			opening(1.0, 3.4, c + Vector3(side * 6.03, 3.5, -5.6 + k * 2.8), side * 90.0, Color(0.3, 0.34, 0.45))
	opening(2.2, 5.0, c + Vector3(0, 0, 8.53))
	cyl(1.4, 1.4, 0.1, c + Vector3(0, 6.5, 8.56), Color(0.35, 0.4, 0.55), 16).rotation_degrees.x = 90
	# Giralda
	var t := Vector3(8.0, 0, -4.0)
	var brick := Color(0.82, 0.6, 0.42)
	box(Vector3(4.0, 20.0, 4.0), t, brick, 0, true)
	for row in 4:
		for side in 4:
			var dir := Vector3(0, 0, 2.02).rotated(Vector3.UP, side * PI / 2.0)
			box(Vector3(1.6, 3.0, 0.08), t + dir + Vector3(0, 3.0 + row * 4.0, 0), brick.darkened(0.12), rad_to_deg(side * PI / 2.0))
	box(Vector3(3.4, 3.4, 3.4), t + Vector3(0, 20.0, 0), Color(0.95, 0.9, 0.8))
	for side in 4:
		var dir := Vector3(0, 0, 1.72).rotated(Vector3.UP, side * PI / 2.0)
		opening(1.2, 2.6, t + dir + Vector3(0, 20.3, 0), rad_to_deg(side * PI / 2.0))
	box(Vector3(2.4, 2.0, 2.4), t + Vector3(0, 23.4, 0), Color(0.95, 0.9, 0.8))
	cyl(0.9, 0.9, 1.4, t + Vector3(0, 25.4, 0), Color(0.95, 0.9, 0.8), 12)
	dome(0.9, t + Vector3(0, 26.8, 0), Color(0.85, 0.75, 0.4))
	cyl(0.15, 0.25, 1.6, t + Vector3(0, 27.6, 0), Color(0.55, 0.45, 0.25), 6)   # Giraldillo heykeli
	for k in 4:
		var p := Vector3(-12.0 + k * 3.0, 0, 11.0)
		tree(p, 2.6)
		ball(0.12, p + Vector3(0.5, 1.6, 0.3), Color(0.98, 0.55, 0.1))


## Toledo: köşe kuleli Alcázar, katedral kulesi, kenti saran Tajo Nehri ve taş köprü.
func _m_toledo() -> void:
	floor_disc(17.0, Color(0.76, 0.7, 0.58))
	var stone := Color(0.8, 0.72, 0.58)
	var slate := Color(0.3, 0.32, 0.36)
	var a := Vector3(-3.0, 0, -4.0)
	box(Vector3(12.0, 8.0, 12.0), a, stone, 0, true)
	for row in 2:
		for k in 5:
			box(Vector3(0.9, 1.3, 0.08), a + Vector3(-4.0 + k * 2.0, 2.0 + row * 3.0, 6.03), KOYU)
	for cx in [-1, 1]:
		for cz in [-1, 1]:
			var p := a + Vector3(cx * 6.0, 0, cz * 6.0)
			box(Vector3(2.6, 11.0, 2.6), p, stone.darkened(0.04), 0, true)
			cone(2.0, 4.0, p + Vector3(0, 11.0, 0), slate, 4).rotation_degrees.y = 45
			cyl(0.05, 0.05, 1.2, p + Vector3(0, 15.0, 0), KOYU, 4)
	# Katedral kulesi (sivri tepeli)
	var t := Vector3(8.5, 0, -6.0)
	box(Vector3(3.0, 12.0, 3.0), t, stone, 0, true)
	cyl(1.5, 1.4, 3.0, t + Vector3(0, 12.0, 0), stone.lightened(0.05), 8)
	cone(1.4, 7.0, t + Vector3(0, 15.0, 0), slate, 8)
	box(Vector3(8.0, 7.0, 6.0), t + Vector3(-1.0, 0, 5.0), stone.darkened(0.02), 0, true)
	roof(Vector3(6.1, 2.0, 8.1), t + Vector3(-1.0, 7.0, 5.0), slate, 90)
	# Tajo Nehri (arkadan dolanan kavis) ve Alcántara Köprüsü
	for k in 14:
		var ang := deg_to_rad(-80 + k * 12.0)
		var p := Vector3(sin(ang) * 15.5, 0.02, -cos(ang) * 15.5)
		box(Vector3(4.2, 0.08, 3.0), p, SU, rad_to_deg(-ang))
	var b := Vector3(-14.5, 0, -4.0)
	box(Vector3(5.0, 1.0, 2.6), b + Vector3(0, 1.6, 0), stone, 0)
	for side in [-1, 1]:
		box(Vector3(1.2, 1.6, 2.6), b + Vector3(side * 1.9, 0, 0), stone, 0)
	box(Vector3(1.6, 3.8, 2.8), b + Vector3(2.0, 2.6, 0), stone.darkened(0.06), 0)


## Santiago de Compostela: iki kuleli barok cephe (Obradoiro), merdivenler, sarı Camino oku.
func _m_santiago() -> void:
	floor_disc(17.0, Color(0.68, 0.66, 0.62))
	var granite := Color(0.74, 0.7, 0.6)
	var f := Vector3(0, 0, -4.0)
	box(Vector3(10.0, 12.0, 10.0), f, granite, 0, true)
	box(Vector3(5.0, 4.0, 1.0), f + Vector3(0, 12.0, 4.5), granite)
	cone(2.4, 2.0, f + Vector3(0, 16.0, 4.5), granite.darkened(0.08), 3).rotation_degrees.y = 90
	for side in [-1, 1]:
		var t := f + Vector3(side * 6.5, 0, 3.5)
		box(Vector3(3.6, 16.0, 3.6), t, granite, 0, true)
		box(Vector3(3.0, 3.5, 3.0), t + Vector3(0, 16.0, 0), granite.lightened(0.04))
		box(Vector3(2.2, 2.8, 2.2), t + Vector3(0, 19.5, 0), granite.lightened(0.06))
		for s4 in 4:
			var dir := Vector3(0, 0, 1.12).rotated(Vector3.UP, s4 * PI / 2.0)
			opening(0.8, 1.8, t + dir + Vector3(0, 19.8, 0), rad_to_deg(s4 * PI / 2.0))
		dome(1.1, t + Vector3(0, 22.3, 0), granite.darkened(0.06), 1.3)
		ball(0.25, t + Vector3(0, 23.8, 0), granite)
		for k in 3:
			box(Vector3(0.25, 0.25, 0.25), t + Vector3(-1.4 + k * 1.4, 16.0, 1.6), granite.darkened(0.1))
	# Cephedeki büyük camlar ve kapı
	for row in 2:
		box(Vector3(4.0, 2.6, 0.08), f + Vector3(0, 5.0 + row * 3.4, 5.03), Color(0.35, 0.42, 0.55))
	opening(2.4, 3.8, f + Vector3(0, 0.8, 5.03))
	# Çift kollu merdiven
	for k in 4:
		box(Vector3(9.0 - k * 1.2, 0.2, 0.7), f + Vector3(0, k * 0.2, 7.6 - k * 0.6), granite.darkened(0.05), 0, false)
	# Sarı Camino oku ve deniz kabuğu taşı
	var y := Color(0.98, 0.82, 0.1)
	box(Vector3(0.5, 0.04, 3.0), Vector3(0, 0.06, 13.0), y)
	var head := box(Vector3(1.4, 0.04, 1.4), Vector3(0, 0.06, 11.4), y, 45)
	head.scale = Vector3(1, 1, 1)
	box(Vector3(1.0, 1.2, 0.3), Vector3(3.0, 0, 12.0), granite)
	ball(0.35, Vector3(3.0, 0.75, 12.18), y)


# --- Genel anıt (modeli olmayan alanlar) ---------------------------------------------

func _m_genel() -> void:
	floor_disc(12.0, Color(0.78, 0.74, 0.66))
	box(Vector3(3.0, 1.0, 3.0), Vector3.ZERO, TAS, 0, true)
	cyl(0.9, 0.3, 9.0, Vector3(0, 1.0, 0), MERMER, 4).rotation_degrees.y = 45
	for k in 8:
		var a := TAU * k / 8.0
		cyl(0.35, 0.35, 4.0, Vector3(cos(a) * 7.0, 0, sin(a) * 7.0), MERMER.darkened(0.05), 10, true)


# --- Giriş yapıları ---------------------------------------------------------------------

## Havalimanı: cam terminal binası, kontrol kulesi, pist ve bir uçak.
func _e_havalimani() -> void:
	floor_rect(Vector2(40.0, 30.0), Vector3(0, 0, -4.0), Color(0.55, 0.56, 0.58))
	box(Vector3(22.0, 6.0, 8.0), Vector3(0, 0, -12.0), Color(0.88, 0.9, 0.92), 0, true)
	box(Vector3(22.2, 3.6, 0.1), Vector3(0, 1.2, -7.95), Color(0.45, 0.65, 0.82))
	box(Vector3(23.0, 0.5, 9.0), Vector3(0, 6.0, -12.0), Color(0.7, 0.72, 0.75))
	opening(2.4, 2.8, Vector3(0, 0, -7.9), 0, Color(0.25, 0.35, 0.45))
	cyl(1.0, 1.0, 14.0, Vector3(14.0, 0, -12.0), Color(0.9, 0.9, 0.9), 12, true)
	cyl(2.4, 2.0, 2.4, Vector3(14.0, 14.0, -12.0), Color(0.4, 0.6, 0.75), 12)
	cyl(2.6, 2.6, 0.4, Vector3(14.0, 16.4, -12.0), Color(0.85, 0.85, 0.85), 12)
	# Pist çizgileri
	for k in 6:
		box(Vector3(3.0, 0.03, 0.4), Vector3(-15.0 + k * 6.0, 0.07, 8.0), Color(1, 1, 1))


## Sınır kapısı: kulübe, kalkan bariyer, sundurma ve bayrak direkleri.
func _e_sinir_kapisi() -> void:
	floor_rect(Vector2(10.0, 40.0), Vector3(0, 0, 0), Color(0.35, 0.36, 0.38))
	for k in 6:
		box(Vector3(0.3, 0.03, 2.0), Vector3(0, 0.07, -15.0 + k * 6.0), Color(1, 1, 1))
	box(Vector3(14.0, 0.5, 8.0), Vector3(0, 5.0, 0), Color(0.85, 0.85, 0.88))
	for x in [-6.5, 6.5]:
		for z in [-3.5, 3.5]:
			cyl(0.25, 0.25, 5.0, Vector3(x, 0, z), Color(0.7, 0.7, 0.72), 8, true)
	box(Vector3(2.4, 2.8, 2.4), Vector3(-6.5, 0, 0), Color(0.95, 0.95, 0.95), 0, true)
	box(Vector3(2.45, 1.0, 2.45), Vector3(-6.5, 1.3, 0), Color(0.45, 0.65, 0.82))
	box(Vector3(0.4, 1.1, 0.4), Vector3(-4.6, 0, 0), Color(0.9, 0.2, 0.2))
	for k in 8:
		box(Vector3(0.9, 0.18, 0.18), Vector3(-3.95 + k * 0.9, 1.0, 0), Color(0.95, 0.15, 0.15) if k % 2 == 0 else Color(1, 1, 1))
	for x in [8.5, 10.0]:
		cyl(0.08, 0.08, 7.0, Vector3(x, 0, -2.0), Color(0.8, 0.8, 0.8), 6)
	box(Vector3(1.4, 0.9, 0.05), Vector3(9.25 - 0.75, 6.0, -2.0), Color(0.2, 0.3, 0.75))
	box(Vector3(1.4, 0.9, 0.05), Vector3(10.75, 6.0, -2.0), Color(0.9, 0.75, 0.15))


## Gar: peron, saçak, raylar ve bekleyen tren.
func _e_gar() -> void:
	floor_rect(Vector2(30.0, 24.0), Vector3(0, 0, -2.0), Color(0.6, 0.58, 0.55))
	box(Vector3(26.0, 0.8, 4.0), Vector3(0, 0, -4.0), Color(0.75, 0.72, 0.68), 0, false)
	box(Vector3(26.0, 0.4, 5.0), Vector3(0, 5.0, -4.0), Color(0.55, 0.3, 0.25))
	for k in 6:
		cyl(0.18, 0.18, 4.2, Vector3(-11.0 + k * 4.4, 0.8, -4.0), Color(0.3, 0.32, 0.35), 8, true)
	box(Vector3(26.0, 6.0, 6.0), Vector3(0, 0, -10.0), Color(0.88, 0.82, 0.7), 0, true)
	cyl(1.0, 1.0, 0.15, Vector3(0, 7.0, -6.9), Color(1, 1, 1), 16).rotation_degrees.x = 90
	for rail in [-0.7, 0.7]:
		box(Vector3(30.0, 0.15, 0.12), Vector3(0, 0, 0.5 + rail), Color(0.45, 0.42, 0.4))


## Liman: iskele, deniz feneri, demirlemiş gemi.
func _e_liman() -> void:
	floor_rect(Vector2(30.0, 14.0), Vector3(0, 0, -4.0), Color(0.6, 0.56, 0.5))
	box(Vector3(6.0, 0.6, 16.0), Vector3(0, -0.2, 8.0), Color(0.55, 0.4, 0.25), 0, false)
	for k in 5:
		cyl(0.2, 0.2, 1.4, Vector3(-2.8, -0.6, 1.0 + k * 3.5), Color(0.4, 0.3, 0.2), 6)
		cyl(0.2, 0.2, 1.4, Vector3(2.8, -0.6, 1.0 + k * 3.5), Color(0.4, 0.3, 0.2), 6)
	var lh := Vector3(-11.0, 0, -6.0)
	cyl(1.3, 0.9, 11.0, lh, Color(0.95, 0.95, 0.95), 16, true)
	for k in 3:
		cyl(1.25 - k * 0.12, 1.2 - k * 0.12, 1.0, lh + Vector3(0, 1.5 + k * 3.0, 0), Color(0.85, 0.15, 0.15), 16)
	cyl(1.0, 1.0, 1.4, lh + Vector3(0, 11.0, 0), Color(0.95, 0.85, 0.4), 12)
	cone(1.2, 1.2, lh + Vector3(0, 12.4, 0), Color(0.85, 0.15, 0.15), 12)


# --- AYRINTILAR (her alanın modeline sonradan eklenen süslemeler) ----------------------------

func _d_kolezyum() -> void:
	# Roma'daki anıtın çevresi, kent meydanı ve forum kalıntılarını anımsatır.
	floor_rect(Vector2(25.0, 11.0), Vector3(0, -0.006, 22.0), Color("#bda990"))
	for x in [-21.0, 21.0]:
		for z in [-16.0, -7.0, 4.0, 14.0]:
			var house := ROME_TOWNHOUSE.instantiate() as Node3D
			house.position = Vector3(x, 0, z)
			if x > 0:
				house.rotation_degrees.y = -18
			else:
				house.rotation_degrees.y = 14
			root.add_child(house)
	for i in 6:
		var x := -13.0 + i * 4.7
		box(Vector3(2, 0.32, 2), Vector3(x, 0, -18.5), TRAVERTEN)
		cyl(0.6, 0.50, 1.6 + i % 3, Vector3(x, 0.32, -18.5), TRAVERTEN, 12, true)
	for x in [-16.2, 16.2]:
		cypress(Vector3(x, 0, 19.5), 5.25)
		cypress(Vector3(x, 0, 25.0), 6.1)
	var a := 13.0
	var b := 10.5
	var segs := 40
	for i in segs:
		var t := TAU * i / segs
		var deg := rad_to_deg(t)
		var ruined := deg > 120.0 and deg < 200.0
		var p := Vector2(sin(t) * (a + 1.05), cos(t) * (b + 1.05))
		var tiers := 1 if ruined else 3
		for tier in tiers:
			if i == 0 and tier == 0:
				continue
			# Kemerler arasındaki yarım sütunlar (alt kat Dor, üstler İyon/Korint gibi incelir)
			cyl(0.2 - tier * 0.03, 0.18 - tier * 0.03, 2.8, Vector3(p.x, tier * 3.0, p.y), TRAVERTEN.lightened(0.06), 10)
		if not ruined:
			# Üst kattaki küçük kare pencereler (her ikinci bölümde)
			if i % 2 == 0:
				var q := Vector2(sin(t + PI / segs) * (a + 1.03), cos(t + PI / segs) * (b + 1.03))
				box(Vector3(0.6, 0.6, 0.6), Vector3(q.x, 9.8, q.y), KOYU, -rad_to_deg(atan2(cos(t) * b, -sin(t) * a)) + 90)
	# Katlar arası silmeler
	for y in [2.95, 5.95, 8.95, 10.7]:
		for i in segs:
			var t0 := TAU * i / segs
			var t1 := TAU * (i + 1) / segs
			var deg := rad_to_deg(t0)
			if deg > 120.0 and deg < 200.0 and y > 4.0:
				continue
			var p0 := Vector2(sin(t0) * (a + 1.0), cos(t0) * (b + 1.0))
			var p1 := Vector2(sin(t1) * (a + 1.0), cos(t1) * (b + 1.0))
			var mid := (p0 + p1) / 2.0
			var ang := rad_to_deg(atan2(p1.y - p0.y, p1.x - p0.x))
			box(Vector3(p0.distance_to(p1) + 0.05, 0.22, 0.35), Vector3(mid.x, y, mid.y), TRAVERTEN.lightened(0.1), -ang)


func _d_pisa() -> void:
	# Vaftizhane (yuvarlak, kubbeli) — katedralin önünde
	var v := Vector3(-5.0, 0, 11.5)
	cyl(3.6, 3.6, 4.5, v, MERMER, 32, true)
	cyl(3.75, 3.75, 0.25, v + Vector3(0, 4.5, 0), MERMER.lightened(0.1), 32)
	cyl(3.0, 3.0, 2.0, v + Vector3(0, 4.75, 0), MERMER, 32)
	for k in 16:
		var ang := TAU * k / 16.0
		opening(0.7, 1.6, v + Vector3(cos(ang) * 3.62, 1.5, sin(ang) * 3.62), rad_to_deg(-ang) + 90, Color(0.3, 0.28, 0.26))
		cyl(0.1, 0.1, 1.7, v + Vector3(cos(ang + 0.2) * 3.05, 4.75, sin(ang + 0.2) * 3.05), MERMER.lightened(0.2), 8)
	dome(3.0, v + Vector3(0, 6.75, 0), Color(0.62, 0.6, 0.58), 0.75)
	cyl(0.5, 0.4, 1.0, v + Vector3(0, 9.0, 0), MERMER, 12)
	# Katedral cephesinde sütunlu galeriler (dört sıra) ve üçgen alınlık
	var d := Vector3(-5.0, 0, -1.0)
	for row in 4:
		cornice(6.3, 0.2, 2.8 + row * 1.5, d + Vector3(0, 0, 7.55), MERMER.lightened(0.15))
	lbox(Vector3(6.2, 0.1, 0.1), d, Vector3(0, 7.0, 7.6), MERMER.lightened(0.2))


func _d_floransa() -> void:
	# Vaftizhane (sekizgen, yeşil-beyaz çizgili) katedralin önünde
	var v := Vector3(0, 0, 13.5)
	var stripe := Color(0.3, 0.5, 0.36)
	cyl(3.4, 3.4, 6.0, v, MERMER, 8, true)
	for k in 3:
		cyl(3.45, 3.45, 0.25, v + Vector3(0, 1.6 + k * 1.8, 0), stripe, 8)
	cyl(3.0, 1.0, 1.8, v + Vector3(0, 6.0, 0), MERMER.darkened(0.05), 8)
	cyl(0.6, 0.4, 1.0, v + Vector3(0, 7.8, 0), MERMER, 8)
	# Kubbe kasnağındaki yuvarlak pencereler zaten var; kubbe tepesine fener ve bilye ayrıntısı
	var c := Vector3(0, 0, -6.5)
	for k in 8:
		var ang := TAU * k / 8.0 + PI / 8.0
		cyl(0.12, 0.12, 1.4, c + Vector3(cos(ang) * 0.75, 16.2, sin(ang) * 0.75), MERMER.lightened(0.2), 6)
	# Nef yan duvarlarında sivri pencereler
	var nave := Vector3(0, 0, 3.0)
	for side in [-1, 1]:
		for k in 4:
			opening(0.9, 2.2, nave + Vector3(side * 3.53, 3.8, -4.2 + k * 2.7), side * 90.0, Color(0.32, 0.36, 0.5))
	rose(1.1, nave + Vector3(0, 5.3, 6.55))
	cornice(7.0, 13.0, 7.3, nave, MERMER.lightened(0.1))


func _d_venedik() -> void:
	# Kanal boyunca renkli evler, pencereler, gondol direkleri (paline)
	var cols := [Color(0.93, 0.7, 0.55), Color(0.95, 0.85, 0.6), Color(0.85, 0.5, 0.42), Color(0.9, 0.78, 0.7)]
	for k in 4:
		var p := Vector3(-7.2, 0, -12.0 + k * 5.5)
		var h := 6.0 + (k % 2) * 1.5
		box(Vector3(3.4, h, 5.0), p, cols[k], 0, true)
		roof(Vector3(3.6, 1.2, 5.2), p + Vector3(0, h, 0), KIREMIT, 0)
		for row in int(h / 2.2):
			window_row(2, 3.6, 1.4 + row * 2.0, 0.6, 1.2, p, 2.5, 90.0, Color(0.25, 0.2, 0.18))
		cyl(0.2, 0.25, 1.2, p + Vector3(0.5, h + 0.6, 1.2), TUGLA, 8)   # baca
	for k in 5:
		var pole := Vector3(1.6, 0, -10.0 + k * 4.0)
		cyl(0.1, 0.1, 2.6, pole, Color(0.95, 0.95, 0.95), 8)
		for s in 3:
			cyl(0.11, 0.11, 0.3, pole + Vector3(0, 0.4 + s * 0.7, 0), Color(0.2, 0.35, 0.7), 8)
	# Doçlar Sarayı alt revak sütunları
	var p2 := Vector3(8.5, 0, 4.0)
	for k in 7:
		cyl(0.22, 0.22, 2.7, p2 + Vector3(-2.55, 0, -6.0 + k * 2.0), MERMER, 10)


func _d_pompeii() -> void:
	# Sütun başlıkları ve tapınak alınlığı kalıntısı
	var t := Vector3(0, 0, -4.0)
	for c in 6:
		cyl(0.55, 0.45, 0.25, t + Vector3(-3.6 + c * 1.45, 6.4, 4.8), MERMER.darkened(0.04), 12)
	lbox(Vector3(8.6, 0.7, 0.9), t, Vector3(0, 6.6, 4.8), MERMER.darkened(0.08))
	# Zafer takı (Caligula Kemeri) — tuğla kemer
	var g := Vector3(9.0, 0, 9.0)
	for side in [-1, 1]:
		box(Vector3(1.4, 4.5, 1.6), g + Vector3(side * 1.9, 0, 0), Color(0.66, 0.48, 0.38), 0, true)
	box(Vector3(5.2, 1.4, 1.6), g + Vector3(0, 4.5, 0), Color(0.66, 0.48, 0.38))
	# Yoldaki geçiş taşları
	for k in 3:
		cyl(0.4, 0.4, 0.3, Vector3(-6.5 + k * 0.9, 0, 0.5 + k * 0.4), TAS.lightened(0.1), 12)


func _d_alberobello() -> void:
	# Kuru taş duvarlar ve bacalar
	for k in 3:
		box(Vector3(6.0, 0.9, 0.6), Vector3(-9.0 + k * 9.0, 0, 9.0), Color(0.75, 0.72, 0.66), k * 15.0, true)
	var spots := [Vector3(-7, 0, -5), Vector3(1.5, 0, -6.5), Vector3(-8, 0, 1), Vector3(4, 0, 6.5)]
	for p in spots:
		box(Vector3(0.5, 1.4, 0.5), p + Vector3(1.0, 2.0, 0.2), Color(0.97, 0.96, 0.93))


func _d_milano_grazie() -> void:
	var n := Vector3(0, 0, 3.0)
	pilasters(5, 7.6, 6.2, 0, n, 6.05, TUGLA.lightened(0.08))
	rose(1.0, n + Vector3(0, 6.2, 6.06))
	cornice(8.0, 12.0, 6.35, n, MERMER.darkened(0.05), 0.0, 0.2)
	for side in [-1, 1]:
		window_row(4, 10.0, 3.0, 0.8, 1.8, n, 4.03, side * 90.0, Color(0.3, 0.32, 0.4))
	var c := Vector3(0, 0, -5.0)
	cornice(4.8 * 2.0, 4.8 * 2.0, 10.8, c, MERMER.darkened(0.05), 0.0, 0.25)
	# Revaklı küçük avlu (Bramante manastırı)
	for k in 5:
		cyl(0.18, 0.18, 2.6, Vector3(-11.0 + k * 1.6, 0, -6.0), MERMER, 10)
	box(Vector3(7.0, 0.8, 1.0), Vector3(-7.8, 2.6, -6.0), TUGLA)


func _d_segovia() -> void:
	# Üst orta bölümdeki nişler ve taş blok çizgileri
	box(Vector3(1.4, 2.4, 0.2), Vector3(0, 9.2, -1.0), Color(0.55, 0.5, 0.42))
	for k in 12:
		box(Vector3(34.1, 0.05, 1.82), Vector3(0, 1.0 + k * 0.62, -2.0), Color(0.6, 0.55, 0.46))


func _d_toledo() -> void:
	var a := Vector3(-3.0, 0, -4.0)
	cornice(12.0, 12.0, 8.0, a, Color(0.72, 0.64, 0.5))
	for side in 4:
		window_row(5, 10.0, 5.4, 0.8, 1.2, a, 6.0, side * 90.0, KOYU, false)
	crenels(12.0, 8.3, a + Vector3(0, 0, 6.0), Color(0.8, 0.72, 0.58))
	crenels(12.0, 8.3, a + Vector3(0, 0, -6.0), Color(0.8, 0.72, 0.58))


func _d_cordoba() -> void:
	var sand := Color(0.85, 0.74, 0.55)
	var hall := Vector3(0, 0, -3.0)
	crenels(16.6, 6.5, hall + Vector3(0, 0, -7.1), sand, 0.0, 0.8)
	# Mihrap önündeki küçük kubbe
	dome(1.8, hall + Vector3(0, 8.0, -4.0), Color(0.85, 0.75, 0.45), 0.8)
	# Kemerli kapı (Bab al-Wuzara benzeri) yan duvarda
	opening(1.6, 3.4, hall + Vector3(8.83, 0, 0), 90.0, Color(0.55, 0.2, 0.15))


func _d_sevilla() -> void:
	var c := Vector3(-3.0, 0, -2.0)
	rose(1.6, c + Vector3(0, 8.0, 8.56))
	cornice(12.0, 17.0, 9.0, c, Color(0.88, 0.8, 0.64))
	for k in 6:
		cone(0.3, 2.4, c + Vector3(-5.5 + k * 2.2, 12.0, 8.3), Color(0.84, 0.76, 0.6), 6)
	var t := Vector3(8.0, 0, -4.0)
	for side in 4:
		lbox(Vector3(1.4, 0.15, 0.6), t, Vector3(0, 9.0, 2.2).rotated(Vector3.UP, side * PI / 2.0), Color(0.95, 0.9, 0.8))


func _d_alhambra() -> void:
	var red := Color(0.74, 0.44, 0.3)
	crenels(16.0, 5.0, Vector3(-11.0, 0, 0), red, 90.0)
	crenels(16.0, 5.0, Vector3(11.0, 0, 0), red, 90.0)
	# Aslanlı Avlu çeşmesi: havuz, 12 aslan (sade bloklar), çanak
	var f := Vector3(0, 0, 5.0)
	cyl(1.6, 1.6, 0.4, f, MERMER, 24)
	cyl(1.3, 1.3, 0.42, f, SU, 24)
	for k in 12:
		var ang := TAU * k / 12.0
		box(Vector3(0.35, 0.45, 0.6), f + Vector3(cos(ang) * 1.0, 0.4, sin(ang) * 1.0), MERMER.darkened(0.05), rad_to_deg(-ang))
	cyl(0.2, 0.3, 0.9, f + Vector3(0, 0.4, 0), MERMER, 12)
	cyl(0.8, 0.5, 0.25, f + Vector3(0, 1.3, 0), MERMER, 16)
	# Comares Kulesi pencereleri
	window_row(3, 4.5, 4.0, 0.7, 1.4, Vector3(0, 0, -9.0), 3.02, 0.0, Color(0.3, 0.2, 0.15))


func _d_sagrada_familia() -> void:
	var stone := Color(0.78, 0.68, 0.52)
	# Doğuş Cephesi kapı üstü yeşil "hayat ağacı" (servi) ve kuşlar
	var tree_pos := Vector3(0, 7.0, 2.7)
	var m := SphereMesh.new()
	m.radius = 0.7
	m.height = 3.0
	_add(m, tree_pos + Vector3(0, 1.5, 0), Color(0.25, 0.55, 0.35))
	for k in 4:
		ball(0.15, tree_pos + Vector3(-0.6 + k * 0.4, 3.2, 0.3), Color(0.98, 0.98, 0.98))
	# Cephedeki dalgalı saçaklar
	for k in 8:
		ball(0.6, Vector3(-7.0 + k * 2.0, 9.0, 2.5), stone.lightened(0.05))


func _d_santiago() -> void:
	var granite := Color(0.74, 0.7, 0.6)
	var f := Vector3(0, 0, -4.0)
	# Cephede sütunlar, korkuluk ve heykel kaideleri
	pilasters(6, 9.0, 10.0, 1.0, f, 5.1, granite.lightened(0.05), 0.0, 0.22)
	for k in 9:
		box(Vector3(0.18, 0.6, 0.18), f + Vector3(-4.0 + k, 12.0, 4.8), granite.lightened(0.08))
	for side in [-1, 1]:
		for k in 4:
			cone(0.15, 1.2, f + Vector3(side * 6.5 + (-1.3 + k * 0.85), 19.5, 5.4), granite.darkened(0.08), 6)
