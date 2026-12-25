# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# ExploreWorld3D: Keşif Haritası'nın 3D dünyası.
#   - Ülkeler data/world_countries.geojson'dan kabartma (yükseltilmiş) arazi olarak kurulur;
#     gidilen ülke yüksek ve yeşil, komşular alçak ve soluk.
#   - Dalgalı deniz, gökyüzü, güneş ışığı ve gölgeler, ülkeye serpiştirilmiş ağaçlar.
#   - Miras alanları: direk + fotoğraf panosu (her zaman kameraya döner) + ad etiketi.
#   - Kamera gezgini izler; fare tekerleği yakınlaştırır.
# Konum: boylam/enlem → dünya (x, z). Oyun mantığı heritage.gd'de kalır.
class_name ExploreWorld3D
extends Node3D

## Gidilen ülkenin yüksekliği ve rengi.
@export var land_height: float = 0.45
@export var land_color: Color = Color(0.48, 0.7, 0.36)
@export var land_texture := "cimen"
@export var neighbor_height: float = 0.18
@export var neighbor_color: Color = Color(0.82, 0.78, 0.66)
@export var sea_color: Color = Color(0.16, 0.48, 0.72)
## Haritanın dünya birimi cinsinden genişliği (ülke bu genişliğe sığdırılır).
@export var world_width: float = 34.0
@export var tree_count: int = 170
## Kamera: uzaklık ve eğim (derece).
@export var cam_distance: float = 17.0
@export var cam_pitch: float = 52.0
## Gerçek gölgeler. Bazı okul bilgisayarlarında (GL Compatibility) sahneyi aşırı parlak yapabildiği için
## kapalı; karakterlerin altında yine yuvarlak gölge var. Güçlü ekran kartında açmayı deneyin.
@export var use_shadows: bool = false
## Birinci şahıs görünüm için: ağaç büyüklüğü, ağaçsız alan yarıçapı, deniz boyu, dalga yüksekliği,
## sis yoğunluğu (0 = sis yok), kamera kurulsun mu.
@export var tree_scale: float = 1.0
@export var clear_radius: float = 1.6
@export var sea_size: float = 400.0
@export var wave_height: float = 0.035
@export var fog_density: float = 0.0
@export var make_camera: bool = true

var camera: Camera3D
var follow: Node3D
var sun: DirectionalLight3D

## Ülkenin doğası (Doga.profile). Doluysa ağaçlar, otlar ve çiçekler ülkeye ve mevsime göre dikilir.
var flora: Dictionary = {}
## Tepeler: {"pos": Vector3, "r": yarıçap, "h": yükseklik}. build() çağrılmadan önce doldurulur.
var hills: Array[Dictionary] = []

var _env: Environment
var _lon0: float = 0.0
var _lat0: float = 0.0
var _k: float = 1.0
var _coslat: float = 1.0
var _rng := RandomNumberGenerator.new()
var _white: ImageTexture


func _ready() -> void:
	_rng.seed = 2204
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_white = ImageTexture.create_from_image(img)


## Bir enlem derecesi başına en az bu kadar dünya birimi kullanılır.
## Küçük ölçekli ülke sahnelerinde kıyı ile iç bölgelerin ayrımını korur.
var min_units_per_degree := 0.0


## Ölçeği ayarlar (build bunu kendisi de çağırır; to_world'ü build'den önce kullanmak için).
func prepare(view: Rect2) -> void:
	_lon0 = view.get_center().x
	_lat0 = view.get_center().y
	_coslat = cos(deg_to_rad(_lat0))
	_k = maxf(min_units_per_degree, world_width / maxf(0.01, maxf(view.size.x * _coslat, view.size.y * 1.3)))


## Dünyayı kurar: view = gösterilecek boylam/enlem dikdörtgeni, polys = yürünebilir ülke halkaları.
func build(country_id: String, view: Rect2, polys: Array) -> void:
	prepare(view)
	_build_environment()
	_build_sea()
	var near := view.grow(maxf(view.size.x, view.size.y) * 1.5)
	for c in ContentDB.countries:
		var b: Rect2 = c["bounds"]
		if not b.intersects(near):
			continue
		var mine: bool = c["id"] == country_id
		_build_country(c, mine)
	if flora.is_empty():
		_scatter_trees(view, polys)
	else:
		_plant(view, polys)
	if not make_camera:
		return
	camera = Camera3D.new()
	camera.fov = 42.0
	camera.far = 400.0
	add_child(camera)
	camera.make_current()


func projected_span(view: Rect2) -> float:
	return maxf(view.size.x * _coslat, view.size.y) * _k


func to_world(lonlat: Vector2, y := -1.0) -> Vector3:
	return Vector3((lonlat.x - _lon0) * _coslat * _k, land_height if y < 0.0 else y, -(lonlat.y - _lat0) * _k)


func to_lonlat(p: Vector3) -> Vector2:
	return Vector2(p.x / (_coslat * _k) + _lon0, -p.z / _k + _lat0)


## Ekrandaki noktanın altındaki zemin (ülke yüksekliğinde düzlem). Bulamazsa Vector3.INF.
func pick(screen: Vector2) -> Vector3:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	var hit = Plane(Vector3.UP, land_height).intersects_ray(from, dir)
	return hit if hit != null else Vector3.INF


## Kamerayı izlenen kişiye doğru yumuşakça taşır.
func _process(delta: float) -> void:
	if _env != null and not flora.is_empty():
		_env.sky_rotation.y = fmod(_env.sky_rotation.y + delta * 0.004, TAU)   # bulutlar ağır ağır kayar
	if camera == null:
		return
	var target := follow.global_position if follow else Vector3.ZERO
	var pitch := deg_to_rad(cam_pitch)
	var want := target + Vector3(0, sin(pitch), cos(pitch)) * cam_distance
	camera.global_position = camera.global_position.lerp(want, minf(1.0, delta * 3.0)) if camera.global_position != Vector3.ZERO else want
	camera.look_at(camera.global_position - Vector3(0, sin(pitch), cos(pitch)), Vector3.UP)


func snap_camera() -> void:
	var target := follow.global_position if follow else Vector3.ZERO
	var pitch := deg_to_rad(cam_pitch)
	camera.global_position = target + Vector3(0, sin(pitch), cos(pitch)) * cam_distance
	camera.look_at(target, Vector3.UP)


func zoom(factor: float) -> void:
	cam_distance = clampf(cam_distance * factor, 7.0, 45.0)


# --- Ortam ---------------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.35, 0.58, 0.9)
	sky_mat.sky_horizon_color = Color(0.78, 0.86, 0.95)
	sky_mat.ground_horizon_color = Color(0.78, 0.86, 0.95)
	sky_mat.ground_bottom_color = Color(0.2, 0.35, 0.5)
	if not flora.is_empty():
		sky_mat.sky_top_color = Color(0.20, 0.44, 0.74)
		sky_mat.sky_horizon_color = Color(0.86, 0.89, 0.88)
		sky_mat.ground_horizon_color = Color(0.86, 0.89, 0.88)
		sky_mat.sky_curve = 0.12
		sky_mat.sky_cover = load("res://assets/dokular/bulutlar.webp")
		sky_mat.sky_cover_modulate = Color(0.9, 0.9, 0.9, 1.0)
		if flora.get("kar_var", false):
			sky_mat.sky_top_color = Color(0.45, 0.62, 0.82)
			sky_mat.sky_horizon_color = Color(0.86, 0.91, 0.96)
			sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky.sky_material = sky_mat
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env = env
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.64, 0.7)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	if not flora.is_empty():
		# İkindi güneşi havası: sıcak ışık, biraz daha koyu gölge.
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_white = 1.6
		env.ambient_light_color = Color(0.60, 0.63, 0.72)
		env.ambient_light_energy = 0.8
	if fog_density > 0.0:
		env.fog_enabled = true
		env.fog_light_color = Color(0.78, 0.84, 0.92)
		env.fog_density = fog_density
		env.fog_sky_affect = 0.3
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# Dolgu ışığı: güneşin arkasında kalan yapı cepheleri kararmasın (gölge düşürmez).
	if not flora.is_empty():
		var fill := DirectionalLight3D.new()
		fill.rotation_degrees = Vector3(-24, 145, 0)
		fill.light_energy = 0.55
		fill.light_color = Color(1.0, 0.97, 0.92)
		fill.shadow_enabled = false
		fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		add_child(fill)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.0 if flora.is_empty() else 1.12
	sun.light_color = Color(1.0, 0.96, 0.88) if flora.is_empty() else Color(1.0, 0.93, 0.79)
	sun.shadow_enabled = use_shadows
	sun.directional_shadow_max_distance = 60.0 if make_camera else 140.0
	add_child(sun)


func _build_sea() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(sea_size, sea_size)
	plane.subdivide_width = 104
	plane.subdivide_depth = 104
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec4 deep : source_color;
uniform vec4 shallow : source_color;
uniform float wave_h = 0.035;
uniform float wave_k = 1.0;
varying float wave;
varying vec3 yer;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	yer = w;
	wave = sin(w.x * 0.9 * wave_k + TIME * 1.3) * 0.5 + sin(w.z * 1.1 * wave_k - TIME * 1.1) * 0.5;
	VERTEX.y += wave * wave_h;
}
void fragment() {
	// Küçük dalgacıklar yüzeyin eğimini değiştirir; ufka doğru gökyüzü rengi yansır.
	vec2 p = yer.xz;
	vec2 egim = vec2(
		cos(p.x * 0.61 + p.y * 0.23 + TIME * 1.1) + 0.6 * cos(p.x * 1.7 - p.y * 0.9 - TIME * 1.7),
		cos(p.y * 0.53 - p.x * 0.31 - TIME * 0.9) + 0.6 * cos(p.y * 1.5 + p.x * 1.1 + TIME * 1.5));
	vec3 n = normalize(vec3(egim.x * 0.05, 1.0, egim.y * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float ufuk = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 su = mix(deep.rgb, shallow.rgb, clamp(wave * 0.18 + egim.x * egim.y * 0.09 + 0.42, 0.0, 1.0));
	ALBEDO = mix(su, vec3(0.62, 0.78, 0.86), ufuk * 0.6);
	ROUGHNESS = 0.22;
	METALLIC = 0.0;
	SPECULAR = 0.5;
}
"""
	mat.shader = sh
	mat.set_shader_parameter("deep", sea_color.darkened(0.25))
	mat.set_shader_parameter("shallow", sea_color.lightened(0.1))
	mat.set_shader_parameter("wave_h", wave_height)
	mat.set_shader_parameter("wave_k", 0.035 / maxf(wave_height, 0.001))
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# --- Arazi ---------------------------------------------------------------------

func _build_country(c: Dictionary, mine: bool) -> void:
	var h := land_height if mine else neighbor_height
	var base_color := land_color if mine else neighbor_color
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for ring in c["polygons"]:
		var pts := PackedVector2Array()
		for ll in ring:
			var w := to_world(ll, 0.0)
			pts.append(Vector2(w.x, w.z))
		if pts.size() < 3:
			continue
		var idx := Geometry2D.triangulate_polygon(ring)
		if idx.is_empty():
			idx = WorldMap.fallback_triangulate(ring)
		if idx.is_empty():
			continue
		any = true
		# Üst yüz (renk hafifçe dalgalanır: çimen / toprak lekeleri)
		for i in range(0, idx.size(), 3):
			# Üçgenin yönü sınır verisine göre değişebilir. Ters dönerse yüzey ışığı alttan almış gibi
			# kararır (2026-12-20'de sınırlar yenilenince olan buydu); bu yüzden yön burada düzeltilir.
			var up := (pts[idx[i + 1]] - pts[idx[i]]).cross(pts[idx[i + 2]] - pts[idx[i]]) > 0.0
			for j in ([0, 1, 2] if up else [0, 2, 1]):
				var p := pts[idx[i + j]]
				var n := 0.5 + 0.5 * sin(p.x * 0.7) * cos(p.y * 0.6)
				st.set_color(base_color.lerp(base_color.darkened(0.18) if mine else base_color.lightened(0.05), n))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(p.x, h, p.y))
		# Yan yüzler (kıyı yamaçları)
		var side := base_color.darkened(0.35)
		var shore := Color(0.93, 0.86, 0.62) if mine else side
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			var n3 := Vector3(b.y - a.y, 0, -(b.x - a.x)).normalized()
			for v in [[a, h, side], [b, h, side], [b, 0.0, shore], [a, h, side], [b, 0.0, shore], [a, 0.0, shore]]:
				st.set_color(v[2])
				st.set_normal(n3)
				st.add_vertex(Vector3(v[0].x, v[1], v[0].y))
	if not any:
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	Dokular.apply(mat, land_texture if mine else "cimen")
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)


## Ağaç konmayacak yerler (miras alanları, giriş): boylam/enlem.
var clear_spots: Array[Vector2] = []


func _scatter_trees(view: Rect2, polys: Array) -> void:
	var spots: Array[Vector3] = []
	var centers: Array[Vector3] = []
	for point in clear_spots:
		centers.append(to_world(point))
	var nearby_count := mini(tree_count, centers.size() * 44)
	var tries := 0
	while spots.size() < tree_count and tries < tree_count * 30:
		tries += 1
		var ll := Vector2(_rng.randf_range(view.position.x, view.end.x), _rng.randf_range(view.position.y, view.end.y))
		var w := to_world(ll)
		if spots.size() < nearby_count and tries < nearby_count * 9:
			var center := centers[tries % centers.size()]
			var angle := _rng.randf_range(0.0, TAU)
			var distance := _rng.randf_range(clear_radius + 9.0, clear_radius + 98.0)
			w = center + Vector3(cos(angle), 0.0, sin(angle)) * distance
			ll = to_lonlat(w)
		var blocked := false
		for c in centers:
			if c.distance_to(w) < clear_radius:
				blocked = true
		if blocked:
			continue
		for ring in polys:
			if Geometry2D.is_point_in_polygon(ll, ring):
				spots.append(w)
				break
	if spots.is_empty():
		return
	# Yumuşak, yuvarlak taçlı ağaçlar (çam yerine yaprak topu)
	var crown := SphereMesh.new()
	crown.radius = 0.36
	crown.height = 0.78
	crown.radial_segments = 10
	crown.rings = 5
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.06
	trunk.bottom_radius = 0.08
	trunk.height = 0.3
	trunk.radial_segments = 6
	for part in [[trunk, Color(0.45, 0.32, 0.2), 0.15], [crown, Color(0.32, 0.58, 0.3), 0.62]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = part[0]
		mm.instance_count = spots.size()
		for i in spots.size():
			var s := _rng.randf_range(0.7, 1.3) * tree_scale
			var t := Transform3D(Basis().scaled(Vector3(s, s, s)), spots[i] + Vector3(0, part[2] * s, 0))
			mm.set_instance_transform(i, t)
			mm.set_instance_color(i, (part[1] as Color).lightened(_rng.randf_range(-0.1, 0.15)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.9
		mmi.material_override = mat
		add_child(mmi)


## Ağaçları belli noktaların çevresinden kaldırmak yerine, bu noktalara açıklık (düz alan) konur.
func add_plaza(lonlat: Vector2, radius := 0.9, color := Color(0.85, 0.78, 0.6)) -> void:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = 0.04
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	mi.position = to_world(lonlat) + Vector3(0, 0.02, 0)
	add_child(mi)


# --- Miras alanı panosu ------------------------------------------------------------

## Direk + fotoğraf panosu + etiket. Döndürür: {root, frame, photo, badge, tag}.
func add_pin(lonlat: Vector2, texture: Texture2D, title: String) -> Dictionary:
	var root := Node3D.new()
	root.position = to_world(lonlat)
	add_child(root)
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.04
	pm.bottom_radius = 0.05
	pm.height = 1.6
	pole.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.35, 0.24, 0.14)
	pole.material_override = pmat
	pole.position.y = 0.8
	root.add_child(pole)
	var frame := Sprite3D.new()
	frame.texture = _white
	frame.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	frame.pixel_size = 1.75 / 4.0
	frame.position.y = 2.25
	frame.shaded = false
	root.add_child(frame)
	var photo := Sprite3D.new()
	photo.texture = texture
	photo.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	if texture:
		var sz := texture.get_size()
		var side := minf(sz.x, sz.y)
		photo.region_enabled = true
		photo.region_rect = Rect2((sz - Vector2(side, side)) / 2.0, Vector2(side, side))
		photo.pixel_size = 1.5 / side
	photo.position = Vector3(0, 2.25, 0.01)
	photo.render_priority = 1
	photo.shaded = false
	root.add_child(photo)
	var badge := Label3D.new()
	badge.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	badge.font_size = 96
	badge.outline_size = 24
	badge.pixel_size = 0.006
	badge.position = Vector3(0, 2.25, 0.03)
	badge.render_priority = 2
	badge.outline_render_priority = 1
	root.add_child(badge)
	var tag := Label3D.new()
	tag.text = title
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 40
	tag.outline_size = 14
	tag.pixel_size = 0.0075
	tag.modulate = Color(0.15, 0.1, 0.05)
	tag.outline_modulate = Color(1, 0.98, 0.9)
	tag.position.y = 3.35
	tag.no_depth_test = true
	root.add_child(tag)
	return {"root": root, "frame": frame, "photo": photo, "badge": badge, "tag": tag}


## Giriş yeri: iskele/platform + simge + ad.
func add_entry(lonlat: Vector2, icon: Texture2D, title: String) -> void:
	add_plaza(lonlat, 1.1, Color(0.75, 0.72, 0.68))
	var root := Node3D.new()
	root.position = to_world(lonlat)
	add_child(root)
	if icon:
		var s := Sprite3D.new()
		s.texture = icon
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.9 / maxf(icon.get_width(), 1)
		s.position.y = 1.9
		s.shaded = false
		root.add_child(s)
	var tag := Label3D.new()
	tag.text = title
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 36
	tag.outline_size = 12
	tag.pixel_size = 0.0075
	tag.position.y = 2.6
	tag.no_depth_test = true
	root.add_child(tag)


func add_person(look: Dictionary, lonlat: Vector2, backpack := false) -> Chibi3D:
	var p := Chibi3D.new()
	add_child(p)
	p.setup(look, backpack)
	p.position = to_world(lonlat)
	return p


# --- Ülkeye özgü bitkiler (birinci şahıs) -------------------------------------------------------

## Bitki dikilmeyecek yapılar (istasyon, oyun alanı, havalimanı): {"pos": Vector3, "r": yarıçap}.
var blocked: Array[Dictionary] = []


func _is_blocked(p: Vector3, margin := 0.0) -> bool:
	for b in blocked:
		if Vector2(p.x - b["pos"].x, p.z - b["pos"].z).length() < float(b["r"]) + margin:
			return true
	return false


func _in_polys(ll: Vector2, polys: Array) -> bool:
	for ring in polys:
		if Geometry2D.is_point_in_polygon(ll, ring):
			return true
	return false


func _lift(p: Vector3) -> Vector3:
	for hill in hills:
		p.y += Doga.hill_height(hill, p)
	return p


func _pick_kind(weights: Dictionary) -> String:
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var roll := _rng.randf() * total
	for k in weights:
		roll -= float(weights[k])
		if roll <= 0.0:
			return str(k)
	return "yaprakli"


## Durakların çevresine ayrıntılı ağaç, çalı, taş, ot ve çiçek; uzağa sade ağaçlar diker.
func _plant(view: Rect2, polys: Array) -> void:
	for hill in hills:
		Doga.add_hill(self, hill, land_color)
	var weights: Dictionary = flora.get("agaclar", {"yaprakli": 1})
	var density := float(flora.get("ot", 1.0))
	var tree_share := float(flora.get("agac_orani", 1.0))
	var meshes := {}
	for kind in weights:
		var fine: Array = []
		var coarse: Array = []
		for col in Doga.leaf_colors(str(kind), flora):
			fine.append(Doga.tree_mesh(str(kind), col))
			coarse.append(Doga.tree_mesh(str(kind), col, true))
		meshes[kind] = [fine, coarse]
	var grass := land_color.lightened(0.06)
	if flora.get("kar_var", false):
		grass = Color("#b9c4a4")
	elif land_texture != "cimen":
		grass = Color("#b9ad62")
	var tuft := Doga.tuft_mesh(grass)
	var rock := Doga.rock_mesh()
	var bush := Doga.bush_mesh(Doga.leaf_colors("yaprakli", flora)[0].darkened(0.08))
	var shadow := Doga.shadow_mesh()
	var flowers: Array = []
	for code in flora.get("cicekler", []):
		flowers.append(Doga.flower_mesh(Color(str(code))))
	var bloom := {"ilkbahar": 1.0, "yaz": 0.7, "sonbahar": 0.25, "kis": 0.0}.get(str(flora.get("mevsim", "")), 0.7) as float

	for spot in clear_spots:
		var center := to_world(spot)
		# Ağaçlar ve gölgeleri
		var groups := {}
		var shadows: Array[Transform3D] = []
		var taken: Array[Vector3] = []
		for i in int(58 * tree_share):
			var angle := _rng.randf_range(0.0, TAU)
			var p := center + Vector3(cos(angle), 0, sin(angle)) * (clear_radius + 6.0 + 100.0 * pow(_rng.randf(), 0.8))
			if not _free(p, polys, taken, 5.0, clear_radius):
				continue
			taken.append(p)
			var kind := _pick_kind(weights)
			var variant := _rng.randi() % (meshes[kind][0] as Array).size()
			var s := _rng.randf_range(0.85, 1.45)
			var at := _lift(p)
			var key := "%s|%d" % [kind, variant]
			if not groups.has(key):
				groups[key] = [] as Array[Transform3D]
			groups[key].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.92, 1.12), s)), at))
			if at.y < p.y + 0.05:
				shadows.append(Transform3D(Basis().scaled(Vector3(2.3, 1, 2.3) * s), p + Vector3(0.5, 0.045, 0.35)))
		for key in groups:
			var part := (key as String).split("|")
			Doga.scatter(self, meshes[part[0]][0][int(part[1])], groups[key], center, 330.0, 0.14, 0.0012)
		var sh := Doga.scatter(self, shadow, shadows, center, 120.0)
		if sh != null:
			sh.material_override = Doga.shadow_material()
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Yer örtüsü: anıtın meydanı (yaklaşık 20 m) dışında, yürünen çevrede
		for layer in [[tuft, 950 * density, 0.85, 1.7, 95.0, 0.05], [rock, 14, 0.6, 1.6, 170.0, 0.0], [bush, 26 * density, 0.8, 1.5, 190.0, 0.01]]:
			var list: Array[Transform3D] = []
			for i in int(layer[1]):
				_ground_spot(center, polys, list, layer[2], layer[3])
			Doga.scatter(self, layer[0], list, center, layer[4], 0.16, layer[5])
		for f in flowers:
			var list: Array[Transform3D] = []
			for cluster in int(11 * density * bloom):   # çiçekler öbek öbek açar
				var a := _rng.randf() * TAU
				var mid := center + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(24.0, 60.0)
				for i in 13:
					var p := mid + Vector3(_rng.randfn(0.0, 1.7), 0, _rng.randfn(0.0, 1.7))
					if _in_polys(to_lonlat(p), polys) and _lift(p).y < p.y + 0.01 and not _on_road(p) and not _is_blocked(p):
						list.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.9, 1.5)), p))
			Doga.scatter(self, f, list, center, 100.0, 0.0, 0.05)

	# Uzaktaki ağaçlar: sade biçim, bütün ülkeye yayılır
	var far := {}
	var tries := 0
	var planted := 0
	var wanted := int(tree_count * 0.62 * tree_share)
	while planted < wanted and tries < wanted * 12:
		tries += 1
		var ll := Vector2(_rng.randf_range(view.position.x, view.end.x), _rng.randf_range(view.position.y, view.end.y))
		var p := to_world(ll)
		if not _in_polys(ll, polys) or _on_road(p) or _is_blocked(p, 3.0):
			continue
		var near_site := false
		for spot in clear_spots:
			if to_world(spot).distance_to(p) < clear_radius + 60.0:
				near_site = true
				break
		if near_site:
			continue
		var kind := _pick_kind(weights)
		var variant := _rng.randi() % (meshes[kind][1] as Array).size()
		var key := "%s|%d" % [kind, variant]
		if not far.has(key):
			far[key] = [] as Array[Transform3D]
		far[key].append(Transform3D(Basis().scaled(Vector3.ONE * _rng.randf_range(0.9, 1.6)), _lift(p)))
		planted += 1
	for key in far:
		var part := (key as String).split("|")
		var node := Doga.scatter(self, meshes[part[0]][1][int(part[1])], far[key], Vector3.ZERO, 0.0, 0.14)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Yolların orta çizgileri (dünya koordinatı, [başlangıç, bitiş]); üstüne bitki dikilmez.
var roads: Array = []


func _on_road(p: Vector3, margin := 2.6) -> bool:
	var q := Vector2(p.x, p.z)
	for r in roads:
		if Geometry2D.get_closest_point_to_segment(q, Vector2(r[0].x, r[0].z), Vector2(r[1].x, r[1].z)).distance_to(q) < margin:
			return true
	return false


func _free(p: Vector3, polys: Array, taken: Array[Vector3], gap: float, clear: float) -> bool:
	for spot in clear_spots:
		if to_world(spot).distance_to(p) < clear:
			return false
	for t in taken:
		if t.distance_squared_to(p) < gap * gap:
			return false
	return _in_polys(to_lonlat(p), polys) and not _on_road(p, 4.5) and not _is_blocked(p, 3.0)


func _ground_spot(center: Vector3, polys: Array, list: Array[Transform3D], small: float, large: float) -> void:
	var a := _rng.randf() * TAU
	var p := center + Vector3(cos(a), 0, sin(a)) * lerpf(22.5, 82.0, pow(_rng.randf(), 0.8))
	if not _in_polys(to_lonlat(p), polys) or _on_road(p) or _is_blocked(p):
		return
	list.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(small, large)), _lift(p)))
