# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Doga: birinci şahıs keşifte ülkenin doğasını kurar. Her ülkenin kendi ağaçları, zemin rengi ve
# çiçekleri vardır (data/doga.json); mevsim ise yolculuk tarihine göre değişir:
#   ilkbahar: bol çiçek, Japonya'da mart ve nisanda kiraz çiçeği   |  sonbahar: sarı-turuncu yapraklar
#   kış: yapraklar seyrek ve soluk, "kar": true olan ülkelerde kar |  yaz: canlı yeşil
# Böylece öğrenci bavulunu hazırlarken seçtiği mevsimi gittiği yerde gerçekten görür.
#
# Başarım: ağaç, ot, çiçek ve gölgeler durak durak MultiMesh ile çizilir; uzaktaki duraklarınki
# hiç çizilmez (visibility_range_end). Bütün parçalar kodla kurulur, indirilmiş model yoktur.
class_name Doga
extends RefCounted

const PATH := "res://data/doga.json"
const GOVDE := Color("#7a5638")

static var _data: Dictionary = {}
static var _materials: Dictionary = {}


## Ülkenin doğa ayarları + mevsim: varsayılan değerlerin üstüne ülkenin satırı yazılır.
static func profile(country_id: String, month: int) -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if parsed is Dictionary else {"varsayilan": {}}
	var p: Dictionary = (_data.get("varsayilan", {}) as Dictionary).duplicate(true)
	p.merge(_data.get(country_id, {}), true)
	var season := Season.season_for(ContentDB.country_latitude(country_id), month, country_id) if month > 0 else ""
	p["mevsim"] = season
	p["kar_var"] = bool(p.get("kar", false)) and season == "kis"
	p["sakura"] = country_id == "JPN" and month in [3, 4]
	var ground := Color(str(p.get("zemin", "#8fc25a")))
	if str(p.get("doku", "cimen")) == "cimen":
		match season:
			"sonbahar":
				ground = ground.lerp(Color("#cdb35a"), 0.4)
			"kis":
				ground = Color("#eef3f8") if p["kar_var"] else ground.lerp(Color("#b9b184"), 0.45)
			"ilkbahar":
				ground = ground.lerp(Color("#86cf55"), 0.25)
	p["zemin_renk"] = ground
	return p


# --- Örgü (mesh) kurma: köşe renkli tek parça ağaçlar ---------------------------------------

class Kurucu:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()

	## Hazır bir şekli yerine koyar. Alt yarısı koyu, üst yarısı açık boyanır (yumuşak ışık etkisi).
	func add(mesh: PrimitiveMesh, xf: Transform3D, color: Color, shade := 0.24) -> void:
		var a := mesh.get_mesh_arrays()
		var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ai: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var start := v.size()
		var nb := xf.basis.inverse().transposed()
		for i in av.size():
			var nn := (nb * an[i]).normalized()
			v.append(xf * av[i])
			n.append(nn)
			c.append(color.darkened(shade * (0.5 - 0.5 * nn.y)).lightened(0.10 * maxf(0.0, nn.y)))
		for i in ai:
			idx.append(start + i)

	func tri(a: Vector3, b: Vector3, d: Vector3, ca: Color, cb: Color, cd: Color, normal := Vector3.UP) -> void:
		for item in [[a, ca], [b, cb], [d, cd]]:
			idx.append(v.size())
			v.append(item[0])
			n.append(normal)
			c.append(item[1])

	func bitir() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


static func _ball(r: float, seg := 9, rings := 5) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = rings
	return m


static func _stick(bottom: float, top: float, h: float, seg := 6) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	m.cap_bottom = false
	return m


static func _at(p: Vector3, s := Vector3.ONE, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled_local(s), p)


## Ağaç örgüsü. Boylar metre; yaprak rengi köşelere işlenir. low = uzaktakiler için sade biçim.
static func tree_mesh(kind: String, leaf: Color, low := false) -> ArrayMesh:
	var k := Kurucu.new()
	if low:
		match kind:
			"cam", "servi":
				var h := 7.0 if kind == "cam" else 8.0
				k.add(_stick(1.5 if kind == "cam" else 0.75, 0.05, h, 6), _at(Vector3(0, h * 0.5 + 0.5, 0)), leaf)
			"fistik", "akasya", "palmiye":
				k.add(_stick(0.16, 0.12, 5.0, 4), _at(Vector3(0, 2.5, 0)), GOVDE)
				k.add(_ball(2.2, 7, 3), _at(Vector3(0, 5.3, 0), Vector3(1, 0.36, 1)), leaf)
			_:
				k.add(_stick(0.2, 0.15, 2.0, 4), _at(Vector3(0, 1.0, 0)), GOVDE)
				k.add(_ball(1.8, 7, 4), _at(Vector3(0, 3.3, 0)), leaf)
		return k.bitir()
	match kind:
		"servi":
			k.add(_stick(0.16, 0.13, 0.9), _at(Vector3(0, 0.45, 0)), GOVDE)
			k.add(_ball(0.82, 9, 6), _at(Vector3(0, 3.6, 0), Vector3(1, 3.6, 1)), leaf)
			k.add(_ball(0.55, 8, 5), _at(Vector3(0.12, 5.6, 0), Vector3(1, 3.4, 1)), leaf.lightened(0.07))
		"cam":
			k.add(_stick(0.22, 0.16, 1.4), _at(Vector3(0, 0.7, 0)), GOVDE)
			for i in 4:
				var r := 2.0 - i * 0.42
				k.add(_stick(r, r * 0.18, 2.1, 9), _at(Vector3(0, 2.0 + i * 1.35, 0), Vector3.ONE, Vector3(0, i * 0.4, 0)), leaf.lightened(i * 0.05), 0.34)
		"fistik":
			k.add(_stick(0.24, 0.17, 5.0), _at(Vector3(0.1, 2.5, 0), Vector3.ONE, Vector3(0, 0, -0.05)), Color("#94603f"))
			for i in 6:
				var a := TAU * i / 6.0
				k.add(_ball(1.25, 8, 4), _at(Vector3(cos(a) * 1.5, 5.4 + (i % 2) * 0.2, sin(a) * 1.5), Vector3(1.15, 0.52, 1.15)), leaf)
			k.add(_ball(1.6, 9, 4), _at(Vector3(0, 5.9, 0), Vector3(1.1, 0.5, 1.1)), leaf.lightened(0.08))
		"akasya":
			k.add(_stick(0.24, 0.16, 2.6), _at(Vector3(0, 1.3, 0)), Color("#7d6148"))
			for i in 3:
				var a := TAU * i / 3.0 + 0.4
				var d := Vector3(cos(a), 0, sin(a))
				k.add(_stick(0.13, 0.08, 2.5, 5), Transform3D(Basis(Vector3.UP.cross(d).normalized(), 0.68), Vector3(0, 2.4, 0) + d * 0.8 + Vector3(0, 0.95, 0)), Color("#7d6148"))
				k.add(_ball(1.75, 8, 4), _at(Vector3(0, 4.5 + i * 0.22, 0) + d * 1.6, Vector3(1.25, 0.26, 1.25)), leaf.lightened(i * 0.03))
			k.add(_ball(1.7, 8, 4), _at(Vector3(0, 5.0, 0), Vector3(1.3, 0.26, 1.3)), leaf.lightened(0.08))
		"palmiye":
			for i in 6:
				var t := i / 6.0
				k.add(_stick(0.25 - t * 0.09, 0.27 - t * 0.09, 1.05, 7), _at(Vector3(t * t * 0.9, 0.5 + i * 0.95, 0), Vector3.ONE, Vector3(0, 0, -t * 0.26)), Color("#a07a50").darkened((i % 2) * 0.1))
			var top := Vector3(1.0, 6.1, 0)
			for i in 11:
				var a := TAU * i / 11.0 + (i % 2) * 0.14
				var d := Vector3(cos(a), 0, sin(a))
				var s := d.cross(Vector3.UP) * 0.36
				var lift := 0.75 if i % 2 == 0 else 0.25
				var p := [top, top + d * 1.1 + Vector3(0, lift, 0), top + d * 2.2 + Vector3(0, lift * 0.55, 0), top + d * 3.1 + Vector3(0, -0.75, 0)]
				var w := [0.35, 1.0, 0.8, 0.0]
				for j in 3:
					var ca := leaf.darkened(0.15 - j * 0.05)
					var cb := leaf.lightened(j * 0.05)
					# Yaprağın iki kanadı ortadan hafifçe aşağı kıvrılır.
					for side in [-1.0, 1.0]:
						var ea: Vector3 = p[j] + s * side * w[j] - Vector3(0, 0.16 * w[j], 0)
						var eb: Vector3 = p[j + 1] + s * side * w[j + 1] - Vector3(0, 0.16 * w[j + 1], 0)
						k.tri(p[j], ea, p[j + 1], ca, ca.darkened(0.12), cb)
						k.tri(ea, eb, p[j + 1], ca.darkened(0.12), cb.darkened(0.12), cb)
			for i in 3:
				k.add(_ball(0.17, 6, 3), _at(top + Vector3(cos(i * 2.1) * 0.3, -0.25, sin(i * 2.1) * 0.3)), Color("#8b5a2b"))
		"bambu":
			for i in 7:
				var a := i * 2.4
				var r := 0.25 + 0.13 * i
				var h := 5.2 + (i * 37 % 5) * 0.45
				var base := Vector3(cos(a) * r, 0, sin(a) * r)
				k.add(_stick(0.075, 0.05, h, 5), _at(base + Vector3(0, h * 0.5, 0), Vector3.ONE, Vector3(sin(a) * 0.05, 0, -cos(a) * 0.05)), Color("#a9b655"))
				for j in 3:
					k.add(_ball(0.55, 6, 3), _at(base * (1.4 + j * 0.3) + Vector3(0, h * (0.62 + j * 0.17), 0), Vector3(1.0, 0.55, 1.0)), leaf.lightened(j * 0.05))
		"zeytin":
			k.add(_stick(0.3, 0.2, 1.7), _at(Vector3(0, 0.85, 0), Vector3.ONE, Vector3(0, 0, 0.1)), Color("#85705a"))
			for b in [[0.0, 2.6, 0.0, 1.2], [0.9, 2.3, 0.3, 0.9], [-0.8, 2.35, -0.3, 0.95], [0.1, 2.4, -0.9, 0.85]]:
				k.add(_ball(b[3], 8, 5), _at(Vector3(b[0], b[1], b[2]), Vector3(1.1, 0.82, 1.1)), leaf)
		"okaliptus":
			k.add(_stick(0.24, 0.13, 4.6), _at(Vector3(0, 2.3, 0)), Color("#d8cdbb"))
			for b in [[0.0, 6.0, 0.0, 1.35], [1.1, 5.1, 0.3, 1.0], [-1.0, 4.7, 0.5, 0.95], [0.2, 4.5, -1.1, 0.9]]:
				k.add(_ball(b[3], 8, 5), _at(Vector3(b[0], b[1], b[2]), Vector3(1.0, 0.85, 1.0)), leaf)
		_:   # yaprakli, kiraz
			k.add(_stick(0.27, 0.17, 2.3), _at(Vector3(0, 1.15, 0)), GOVDE)
			for b in [[0.0, 3.9, 0.0, 1.55], [1.15, 3.2, 0.35, 1.1], [-1.05, 3.3, 0.5, 1.15], [0.1, 3.1, -1.15, 1.1], [-0.2, 4.9, -0.1, 0.95]]:
				k.add(_ball(b[3], 9, 5), _at(Vector3(b[0], b[1], b[2]), Vector3(1.0, 0.88, 1.0)), leaf.lightened((b[1] - 3.0) * 0.05))
	return k.bitir()


## Ağacın yaprak renkleri (mevsime göre); birden çok renk varsa ağaçlar karışık boyanır.
static func leaf_colors(kind: String, p: Dictionary) -> Array[Color]:
	var season := str(p.get("mevsim", ""))
	var out: Array = []
	match kind:
		"servi": out = [Color("#3f7447")]
		"cam": out = [Color("#dfe9ee"), Color("#4c8057")] if p.get("kar_var", false) else [Color("#3f7d4f"), Color("#4f8b55")]
		"fistik": out = [Color("#5a9a4c")]
		"palmiye": out = [Color("#6aa84a"), Color("#7fb34f")]
		"akasya": out = [Color("#8aa648"), Color("#77994a")]
		"bambu": out = [Color("#8fc255"), Color("#7ab54f")]
		"zeytin": out = [Color("#94a873"), Color("#86a068")]
		"okaliptus": out = [Color("#8fb07f"), Color("#7ea472")]
		"kiraz":
			if p.get("sakura", false):
				out = [Color("#ffc2d6"), Color("#ffacc8"), Color("#ffd9e5")]
			elif season == "sonbahar":
				out = [Color("#d9532f"), Color("#eb8a35")]
			else:
				out = [Color("#6db04e"), Color("#7dbb57")]
		_:
			match season:
				"sonbahar": out = [Color("#e8a33a"), Color("#d9682f"), Color("#c9b341"), Color("#b8442e")]
				"kis": out = [Color("#dfe8ee")] if p.get("kar_var", false) else [Color("#9a9a62"), Color("#a48f5e")]
				"ilkbahar": out = [Color("#82c653"), Color("#9ad35f"), Color("#6fb84f")]
				_: out = [Color("#5fae4a"), Color("#74bb50"), Color("#4f9f49")]
	var typed: Array[Color] = []
	typed.assign(out)
	return typed


## Köşe renkli ortak malzeme. sway > 0: rüzgârda hafif salınır (ot, çiçek, ağaç tepesi).
static func material(sway := 0.0) -> ShaderMaterial:
	if not _materials.has(sway):
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float sway = 0.0;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = VERTEX.y * VERTEX.y * sway;
	VERTEX.x += sin(TIME * 1.7 + w.x * 0.35 + w.z * 0.2) * bend;
	VERTEX.z += cos(TIME * 1.3 + w.x * 0.2 + w.z * 0.3) * bend * 0.6;
}
void fragment() {
	// İnce yaprakların arka yüzü de öndeki kadar aydınlık olsun.
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
"""
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("sway", sway)
		_materials[sway] = m
	return _materials[sway]


## Noktalara aynı örgüden serper. origin: grubun merkezi (uzaklık sınırı buna göre ölçülür).
static func scatter(parent: Node3D, mesh: Mesh, xforms: Array[Transform3D], origin: Vector3, reach := 0.0, tint := 0.0, sway := 0.0) -> MultiMeshInstance3D:
	if xforms.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = tint > 0.0
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		var t := xforms[i]
		t.origin -= origin
		mm.set_instance_transform(i, t)
		if tint > 0.0:
			var k := 1.0 - tint * float((i * 7919) % 100) / 100.0
			mm.set_instance_color(i, Color(k, k, k))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material(sway)
	node.position = origin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if reach > 0.0 and reach < 120.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if reach > 0.0:
		node.visibility_range_end = reach
	parent.add_child(node)
	return node


static func tuft_mesh(color: Color) -> ArrayMesh:
	var k := Kurucu.new()
	for i in 7:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var s := d.cross(Vector3.UP) * 0.045
		var b := d * (0.04 + 0.022 * i)
		var h := 0.34 + 0.07 * (i % 4)
		k.tri(b - s, b + s, b + d * 0.16 + Vector3(0, h, 0), color.darkened(0.2), color.darkened(0.2), color.lightened(0.22))
	return k.bitir()


static func flower_mesh(petal: Color) -> ArrayMesh:
	var k := Kurucu.new()
	for f in 3:
		var a := f * 2.1 + 0.4
		var root := Vector3(cos(a), 0, sin(a)) * 0.17
		var h := 0.36 + 0.09 * f
		k.add(_stick(0.012, 0.012, h, 3), _at(root + Vector3(0, h * 0.5, 0)), Color("#5c9a45"))
		var c := root + Vector3(0, h, 0)
		for i in 5:
			var t := TAU * i / 5.0
			var d := Vector3(cos(t), 0.32, sin(t)) * 0.13
			var s := Vector3(-sin(t), 0, cos(t)) * 0.062
			k.tri(c, c + d * 0.72 - s, c + d * 0.72 + s, petal.darkened(0.12), petal, petal)
			k.tri(c + d * 0.72 - s, c + d * 1.18, c + d * 0.72 + s, petal, petal.lightened(0.15), petal)
		k.add(_ball(0.038, 5, 3), _at(c + Vector3(0, 0.02, 0)), Color("#ffcf3f"))
	return k.bitir()


static func bush_mesh(leaf: Color) -> ArrayMesh:
	var k := Kurucu.new()
	for b in [[0.0, 0.42, 0.0, 0.6], [0.55, 0.3, 0.15, 0.42], [-0.48, 0.32, 0.2, 0.45], [0.05, 0.3, -0.5, 0.42]]:
		k.add(_ball(b[3], 7, 4), _at(Vector3(b[0], b[1], b[2]), Vector3(1, 0.85, 1)), leaf)
	return k.bitir()


static func rock_mesh() -> ArrayMesh:
	var k := Kurucu.new()
	k.add(_ball(0.5, 6, 3), _at(Vector3(0, 0.15, 0), Vector3(1.2, 0.65, 0.9), Vector3(0.1, 0.4, 0.1)), Color("#b3aa9b"), 0.4)
	k.add(_ball(0.3, 5, 3), _at(Vector3(0.6, 0.08, 0.2), Vector3(1, 0.7, 1), Vector3(0, 1.0, 0)), Color("#a59c8d"), 0.4)
	return k.bitir()


static func shadow_mesh() -> ArrayMesh:
	var k := Kurucu.new()
	var mid := Color(0.05, 0.10, 0.04, 0.42)
	var edge := Color(0.05, 0.10, 0.04, 0.0)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		k.tri(Vector3.ZERO, Vector3(cos(a), 0, sin(a)), Vector3(cos(b), 0, sin(b)), mid, edge, edge)
	return k.bitir()


static var _shadow_material: StandardMaterial3D

static func shadow_material() -> StandardMaterial3D:
	if _shadow_material == null:
		_shadow_material = StandardMaterial3D.new()
		_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_material.vertex_color_use_as_albedo = true
		_shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shadow_material.render_priority = -2
	return _shadow_material


# --- Tepeler ------------------------------------------------------------------------------

## Yumuşak tepe: h(r) = H * (0.5 + 0.5 cos(pi r / R)). Oyuncu tepeye çıkmaz, çevresinden dolaşır.
static func hill_height(hill: Dictionary, at: Vector3) -> float:
	var r := Vector2(at.x - hill["pos"].x, at.z - hill["pos"].z).length() / float(hill["r"])
	return 0.0 if r >= 1.0 else float(hill["h"]) * (0.5 + 0.5 * cos(PI * r))


static func add_hill(parent: Node3D, hill: Dictionary, color: Color) -> void:
	var k := Kurucu.new()
	const RINGS := 9
	const SEG := 26
	var radius: float = hill["r"]
	for i in RINGS + 1:
		for j in SEG:
			var a := TAU * j / SEG
			var r := radius * i / RINGS
			var p := Vector3(cos(a) * r, 0, sin(a) * r)
			p.y = hill_height({"pos": Vector3.ZERO, "r": radius, "h": hill["h"]}, p)
			var slope: float = float(hill["h"]) * 0.5 * PI / radius * sin(PI * r / radius)
			k.v.append(p)
			k.n.append(Vector3(cos(a) * slope, 1.0, sin(a) * slope).normalized())
			k.c.append(color.lerp(color.lightened(0.16), p.y / float(hill["h"])).darkened(0.05 * (j % 2)))
	for i in RINGS:
		for j in SEG:
			var a := i * SEG + j
			var b := i * SEG + (j + 1) % SEG
			for q in [a, a + SEG, b, b, a + SEG, b + SEG]:
				k.idx.append(q)
	var node := MeshInstance3D.new()
	node.mesh = k.bitir()
	node.material_override = material()
	node.position = hill["pos"]
	parent.add_child(node)


# --- Canlılık: kuş sürüsü, sıcak hava balonları, uçuşan yaprak / kar ----------------------------

static func birds(count := 7) -> Node3D:
	var root := Node3D.new()
	root.name = "Kuslar"
	var k := Kurucu.new()
	var dark := Color("#46505c")
	k.tri(Vector3(0, 0, -0.35), Vector3(0, 0, 0.35), Vector3(-1.1, 0.0, 0.1), dark, dark, dark.lightened(0.25))
	k.tri(Vector3(0, 0, -0.35), Vector3(0, 0, 0.35), Vector3(1.1, 0.0, 0.1), dark, dark, dark.lightened(0.25))
	var mesh := k.bitir()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, unshaded;
void vertex() {
	float beat = TIME * 7.0 + float(INSTANCE_ID) * 1.7;
	VERTEX.y += abs(VERTEX.x) * sin(beat) * 0.55;
}
void fragment() { ALBEDO = COLOR.rgb; }
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var row := (i + 1) / 2
		var side := -1.0 if i % 2 == 0 else 1.0
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(side * row * 2.0, sin(i * 2.0) * 0.5, row * 1.9)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-12, -4, -4), Vector3(24, 8, 24))
	root.add_child(node)
	return root


## Kapadokya'nın simgesi: çizgili sıcak hava balonu (balon + sepet), 1 birim = 1 metre.
static func balloon(a: Color, b: Color) -> MeshInstance3D:
	var k := Kurucu.new()
	const SEG := 16
	var prof := [[0.55, 0.0], [1.5, 1.3], [2.75, 3.2], [3.3, 5.1], [3.0, 6.8], [1.9, 8.0], [0.0, 8.5]]
	for j in SEG:
		var a0 := TAU * j / SEG
		var a1 := TAU * (j + 1) / SEG
		var col := a if (j / 2) % 2 == 0 else b
		for i in prof.size() - 1:
			var p: Array = prof[i]
			var q: Array = prof[i + 1]
			var v00 := Vector3(cos(a0) * p[0], p[1], sin(a0) * p[0])
			var v01 := Vector3(cos(a1) * p[0], p[1], sin(a1) * p[0])
			var v10 := Vector3(cos(a0) * q[0], q[1], sin(a0) * q[0])
			var v11 := Vector3(cos(a1) * q[0], q[1], sin(a1) * q[0])
			var mid := (v00 + v11) * 0.5
			var nn := Vector3(mid.x, (mid.y - 4.6) * 0.8, mid.z).normalized()
			var c := col.darkened(0.18 * maxf(0.0, -nn.y))
			k.tri(v00, v10, v11, c, c, c, nn)
			k.tri(v00, v11, v01, c, c, c, nn)
	var basket := BoxMesh.new()
	basket.size = Vector3(1.1, 0.8, 1.1)
	k.add(basket, _at(Vector3(0, -1.7, 0)), Color("#9a6a3c"))
	for s in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		k.add(_stick(0.025, 0.025, 1.5, 3), _at(s * 0.45 + Vector3(0, -0.65, 0)), Color("#5a4632"))
	var node := MeshInstance3D.new()
	node.mesh = k.bitir()
	node.material_override = material()
	return node


## Oyuncunun çevresinde uçuşan parçacıklar: kar, kiraz çiçeği yaprağı ya da sonbahar yaprağı. Yoksa null.
static func drift(p: Dictionary) -> CPUParticles3D:
	var color := Color.TRANSPARENT
	var amount := 0
	var fall := 1.2
	if p.get("kar_var", false):
		color = Color.WHITE
		amount = 220
		fall = 1.9
	elif p.get("sakura", false):
		color = Color("#ffb9d0")
		amount = 90
	elif str(p.get("mevsim", "")) == "sonbahar" and (p.get("agaclar", {}) as Dictionary).has("yaprakli"):
		color = Color("#e59a35")
		amount = 45
	if amount == 0:
		return null
	var node := CPUParticles3D.new()
	node.amount = amount
	node.lifetime = 7.0
	node.preprocess = 7.0
	node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	node.emission_box_extents = Vector3(17, 1.5, 17)
	node.direction = Vector3(0.4, -1, 0.1)
	node.spread = 22.0
	node.gravity = Vector3.ZERO
	node.initial_velocity_min = fall * 0.7
	node.initial_velocity_max = fall * 1.3
	node.angular_velocity_min = -90.0
	node.angular_velocity_max = 90.0
	node.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.11, 0.11) if p.get("kar_var", false) else Vector2(0.17, 0.12)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	node.mesh = quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Tek seferlik ışıltı (para toplama, sürpriz kutusu, alanın çözülmesi).
static func burst(parent: Node3D, at: Vector3, colors: Array, amount := 26, speed := 4.0) -> void:
	var node := CPUParticles3D.new()
	node.one_shot = true
	node.explosiveness = 0.95
	node.amount = amount
	node.lifetime = 1.3
	node.direction = Vector3.UP
	node.spread = 65.0
	node.gravity = Vector3(0, -7.0, 0)
	node.initial_velocity_min = speed * 0.6
	node.initial_velocity_max = speed * 1.3
	node.angular_velocity_min = -260.0
	node.angular_velocity_max = 260.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array()
	grad.colors = PackedColorArray()
	for i in colors.size():
		grad.add_point(float(i) / maxf(1.0, colors.size() - 1.0), colors[i])
	node.color_initial_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	node.mesh = quad
	node.position = at
	parent.add_child(node)
	node.emitting = true
	node.finished.connect(node.queue_free)


## Hareketsiz bir modelin yüzlerce küçük parçasını malzemeye göre birkaç büyük parçada toplar.
## Görünüş değişmez; ekran kartına giden çizim çağrısı azalır (tarayıcı ve okul bilgisayarı için).
static func merge(model: Node3D) -> void:
	var tools := {}
	var used: Array[MeshInstance3D] = []
	var stack: Array = [[model, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node = item[0]
		var xf: Transform3D = item[1]
		for child in node.get_children():
			if not (child is Node3D) or not (child as Node3D).visible:
				continue
			var c := child as Node3D
			var at := xf * c.transform
			stack.append([c, at])
			var mi := c as MeshInstance3D
			if mi == null or mi.mesh == null or mi.skin != null or at.basis.determinant() <= 0.0:
				continue
			var keys: Array[String] = []
			for i in mi.mesh.get_surface_count():
				var key := _material_key(mi.get_active_material(i))
				if key != "" and (not mi.mesh is ArrayMesh or (mi.mesh as ArrayMesh).surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLES):
					keys.append(key)
			if keys.size() != mi.mesh.get_surface_count():
				continue
			for i in keys.size():
				var full := "%s|%d|%d" % [keys[i], mi.mesh.surface_get_format(i) if mi.mesh is ArrayMesh else 0, mi.cast_shadow]
				if not tools.has(full):
					var st := SurfaceTool.new()
					tools[full] = [st, mi.get_active_material(i), mi.cast_shadow]
				(tools[full][0] as SurfaceTool).append_from(mi.mesh, i, at)
			used.append(mi)
	for full in tools:
		var out := MeshInstance3D.new()
		out.mesh = (tools[full][0] as SurfaceTool).commit()
		out.material_override = tools[full][1]
		out.cast_shadow = tools[full][2]
		model.add_child(out)
	for mi in used:
		mi.mesh = null


## Aynı görünen opak malzemeler aynı anahtarı alır; saydam ve özel malzemeler birleştirilmez ("").
static func _material_key(material: Material) -> String:
	var m := material as StandardMaterial3D
	if m == null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return ""
	return "%s|%s|%s|%d|%d|%.2f|%.2f|%s|%s|%s" % [m.albedo_color.to_html(), m.albedo_texture, m.normal_texture, m.shading_mode,
		m.cull_mode, m.roughness, m.metallic, m.uv1_scale, m.vertex_color_use_as_albedo, m.emission if m.emission_enabled else ""]
