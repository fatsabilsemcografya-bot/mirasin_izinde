# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Birinci şahıs keşif (Miras Dedektifi 3D): gidilen ülkede kendi gözünle yürüyerek miras alanlarını keşfet.
#   - Biçim, Omogonix'in "How to Make a Basic Horror Game in Godot - Part 1" eğitimindeki yapıdır
#     (korku öğesi yoktur): oyuncu ayrı bir sahne (player.tscn: CharacterBody3D + kapsül + Head + Camera3D),
#     tuşlar Input Map eylemleri (ileri, geri, sola, saga, zipla, kos, konus, hizli_git, duraklat),
#     güneş ışığı + WorldEnvironment (gökyüzü, sis). Esc duraklat menüsünü açar: fare hassasiyeti,
#     ters bakış, kamera sallanması, gölgeler (ayarlar user://keşif_ayarlari.cfg'ye kaydedilir).
#   - Gezgin, gelinen araca göre giriş yerinde başlar (havalimanı, sınır kapısı, gar, liman).
#     Rehber Ada orada karşılar ve ülke sorularını sorar (data/ulke_sorulari.csv).
#   - Her miras alanında alanın 3D modeli (scripts/landmarks.gd), fotoğraflı bilgi panosu ve
#     o alanla özdeşleşmiş tarihî bir karşılama karakteri vardır (data/kisiler.csv).
#     Karaktere yaklaşınca başının üstünde konuşma balonu çıkar: kim olduğunu ve kısa öyküsünü anlatır
#     (kisiler.csv → oyku). E ile konuşunca alanı anlatır ve soruları sorar (data/miras_sorulari.csv).
#   - Sıradaki hedefin üstünde ışık sütunu yanar; üstteki pusula yönü ve uzaklığı gösterir.
#     T tuşu hedefe hızlı gider (ülke büyük olduğu için).
#   - Ölçek: ülke haritası küçültülmüş bir "minyatür park"tır (world_width metre genişliğinde).
#   - Kurallar: data/settings.json → heritage_rules (geçme oranı, puan, para, sırayla açılma).
# Fotoğrafların altındaki yazar/lisans satırını kaldırmayın: CC BY ve CC BY-SA bunu zorunlu tutar.
extends Control

@export_file("*.tscn") var room_scene: String = "res://scenes/home/home.tscn"
@export_file("*.tscn") var credits_scene: String = "res://scenes/credits/credits.tscn"
@export var placeholder_texture: Texture2D
## Ülke haritasının genişliği (metre). Büyütünce alanlar birbirinden uzaklaşır.
@export var world_width: float = 1000.0
## Alanlar (ve giriş yeri) arasında en az bu kadar metre olur; birbirine çok yakın olanlar itilir
## (ör. Roma'daki gar ile Kolezyum). Gerçek konumdan biraz kayabilirler.
@export var min_gap: float = 62.0
## Karakterle konuşma uzaklığı ve konuşma balonunun çıktığı uzaklık (metre).
@export var talk_distance: float = 5.0
@export var bubble_distance: float = 12.0
## Karakterlerin boy çarpanı (modeller 1,35 m; 1,3 ile yaklaşık 1,75 m olur).
@export var person_scale: float = 1.3

const LAND_H := 1.2
const ENTRY_NAMES := {"havalimani": "Havalimanı", "sinir_kapisi": "Sınır kapısı", "gar": "Gar", "liman": "Liman"}

var _sites: Array[Dictionary] = []
var _site_pos: Array[Vector3] = []       # modelin ortası (dünya)
var _site_front: Array[Vector3] = []     # modelin ön yönü
var _npc_pos: Array[Vector3] = []        # karakterin durduğu yer
var _npcs: Array = []                    # Chibi3D ya da null
var _people: Array[Dictionary] = []
var _boards: Array[Dictionary] = []
var _names: Array[Label3D] = []          # alanların uzaktan görünen adları
var _entry: Dictionary = {}
var _entry_pos: Vector3
var _guide_pos: Vector3
var _guide: Chibi3D
var _guide_name: String = "Rehber"
var _country_polys: Array[PackedVector2Array] = []
var _view_rect: Rect2
var _busy: bool = false
var _paused: bool = false
var _target_kind: int = -2               # -1 rehber, 0.. alan, -2 yok
var _arrow_angle: float = 0.0

const PLAYER_SCENE := preload("res://scenes/explore/player.tscn")
const SETTINGS_PATH := "user://keşif_ayarlari.cfg"

var body: ExplorePlayer
var camera: Camera3D
var beacon: MeshInstance3D

@onready var world: ExploreWorld3D = $World
@onready var title_label: Label = $TaskPanel/Margin/Box/Title
@onready var progress_label: Label = $TaskPanel/Margin/Box/Progress
@onready var site_list: VBoxContainer = $TaskPanel/Margin/Box/SiteList
@onready var compass_label: Label = $Compass/Label
@onready var compass_arrow: Control = $Compass/Arrow
@onready var hint_label: Label = $HintLabel
@onready var capture_label: Label = $CaptureLabel
@onready var crosshair: Control = $Crosshair
@onready var bubble: SpeechBubble = $Bubble
@onready var dialogue: DialogueBox = $Dialogue
@onready var photo_card: PanelContainer = $PhotoCard
@onready var photo: TextureRect = $PhotoCard/Margin/Box/Photo
@onready var photo_title: Label = $PhotoCard/Margin/Box/PhotoTitle
@onready var credit_label: Label = $PhotoCard/Margin/Box/CreditLabel
@onready var fade: ColorRect = $Fade


func _ready() -> void:
	Hud.show_bar(true)
	GameState.current_scene = scene_file_path
	$Buttons/RoomButton.pressed.connect(_on_room_pressed)
	$Buttons/CreditsButton.pressed.connect(_on_credits_pressed)
	compass_arrow.draw.connect(_draw_arrow)
	crosshair.draw.connect(func(): crosshair.draw_circle(crosshair.size / 2.0, 3.0, Color(1, 1, 1, 0.9)); crosshair.draw_arc(crosshair.size / 2.0, 7.0, 0, TAU, 24, Color(0, 0, 0, 0.5), 1.5))
	photo_card.hide()
	fade.color.a = 1.0
	_guide_name = str(ContentDB.heritage_rule("guide_name"))
	var country_id := GameState.country_id
	title_label.text = ContentDB.text("heritage_title", {"ulke": ContentDB.country_name(country_id)})
	_sites = ContentDB.sites_for_country(country_id)
	_entry = ContentDB.entry_point(country_id, str(GameState.transport.get("vehicle_id", "ucak")))

	JournalTheme.apply_explore(self)
	Dokular.enabled = bool(_rule("realistic_textures", true))
	# 1) Dünya: ülke kabartması, deniz, gökyüzü, sis, ağaçlar
	_focus(country_id)
	world.world_width = world_width
	world.land_height = LAND_H
	world.neighbor_height = 0.5
	world.tree_count = 4200
	world.tree_scale = 7.0
	world.clear_radius = 46.0
	world.sea_size = world_width * 5.0
	world.wave_height = 0.25
	world.fog_density = 0.0022
	world.make_camera = false
	world.prepare(_view_rect)
	_entry_pos = world.to_world(_entry["lonlat"])
	_place_sites()
	world.clear_spots.assign([_entry["lonlat"]])
	for p in _site_pos:
		world.clear_spots.append(world.to_lonlat(p))
	world.build(country_id, _view_rect, _country_polys)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	floor_shape.position.y = LAND_H
	floor_body.add_child(floor_shape)
	world.add_child(floor_body)

	# 2) Giriş yeri, miras alanları, yollar
	_build_sites()
	_build_entry()
	_build_paths()
	_build_beacon()
	_build_coins()
	_build_surprises()

	# 3) Gezgin (birinci şahıs)
	_build_player()
	_refresh()
	await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.8)
	await get_tree().create_timer(0.5).timeout
	if not GameState.is_site_completed(_intro_id()):
		await _talk_guide()


func _intro_id() -> String:
	return "ulke:" + GameState.country_id


func _lonlat(site: Dictionary) -> Vector2:
	var p := ContentDB.site_lonlat(site)
	if p == Vector2.INF:
		p = ContentDB.get_country(GameState.country_id).get("label", Vector2.ZERO)
	return p


func _short(site: Dictionary) -> String:
	return str(site["ad"]).get_slice(" (", 0)


## Ülkenin giriş yerini ve miras alanlarını içeren parçalarını seçer (denizaşırı topraklar hariç).
func _focus(country_id: String) -> void:
	var c := ContentDB.get_country(country_id)
	var points: Array[Vector2] = [_entry["lonlat"]]
	for site in _sites:
		points.append(_lonlat(site))
	var rect := Rect2(points[0], Vector2.ZERO)
	for p in points:
		rect = rect.expand(p)
	_country_polys.clear()
	if not c.is_empty():
		for ring in c["polygons"]:
			var r := Rect2(ring[0], Vector2.ZERO)
			for p in ring:
				r = r.expand(p)
			for p in points:
				if r.grow(1.0).has_point(p):
					_country_polys.append(ring)
					rect = rect.merge(r)
					break
	_view_rect = rect.grow(maxf(rect.size.x, rect.size.y) * 0.1)


# --- Dünyayı kurma -------------------------------------------------------------------

## Alanların dünyadaki yeri: gerçek konum; birbirine (ya da giriş yerine) çok yakın olanlar itilir.
func _place_sites() -> void:
	_site_pos.clear()
	for site in _sites:
		_site_pos.append(world.to_world(_lonlat(site)))
	for step in 60:
		var moved := false
		for i in _site_pos.size():
			var push := Vector3.ZERO
			var others: Array[Vector3] = [_entry_pos]
			for j in _site_pos.size():
				if j != i:
					others.append(_site_pos[j])
			for o in others:
				var d := _site_pos[i] - o
				d.y = 0
				var len := d.length()
				if len < min_gap:
					var dir := d.normalized() if len > 0.01 else Vector3(cos(i * 2.4), 0, sin(i * 2.4))
					push += dir * (min_gap - len) * (0.6 if o == _entry_pos else 0.5)
			if push != Vector3.ZERO:
				var cand := _site_pos[i] + push
				# Denize itilecekse yön değiştirerek karada kalmaya çalış
				for k in 8:
					if _on_land_poly(cand):
						break
					cand = _site_pos[i] + push.rotated(Vector3.UP, (k + 1) * 0.6 * (1 if k % 2 == 0 else -1))
				_site_pos[i] = cand
				moved = true
		if not moved:
			break


func _on_land_poly(p: Vector3) -> bool:
	var ll := world.to_lonlat(p)
	for ring in _country_polys:
		if Geometry2D.is_point_in_polygon(ll, ring):
			return true
	return false


func _build_sites() -> void:
	var prev := _entry_pos
	for i in _sites.size():
		var site := _sites[i]
		var pos := _site_pos[i]
		var to_prev := prev - pos
		to_prev.y = 0
		var front := to_prev.normalized() if to_prev.length() > 1.0 else Vector3(0, 0, 1)
		_site_front.append(front)
		var model := Landmarks.build(str(site["id"]))
		model.position = pos
		model.rotation.y = atan2(front.x, front.z)
		world.add_child(model)
		var side := front.cross(Vector3.UP).normalized()
		var npc_at := pos + front * 15.5 + side * 2.5
		_npc_pos.append(npc_at)
		var person := ContentDB.person_for_site(str(site["id"]))
		_people.append(person)
		if person.is_empty():
			_npcs.append(null)
		else:
			var npc := world.add_person(ContentDB.person_look(person), Vector2.ZERO)
			npc.position = npc_at
			npc.scale = Vector3.ONE * person_scale
			npc.face(front)
			_npcs.append(npc)
		_boards.append(_add_board(site, pos + front * 15.0 - side * 3.5, front))
		var name := Label3D.new()
		name.text = _short(site).get_slice(",", 0)
		name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name.fixed_size = true
		name.pixel_size = 0.0007
		name.font_size = 44
		name.outline_size = 14
		name.font = JournalTheme.font("Bold")
		name.modulate = Color(1, 0.95, 0.82)
		name.outline_modulate = Color(0.25, 0.13, 0.05)
		name.position = pos + Vector3(0, 30, 0)
		world.add_child(name)
		_names.append(name)
		prev = pos


## Otantik bilgi panosu: taş kaide, oymalı ahşap direkler, küçük kiremit çatı, eski parşömen
## üstünde iğneli fotoğraf, mürekkeple yazılmış ad. Alan çözülünce pasaport damgası basılır,
## kilitliyken önüne "Kilitli" levhası asılır.
func _add_board(site: Dictionary, at: Vector3, front: Vector3) -> Dictionary:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = atan2(front.x, front.z)
	world.add_child(root)
	var wood := Landmarks.mat(Color(0.40, 0.26, 0.15))
	var dark_wood := Landmarks.mat(Color(0.30, 0.19, 0.11))
	_board_box(root, Vector3(3.0, 0.4, 0.7), Vector3(0, 0.2, 0), Landmarks.mat(Landmarks.TAS))
	_board_box(root, Vector3(3.2, 0.08, 0.8), Vector3(0, 0.42, 0), Landmarks.mat(Landmarks.TAS.darkened(0.1)))
	for x in [-1.38, 1.38]:
		_board_box(root, Vector3(0.18, 3.5, 0.18), Vector3(x, 2.2, 0), wood)
		_board_box(root, Vector3(0.26, 0.14, 0.26), Vector3(x, 0.53, 0), dark_wood)
		var knob := MeshInstance3D.new()
		var km := SphereMesh.new()
		km.radius = 0.14
		km.height = 0.28
		knob.mesh = km
		knob.material_override = dark_wood
		knob.position = Vector3(x, 4.05, 0)
		root.add_child(knob)
	var roof := MeshInstance3D.new()
	var rm := PrismMesh.new()
	rm.size = Vector3(3.5, 0.6, 0.9)
	roof.mesh = rm
	roof.material_override = Landmarks.mat(Landmarks.KIREMIT, 0.85, false, "roof")
	roof.position = Vector3(0, 4.05, 0)
	root.add_child(roof)
	_board_box(root, Vector3(3.0, 0.14, 0.24), Vector3(0, 3.7, 0), dark_wood)
	_board_box(root, Vector3(2.62, 2.5, 0.1), Vector3(0, 2.32, -0.04), wood)
	# Parşömen yüzey
	var paper := Sprite3D.new()
	paper.texture = load("res://assets/ui/pano_parsomen.png")
	paper.pixel_size = 2.42 / 640.0
	paper.position = Vector3(0, 2.32, 0.02)
	paper.shaded = true
	paper.render_priority = 1
	root.add_child(paper)
	# Fotoğraf: beyaz kenarlı baskı, hafif eğik, iki raptiye
	var tex := ContentDB.site_image(site)
	if tex == null:
		tex = placeholder_texture
	var holder := Node3D.new()
	holder.position = Vector3(0, 2.78, 0.04)
	holder.rotation_degrees.z = -1.8
	root.add_child(holder)
	var pw := 1.7
	var ph := 1.0
	if tex:
		var sz := tex.get_size()
		var k := minf(pw / sz.x, ph / sz.y)
		pw = sz.x * k
		ph = sz.y * k
	var print_bg := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(pw + 0.12, ph + 0.12)
	print_bg.mesh = qm
	print_bg.material_override = Landmarks.mat(Color(0.97, 0.95, 0.9), 0.9, false, "plain")
	holder.add_child(print_bg)
	var pic := Sprite3D.new()
	pic.texture = tex
	pic.shaded = false
	pic.double_sided = false
	pic.render_priority = 2
	if tex:
		pic.pixel_size = pw / tex.get_size().x
	pic.position = Vector3(0, 0, 0.01)
	holder.add_child(pic)
	for x in [-pw / 2.0 + 0.02, pw / 2.0 - 0.02]:
		var pin := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.045
		pm.height = 0.09
		pin.mesh = pm
		pin.material_override = Landmarks.mat(Color(0.7, 0.12, 0.1), 0.4, false, "plain")
		pin.position = Vector3(x, ph / 2.0 + 0.02, 0.03)
		holder.add_child(pin)
	# Mürekkeple ad ve alt satır (şehir · Dünya Mirası yılı)
	var label := Label3D.new()
	label.text = _short(site).get_slice(",", 0)
	label.font = JournalTheme.font("Bold")
	label.font_size = 72
	label.outline_size = 0
	label.modulate = JournalTheme.INK
	label.pixel_size = 0.0028
	label.width = 2.1 / 0.0028
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector3(0, 1.88, 0.05)
	label.render_priority = 3
	label.shaded = false
	root.add_child(label)
	var sub := Label3D.new()
	var bits: Array[String] = []
	if str(site.get("sehir", "")) != "":
		bits.append(str(site["sehir"]))
	if str(site.get("unesco_yili", "")) != "":
		bits.append("Dünya Mirası %s" % str(site["unesco_yili"]))
	sub.text = " · ".join(bits)
	sub.font = JournalTheme.font("Italic")
	sub.font_size = 48
	sub.outline_size = 0
	sub.modulate = JournalTheme.INK_SOFT
	sub.pixel_size = 0.0028
	sub.position = Vector3(0, 1.48, 0.05)
	sub.render_priority = 3
	root.add_child(sub)
	# Pasaport damgası (çözülünce)
	var stamp := Sprite3D.new()
	stamp.texture = load("res://assets/ui/damga_cozuldu.png")
	stamp.pixel_size = 0.95 / 512.0
	stamp.position = Vector3(0.72, 2.25, 0.08)
	stamp.render_priority = 4
	stamp.visible = false
	root.add_child(stamp)
	# Kilitli levhası (iki zincirle asılı)
	var lock := Node3D.new()
	lock.position = Vector3(0, 2.55, 0.16)
	root.add_child(lock)
	_board_box(lock, Vector3(1.5, 0.48, 0.07), Vector3(0, 0, 0), dark_wood)
	for x in [-0.5, 0.5]:
		_board_box(lock, Vector3(0.03, 0.55, 0.03), Vector3(x, 0.24, -0.02), Landmarks.mat(Color(0.35, 0.33, 0.3), 0.4, false, "plain"))
	var lt := Label3D.new()
	lt.text = "KİLİTLİ"
	lt.font = JournalTheme.font("Bold")
	lt.font_size = 64
	lt.outline_size = 0
	lt.modulate = Color(0.95, 0.85, 0.6)
	lt.pixel_size = 0.004
	lt.position = Vector3(0, 0.24, 0.045)
	lt.render_priority = 5
	lock.add_child(lt)
	return {"root": root, "pic": pic, "stamp": stamp, "lock": lock}


## Pano parçası: kutu (pos = kutunun ortası).
func _board_box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)


func _build_entry() -> void:
	var first := _site_pos[0] if not _site_pos.is_empty() else _entry_pos + Vector3(0, 0, -30)
	var dir := first - _entry_pos
	dir.y = 0
	var front := dir.normalized() if dir.length() > 1.0 else Vector3(0, 0, -1)
	var model := Landmarks.build_entry(str(_entry["tur"]) if str(_entry["tur"]) != "" else "havalimani")
	model.position = _entry_pos
	model.rotation.y = atan2(front.x, front.z)
	world.add_child(model)
	var side := front.cross(Vector3.UP).normalized()
	_guide_pos = _entry_pos + front * 20.0 + side * 2.0
	var gl := {"skin": Color(0.78, 0.56, 0.4), "hair": Color(0.15, 0.1, 0.08), "outfit": Color(0.15, 0.45, 0.45),
		"hat": Color(0.85, 0.75, 0.45), "model": ContentDB.model_path(str(ContentDB.heritage_rule("guide_model")))}
	_guide = world.add_person(gl, Vector2.ZERO)
	_guide.position = _guide_pos
	_guide.scale = Vector3.ONE * person_scale
	var tag := Label3D.new()
	tag.text = str(_entry["ad"])
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font = JournalTheme.font("Bold")
	tag.font_size = 48
	tag.outline_size = 14
	tag.pixel_size = 0.02
	tag.position = _entry_pos + Vector3(0, 19, 0)
	world.add_child(tag)


## Giriş yerinden alanlara, alandan alana kum rengi patika (sadece karada).
func _build_paths() -> void:
	var pts: Array[Vector3] = [_entry_pos]
	for i in _site_pos.size():
		pts.append(_site_pos[i] + _site_front[i] * 17.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for k in pts.size() - 1:
		var a := pts[k]
		var b := pts[k + 1]
		var len := a.distance_to(b)
		var dir := (b - a).normalized()
		var side := dir.cross(Vector3.UP).normalized() * 1.6
		var n := int(len / 3.0)
		for s in n:
			var p0 := a + dir * (s * 3.0)
			var p1 := a + dir * minf(len, s * 3.0 + 3.1)
			if not _on_land(p0) or not _on_land(p1):
				continue
			any = true
			var y := Vector3(0, LAND_H + 0.04, 0)
			for v in [p0 - side, p0 + side, p1 + side, p0 - side, p1 + side, p1 - side]:
				var q: Vector3 = v
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(q.x, 0, q.z) + y)
	if not any:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Landmarks.mat(Color(0.86, 0.76, 0.56), 0.95, false, "path").duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	world.add_child(mi)


func _build_beacon() -> void:
	beacon = MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.6
	m.bottom_radius = 1.4
	m.height = 90.0
	m.radial_segments = 16
	m.cap_top = false
	m.cap_bottom = false
	beacon.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.75, 0.2, 0.25)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	beacon.material_override = mat
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(beacon)


func _build_player() -> void:
	body = PLAYER_SCENE.instantiate()
	body.name = "Gezgin"
	world.add_child(body)
	camera = body.camera
	camera.make_current()
	body.can_stand = _on_land
	_load_settings()
	var look := _guide_pos - _entry_pos
	var start := _entry_pos + look.normalized() * 26.0 if look.length() > 1.0 else _entry_pos
	body.position = Vector3(start.x, LAND_H + 0.05, start.z)
	body.look_at_point(_guide_pos)


# --- Hareket -------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if body == null:
		return
	body.frozen = _busy or _paused
	if body.position.y < LAND_H - 0.5:   # zeminden düşerse geri koy
		body.position.y = LAND_H + 0.05
		body.velocity.y = 0


# --- Gizli gezi paraları ve sürpriz sorular ---------------------------------------------
# Paralar alanların çevresine, ağaçların arasına ve yolların kenarına saklanır; üstünden geçince toplanır.
# Soru işaretli kutuya dokununca o ülkenin sorularından biri sorulur; doğru cevap puan ve para verir.
# Sayılar ve ödüller: data/settings.json → heritage_rules → coin_count, coin_value, surprise_count,
# surprise_points, surprise_money. Toplananlar kayda yazılır (aynı para iki kez alınmaz).

var _coins: Array[Dictionary] = []
var _surprises: Array[Dictionary] = []
var _toast: Label
var _spin: float = 0.0


func _rule(key: String, fallback: Variant) -> Variant:
	var v: Variant = ContentDB.heritage_rule(key)
	return fallback if v == null else v


## Saklanacak yerler: alanların çevresi (meydanın hemen dışı) ve yolların kenarı; sadece karada.
func _hide_spots(count: int, seed_text: String, min_gap_m: float) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(GameState.country_id + seed_text)
	var out: Array[Vector3] = []
	var anchors: Array[Vector3] = [_entry_pos]
	anchors.append_array(_site_pos)
	var tries := 0
	while out.size() < count and tries < count * 60:
		tries += 1
		var p: Vector3
		if rng.randf() < 0.55 and not _site_pos.is_empty():
			# bir alanın çevresinde (yapının arkası, yanları)
			var c: Vector3 = _site_pos[rng.randi() % _site_pos.size()]
			var ang := rng.randf() * TAU
			p = c + Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(19.0, 34.0)
		else:
			# iki durak arasındaki yolun kenarında
			var i := rng.randi() % anchors.size()
			var j := (i + 1) % anchors.size()
			var a: Vector3 = anchors[i]
			var b: Vector3 = anchors[j]
			var t := rng.randf_range(0.2, 0.8)
			var side := (b - a).cross(Vector3.UP).normalized()
			p = a.lerp(b, t) + side * rng.randf_range(-18.0, 18.0)
		p.y = LAND_H
		if not _on_land_poly(p):
			continue
		var ok := true
		for c in anchors:
			if Vector2(p.x - c.x, p.z - c.z).length() < 17.5:
				ok = false
		for q in out:
			if q.distance_to(p) < min_gap_m:
				ok = false
		if ok:
			out.append(p)
	return out


func _build_coins() -> void:
	var n := int(_rule("coin_count", 20))
	if n <= 0:
		return
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.09
	disc.radial_segments = 28
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.8, 0.22)
	gold.metallic = 0.6
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color(0.55, 0.38, 0.05)
	var star := StandardMaterial3D.new()
	star.albedo_color = Color(0.85, 0.6, 0.1)
	var spots := _hide_spots(n, "para", 10.0)
	for i in spots.size():
		var root := Node3D.new()
		root.position = spots[i] + Vector3(0, 1.0, 0)
		world.add_child(root)
		var mi := MeshInstance3D.new()
		mi.mesh = disc
		mi.material_override = gold
		mi.rotation_degrees.x = 90
		root.add_child(mi)
		var inner := MeshInstance3D.new()
		var im := CylinderMesh.new()
		im.top_radius = 0.26
		im.bottom_radius = 0.26
		im.height = 0.1
		im.radial_segments = 5
		inner.mesh = im
		inner.material_override = star
		inner.rotation_degrees.x = 90
		root.add_child(inner)
		var key := "para:%s:%d" % [GameState.country_id, i]
		var taken := GameState.is_site_completed(key)
		root.visible = not taken
		_coins.append({"node": root, "key": key, "taken": taken, "base": root.position.y})


func _build_surprises() -> void:
	var n := int(_rule("surprise_count", 6))
	if n <= 0:
		return
	var pool := _surprise_pool()
	if pool.is_empty():
		return
	var cube := BoxMesh.new()
	cube.size = Vector3(1.1, 1.1, 1.1)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.72, 0.15)
	mat.roughness = 0.4
	mat.emission_enabled = true
	mat.emission = Color(0.45, 0.25, 0.0)
	var spots := _hide_spots(n, "surpriz", 25.0)
	for i in spots.size():
		var root := Node3D.new()
		root.position = spots[i] + Vector3(0, 1.4, 0)
		world.add_child(root)
		var mi := MeshInstance3D.new()
		mi.mesh = cube
		mi.material_override = mat
		root.add_child(mi)
		for side in 4:
			var q := Label3D.new()
			q.text = "?"
			q.font_size = 120
			q.outline_size = 22
			q.modulate = Color(1, 1, 1)
			q.outline_modulate = Color(0.45, 0.25, 0.05)
			q.pixel_size = 0.007
			q.position = Vector3(0, 0, 0.57).rotated(Vector3.UP, side * PI / 2.0)
			q.rotation.y = side * PI / 2.0
			root.add_child(q)
		var key := "surpriz:%s:%d" % [GameState.country_id, i]
		var done := GameState.is_site_completed(key)
		root.visible = not done
		_surprises.append({"node": root, "key": key, "done": done, "q": pool[i % pool.size()], "base": root.position.y, "cool": 0.0})


## Sürpriz soru havuzu: ülke soruları + o ülkenin bütün miras alanı soruları (karışık, ama her seferinde aynı sıra).
func _surprise_pool() -> Array:
	var pool: Array = []
	pool.append_array(ContentDB.questions_for_country(GameState.country_id))
	for site in _sites:
		pool.append_array(ContentDB.questions_for_site(str(site["id"])))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(GameState.country_id + "havuz")
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	return pool


func _update_pickups(delta: float) -> void:
	_spin += delta
	var me := body.position
	for c in _coins:
		if c["taken"]:
			continue
		var node: Node3D = c["node"]
		node.rotation.y = _spin * 2.5
		node.position.y = c["base"] + sin(_spin * 3.0 + node.position.x) * 0.12
		if not _busy and Vector2(me.x - node.position.x, me.z - node.position.z).length() < 1.6:
			c["taken"] = true
			node.visible = false
			var value := int(_rule("coin_value", 20))
			GameState.add_money(value)
			GameState.complete_site(c["key"])
			SaveManager.save_game()
			_show_toast("+%d %s" % [value, ContentDB.setting("currency")])
			_refresh()
	for q in _surprises:
		if q["done"]:
			continue
		var node: Node3D = q["node"]
		node.rotation.y = _spin * 0.8
		node.position.y = q["base"] + sin(_spin * 2.0 + node.position.z) * 0.2
		q["cool"] = maxf(0.0, float(q["cool"]) - delta)
		if not _busy and not _paused and q["cool"] <= 0.0 and Vector2(me.x - node.position.x, me.z - node.position.z).length() < 2.0:
			_ask_surprise(q)


func _ask_surprise(q: Dictionary) -> void:
	_begin_talk()
	var box: Node3D = q["node"]
	box.visible = false   # kutu kameraya çok yakın; soru sırasında gizle
	var asker := {}
	await _say(asker, "Sürpriz soru! Doğru bilirsen ek puan ve gezi parası kazanırsın.")
	var correct := await _ask_questions([q["q"]], asker)
	if correct > 0:
		q["done"] = true
		(q["node"] as Node3D).visible = false
		var pts := int(_rule("surprise_points", 15))
		var money := int(_rule("surprise_money", 40))
		var key := str(ContentDB.heritage_rule("score_key"))
		GameState.add_score(key, pts)
		GameState.add_money(money)
		GameState.complete_site(q["key"])
		SaveManager.save_game()
		await _say(asker, "Harika! +%d %s puanı, +%d %s." % [pts, GameState.SCORE_NAMES.get(key, key), money, ContentDB.setting("currency")])
		_refresh()
	else:
		box.visible = true
		q["cool"] = 6.0   # hemen yeniden açılmasın; biraz uzaklaşıp yeniden deneyebilir
		await _say(asker, "Olsun! Soru işareti burada kalıyor; alanları gezdikten sonra yeniden dene.")
	_end_dialogue()


func _show_toast(text: String) -> void:
	if _toast == null:
		_toast = Label.new()
		_toast.add_theme_font_size_override("font_size", 32)
		_toast.add_theme_font_override("font", JournalTheme.font("Bold"))
		_toast.add_theme_color_override("font_color", Color(1, 0.85, 0.25))
		_toast.add_theme_color_override("font_outline_color", Color(0.3, 0.18, 0.02))
		_toast.add_theme_constant_override("outline_size", 10)
		_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_toast.offset_left = 0
		_toast.offset_right = 0
		_toast.size.y = 50
		_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_toast)
	_toast.text = text
	_toast.modulate.a = 1.0
	_toast.position.y = 120
	var tw := create_tween()
	tw.tween_property(_toast, "position:y", 90.0, 1.2)
	tw.parallel().tween_property(_toast, "modulate:a", 0.0, 1.2).set_delay(0.5)


func _process(_delta: float) -> void:
	if body == null:
		return
	# Karakterler gezgine döner
	var me := body.position
	for i in _npcs.size():
		if _npcs[i] != null and me.distance_to(_npc_pos[i]) < bubble_distance:
			_npcs[i].face(me - _npc_pos[i])
	if me.distance_to(_guide_pos) < bubble_distance * 1.5:
		_guide.face(me - _guide_pos)
	_update_target()
	_update_pickups(_delta)
	for i in _names.size():   # uzaktan ad: sadece hedef ve orta uzaklıktaki alanlar
		var d := Vector2(me.x - _site_pos[i].x, me.z - _site_pos[i].z).length()
		_names[i].visible = i == _target_kind or (d > 45.0 and d < 260.0)
	_update_bubble()
	_update_hint()
	capture_label.visible = not _busy and not _paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	crosshair.visible = not _busy and not _paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## Gezgin karada mı? (Giriş yeri ve alanların çevresi her zaman yürünebilir.)
func _on_land(p: Vector3) -> bool:
	if Vector2(p.x - _entry_pos.x, p.z - _entry_pos.z).length() < 34.0:
		return true
	for sp in _site_pos:
		if Vector2(p.x - sp.x, p.z - sp.z).length() < 24.0:
			return true
	return _on_land_poly(p)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("duraklat") and not _busy:
		get_viewport().set_input_as_handled()
		_set_paused(not _paused)
		return
	if _busy or _paused:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event.is_action_pressed("konus"):
		var n := _nearby()
		if n != -2:
			get_viewport().set_input_as_handled()
			_talk_to(n)
	elif event.is_action_pressed("hizli_git"):
		_fast_travel()


# --- Duraklat menüsü (Esc): devam, ayarlar, nasıl oynanır, odaya dön ---------------------

var _pause_panel: PanelContainer
var _pause_dim: ColorRect


func _set_paused(on: bool) -> void:
	_paused = on
	if _pause_panel == null:
		_build_pause_menu()
	_pause_panel.visible = on
	_pause_dim.visible = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	if not on:
		_save_settings()


func _build_pause_menu() -> void:
	_pause_dim = ColorRect.new()
	_pause_dim.color = Color(0, 0, 0, 0.45)
	_pause_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pause_dim)
	move_child(_pause_dim, fade.get_index())
	_pause_panel = PanelContainer.new()
	_pause_panel.add_theme_stylebox_override("panel", photo_card.get_theme_stylebox("panel"))
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.custom_minimum_size = Vector2(520, 0)
	add_child(_pause_panel)
	move_child(_pause_panel, fade.get_index())
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 22)
	_pause_panel.add_child(m)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	m.add_child(box)
	var title := Label.new()
	title.text = "Oyun duraklatıldı"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.36, 0.2, 0.12))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var help := Label.new()
	help.text = "WASD / ok tuşları: yürü   •   Fare: etrafa bak\nShift: koş   •   Boşluk: zıpla   •   E: konuş\nT: sıradaki hedefe hızlı git   •   Esc: bu menü"
	help.add_theme_font_size_override("font_size", 16)
	help.add_theme_color_override("font_color", Color(0.3, 0.22, 0.14))
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(help)
	var sens_row := HBoxContainer.new()
	var sl := Label.new()
	sl.text = "Fare hassasiyeti"
	sl.add_theme_color_override("font_color", Color(0.3, 0.22, 0.14))
	sl.custom_minimum_size.x = 170
	sens_row.add_child(sl)
	var slider := HSlider.new()
	slider.min_value = 0.0005
	slider.max_value = 0.008
	slider.step = 0.0005
	slider.value = body.sensitivity
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float): body.sensitivity = v)
	sens_row.add_child(slider)
	box.add_child(sens_row)
	var inv := CheckBox.new()
	inv.text = "Yukarı-aşağı bakışı ters çevir"
	inv.button_pressed = body.invert_y
	inv.toggled.connect(func(on: bool): body.invert_y = on)
	for cb in [inv]:
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			cb.add_theme_color_override(st, Color(0.3, 0.22, 0.14))
	box.add_child(inv)
	var bob := CheckBox.new()
	bob.text = "Yürürken kamera sallansın (başı dönenler kapatsın)"
	bob.button_pressed = body.head_bob
	bob.toggled.connect(func(on: bool): body.head_bob = on)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		bob.add_theme_color_override(st, Color(0.3, 0.22, 0.14))
	box.add_child(bob)
	var sh := CheckBox.new()
	sh.text = "Gerçek gölgeler (güçlü ekran kartı için; renkler bozulursa kapatın)"
	sh.button_pressed = world.sun.shadow_enabled
	sh.toggled.connect(func(on: bool): world.sun.shadow_enabled = on)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		sh.add_theme_color_override(st, Color(0.3, 0.22, 0.14))
	box.add_child(sh)
	for b in [["Devam et", func(): _set_paused(false)], ["Görsel kaynakları", _on_credits_pressed], ["Odaya dön (yeni yolculuk)", _on_room_pressed]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.add_theme_font_size_override("font_size", 18)
		btn.custom_minimum_size.y = 42
		btn.pressed.connect(b[1])
		box.add_child(btn)
	_pause_panel.reset_size()
	_pause_panel.position = (get_viewport_rect().size - _pause_panel.size) / 2.0


func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		body.sensitivity = float(cf.get_value("kesif", "hassasiyet", body.sensitivity))
		body.invert_y = bool(cf.get_value("kesif", "ters_y", false))
		body.head_bob = bool(cf.get_value("kesif", "sallanma", true))
		world.sun.shadow_enabled = bool(cf.get_value("kesif", "golgeler", false))


func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("kesif", "hassasiyet", body.sensitivity)
	cf.set_value("kesif", "ters_y", body.invert_y)
	cf.set_value("kesif", "sallanma", body.head_bob)
	cf.set_value("kesif", "golgeler", world.sun.shadow_enabled)
	cf.save(SETTINGS_PATH)


## Yakındaki konuşulabilecek kişi: -1 rehber, 0.. alan, -2 yok.
func _nearby(dist := -1.0) -> int:
	if dist < 0.0:
		dist = talk_distance
	var me := body.position
	var best := -2
	var best_d := dist
	if me.distance_to(_guide_pos) < best_d:
		best = -1
		best_d = me.distance_to(_guide_pos)
	for i in _npc_pos.size():
		var d := me.distance_to(_npc_pos[i])
		if d < best_d and (_npcs[i] == null or _npcs[i].visible or not _is_unlocked(i)):
			best = i
			best_d = d
	return best


# --- Hedef, pusula, balon -----------------------------------------------------------

func _update_target() -> void:
	_target_kind = -2
	if not GameState.is_site_completed(_intro_id()):
		_target_kind = -1
	else:
		for i in _sites.size():
			if _is_unlocked(i) and not GameState.is_site_completed(str(_sites[i]["id"])):
				_target_kind = i
				break
	var tp := _target_point()
	var tdist := Vector2(tp.x - body.position.x, tp.z - body.position.z).length()
	beacon.visible = _target_kind != -2 and tdist > 30.0   # yakındayken ışık sütunu gözü almasın
	if beacon.visible:
		beacon.position = Vector3(tp.x, LAND_H + 45.0, tp.z)
	if _target_kind == -2:
		compass_label.text = "Bütün alanlar çözüldü!" if not _sites.is_empty() else ""
		compass_arrow.visible = false
		return
	compass_arrow.visible = true
	var d := tp - body.position
	var who := _guide_name if _target_kind == -1 else _short(_sites[_target_kind])
	compass_label.text = "Hedef: %s  •  %d m" % [who, int(Vector2(d.x, d.z).length())]
	var fwd := -body.global_transform.basis.z
	_arrow_angle = atan2(fwd.x * d.z - fwd.z * d.x, fwd.x * d.x + fwd.z * d.z)
	compass_arrow.queue_redraw()


func _target_point() -> Vector3:
	if _target_kind == -1:
		return _guide_pos
	if _target_kind >= 0:
		return _npc_pos[_target_kind]
	return body.position


func _draw_arrow() -> void:
	var c := compass_arrow.size / 2.0
	var pts := PackedVector2Array([Vector2(0, -16), Vector2(11, 12), Vector2(0, 5), Vector2(-11, 12)])
	for i in pts.size():
		pts[i] = c + pts[i].rotated(_arrow_angle)
	compass_arrow.draw_colored_polygon(pts, Color(1.0, 0.78, 0.2))
	compass_arrow.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.3, 0.18, 0.05), 2.0, true)


## Yakındaki karakterin başının üstünde öyküsünü anlatan konuşma balonu.
func _update_bubble() -> void:
	if _busy or _paused:
		bubble.hide()
		return
	var me := body.position
	var best := -2
	var best_d := bubble_distance
	if me.distance_to(_guide_pos) < best_d:
		best = -1
		best_d = me.distance_to(_guide_pos)
	for i in _npc_pos.size():
		if _npcs[i] != null and _npcs[i].visible:
			var d := me.distance_to(_npc_pos[i])
			if d < best_d:
				best = i
				best_d = d
	if best == -2:
		bubble.forget()
		return
	var at := (_guide_pos if best == -1 else _npc_pos[best]) + Vector3(0, 2.35 * person_scale / 1.3, 0)
	if camera.is_position_behind(at):
		bubble.hide()
		return
	var hint := "E: konuş" if best_d < talk_distance else "Yaklaş ve E'ye bas"
	if best == -1:
		var text := "Ben %s. Bu gezide rehberinim; ülkeyi, kültürünü ve miras alanlarını birlikte tanıyacağız." % _guide_name
		if GameState.is_site_completed(_intro_id()):
			text = "Işık sütununu takip et! Sıradaki miras alanında seni tarihî bir karakter karşılayacak."
		bubble.show_story("rehber" + str(GameState.is_site_completed(_intro_id())), _guide_name, text, hint)
	else:
		var p: Dictionary = _people[best]
		var story := str(p.get("oyku", ""))
		if story == "":
			story = str(p.get("tanitim", ""))
		var head_line := str(p.get("ad", ""))
		var extra: PackedStringArray = []
		for key in ["unvan", "yasam"]:
			if str(p.get(key, "")) != "":
				extra.append(str(p[key]))
		if not extra.is_empty():
			head_line += " (" + ", ".join(extra) + ")"
		bubble.show_story(str(p.get("id", best)), head_line, story, hint)
	bubble.place(camera.unproject_position(at))


func _update_hint() -> void:
	if _busy or _paused:
		hint_label.visible = false
		return
	hint_label.visible = true
	var n := _nearby()
	if n == -1:
		hint_label.text = "E: %s ile konuş" % _guide_name
	elif n >= 0:
		if _is_unlocked(n):
			hint_label.text = "E: %s" % ("konuş" if _npcs[n] != null else "alanı keşfet")
		else:
			hint_label.text = "%s kilitli. Önce %s" % [_short(_sites[n]), _unlock_hint(n)]
	else:
		hint_label.text = "WASD: yürü • Fare: bak • Shift: koş • Boşluk: zıpla • E: konuş • T: hedefe hızlı git • Esc: menü ve ayarlar"
	if hint_label.text != _last_hint:
		# Deri şerit yazı kadar geniş olsun ve ortada dursun
		_last_hint = hint_label.text
		var w := hint_label.get_minimum_size().x
		hint_label.offset_left = -w / 2.0
		hint_label.offset_right = w / 2.0


var _last_hint := ""


## Ülke büyük: hedefin önüne hızlıca ışınlanır (ekran kararıp açılır).
func _fast_travel() -> void:
	if _target_kind == -2:
		return
	_busy = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	await tw.finished
	var tp := _target_point()
	var from_dir: Vector3 = (_entry_pos - _guide_pos).normalized() if _target_kind == -1 else _site_front[_target_kind]
	var p := tp + from_dir * 7.0
	body.position = Vector3(p.x, LAND_H + 0.05, p.z)
	body.velocity = Vector3.ZERO
	body.look_at_point(tp)
	await get_tree().process_frame
	tw = create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.45)
	_busy = false


# --- Durum ----------------------------------------------------------------------------

func _is_unlocked(i: int) -> bool:
	if not GameState.is_site_completed(_intro_id()):
		return false
	if not bool(ContentDB.heritage_rule("unlock_in_order")) or i == 0:
		return true
	return GameState.is_site_completed(str(_sites[i - 1]["id"])) or GameState.is_site_completed(str(_sites[i]["id"]))


func _unlock_hint(i: int) -> String:
	if not GameState.is_site_completed(_intro_id()):
		return "giriş yerinde (%s) %s ile konuş." % [_entry["ad"], _guide_name]
	return "%s alanını çöz." % _short(_sites[i - 1])


func _refresh() -> void:
	for child in site_list.get_children():
		child.queue_free()
	var done := 0
	for i in _sites.size():
		var completed := GameState.is_site_completed(str(_sites[i]["id"]))
		var unlocked := _is_unlocked(i)
		if completed:
			done += 1
		if _npcs[i] != null:
			_npcs[i].visible = unlocked or completed
		var b: Dictionary = _boards[i]
		(b["pic"] as Sprite3D).modulate = Color(1, 1, 1) if unlocked or completed else Color(0.62, 0.55, 0.45)
		(b["stamp"] as Sprite3D).visible = completed
		(b["lock"] as Node3D).visible = not (unlocked or completed)
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 15)
		row.add_theme_color_override("font_color", JournalTheme.INK_GREEN if completed else (JournalTheme.INK_RED if unlocked else Color(0.52, 0.45, 0.38)))
		row.text = "%s %d. %s" % ["✓" if completed else ("●" if unlocked else "○"), i + 1, _short(_sites[i])]
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		site_list.add_child(row)
	progress_label.text = "Çözülen miras alanı: %d / %d" % [done, _sites.size()]
	if not _coins.is_empty() or not _surprises.is_empty():
		var got := 0
		for c in _coins:
			if c["taken"]:
				got += 1
		var asked := 0
		for q in _surprises:
			if q["done"]:
				asked += 1
		progress_label.text += "\nGezi parası: %d / %d   •   Sürpriz soru: %d / %d" % [got, _coins.size(), asked, _surprises.size()]


# --- Diyaloglar --------------------------------------------------------------------

func _begin_talk() -> void:
	_busy = true
	bubble.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _end_dialogue() -> void:
	dialogue.close()
	photo_card.hide()
	_busy = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _talk_to(i: int) -> void:
	if _busy or i == -2:
		return
	if i == -1:
		await _talk_guide()
	elif _is_unlocked(i):
		await _talk_site(i)
	else:
		_begin_talk()
		await _say({}, "%s şimdilik kilitli. Önce %s" % [_short(_sites[i]), _unlock_hint(i)])
		_end_dialogue()


## Girişte rehber: karşılama ve ülke soruları.
func _talk_guide() -> void:
	_begin_talk()
	var country := ContentDB.country_name(GameState.country_id)
	var vehicle := ContentDB.get_vehicle(str(GameState.transport.get("vehicle_id", "")))
	var traveler := str(GameState.player.get("name", ""))
	if traveler == "":
		traveler = "gezgin"
	if GameState.is_site_completed(_intro_id()):
		await _say({}, "Yine merhaba, %s! Gökyüzündeki ışık sütununu ya da üstteki pusulayı takip et. T tuşuyla hedefe hızlıca gidebilirsin." % traveler)
		_end_dialogue()
		return
	await _say({}, "Merhaba %s! %s ülkesine hoş geldin. Ben %s, bu yolculukta sana rehberlik edeceğim." % [traveler, country, _guide_name])
	var arrived := "%s ile geldin. Şu an buradasın: %s." % [vehicle.get("name", "Yolculuk"), _entry["ad"]]
	if _entry["yedek"]:
		arrived += " Bu ülkede istediğin giriş türü yok; en yakın seçenekten başlıyoruz."
	await _say({}, arrived)
	var questions := ContentDB.questions_for_country(GameState.country_id)
	var passed := true
	if not questions.is_empty():
		var asker := ContentDB.person_for_country(GameState.country_id)
		if not asker.is_empty():
			await _say({}, "Miras alanlarını gezmeden önce seni biriyle tanıştırayım: %s." % asker["ad"])
			await _say(asker, str(asker.get("oyku", asker.get("tanitim", ""))) if str(asker.get("oyku", "")) != "" else str(asker.get("tanitim", "")))
		await _say(asker, "Bakalım %s hakkında neler biliyorsun." % country)
		var correct := await _ask_questions(questions, asker)
		passed = float(correct) / questions.size() >= float(ContentDB.heritage_rule("pass_ratio"))
		if passed:
			await _reward(correct, asker)
	if passed:
		GameState.complete_site(_intro_id())
		SaveManager.save_game()
		_refresh()
		if _sites.is_empty():
			await _say({}, ContentDB.text("heritage_empty", {"ulke": country}))
		else:
			await _say({}, "Harika! İlk durağımız: %s. Gökyüzündeki altın ışık sütununu takip et; orada tarihî bir karakter seni karşılayacak. Acele edersen T tuşu seni oraya götürür." % _short(_sites[0]))
	else:
		await _say({}, "Bu ülkeyi biraz daha tanıman gerek. Hazır olunca yanıma gel, soruları yeniden soracağım.")
	_end_dialogue()


## Miras alanında: karşılama karakteri kendini tanıtır, alanı anlatır ve soruları sorar.
func _talk_site(i: int) -> void:
	_begin_talk()
	var site := _sites[i]
	var id := str(site["id"])
	var who: Dictionary = _people[i]
	GameState.mark_site_visited(id)
	_show_photo(site)
	var name := _short(site)
	var done := GameState.is_site_completed(id)
	if not who.is_empty() and str(who.get("tanitim", "")) != "":
		await _say(who, str(who["tanitim"]) + (" Burası " + name + "." if not done else " Yeniden hoş geldin!"))
	else:
		await _say(who, "İşte %s!" % name)
	if not done:
		for sentence in _sentences(str(site.get("kisa_bilgi", ""))):
			await _say(who, sentence)
		if str(site.get("unesco_yili", "")) != "":
			await _say(who, "Bu alan %s yılında UNESCO Dünya Mirası Listesi'ne girdi." % site["unesco_yili"])
	var questions := ContentDB.questions_for_site(id)
	if done:
		if questions.is_empty():
			_end_dialogue()
			return
		var again := await _ask(who, "Bu alanı zaten çözdün. Soruları yeniden denemek ister misin?", ["Evet, deneyelim", "Hayır, keşfe devam"])
		if again == 1:
			_end_dialogue()
			return
	if questions.is_empty():
		await _say(who, "Bu alanın dedektif sorusu henüz yazılmadı, ama keşfettiğin için damganı alıyorsun!")
		_complete(i)
		_end_dialogue()
		return
	await _say(who, "Şimdi dedektiflik zamanı! Anlattıklarımı dinledin mi, bakalım.")
	var correct := await _ask_questions(questions, who)
	var passed := float(correct) / questions.size() >= float(ContentDB.heritage_rule("pass_ratio"))
	if passed:
		await _say(who, "%d sorudan %d tanesini bildin. %s çözüldü!" % [questions.size(), correct, name])
		if not done:
			await _reward(correct, who)
			_complete(i)
			if i < _sites.size() - 1:
				await _say({}, "Sıradaki durağımız: %s. Işık sütunu artık orada; T tuşuyla da gidebilirsin." % _short(_sites[i + 1]))
			else:
				await _say({}, ContentDB.text("heritage_all_done", {"ulke": ContentDB.country_name(GameState.country_id)}))
	else:
		await _say(who, "%d sorudan %d tanesini bildin. %s" % [questions.size(), correct, ContentDB.text("heritage_retry")])
	_end_dialogue()


func _say(who: Dictionary, text: String) -> void:
	_set_speaker(who)
	await dialogue.say(_speaker_name(who), text)


func _ask(who: Dictionary, text: String, options: Array) -> int:
	_set_speaker(who)
	return await dialogue.ask(_speaker_name(who), text, options)


func _speaker_name(who: Dictionary) -> String:
	return _guide_name if who.is_empty() else ContentDB.person_title(who)


func _set_speaker(who: Dictionary) -> void:
	if who.is_empty():
		dialogue.set_look()
	else:
		dialogue.set_look(ContentDB.person_look(who), ContentDB.person_image(who))


func _ask_questions(questions: Array, who: Dictionary = {}) -> int:
	var list := questions.duplicate()
	list.shuffle()
	var correct := 0
	for q in list:
		var options: Array = [q["dogru_cevap"]] + q["yanlislar"]
		options.shuffle()
		var pick := await _ask(who, str(q["soru"]), options)
		var explain := str(q["aciklama"])
		if str(options[pick]) == str(q["dogru_cevap"]):
			correct += 1
			await _say(who, "Doğru! " + explain)
		else:
			await _say(who, "Hmm, aslında doğru cevap \"%s\". %s" % [q["dogru_cevap"], explain])
	return correct


func _reward(correct: int, who: Dictionary = {}) -> void:
	var points := correct * int(ContentDB.heritage_rule("points_per_correct"))
	var money := correct * int(ContentDB.heritage_rule("money_per_correct"))
	var parts: PackedStringArray = []
	if points > 0:
		var key := str(ContentDB.heritage_rule("score_key"))
		GameState.add_score(key, points)
		parts.append("+%d %s puanı" % [points, GameState.SCORE_NAMES.get(key, key)])
	if money > 0:
		GameState.add_money(money)
		parts.append("+%d %s" % [money, ContentDB.setting("currency")])
	if not parts.is_empty():
		await _say(who, "Ödülün: " + ", ".join(parts) + ".")


func _complete(i: int) -> void:
	GameState.complete_site(str(_sites[i]["id"]))
	SaveManager.save_game()
	_refresh()


func _sentences(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var cur := ""
	for ch in text:
		cur += ch
		if ch in [".", "!", "?"] and cur.strip_edges().length() > 3:
			out.append(cur.strip_edges())
			cur = ""
	if cur.strip_edges() != "":
		out.append(cur.strip_edges())
	return out


func _show_photo(site: Dictionary) -> void:
	var tex := ContentDB.site_image(site)
	photo.texture = tex if tex else placeholder_texture
	photo_title.text = str(site.get("ad", ""))
	var meta: PackedStringArray = []
	for key in ["sehir", "tur"]:
		if str(site.get(key, "")) != "":
			meta.append(str(site[key]))
	if meta.size() > 0:
		photo_title.text += "\n" + " • ".join(meta)
	credit_label.text = ContentDB.site_credit_line(site) if tex else ContentDB.text("heritage_no_photo")
	var src := str(site.get("bilgi_kaynagi", ""))
	if src != "":
		credit_label.text += "\nBilgi kaynağı: " + src
	photo_card.show()


func _on_room_pressed() -> void:
	SaveManager.save_game()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_go_to(room_scene)


func _on_credits_pressed() -> void:
	SaveManager.save_game()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().set_meta("credits_return", scene_file_path)
	_go_to(credits_scene)


func _go_to(scene_path: String) -> void:
	if ResourceLoader.exists(scene_path):
		get_tree().change_scene_to_file(scene_path)
