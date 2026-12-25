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
## Karakterle konuşma uzaklığı ve konuşma balonunun çıktığı uzaklık (metre).
@export var talk_distance: float = 5.0
@export var bubble_distance: float = 12.0
## Karakterlerin boy çarpanı (modeller 1,35 m; 1,3 ile yaklaşık 1,75 m olur).
@export var person_scale: float = 1.3

const LAND_H := 1.2
const SITE_LOAD_RADIUS := 340.0
const SITE_UNLOAD_RADIUS := 460.0
const SITE_SCAN_INTERVAL := 0.2
const ENTRY_NAMES := {"havalimani": "Havalimanı", "sinir_kapisi": "Sınır kapısı", "gar": "Gar", "liman": "Liman"}

var _sites: Array[Dictionary] = []
var _site_pos: Array[Vector3] = []       # modelin ortası (dünya)
var _site_front: Array[Vector3] = []     # modelin ön yönü
var _npc_pos: Array[Vector3] = []        # karakterin durduğu yer
var _npcs: Array = []                    # Chibi3D ya da null
var _people: Array[Dictionary] = []
var _boards: Array[Dictionary] = []
var _site_roots: Array[Node3D] = []
var _site_rows: Array[Button] = []
var _site_scan_time := 0.0
var _names: Array[Label3D] = []          # alanların uzaktan görünen adları
var _entry: Dictionary = {}
var _entry_pos: Vector3
var _stations: Array = []   # şehirlerarası istasyonlar: {pos, front, ref (-1 giriş / alan dizini), lonlat, ad, rail}
var _entry_anchor: Vector3
var _guide_pos: Vector3
var _guide: Chibi3D
var _guide_name: String = "Rehber"
var _country_polys: Array[PackedVector2Array] = []
var _view_rect: Rect2
var _busy: bool = false
var _paused: bool = false
var _pinned_site := -1
var _target_kind: int = -2               # -1 rehber, 0.. alan, -2 yok
var _arrow_angle: float = 0.0

const PLAYER_SCENE := preload("res://scenes/explore/player.tscn")
## Parmak sürüklemesi farenin kaç katı sayılsın (hassasiyet ayarı ikisinde de geçerli).
const TOUCH_LOOK := 1.9
const SETTINGS_PATH := "user://keşif_ayarlari.cfg"

var body: ExplorePlayer
var camera: Camera3D
var beacon: MeshInstance3D

@onready var world: ExploreWorld3D = $World
@onready var minimap: WorldMap = $Minimap
@onready var title_label: Label = $TaskPanel/Margin/Box/Title
@onready var progress_label: Label = $TaskPanel/Margin/Box/Progress
@onready var site_list: VBoxContainer = $TaskPanel/Margin/Box/SiteScroll/SiteList
@onready var compass_label: Label = $Compass/Row/Label
@onready var compass_arrow: Control = $Compass/Row/Arrow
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


var _exhibit := HeritageExhibit.new()
var _displayed_site: Dictionary

func _ready() -> void:
	add_child(_exhibit)
	_exhibit.dismissed.connect(_close_exhibit)
	$TaskPanel/Margin/Box/Row/Backpack.pressed.connect(_open_backpack)
	var toggle: Button = $TaskPanel/Margin/Box/Row/ListToggle
	var scroll: ScrollContainer = $TaskPanel/Margin/Box/SiteScroll
	toggle.toggled.connect(func(open: bool) -> void:
		scroll.visible = open
		if open:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		toggle.text = _list_text(open)
		$TaskPanel.reset_size.call_deferred()
	)
	var gallery_button := Button.new()
	gallery_button.text = "Fotoğraf galerisi"
	$PhotoCard/Margin/Box.add_child(gallery_button)
	gallery_button.pressed.connect(func(): _open_gallery(_displayed_site))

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
	_entry = ContentDB.arrival_entry(country_id)

	JournalTheme.apply_explore(self)
	Dokular.enabled = bool(_rule("realistic_textures", true))
	# 1) Dünya: ülke kabartması, deniz, gökyüzü, sis, ağaçlar
	_focus(country_id)
	_setup_minimap(country_id)
	world.world_width = world_width
	world.min_units_per_degree = _site_projection_scale()
	world.land_height = LAND_H
	world.neighbor_height = 0.5
	world.tree_count = 2000 if Dokunmatik.telefon else 4200
	world.tree_scale = 7.0
	world.flora = Doga.profile(country_id, GameState.month)
	world.land_color = (world.flora["zemin_renk"] as Color).lerp(Color("#8d9a52"), 0.0 if world.flora.get("kar_var", false) else 0.4)
	world.land_texture = str(world.flora.get("doku", "cimen"))
	world.sea_color = Color(0.11, 0.43, 0.52)
	world.clear_radius = 46.0
	world.wave_height = 0.25
	world.fog_density = 0.0011
	world.make_camera = false
	world.prepare(_view_rect)
	world.sea_size = maxf(world_width, world.projected_span(_view_rect)) * 2.6
	_entry_anchor = world.to_world(_entry["lonlat"])
	for site in _sites:
		_site_pos.append(world.to_world(_lonlat(site)))
	_entry_pos = _entry_layout_position()
	world.clear_spots.assign([world.to_lonlat(_entry_pos)])
	for site in _sites:
		world.clear_spots.append(_lonlat(site))
	# 2) Giriş yeri, miras alanları, yollar
	_build_sites()
	_build_entry()
	_build_paths()
	_build_beacon()
	_build_playgrounds()
	_build_stations()
	# Arazi ve bitkiler en son kurulur: tepeler, ağaçlar ve çiçekler yapıların ve yolların dışında kalır.
	_plan_landscape()
	world.build(country_id, _view_rect, _country_polys)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	floor_shape.position.y = LAND_H
	floor_body.add_child(floor_shape)
	world.add_child(floor_body)
	_build_life()
	_build_coins()
	_build_surprises()

	# 3) Gezgin (birinci şahıs)
	_build_player()
	_build_touch_pad()
	_sync_site_details(body.position)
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
func _site_projection_scale() -> float:
	var factor := cos(deg_to_rad(_view_rect.get_center().y))
	var smallest := INF
	for i in _sites.size():
		for j in range(i + 1, _sites.size()):
			var delta := (_lonlat(_sites[i]) - _lonlat(_sites[j])) * Vector2(factor, 1)
			if delta.length() > 0.0001:
				smallest = minf(smallest, delta.length())
	return clampf(56.0 / smallest, 490.0, 22000.0)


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


func _setup_minimap(country_id: String) -> void:
	minimap.selected_id = country_id
	minimap.markers = _map_pins()
	minimap.resized.connect(_focus_minimap)
	_focus_minimap.call_deferred()
	var open_map := Button.new()
	open_map.name = "OpenMap"
	open_map.text = "Büyük harita [M]"
	open_map.focus_mode = Control.FOCUS_NONE
	open_map.add_theme_font_size_override("font_size", 12)
	add_child(open_map)
	move_child(open_map, minimap.get_index() + 1)
	open_map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	open_map.offset_left = -214.0
	open_map.offset_right = -10.0
	open_map.offset_top = 204.0
	open_map.offset_bottom = 228.0
	open_map.pressed.connect(_toggle_big_map)


## Haritadaki numaralı duraklar: numara = durak sırası; renk = durum (hedef, çözüldü, açık, kilitli).
func _map_pins() -> Array:
	var pins: Array = []
	for i in _sites.size():
		var state := "acik"
		if GameState.is_site_completed(str(_sites[i]["id"])):
			state = "bitti"
		elif _target_kind == i:
			state = "hedef"
		elif not _is_unlocked(i):
			state = "kilitli"
		pins.append({"lonlat": _lonlat(_sites[i]), "number": i + 1, "state": state})
	pins.append({"lonlat": _entry["lonlat"], "number": 0, "state": "giris"})
	for pg in _playgrounds:
		var played := GameState.is_site_completed("oyun:%s" % str(pg["game"].get("id", "")))
		pins.append({"lonlat": world.to_lonlat(pg["pos"]), "number": 0, "state": "oyunbitti" if played else "oyun"})
	for st in _stations:
		pins.append({"lonlat": world.to_lonlat(st["pos"]), "number": 0, "state": "gar" if st["rail"] else "otogar"})
	return pins


# --- Büyük harita (M) -----------------------------------------------------------------

var _big_map_layer: Control
var _big_map: WorldMap
var _big_legend: VBoxContainer


func _big_map_open() -> bool:
	return _big_map_layer != null and _big_map_layer.visible


func _toggle_big_map() -> void:
	if _big_map_layer == null:
		_build_big_map()
	_big_map_layer.visible = not _big_map_layer.visible
	if _big_map_layer.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_update_big_map()
		_big_map.focus_rect.call_deferred(_view_rect, 0.9)
	else:
		Dokunmatik.fareyi_yakala()


func _build_big_map() -> void:
	_big_map_layer = Control.new()
	_big_map_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_big_map_layer.theme = JournalTheme.make_theme()
	add_child(_big_map_layer)
	move_child(_big_map_layer, fade.get_index())
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.05, 0.03, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_big_map_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_big_map_layer.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", JournalTheme.table(20, 16))
	center.add_child(card)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	card.add_child(outer)
	var title := Label.new()
	title.text = "%s · Keşif haritası" % ContentDB.country_name(GameState.country_id)
	title.add_theme_font_override("font", JournalTheme.TITLE)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", JournalTheme.INK_RED)
	outer.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	outer.add_child(row)
	_big_map = WorldMap.new()
	_big_map.interactive = false
	_big_map.atlas_style = true
	_big_map.inset = true
	_big_map.show_selected_pin = false
	_big_map.max_zoom = 400.0
	_big_map.custom_minimum_size = Vector2(760, 500)
	_big_map.selected_id = GameState.country_id
	row.add_child(_big_map)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 300
	side.add_theme_constant_override("separation", 6)
	row.add_child(side)
	var legend_title := Label.new()
	legend_title.text = "Duraklar"
	legend_title.add_theme_font_override("font", JournalTheme.EMPHASIS)
	legend_title.add_theme_font_size_override("font_size", 22)
	legend_title.add_theme_color_override("font_color", JournalTheme.INK)
	side.add_child(legend_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 330
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	_big_legend = VBoxContainer.new()
	_big_legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_big_legend.add_theme_constant_override("separation", 2)
	scroll.add_child(_big_legend)
	var key := HFlowContainer.new()
	key.add_theme_constant_override("h_separation", 14)
	for isaret in [["#f2b632", "Sıradaki hedef"], ["#3f8a5a", "Çözüldü"], ["#fff4dc", "Açık"], ["#a59c8c", "Kilitli"], ["#4fb3bf", "Giriş (0)"]]:
		var l := Label.new()
		l.text = isaret[1]
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", JournalTheme.INK_SOFT)
		var bosluk := StyleBoxEmpty.new()
		bosluk.content_margin_left = 17
		l.add_theme_stylebox_override("normal", bosluk)
		l.draw.connect(func():
			l.draw_circle(Vector2(7, l.size.y / 2.0), 6.0, Color("#3b2a1a"), true, -1.0, true)
			l.draw_circle(Vector2(7, l.size.y / 2.0), 4.8, Color(isaret[0]), true, -1.0, true))
		key.add_child(l)
	side.add_child(key)
	var close := Button.new()
	close.text = Dokunmatik.metin("Haritayı kapat  [M]", "Haritayı kapat")
	close.custom_minimum_size.y = 60 if Dokunmatik.aktif else 42
	close.pressed.connect(_toggle_big_map)
	side.add_child(close)
	_big_map_layer.hide()


func _update_big_map() -> void:
	if not _big_map_open():
		return
	_big_map.markers = _map_pins()
	_big_map.traveler_lonlat = minimap.traveler_lonlat
	_big_map.traveler_direction = minimap.traveler_direction
	_big_map.traveler_text = "Sen buradasın"
	for child in _big_legend.get_children():
		child.queue_free()
	for i in _sites.size():
		var row := Button.new()
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.custom_minimum_size.y = 50 if Dokunmatik.aktif else 30
		row.focus_mode = Control.FOCUS_NONE
		row.add_theme_font_size_override("font_size", 16)
		var completed := GameState.is_site_completed(str(_sites[i]["id"]))
		var state := "hedef" if _target_kind == i else ("bitti" if completed else ("acik" if _is_unlocked(i) else "kilitli"))
		row.text = "%d. %s%s" % [i + 1, _short(_sites[i]), "  ✓" if completed else ""]
		_style_row(row, state)
		row.pressed.connect(func(): _pin_site(i); _update_big_map())
		_big_legend.add_child(row)
	for pg in _playgrounds:
		var row := Label.new()
		var played := GameState.is_site_completed("oyun:%s" % str(pg["game"].get("id", "")))
		row.text = "Ç  Çocuk oyunu: %s%s" % [pg["game"].get("ad", ""), "  ✓" if played else ""]
		row.add_theme_font_size_override("font_size", 15)
		row.add_theme_color_override("font_color", Color("#a2542a"))
		_big_legend.add_child(row)
	for st in _stations:
		var row := Label.new()
		row.text = "%s  %s" % ["T" if st["rail"] else "O", str(st["ad"])]
		row.add_theme_font_size_override("font_size", 15)
		row.add_theme_color_override("font_color", Color("#2e6da4"))
		_big_legend.add_child(row)


func _focus_minimap() -> void:
	minimap.focus_rect(_view_rect, 0.92)


# --- Dünyayı kurma -------------------------------------------------------------------

## Aynı şehirde giriş dekoru anıtın üstüne gelirse yakındaki boş bir alana alınır.
## Miras modellerinin ve veri dosyasındaki giriş koordinatlarının yeri korunur.
func _entry_layout_position() -> Vector3:
	const CLEARANCE := 64.0
	var nearest := _entry_anchor
	var distance := INF
	for site_position in _site_pos:
		var gap := _entry_anchor.distance_to(site_position)
		if gap < distance:
			distance = gap
			nearest = site_position
	if distance >= CLEARANCE:
		return _entry_anchor
	var away := (_entry_anchor - nearest).normalized() if distance > 0.01 else Vector3.FORWARD
	var fallback := _entry_anchor
	for ring in range(1, 4):
		for i in 16:
			var angle := TAU * float(i) / 16.0
			var candidate := _entry_anchor + away.rotated(Vector3.UP, angle) * CLEARANCE * ring
			var clear := true
			for site_position in _site_pos:
				if candidate.distance_to(site_position) < CLEARANCE:
					clear = false
					break
			if clear and _on_land_poly(candidate):
				return candidate
			if clear and fallback == _entry_anchor:
				fallback = candidate
	return fallback


func _on_land_poly(p: Vector3) -> bool:
	for hill in world.hills:
		if Vector2(p.x - hill["pos"].x, p.z - hill["pos"].z).length() < float(hill["r"]) * 0.86:
			return false   # tepeye çıkılmaz, çevresinden dolaşılır
	var ll := world.to_lonlat(p)
	for ring in _country_polys:
		if Geometry2D.is_point_in_polygon(ll, ring):
			return true
	return false


## Yolları, yapıları ve tepelerin yerini belirler (bitkiler bunlara göre dikilir).
func _plan_landscape() -> void:
	var prev := _entry_pos
	for i in _site_pos.size():
		var stop := _site_pos[i] + _site_front[i] * 17.0
		world.roads.append([prev, stop])
		prev = stop
	world.blocked.append({"pos": _entry_pos, "r": 40.0})
	for st in _stations:
		world.blocked.append({"pos": st["pos"], "r": 13.0})
	for pg in _playgrounds:
		world.blocked.append({"pos": pg["pos"], "r": 13.0})
	var anchors: Array[Vector3] = [_entry_pos]
	anchors.append_array(_site_pos)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(GameState.country_id + "tepe")
	var planned: Array[Dictionary] = []
	for anchor in anchors:
		var made := 0
		for attempt in 40:
			if made >= 4:
				break
			var r := rng.randf_range(24.0, 52.0)
			var a := rng.randf() * TAU
			var pos := anchor + Vector3(cos(a), 0, sin(a)) * rng.randf_range(r + 64.0, 235.0)
			pos.y = LAND_H - 0.02
			if _hill_fits(pos, r, anchors, planned):
				planned.append({"pos": pos, "r": r, "h": r * rng.randf_range(0.26, 0.42)})
				made += 1
	world.hills = planned


func _hill_fits(pos: Vector3, r: float, anchors: Array[Vector3], planned: Array[Dictionary]) -> bool:
	for a in anchors:
		if Vector2(a.x - pos.x, a.z - pos.z).length() < r + 62.0:
			return false
	for b in world.blocked:
		if Vector2(b["pos"].x - pos.x, b["pos"].z - pos.z).length() < r + float(b["r"]) + 3.0:
			return false
	for h in planned:
		if Vector2(h["pos"].x - pos.x, h["pos"].z - pos.z).length() < (r + float(h["r"])) * 0.75:
			return false
	if world._on_road(pos, r + 6.0):
		return false
	for k in 10:
		if not _on_land_poly(pos + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 10.0) * (r + 3.0)):
			return false
	return true


var _birds: Node3D
var _drift: CPUParticles3D
var _balloons: Array[Dictionary] = []


## Dünyaya canlılık: kuş sürüsü, Kapadokya balonları, mevsime göre kar / kiraz çiçeği / yaprak.
func _build_life() -> void:
	_birds = Doga.birds()
	world.add_child(_birds)
	_drift = Doga.drift(world.flora)
	if _drift != null:
		world.add_child(_drift)
	for i in _sites.size():
		if str(_sites[i]["id"]) != "goreme":
			continue
		var pairs := [["#e2543c", "#ffd15c"], ["#2f9b93", "#fff2d7"], ["#f08a3c", "#fff2d7"], ["#3f7fc4", "#ffd15c"], ["#d94f78", "#fff2d7"], ["#5aa653", "#ffd15c"], ["#e2543c", "#fff2d7"]]
		for k in pairs.size():
			var node := Doga.balloon(Color(pairs[k][0]), Color(pairs[k][1]))
			var ang := TAU * k / pairs.size() + 0.5
			node.position = _site_pos[i] + Vector3(cos(ang) * (34.0 + 13.0 * (k % 3)), 17.0 + 8.0 * ((k * 2) % 5), sin(ang) * (34.0 + 13.0 * (k % 3)))
			world.add_child(node)
			_balloons.append({"node": node, "base": node.position, "phase": k * 1.3})


func _update_life() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var me := body.position
	var ang := t * 0.07
	_birds.position = me + Vector3(cos(ang) * 62.0, 25.0 + sin(t * 0.3) * 2.5, sin(ang) * 62.0)
	_birds.rotation.y = -ang + PI
	if _drift != null:
		_drift.position = me + Vector3(0, 10.0, 0)
	for b in _balloons:
		var ph: float = b["phase"]
		(b["node"] as Node3D).position = (b["base"] as Vector3) + Vector3(sin(t * 0.09 + ph) * 3.0, sin(t * 0.22 + ph) * 1.6, cos(t * 0.08 + ph) * 3.0)


func _build_sites() -> void:
	var prev := _entry_pos
	for i in _sites.size():
		var site := _sites[i]
		var pos := _site_pos[i]
		var to_prev := prev - pos
		to_prev.y = 0
		var front := to_prev.normalized() if to_prev.length_squared() > 1.0 else Vector3.BACK
		_site_front.append(front)
		var side := front.cross(Vector3.UP).normalized()
		_npc_pos.append(pos + front * 15.5 + side * 2.5)
		_people.append(ContentDB.person_for_site(str(site["id"])))
		_npcs.append(null)
		_boards.append({})
		_site_roots.append(null)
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
		# Ad etiketi hedef ışık sütununun ve uzaktaki yapıların üstünde okunaklı kalsın.
		name.no_depth_test = true
		name.render_priority = 10
		name.outline_render_priority = 9
		name.hide()
		world.add_child(name)
		_names.append(name)

		var row := Button.new()
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.pressed.connect(_pin_site.bind(i))
		row.add_theme_font_size_override("font_size", 16)
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.custom_minimum_size.y = 32
		row.focus_mode = Control.FOCUS_NONE
		site_list.add_child(row)
		_site_rows.append(row)
		prev = pos


## Durak verileri, harita iğneleri ve hedefler sahne nesnelerinden bağımsızdır.
func _sync_site_details(at: Vector3) -> void:
	for i in _site_pos.size():
		var offset := at - _site_pos[i]
		var distance_sq := Vector2(offset.x, offset.z).length_squared()
		if _site_roots[i] == null and distance_sq < SITE_LOAD_RADIUS * SITE_LOAD_RADIUS:
			_load_site_details(i)
		elif _site_roots[i] != null and distance_sq > SITE_UNLOAD_RADIUS * SITE_UNLOAD_RADIUS:
			_site_roots[i].queue_free()
			_site_roots[i] = null
			_npcs[i] = null
			_boards[i] = {}


func _load_site_details(i: int) -> void:
	var site := _sites[i]
	var pos := _site_pos[i]
	var front := _site_front[i]
	var root := Node3D.new()
	world.add_child(root)
	_site_roots[i] = root
	var model := Landmarks.build(str(site["id"]), str(site.get("model_profili", "")))
	model.position = pos
	model.rotation.y = atan2(front.x, front.z)
	root.add_child(model)
	if not _on_land_poly(pos):
		# Ada sınırı harita verisinde yoksa yapının altına küçük bir zemin ekle.
		var base := CylinderMesh.new()
		base.top_radius = 19.0
		base.bottom_radius = 17.0
		base.height = LAND_H + 0.25
		var shore := MeshInstance3D.new()
		shore.mesh = base
		shore.material_override = Landmarks.mat(Color("#a7a18e"))
		shore.position.y = -base.height * 0.5 - 0.035
		model.add_child(shore)
	Doga.merge(model)
	if not _people[i].is_empty():
		var npc := world.add_person(ContentDB.person_look(_people[i]), Vector2.ZERO)
		npc.reparent(root, false)
		npc.position = _npc_pos[i]
		npc.scale = Vector3.ONE * person_scale
		npc.face(front)
		_npcs[i] = npc
	var side := front.cross(Vector3.UP).normalized()
	_boards[i] = _add_board(root, site, pos + front * 15.0 - side * 3.5, front)
	HeritageMarket.add_stalls(root, pos + front * 11.0 + side * 11.0, front, site)
	Doga.merge(root.get_child(-1) as Node3D)   # tezgâhlar
	_update_site_details(i, GameState.is_site_completed(str(site["id"])), _is_unlocked(i))


func _update_site_details(i: int, completed: bool, unlocked: bool) -> void:
	if _site_roots[i] == null:
		return
	if _npcs[i] != null:
		_npcs[i].visible = unlocked or completed
	var board := _boards[i]
	var pic := board["pic"] as Sprite3D
	if pic:
		pic.modulate = Color.WHITE if unlocked or completed else Color(0.62, 0.55, 0.45)
	(board["stamp"] as Sprite3D).visible = completed
	(board["lock"] as Node3D).visible = not (unlocked or completed)


## Otantik bilgi panosu: taş kaide, oymalı ahşap direkler, küçük kiremit çatı, eski parşömen
## üstünde iğneli fotoğraf, mürekkeple yazılmış ad. Alan çözülünce pasaport damgası basılır,
## kilitliyken önüne "Kilitli" levhası asılır.
func _add_board(parent: Node3D, site: Dictionary, at: Vector3, front: Vector3) -> Dictionary:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = atan2(front.x, front.z)
	parent.add_child(root)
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
	# Fotoğrafı bulunan alanlar baskı panosunu, diğerleri UNESCO tanıtım kartını kullanır.
	var tex := ContentDB.site_image(site)
	var pic: Sprite3D
	if tex:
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
		pic = Sprite3D.new()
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
	else:
		var catalog_label := Label3D.new()
		catalog_label.text = "UNESCO\n%s" % str(site.get("tur", "Dünya Mirası")).to_upper()
		catalog_label.font = JournalTheme.font("Bold")
		catalog_label.font_size = 63
		catalog_label.pixel_size = 0.0027
		catalog_label.outline_size = 0
		catalog_label.modulate = JournalTheme.INK_SOFT
		catalog_label.position = Vector3(0, 2.78, 0.05)
		catalog_label.render_priority = 3
		root.add_child(catalog_label)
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
	sub.text = " · ".join(bits) + "\nG · Fotoğraf galerisi"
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
	var model := Landmarks.build_entry(str(_entry["tur"]), str(GameState.transport.get("vehicle_id", "")))
	Doga.merge(model)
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
		var n := clampi(ceili(len / 3.0), 1, 180)
		for s in n:
			var p0 := a.lerp(b, float(s) / n)
			var p1 := a.lerp(b, float(s + 1) / n)
			if not _on_land(p0) or not _on_land(p1):
				continue
			any = true
			var y := Vector3(0, LAND_H + 0.04, 0)
			# Üstten bakınca saat yönünde: ters sırada yüzey karanlık görünür.
			for v in [p0 - side, p1 + side, p0 + side, p0 - side, p1 - side, p1 + side]:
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
	mat.render_priority = -1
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
	var arrival := Marker3D.new()
	arrival.name = "VarisNoktasi"
	arrival.position = Vector3(start.x, LAND_H + 0.05, start.z)
	world.add_child(arrival)
	var facing := Vector3(_guide_pos.x, arrival.global_position.y, _guide_pos.z)
	if not facing.is_equal_approx(arrival.global_position):
		arrival.look_at(facing)
	body.global_transform = arrival.global_transform
	body.look_at_point(_guide_pos)


# --- Hareket -------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if body == null:
		return
	body.frozen = _busy or _paused or _exhibit.visible or Hud.is_alert_open() or _big_map_open()
	_update_pad()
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


## Saklanacak yerler giriş ve miras alanlarının yürünebilir yakın çevresidir.
func _hide_spots(count: int, seed_text: String, min_gap_m: float) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(GameState.country_id + seed_text)
	var out: Array[Vector3] = []
	var anchors: Array[Vector3] = [_entry_pos]
	anchors.append_array(_site_pos)
	for pg in _playgrounds:
		anchors.append(pg["pos"])
	var tries := 0
	while out.size() < count and tries < count * 60:
		tries += 1
		var p: Vector3
		var center := anchors[rng.randi_range(0, anchors.size() - 1)]
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(21.0, 46.0)
		p = center + Vector3(cos(angle), 0, sin(angle)) * radius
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
	var pool: Array = ContentDB.questions_for_country(GameState.country_id).duplicate()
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
			Doga.burst(world, node.position, [Color("#ffd84d"), Color("#fff3b0"), Color("#ffb02e")], 22, 3.6)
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
	var fresh := ContentDB.pick(_surprise_pool(), 1)
	var question: Dictionary = fresh[0] if not fresh.is_empty() else q["q"]
	var correct := await _ask_questions([question], asker, "surpriz")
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


# --- Çocuk oyunları -------------------------------------------------------------
# Miras alanları arasındaki yolların kenarına o ülkenin geleneksel çocuk oyunları yerleşir
# (data/cocuk_oyunlari.csv). Gezgin oyun alanına gidip E'ye basınca oyun açılır (scripts/cocuk_oyunu.gd).

var _playgrounds: Array[Dictionary] = []


func _build_playgrounds() -> void:
	var games := ContentDB.games_for_country(GameState.country_id)
	if games.is_empty():
		return
	var pts: Array[Vector3] = [_entry_pos]
	for i in _site_pos.size():
		pts.append(_site_pos[i] + _site_front[i] * 17.0)
	# Önce alanlar arası yollar (1-2, 2-3...), sonra girişten ilk alana giden yol.
	var segments: Array = []
	for k in range(1, pts.size() - 1):
		segments.append([pts[k], pts[k + 1]])
	if pts.size() >= 2:
		segments.append([pts[0], pts[1]])
	var gi := 0
	var used: Array[Vector3] = []
	for seg in segments:
		if gi >= games.size():
			break
		var spot := _playground_spot(seg[0], seg[1], used)
		if spot == Vector3.INF:
			continue
		_add_playground(games[gi], spot, seg[0], seg[1])
		used.append(spot)
		gi += 1
	# Yol yetmezse (ör. tek alanlı ülke) girişin ve alanların çevresine.
	if gi < games.size():
		var extra := _hide_spots(games.size() - gi, "cocuk_oyunu", 30.0)
		for p in extra:
			if gi >= games.size():
				break
			_add_playground(games[gi], p, p + Vector3(0, 0, 1), p)
			gi += 1


func _playground_spot(a: Vector3, b: Vector3, used: Array[Vector3]) -> Vector3:
	var dir := (b - a)
	dir.y = 0
	if dir.length() < 30.0:
		return Vector3.INF
	var side := dir.normalized().cross(Vector3.UP)
	for t in [0.5, 0.35, 0.65, 0.25, 0.75]:
		for off in [14.0, -14.0, 18.0, -18.0]:
			var p: Vector3 = a.lerp(b, t) + side * off
			p.y = LAND_H
			if not _on_land_poly(p):
				continue
			var ok := true
			for sp in _site_pos:
				if Vector2(p.x - sp.x, p.z - sp.z).length() < 30.0:
					ok = false
			if Vector2(p.x - _entry_pos.x, p.z - _entry_pos.z).length() < 26.0:
				ok = false
			for u in used:
				if u.distance_to(p) < 30.0:
					ok = false
			if ok:
				return p
	return Vector3.INF


func _add_playground(game: Dictionary, pos: Vector3, a: Vector3, b: Vector3) -> void:
	# Oyun alanının girişi yola baksın.
	var mid := a.lerp(b, 0.5)
	var front := Vector3(mid.x - pos.x, 0, mid.z - pos.z)
	if front.length() < 0.5:
		front = Vector3.BACK
	var node := OyunAlani.build(game, front.normalized())
	node.position = Vector3(pos.x, LAND_H, pos.z)
	world.add_child(node)
	# Oynayan çocuklar: oyun alanının verdiği yerlerde, oyuna uygun hareketle.
	var kids := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(game.get("id", "")))
	var slots: Array = node.get_meta("kids", [])
	for slot in slots:
		var kid := Chibi3D.new()
		world.add_child(kid)
		kid.setup({"skin": Color(0.55, 0.38, 0.25).lerp(Color(0.92, 0.75, 0.6), rng.randf()),
			"hair": Color(0.1, 0.07, 0.05).lerp(Color(0.5, 0.33, 0.15), rng.randf()),
			"outfit": Color.from_hsv(rng.randf(), 0.55, 0.75)})
		var act := str(slot["act"])
		kid.scale = Vector3.ONE * (0.6 if act == "sit" else 0.72)
		var base: Vector3 = node.transform * (slot["p"] as Vector3)
		kid.position = base - Vector3(0, 0.25 if act == "sit" else 0.0, 0)
		var look: Vector3 = node.transform * (slot["look"] as Vector3)
		kid.face(look - base)
		kids.append({"node": kid, "act": act, "base": kid.position, "look": look - base, "phase": rng.randf() * TAU})
	var title := Label3D.new()
	title.text = "Çocuk oyunu: %s" % str(game.get("ad", ""))
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.fixed_size = true
	title.pixel_size = 0.0006
	title.font_size = 40
	title.outline_size = 12
	title.font = JournalTheme.font("Bold")
	title.modulate = Color(1.0, 0.9, 0.55)
	title.outline_modulate = Color(0.25, 0.13, 0.05)
	title.position = node.position + Vector3(0, 7.5, 0)
	title.no_depth_test = true
	title.render_priority = 9
	title.outline_render_priority = 8
	title.hide()
	world.add_child(title)
	_playgrounds.append({"game": game, "pos": node.position, "node": node, "kids": kids, "title": title})


func _playground_nearby(dist := 10.5) -> int:
	if body == null:
		return -1
	var me := body.position
	var best := -1
	var best_d := dist
	for i in _playgrounds.size():
		var p: Vector3 = _playgrounds[i]["pos"]
		var d := Vector2(me.x - p.x, me.z - p.z).length()
		if d < best_d:
			best_d = d
			best = i
	return best


func _update_playgrounds() -> void:
	if body == null:
		return
	var me := body.position
	var now := Time.get_ticks_msec() / 1000.0
	for pg in _playgrounds:
		var p: Vector3 = pg["pos"]
		var d := Vector2(me.x - p.x, me.z - p.z).length()
		(pg["title"] as Label3D).visible = d > 16.0 and d < 140.0
		if d > 70.0:
			continue
		for k in pg["kids"]:
			var kid := k["node"] as Chibi3D
			var ph: float = now * 6.0 + float(k["phase"])
			var hop := 0.0
			match str(k["act"]):
				"hop":
					hop = absf(sin(ph * 0.8)) * 0.35
				"jump":
					hop = absf(sin(ph)) * 0.45
				"turn", "throw", "kite":
					hop = absf(sin(ph * 0.5)) * 0.04
			kid.position = (k["base"] as Vector3) + Vector3(0, hop, 0)
			# Oyuncu çok yaklaşınca çocuklar ona döner, yoksa oyuna bakar.
			kid.face(me - kid.position if d < 9.0 else (k["look"] as Vector3))


func _play_children_game(i: int) -> void:
	var pg: Dictionary = _playgrounds[i]
	var game: Dictionary = pg["game"]
	var id := str(game.get("id", ""))
	_begin_talk()
	var score := await CocukOyunu.run(self, game)
	if score >= 0:
		var best := int(GameState.game_scores.get(id, -1))
		var key := "oyun:%s" % id
		if score > best:
			GameState.game_scores[id] = score
		if score >= 40 and not GameState.is_site_completed(key):
			var pts := roundi(float(game.get("puan", 20)) * score / 100.0)
			var money := roundi(float(game.get("para", 30)) * score / 100.0)
			GameState.add_score(str(ContentDB.heritage_rule("score_key")), pts)
			GameState.add_money(money)
			GameState.complete_site(key)
			_show_toast("+%d puan  ·  +%d %s" % [pts, money, ContentDB.setting("currency")])
		elif score < 40 and not GameState.is_site_completed(key):
			_show_toast("Puan kazanmak için en az 40 gerekli. Yeniden dene!")
		SaveManager.save_game()
		_refresh()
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
	var me := body.position
	_site_scan_time += _delta
	if _site_scan_time >= SITE_SCAN_INTERVAL and not _busy and not _paused and not _exhibit.visible:
		_site_scan_time = 0.0
		_sync_site_details(me)
	# Karakterler gezgine döner.
	minimap.visible = not photo_card.visible and not _paused and not _big_map_open()
	if has_node("OpenMap"):
		get_node("OpenMap").visible = minimap.visible and not _exhibit.visible and not Dokunmatik.aktif
	var lonlat := world.to_lonlat(me)
	var forward := -body.global_transform.basis.z
	var direction := Vector2(forward.x, forward.z).normalized()
	if minimap.visible and (minimap.traveler_lonlat.distance_to(lonlat) > 0.006 or minimap.traveler_direction.dot(direction) < 0.997):
		minimap.traveler_lonlat = lonlat
		minimap.traveler_direction = direction
	for i in _npcs.size():
		if _npcs[i] != null and me.distance_to(_npc_pos[i]) < bubble_distance:
			_npcs[i].face(me - _npc_pos[i])
	if me.distance_to(_guide_pos) < bubble_distance * 1.5:
		_guide.face(me - _guide_pos)
	_update_target()
	_update_pickups(_delta)
	_update_playgrounds()
	_update_life()
	for i in _names.size():   # uzaktan ad: sadece hedef ve orta uzaklıktaki alanlar
		var d := Vector2(me.x - _site_pos[i].x, me.z - _site_pos[i].z).length()
		_names[i].visible = i == _target_kind or (d > 45.0 and d < 260.0)
	_update_bubble()
	_update_hint()
	capture_label.visible = not Dokunmatik.aktif and not _busy and not _paused and not _exhibit.visible and not ($TaskPanel/Margin/Box/Row/ListToggle as Button).button_pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	crosshair.visible = not Dokunmatik.aktif and not _busy and not _paused and not _exhibit.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## Gezgin karada mı? (Giriş yeri ve alanların çevresi her zaman yürünebilir.)
func _on_land(p: Vector3) -> bool:
	if Vector2(p.x - _entry_pos.x, p.z - _entry_pos.z).length() < 34.0:
		return true
	for sp in _site_pos:
		if Vector2(p.x - sp.x, p.z - sp.z).length() < 24.0:
			return true
	return _on_land_poly(p)


func _unhandled_input(event: InputEvent) -> void:
	if _exhibit.visible or Hud.is_alert_open():
		return
	if _big_map_open():
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_M, KEY_ESCAPE]:
			get_viewport().set_input_as_handled()
			_toggle_big_map()
		return
	if not _busy and not _paused and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_L:
			var toggle := $TaskPanel/Margin/Box/Row/ListToggle as Button
			toggle.button_pressed = not toggle.button_pressed
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_M:
			_toggle_big_map()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_B:
			_open_backpack()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode in [KEY_G, KEY_F, KEY_Y]:
			var site_index := _nearby(24.0)
			if site_index >= 0:
				get_viewport().set_input_as_handled()
				if event.physical_keycode == KEY_G:
					_open_gallery(_sites[site_index])
				else:
					_exhibit.show_market(_sites[site_index], event.physical_keycode == KEY_Y)
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				return
	if event.is_action_pressed("duraklat") and not _busy:
		get_viewport().set_input_as_handled()
		_set_paused(not _paused)
		return
	if _busy or _paused or _exhibit.visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var aim: Vector2 = get_viewport_rect().size * 0.5 if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else event.position
		if _click_world(aim):
			get_viewport().set_input_as_handled()
			return
		Dokunmatik.fareyi_yakala()
		return
	if event.is_action_pressed("konus"):
		if _interact():
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("hizli_git"):
		_fast_travel()


## Yakındaki etkileşimler, E'nin öncelik sırasıyla: istasyon, çocuk oyunu, tezgâh, kişi. Yoksa boş.
func _context() -> Dictionary:
	var n := _nearby()
	if n == -2:
		var stn := _station_nearby()
		if stn >= 0:
			return {"tur": "istasyon", "i": stn, "yazi": "Bilet\nal"}
		var pg := _playground_nearby()
		if pg >= 0:
			return {"tur": "oyun", "i": pg, "yazi": "Oyna"}
	var stall := _stall_nearby()
	if not stall.is_empty():
		return {"tur": "tezgah", "i": stall["site"], "yemek": stall["food"], "yazi": "Büfeye\nbak" if stall["food"] else "Dükkâna\nbak"}
	if n != -2:
		return {"tur": "kisi", "i": n, "yazi": "Keşfet" if n >= 0 and _npcs[n] == null else "Konuş"}
	return {}


## E tuşu ya da dokunmatik ana düğme. Yakında bir şey yoksa false.
func _interact() -> bool:
	var c := _context()
	match c.get("tur", ""):
		"istasyon":
			_use_station(c["i"])
		"oyun":
			_play_children_game(c["i"])
		"tezgah":
			_open_market(c["i"], c["yemek"])
		"kisi":
			_talk_to(c["i"])
		_:
			return false
	return true


func _open_market(site_index: int, food: bool) -> void:
	_exhibit.show_market(_sites[site_index], food)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Ekranda işaret edilen tezgâhı ya da fotoğraf panosunu açar.
func _click_world(aim: Vector2) -> bool:
	var index := _nearby(25.0)
	if index < 0:
		return false
	var stall := _stall_under_aim(index, aim)
	if stall != -1:
		_open_market(index, stall == 1)
		return true
	var board_center := _site_pos[index] + _site_front[index] * 15.0 - _site_front[index].cross(Vector3.UP).normalized() * 3.5 + Vector3.UP * 2.5
	if not camera.is_position_behind(board_center) and camera.unproject_position(board_center).distance_to(aim) < 52.0:
		_open_gallery(_sites[index])
		return true
	return false


# --- Dokunmatik kumanda (telefon, tablet) ------------------------------------------------

var _pad: DokunmatikKumanda


func _build_touch_pad() -> void:
	_pad = DokunmatikKumanda.new()
	_pad.name = "Kumanda"
	add_child(_pad)
	move_child(_pad, world.get_index() + 1)   # panellerin ve düğmelerin arkasında dursun
	_pad.hide()
	_pad.bakildi.connect(func(d: Vector2): body.look(d * TOUCH_LOOK))
	_pad.dokunuldu.connect(_on_pad_tap)
	_pad.basildi.connect(_on_pad_button)
	_apply_touch_layout()


## Küçük ekranda parmakla basılabilsin diye görev panelini büyütür; tuş adlarını kaldırır.
func _apply_touch_layout() -> void:
	var on := Dokunmatik.aktif
	var toggle := $TaskPanel/Margin/Box/Row/ListToggle as Button
	var pack := $TaskPanel/Margin/Box/Row/Backpack as Button
	toggle.text = _list_text(toggle.button_pressed)
	pack.text = "Çanta" if on else "Çanta [B]"
	for b in [toggle, pack]:
		b.add_theme_font_size_override("font_size", 20 if on else 13)
		b.custom_minimum_size.y = 54 if on else 0
	title_label.add_theme_font_size_override("font_size", 20 if on else 15)
	progress_label.add_theme_font_size_override("font_size", 17 if on else 12)
	$TaskPanel/Margin/Box/SiteScroll.custom_minimum_size.y = 230 if on else 170
	$TaskPanel.custom_minimum_size.x = 300 if on else 0
	$TaskPanel.size.x = 300 if on else 220
	$TaskPanel.reset_size.call_deferred()
	$Buttons.visible = not on   # aynı düğmeler duraklat menüsünde de var
	_last_hint = ""
	_refresh()


func _list_text(open: bool) -> String:
	return ("Gizle" if open else "Duraklar") + ("" if Dokunmatik.aktif else " [L]")


func _update_pad() -> void:
	_pad.visible = Dokunmatik.aktif and not body.frozen
	body.touch_move = _pad.yon
	body.touch_run = _pad.kos
	if not _pad.visible:
		return
	var list: Array = [
		{"id": "menu", "yazi": "Menü", "yer": Vector2(-54, 256 - _pad.size.y), "r": 40.0},
		{"id": "harita", "yazi": "Harita", "yer": Vector2(-150, 256 - _pad.size.y), "r": 40.0},
		{"id": "zipla", "yazi": "Zıpla", "yer": Vector2(-240, -64), "r": 46.0},
	]
	if _target_kind != -2:
		list.append({"id": "hedef", "yazi": "Hedefe\ngit", "yer": Vector2(-226, -172), "r": 50.0})
	var c := _context()
	if not c.is_empty():
		list.append({"id": "ana", "yazi": c["yazi"], "yer": Vector2(-100, -100), "r": 74.0, "ana": true})
	if _nearby(24.0) >= 0:
		list.append({"id": "galeri", "yazi": "Galeri", "yer": Vector2(-64, -238), "r": 46.0})
		list.append({"id": "hediye", "yazi": "Hediye", "yer": Vector2(-166, -288), "r": 46.0})
		list.append({"id": "yemek", "yazi": "Yemek", "yer": Vector2(-64, -346), "r": 46.0})
	_pad.dugmeler = list


func _on_pad_button(id: String) -> void:
	if _busy or _paused or _exhibit.visible:
		return
	var near := _nearby(24.0)
	match id:
		"ana":
			_interact()
		"hedef":
			_fast_travel()
		"zipla":
			body.jump()
		"harita":
			_toggle_big_map()
		"menu":
			_set_paused(true)
		"galeri":
			if near >= 0:
				_open_gallery(_sites[near])
		"hediye", "yemek":
			if near >= 0:
				_open_market(near, id == "yemek")


func _on_pad_tap(at: Vector2) -> void:
	if _busy or _paused or _exhibit.visible:
		return
	if minimap.visible and minimap.get_global_rect().has_point(at):
		_toggle_big_map()
	else:
		_click_world(at)


## Fareyle (ya da ekran ortasındaki nişangâhla) işaret edilen tezgâh: 0 hediyelik, 1 yemek, -1 yok.
## Tabela ve tezgâhın kendisi tıklanabilir; ikisi de yakınsa ekranda nişana en yakın olan seçilir.
func _stall_under_aim(index: int, aim: Vector2) -> int:
	var root := _site_roots[index]
	var market := root.get_node_or_null("Pazar") as Node3D if root else null
	if market == null:
		return -1
	var best := -1
	var best_d := 90.0
	for food in [false, true]:
		for point in [HeritageMarket.sign_position(market, food), HeritageMarket.stall_center(market, food)]:
			if body.position.distance_to(point) > 18.0 or camera.is_position_behind(point):
				continue
			var d := camera.unproject_position(point).distance_to(aim)
			if d < best_d:
				best_d = d
				best = 1 if food else 0
	return best


## Gezgin bir tezgâhın önündeyse {"site": i, "food": bool}; değilse boş.
func _stall_nearby() -> Dictionary:
	var me := body.position
	var found := {}
	var best_d := 3.6
	for i in _site_roots.size():
		var root := _site_roots[i]
		var market := root.get_node_or_null("Pazar") as Node3D if root else null
		if market == null:
			continue
		for food in [false, true]:
			var c := HeritageMarket.stall_center(market, food)
			var d := Vector2(me.x - c.x, me.z - c.z).length()
			if d < best_d:
				best_d = d
				found = {"site": i, "food": food}
	return found


# --- Duraklat menüsü (Esc): devam, ayarlar, nasıl oynanır, odaya dön ---------------------

var _pause_panel: PanelContainer
var _pause_dim: ColorRect


func _set_paused(on: bool) -> void:
	_paused = on
	if _pause_panel == null:
		_build_pause_menu()
	_pause_panel.visible = on
	_pause_dim.visible = on
	if on:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Dokunmatik.fareyi_yakala()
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
	help.text = Dokunmatik.metin("WASD / ok tuşları: yürü   •   Fare: etrafa bak\nShift: koş   •   Boşluk: zıpla   •   E: konuş\nT: yakındaki hedefe hızlı git   •   M: büyük harita   •   L: durak listesi   •   B: sırt çantası\nG: fotoğraf galerisi   •   F: hediyelik   •   Y: yöresel yemek   •   Esc ya da P: bu menü\nUzak duraklar için O (otogar) ve T (gar) tabelalı istasyonda E ile bilet al",
		"Sol alttaki çubuk: yürü, sonuna kadar itince koş   •   Ekranı sürükle: etrafa bak\nAltın düğme: konuş, keşfet, bilet al   •   Hedefe git: yakındaki hedefe hızlı git\nUzak duraklar için O (otogar) ve T (gar) tabelalı istasyondan bilet al")
	help.add_theme_font_size_override("font_size", 16)
	help.add_theme_color_override("font_color", Color(0.3, 0.22, 0.14))
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(help)
	var sens_row := HBoxContainer.new()
	var sl := Label.new()
	sl.text = Dokunmatik.metin("Fare hassasiyeti", "Bakış hassasiyeti")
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
	var fov_row := HBoxContainer.new()
	var fov_label := Label.new()
	fov_label.text = "Kamera görüş açısı"
	fov_label.custom_minimum_size.x = 170
	fov_label.add_theme_color_override("font_color", Color(0.3, 0.22, 0.14))
	fov_row.add_child(fov_label)
	var fov_slider := HSlider.new()
	fov_slider.min_value = 65
	fov_slider.max_value = 95
	fov_slider.step = 1
	fov_slider.value = camera.fov
	fov_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fov_slider.value_changed.connect(func(value: float): camera.fov = value)
	fov_row.add_child(fov_slider)
	box.add_child(fov_row)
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
	_pause_panel.position = (get_viewport_rect().size - _pause_panel.size) / 2.0 + Vector2(0, 18)


func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		body.sensitivity = float(cf.get_value("kesif", "hassasiyet", body.sensitivity))
		body.invert_y = bool(cf.get_value("kesif", "ters_y", false))
		body.head_bob = bool(cf.get_value("kesif", "sallanma", true))
		camera.fov = clampf(float(cf.get_value("kesif", "gorus_acisi", camera.fov)), 65, 95)
		world.sun.shadow_enabled = bool(cf.get_value("kesif", "golgeler", false))


func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("kesif", "hassasiyet", body.sensitivity)
	cf.set_value("kesif", "ters_y", body.invert_y)
	cf.set_value("kesif", "sallanma", body.head_bob)
	cf.set_value("kesif", "gorus_acisi", camera.fov)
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

func _pin_site(i: int) -> void:
	if _busy or _paused or _exhibit.visible or not _is_unlocked(i):
		return
	_pinned_site = -1 if _pinned_site == i else i
	_refresh()


func _select_target() -> void:
	_target_kind = -2
	if not GameState.is_site_completed(_intro_id()):
		_target_kind = -1
	elif _pinned_site >= 0 and _is_unlocked(_pinned_site):
		_target_kind = _pinned_site
	else:
		for i in _sites.size():
			if _is_unlocked(i) and not GameState.is_site_completed(str(_sites[i]["id"])):
				_target_kind = i
				break


func _update_target() -> void:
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
	var who := _guide_name if _target_kind == -1 else _short(_sites[_target_kind]).get_slice(":", 0)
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
	if _busy or _paused or _exhibit.visible:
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
	var hint := Dokunmatik.metin("E: konuş", "Konuş düğmesine dokun") if best_d < talk_distance else Dokunmatik.metin("Yaklaş ve E'ye bas", "Konuşmak için yaklaş")
	if best == -1:
		var text := "Ben %s. Bu gezide rehberinim; ülkeyi, kültürünü ve miras alanlarını birlikte tanıyacağız." % _guide_name
		if GameState.is_site_completed(_intro_id()):
			text = "Işık sütununu takip et! Sıradaki miras alanında seni tarihî bir karakter karşılayacak."
		bubble.show_story("rehber" + str(GameState.is_site_completed(_intro_id())), _guide_name, text, hint, HeritageGuide.image({}))
	else:
		var p: Dictionary = _people[best]
		var story := str(p.get("oyku", ""))
		if story == "":
			story = str(p.get("tanitim", ""))
		var head_line := ContentDB.person_life_heading(p)
		bubble.show_story(str(p.get("id", best)), head_line, story, hint, ContentDB.person_image(p))
	bubble.place(camera.unproject_position(at))
	# Balon küçük haritanın ve hedef şeridinin altında kalmasın: çakışırsa yana kayar.
	var bubble_rect := Rect2(bubble.position, bubble.size)
	var compass_rect := ($Compass as Control).get_global_rect().grow(6.0)
	if bubble_rect.intersects(compass_rect):
		bubble.position.y = compass_rect.end.y + 4.0
		bubble_rect.position = bubble.position
	if minimap.visible and bubble_rect.intersects(minimap.get_global_rect().grow(8.0)):
		bubble.position.x = minimap.get_global_rect().position.x - bubble.size.x - 12.0


func _update_hint() -> void:
	if _busy or _paused or _exhibit.visible:
		hint_label.visible = false
		return
	hint_label.visible = true
	if Dokunmatik.aktif:
		_touch_hint()
		_fit_hint()
		return
	var n := _nearby()
	if n == -1:
		hint_label.text = "E: %s ile konuş" % _guide_name
	elif n >= 0:
		if _is_unlocked(n):
			hint_label.text = "E: %s" % ("konuş" if _npcs[n] != null else "alanı keşfet")
		else:
			hint_label.text = "%s kilitli. Önce %s" % [_short(_sites[n]), _unlock_hint(n)]
	else:
		hint_label.text = "WASD: yürü  •  Fare: bak  •  E: konuş  •  T: hedefe git  •  M: harita  •  Esc: menü ve bütün tuşlar"
	var pg := _playground_nearby()
	if pg >= 0 and n == -2:
		var g: Dictionary = _playgrounds[pg]["game"]
		var best := int(GameState.game_scores.get(str(g.get("id", "")), -1))
		hint_label.text = "E: Çocuk oyunu oyna: %s%s" % [g.get("ad", ""), ("  (en iyi puanın %d)" % best) if best >= 0 else ""]
	var stn := _station_nearby()
	if stn >= 0 and n == -2:
		hint_label.text = "E: %s  ·  uzak duraklara bilet al" % str(_stations[stn]["ad"])
	var near_stall := _stall_nearby()
	if not near_stall.is_empty():
		hint_label.text = "E veya tıkla: %s" % ("Yöresel yemek büfesine bak" if near_stall["food"] else "Hediyelik eşya dükkânına bak")
	elif _nearby(24.0) >= 0:
		var extra := "G: fotoğraf galerisi  •  F: hediyelik  •  Y: yöresel yemek"
		hint_label.text = "WASD: yürü  •  E: konuş  •  " + extra if n == -2 else hint_label.text + "  •  " + extra
	_fit_hint()


## Dokunmatikte düğmeler ne yaptığını zaten yazar; şerit yalnızca eksik kalan bilgiyi verir.
func _touch_hint() -> void:
	var c := _context()
	match c.get("tur", ""):
		"istasyon":
			hint_label.text = "%s  ·  uzak duraklara bilet al" % str(_stations[c["i"]]["ad"])
		"oyun":
			hint_label.text = "Çocuk oyunu: %s" % _playgrounds[c["i"]]["game"].get("ad", "")
		"kisi" when c["i"] >= 0 and not _is_unlocked(c["i"]):
			hint_label.text = "%s kilitli. Önce %s" % [_short(_sites[c["i"]]), _unlock_hint(c["i"])]
		"":
			hint_label.text = "Etrafa bakmak için ekranı sürükle"
		_:
			hint_label.visible = false


func _fit_hint() -> void:
	if hint_label.text != _last_hint:
		# Deri şerit yazı kadar geniş olsun ve ortada dursun
		_last_hint = hint_label.text
		var w := hint_label.get_minimum_size().x
		hint_label.offset_left = -w / 2.0
		hint_label.offset_right = w / 2.0


var _last_hint := ""


## Ülke büyük: hedefin önüne hızlıca ışınlanır (ekran kararıp açılır).
func _fast_travel() -> void:
	if _target_kind == -2 or _busy:
		return
	# Uzak duraklara bedava ışınlanma yok: şehirlerarası yolculuk istasyondan biletle yapılır.
	var far := Vector2(body.position.x - _target_point().x, body.position.z - _target_point().z).length()
	if not _stations.is_empty() and far > float(ContentDB.heritage_rule("fast_travel_max") if ContentDB.heritage_rule("fast_travel_max") != null else 160.0):
		var nearest := -1
		var nd := INF
		for k in _stations.size():
			var d := (body.position - (_stations[k]["pos"] as Vector3)).length()
			if d < nd:
				nd = d
				nearest = k
		Hud.alert(Dokunmatik.uyarla("Hedef çok uzakta. Şehirlerarası yolculuk için en yakın istasyona git: %s (yaklaşık %d m). Haritada mavi O (otogar) ve T (gar) işaretleri istasyonları gösterir; orada E ile bilet alabilirsin." % [str(_stations[nearest]["ad"]), roundi(nd)]), "Uzak durak", "bilgi")
		return
	_busy = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	await tw.finished
	var tp := _target_point()
	var from_dir: Vector3 = (_entry_pos - _guide_pos).normalized() if _target_kind == -1 else _site_front[_target_kind]
	# Yeni durağın çarpışma şekilleri güvenli iniş denetiminden önce hazır olmalı.
	_sync_site_details(tp)
	await get_tree().physics_frame
	await get_tree().process_frame
	var approach := _safe_approach(tp, from_dir)
	if approach != Vector3.INF:
		body.global_position = approach
		body.velocity = Vector3.ZERO
		body.look_at_point(tp)
	else:
		Hud.alert("Hedefin yakınında güvenli bir iniş noktası bulunamadı. Pusulayı takip ederek yürüyebilirsin.", "Hızlı gidiş yapılamadı")
	await get_tree().process_frame
	tw = create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.45)
	_busy = false


func _safe_approach(target: Vector3, front: Vector3) -> Vector3:
	var forward := Vector3(front.x, 0.0, front.z).normalized()
	for distance in [7.0, 5.5, 4.0]:
		for angle in [0.0, 42.0, -42.0, 90.0, -90.0, 180.0]:
			var candidate: Vector3 = target + forward.rotated(Vector3.UP, deg_to_rad(angle)) * distance
			candidate.y = LAND_H + 0.09
			if body.can_spawn_at(candidate):
				return candidate
	return Vector3.INF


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
	_select_target()
	var done := 0
	for i in _sites.size():
		var completed := GameState.is_site_completed(str(_sites[i]["id"]))
		var unlocked := _is_unlocked(i)
		if completed:
			done += 1
		_update_site_details(i, completed, unlocked)
		var row := _site_rows[i]
		row.disabled = not unlocked
		row.text = "%s %d. %s" % ["➤" if _target_kind == i else ("✓" if completed else ("●" if unlocked else "🔒")), i + 1, _short(_sites[i])]
		_style_row(row, "hedef" if _target_kind == i else ("bitti" if completed else ("acik" if unlocked else "kilitli")))
		row.tooltip_text = "%s · %s" % [_short(_sites[i]), ("Otomatik hedefe dön" if _pinned_site == i else "Pusulada hedefle") if unlocked else _unlock_hint(i)]
	progress_label.text = "Miras alanı %d/%d" % [done, _sites.size()]
	minimap.markers = _map_pins()
	_update_big_map()
	if not _coins.is_empty() or not _surprises.is_empty():
		var got := 0
		for c in _coins:
			if c["taken"]:
				got += 1
		var asked := 0
		for q in _surprises:
			if q["done"]:
				asked += 1
		progress_label.text += "\nPara %d/%d  ·  Soru %d/%d" % [got, _coins.size(), asked, _surprises.size()]
	if not _playgrounds.is_empty():
		var played := 0
		for pg in _playgrounds:
			if GameState.is_site_completed("oyun:%s" % str(pg["game"].get("id", ""))):
				played += 1
		progress_label.text = progress_label.text.replace("Miras alanı %d/%d" % [done, _sites.size()], "Miras alanı %d/%d  ·  Oyun %d/%d" % [done, _sites.size(), played, _playgrounds.size()])


## Durak listesinin satırları: parşömen tablo satırı gibi; hedef altın, çözülen yeşil, kilitli soluk.
func _style_row(row: Button, state: String) -> void:
	var fill: Color = {"hedef": Color("#f3cf7d"), "bitti": Color("#dcebd2"), "acik": Color("#fbf0d6"), "kilitli": Color("#e9e1cf")}[state]
	var ink: Color = {"hedef": JournalTheme.INK, "bitti": JournalTheme.INK_GREEN, "acik": JournalTheme.INK, "kilitli": Color("#8a7a66")}[state]
	for style_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = fill.lightened(0.08) if style_name == "hover" else fill
		box.border_color = Color("#c9a46e")
		box.border_width_bottom = 1
		box.content_margin_left = 10
		box.content_margin_right = 8
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		row.add_theme_stylebox_override(style_name, box)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
		row.add_theme_color_override(color_name, ink)
	row.add_theme_font_override("font", JournalTheme.EMPHASIS if state == "hedef" else JournalTheme.BODY)


# --- Şehirlerarası istasyonlar ----------------------------------------------------------

## Giriş yerinde ve her miras alanının yakınında bir otogar/gar. Uzak duraklara ücretli bilet alınır.
func _build_stations() -> void:
	var entry_city := str(_entry.get("ad", "Giriş")).get_slice(" ", 0)
	var anchors: Array = [{"ref": -1, "pos": _entry_pos, "lonlat": _entry.get("lonlat", Vector2.INF), "ad": entry_city}]
	var used_names := {}
	for i in _site_pos.size():
		var city := str(_sites[i].get("sehir", "")).get_slice(",", 0).get_slice("/", 0).strip_edges()
		if city == "":
			city = _short(_sites[i]).get_slice(",", 0)
		anchors.append({"ref": i, "pos": _site_pos[i], "lonlat": ContentDB.site_lonlat(_sites[i]), "ad": city})
	for a in anchors:
		var spot := _station_spot(a["pos"], int(a["ref"]))
		if spot == Vector3.INF:
			continue
		var face := (a["pos"] as Vector3) - spot
		face.y = 0
		face = face.normalized() if face.length() > 0.5 else Vector3.BACK
		var ref := int(a["ref"])
		var rail := ref == -1 or ref % 2 == 1
		var city := str(a["ad"])
		var title := ("%s Garı" if rail else "%s Otogarı") % city
		if used_names.has(title):
			title = "%s (%d. durak)" % [title, ref + 1]
		used_names[title] = true
		var node := Istasyon.build_model(title, rail)
		Doga.merge(node)
		node.position = Vector3(spot.x, LAND_H, spot.z)
		node.rotation.y = atan2(face.x, face.z)
		world.add_child(node)
		var ll: Vector2 = a["lonlat"]
		if ll == Vector2.INF:
			ll = world.to_lonlat(spot)
		_stations.append({"pos": node.position, "front": face, "ref": ref, "lonlat": ll, "ad": title, "city": city, "rail": rail})


func _station_spot(anchor: Vector3, ref: int) -> Vector3:
	var base_dir: Vector3 = _site_front[ref] if ref >= 0 else Vector3.BACK
	var side := base_dir.cross(Vector3.UP).normalized()
	for radius in [30.0, 36.0, 42.0]:
		for ang in [70.0, -70.0, 110.0, -110.0, 40.0, -40.0, 150.0, -150.0]:
			var p: Vector3 = anchor + base_dir.rotated(Vector3.UP, deg_to_rad(ang)) * radius
			p.y = LAND_H
			if not _on_land_poly(p):
				continue
			# Peron, bilet gişesi ve tabela da karada kalsın (kıyıda suya taşmasın).
			var ok := true
			for k in 8:
				if not _on_land_poly(p + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0) * 11.0):
					ok = false
			for sp in _site_pos:
				if Vector2(p.x - sp.x, p.z - sp.z).length() < 22.0:
					ok = false
			for pg in _playgrounds:
				if (pg["pos"] as Vector3).distance_to(p) < 20.0:
					ok = false
			for st in _stations:
				if (st["pos"] as Vector3).distance_to(p) < 24.0:
					ok = false
			if ref >= 0 and Vector2(p.x - _entry_pos.x, p.z - _entry_pos.z).length() < 24.0:
				ok = false
			for np in _npc_pos:
				if Vector2(p.x - np.x, p.z - np.z).length() < 10.0:
					ok = false
			if Vector2(p.x - _guide_pos.x, p.z - _guide_pos.z).length() < 10.0:
				ok = false
			if ok:
				return p
	return Vector3.INF


func _station_nearby(dist := 9.0) -> int:
	if body == null:
		return -1
	var best := -1
	var best_d := dist
	for i in _stations.size():
		var p: Vector3 = _stations[i]["pos"]
		var d := Vector2(body.position.x - p.x, body.position.z - p.z).length()
		if d < best_d:
			best_d = d
			best = i
	return best


## Bilet gişesi: açık duraklara otobüs/tren seçenekleri, gerçek mesafe, süre ve ücret.
func _use_station(i: int) -> void:
	var here: Dictionary = _stations[i]
	var opts: Array = []
	var targets: Array = []
	var currency := str(ContentDB.setting("currency"))
	for j in _stations.size():
		if j == i:
			continue
		var st: Dictionary = _stations[j]
		var ref := int(st["ref"])
		if ref >= 0 and not _is_unlocked(ref):
			continue
		var km := Istasyon.road_km(here["lonlat"], st["lonlat"])
		for kind in ["otobus", "tren"]:
			var r := Istasyon.rule(kind)
			if km < int(r["en_az_km"]):
				continue
			var cost := Istasyon.price(kind, km)
			var where := str(st["city"]) if ref == -1 else "%d. durak: %s" % [ref + 1, str(st["city"])]
			opts.append({"text": "%s  →  %s" % [r["ad"], where],
				"detail": "%d km  ·  yaklaşık %s  ·  %d %s%s" % [km, Istasyon.hours_text(kind, km), cost, currency, "" if GameState.money >= cost else "  (paran yetmiyor)"],
				"enabled": GameState.money >= cost})
			targets.append({"station": j, "cost": cost, "kind": kind, "km": km})
	_begin_talk()
	var pick := await Istasyon.ask(self, str(here["ad"]),
		"Uzak duraklara yürümek yerine bilet alabilirsin. Mesafeler miras alanlarının gerçek konumlarına göre hesaplanır; ücret paranızdan düşülür. Sadece kilidi açılmış duraklara sefer vardır.", opts)
	if pick < 0:
		_busy = false
		Dokunmatik.fareyi_yakala()
		return
	var tg: Dictionary = targets[pick]
	GameState.add_money(-int(tg["cost"]))
	var dest: Dictionary = _stations[int(tg["station"])]
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.4)
	await tw.finished
	var land: Vector3 = (dest["pos"] as Vector3) + (dest["front"] as Vector3) * 6.0
	_sync_site_details(land)
	await get_tree().physics_frame
	await get_tree().process_frame
	land.y = LAND_H + 0.09
	body.global_position = land
	body.velocity = Vector3.ZERO
	var look_ref := int(dest["ref"])
	body.look_at_point(_site_pos[look_ref] if look_ref >= 0 else _guide_pos)
	await get_tree().process_frame
	tw = create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.5)
	_busy = false
	Dokunmatik.fareyi_yakala()
	_show_toast("%s ile %d km yol aldın  ·  −%d %s" % [Istasyon.rule(str(tg["kind"]))["ad"], int(tg["km"]), int(tg["cost"]), currency])


# --- Diyaloglar --------------------------------------------------------------------

func _begin_talk() -> void:
	_busy = true
	bubble.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _end_dialogue() -> void:
	dialogue.close()
	photo_card.hide()
	_busy = false
	Dokunmatik.fareyi_yakala()


func _talk_to(i: int) -> void:
	if _busy or i == -2:
		return
	if i == -1:
		await _talk_guide()
	elif _is_unlocked(i):
		await _talk_site(i)
	else:
		_busy = true
		bubble.hide()
		await Hud.alert("%s şimdilik kilitli.\nÖnce %s" % [_short(_sites[i]), _unlock_hint(i)], "Bu durak kilitli", "kilit")
		_busy = false
		Dokunmatik.fareyi_yakala()


## Girişte rehber: karşılama ve ülke soruları.
func _talk_guide() -> void:
	_begin_talk()
	var country := ContentDB.country_name(GameState.country_id)
	var vehicle := ContentDB.get_vehicle(str(GameState.transport.get("vehicle_id", "")))
	var traveler := str(GameState.player.get("name", ""))
	if traveler == "":
		traveler = "gezgin"
	if GameState.is_site_completed(_intro_id()):
		var next_site := ""
		for site in _sites:
			if not GameState.is_site_completed(str(site["id"])):
				next_site = _short(site)
				break
		if next_site != "":
			await _say({}, "Yine merhaba, %s! Sıradaki durağın %s. Pusulayı takip et veya T ile oraya geç." % [traveler, next_site])
		elif _sites.is_empty():
			await _say({}, ContentDB.text("heritage_empty", {"ulke": country}))
		else:
			await _say({}, "%s, bu ülkedeki bütün miras duraklarını tamamladın!" % traveler)
			await _offer_gate()
		_end_dialogue()
		return
	await _say({}, "Merhaba %s! %s ülkesine hoş geldin. Ben %s, bu yolculukta sana rehberlik edeceğim." % [traveler, country, _guide_name])
	var arrived := "%s ile geldin. Şu an buradasın: %s." % [vehicle.get("name", "Yolculuk"), _entry["ad"]]
	if _entry["yedek"]:
		arrived += " Bu araç için kayıtlı bir giriş noktası bulunmadığından alternatif varış noktasından başlıyoruz."
	await _say({}, arrived)
	var questions := ContentDB.country_quiz(GameState.country_id)
	var passed := true
	if not questions.is_empty():
		var asker := ContentDB.person_for_country(GameState.country_id)
		if not asker.is_empty():
			await _say({}, "Miras alanlarını gezmeden önce seni biriyle tanıştırayım: %s." % asker["ad"])
			await _say(asker, str(asker.get("oyku", asker.get("tanitim", ""))) if str(asker.get("oyku", "")) != "" else str(asker.get("tanitim", "")))
		await _say(asker, "Bakalım %s hakkında neler biliyorsun." % country)
		var correct := await _ask_questions(questions, asker, "ulke")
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
	var questions := ContentDB.site_quiz(id)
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
	var correct := await _ask_questions(questions, who, "miras:" + id)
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
				await _offer_gate()
	else:
		await _say(who, "%d sorudan %d tanesini bildin. %s" % [questions.size(), correct, ContentDB.text("heritage_retry")])
	_end_dialogue()


func _say(who: Dictionary, text: String) -> void:
	_set_speaker(who)
	await dialogue.say(_speaker_name(who), Dokunmatik.uyarla(text))


func _ask(who: Dictionary, text: String, options: Array) -> int:
	_set_speaker(who)
	return await dialogue.ask(_speaker_name(who), text, options)


func _speaker_name(who: Dictionary) -> String:
	return _guide_name if who.is_empty() else ContentDB.person_life_heading(who)


func _set_speaker(who: Dictionary) -> void:
	if who.is_empty():
		dialogue.set_look({}, HeritageGuide.image({}))
	else:
		dialogue.set_look(ContentDB.person_look(who), ContentDB.person_image(who))


func _ask_questions(questions: Array, who: Dictionary = {}, context := "oyun") -> int:
	var list := questions.duplicate()
	list.shuffle()
	var correct := 0
	for q in list:
		var options: Array = [q["dogru_cevap"]] + q["yanlislar"]
		options.shuffle()
		var started := Time.get_ticks_msec()
		var pick := await _ask(who, str(q["soru"]), options)
		var explain := str(q["aciklama"])
		var ok := str(options[pick]) == str(q["dogru_cevap"])
		GameState.record_answer(q, str(options[pick]), ok, context, Time.get_ticks_msec() - started)
		if ok:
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
	if _pinned_site == i:
		_pinned_site = -1
	GameState.complete_site(str(_sites[i]["id"]))
	SaveManager.save_game()
	_refresh()
	_celebrate(i)


## Alan tamamlanınca karakterin çevresinde konfeti patlar.
func _celebrate(i: int) -> void:
	var party := [Color("#e2543c"), Color("#ffd15c"), Color("#2f9b93"), Color("#fff2d7"), Color("#f08a3c"), Color("#3f7fc4")]
	for side in [-3.0, 0.0, 3.0]:
		Doga.burst(world, _npc_pos[i] + _site_front[i].cross(Vector3.UP) * side + Vector3(0, 1.2, 0), party, 60, 8.0)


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
	_displayed_site = site
	var tex := ContentDB.site_image(site)
	photo.texture = tex
	photo.visible = tex != null
	photo_title.text = str(site.get("ad", ""))
	var meta: PackedStringArray = []
	for key in ["sehir", "tur"]:
		if str(site.get(key, "")) != "":
			meta.append(str(site[key]))
	if meta.size() > 0:
		photo_title.text += "\n" + " • ".join(meta)
	credit_label.text = ContentDB.site_credit_line(site) if tex else "UNESCO Dünya Mirası · Temsilî 3B maket"
	var src := str(site.get("bilgi_kaynagi", ""))
	if src != "":
		credit_label.text += "\nBilgi kaynağı: " + src
	photo_card.show()


## Bütün alanlar bitince (veya odaya dönmeden önce) bölüm sonu sorularını önerir.
func _offer_gate() -> void:
	var c := GameState.country_id
	if GameState.gates_passed.has(c):
		return
	var pick := await _ask({}, "Yeni bir ülkeye gitmeden önce bu ülkenin bölüm sonu sorularını çözmelisin. Şimdi çözmek ister misin?", ["Evet, şimdi çözeyim", "Daha sonra (odada da çözebilirim)"])
	if pick != 0:
		return
	dialogue.close()
	var ok := await BolumSonu.run(self, c)
	if not ok:
		await Hud.alert("Bu kez yeterli doğru yapamadın. Alanları tekrar gezip bilgileri oku; odaya dönünce ya da rehberle konuşunca yeniden deneyebilirsin. Sorular her seferinde değişir.", "Bölüm sonu", "bilgi")
	_refresh()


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
		Gecis.git(scene_path)


func _open_gallery(site: Dictionary) -> void:
	dialogue.set_process_unhandled_input(false)
	_exhibit.show_gallery(site)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_exhibit() -> void:
	dialogue.set_process_unhandled_input(true)
	if not _busy:
		Dokunmatik.fareyi_yakala()


func _open_backpack() -> void:
	if _busy or _paused or _exhibit.visible:
		return
	_exhibit.show_backpack(GameState.country_id)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
