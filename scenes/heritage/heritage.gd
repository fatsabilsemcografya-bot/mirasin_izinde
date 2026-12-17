# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Keşif haritası (Miras Dedektifi): gidilen ülkenin haritasında gezgini yürüterek miras alanlarını keşfet.
#   - Gezgin, gelinen araca göre ülkenin giriş yerinden başlar: uçak → havalimanı, otobüs → sınır kapısı,
#     tren → gar, gemi → liman (data/giris_noktalari.csv; araç → giriş türü data/vehicles.json "giris").
#   - Girişte rehber karşılar ve ülke hakkında sorular sorar (data/ulke_sorulari.csv).
#     Yeterince doğru cevap verince ilk miras alanının kilidi açılır.
#   - Haritadaki iğneler miras alanının fotoğrafını gösterir. Gezgini iğneye yürüt (ok tuşları / WASD
#     veya haritaya tıkla), E / Boşluk ile rehberle konuş. Rehber alanı anlatır, soruları diyalogla sorar
#     (data/miras_sorulari.csv). Alan çözülünce puan, para ve damga kazanılır, sıradaki alan açılır.
#   - Miras alanında soruları o ülkeyle / alanla özdeşleşmiş bir kişi sorar (data/kisiler.csv);
#     kişi yazılmamışsa rehber sorar.
#   - Görünüm 3D (scripts/explore_world_3d.gd): ülke kabartma arazi, deniz, ağaçlar, ışık ve gölge;
#     kamera gezgini izler, fare tekerleği yakınlaştırır. Karakterler scripts/chibi_3d.gd.
#   - Oyun mantığı düz harita koordinatında çalışır (gizli WorldMap); 3D dünya bunu gösterir.
#   - Kurallar: data/settings.json → heritage_rules.
# Fotoğrafların altındaki yazar/lisans satırını kaldırmayın: CC BY ve CC BY-SA bunu zorunlu tutar.
extends Control

@export_file("*.tscn") var room_scene: String = "res://scenes/home/home.tscn"
@export_file("*.tscn") var credits_scene: String = "res://scenes/credits/credits.tscn"
## Fotoğrafı olmayan alanlarda gösterilecek simge.
@export var placeholder_texture: Texture2D
## Gezginin yürüme hızı (piksel / saniye).
@export var walk_speed: float = 95.0
## Bir yere bu kadar piksel yaklaşınca "konuş" yazısı çıkar.
@export var talk_distance: float = 38.0
## İğne renkleri: kilitli, açık, çözüldü.
@export var locked_color: Color = Color(0.5, 0.5, 0.5)
@export var open_color: Color = Color(0.95, 0.72, 0.15)
@export var done_color: Color = Color(0.25, 0.65, 0.3)

const PIN_SIZE := Vector2(72, 72)
const ENTRY_ICONS := {
	"havalimani": "res://assets/ui/giris_havalimani.png",
	"sinir_kapisi": "res://assets/ui/giris_sinir_kapisi.png",
	"gar": "res://assets/ui/giris_gar.png",
	"liman": "res://assets/ui/giris_liman.png",
}

var _sites: Array[Dictionary] = []
var _pins: Array[Control] = []
var _site_points: Array[Vector2] = []   # iğnelerin haritadaki piksel yeri
var _entry: Dictionary = {}
var _entry_point: Vector2
var _player_pos: Vector2
var _target: Vector2 = Vector2.INF
var _pending: int = -2                   # yürüyüş bitince konuşulacak yer: -1 rehber, 0.. alan, -2 yok
var _busy: bool = false                  # diyalog sürüyor
var _country_polys: Array[PackedVector2Array] = []
var _guide_name: String = "Rehber"
var _tags: Array[Label] = []
var _npcs: Array = []                    # her alan için kişi (PersonArt) ya da null
var _people: Array[Dictionary] = []      # her alan için kişi bilgisi (boş = rehber)
var _view_rect: Rect2                    # 3D dünyada gösterilen boylam/enlem alanı
var _pins3d: Array[Dictionary] = []
var _p3: Chibi3D                         # 3D gezgin
var _g3: Chibi3D                         # 3D rehber
var _last_dir: Vector2 = Vector2.ZERO

@onready var title_label: Label = $Title
@onready var map_frame: Panel = $MapFrame
@onready var map_view: SubViewport = $MapFrame/MapView
@onready var map: WorldMap = $MapFrame/MapView/Map
@onready var world: ExploreWorld3D = $MapFrame/View3D/Viewport3D/World
@onready var pin_layer: Control = $MapFrame/Pins
@onready var player: PersonArt = $MapFrame/Pins/Player
@onready var guide: PersonArt = $MapFrame/Pins/Guide
@onready var entry_icon: TextureRect = $MapFrame/Pins/EntryIcon
@onready var entry_label: Label = $MapFrame/Pins/EntryLabel
@onready var hint_label: Label = $MapFrame/HintLabel
@onready var progress_label: Label = $SidePanel/Margin/Box/ProgressLabel
@onready var site_list: VBoxContainer = $SidePanel/Margin/Box/SiteScroll/SiteList
@onready var help_label: Label = $SidePanel/Margin/Box/HelpLabel
@onready var dialogue: DialogueBox = $Dialogue
@onready var photo_card: PanelContainer = $PhotoCard
@onready var photo: TextureRect = $PhotoCard/Margin/Box/Photo
@onready var photo_title: Label = $PhotoCard/Margin/Box/PhotoTitle
@onready var credit_label: Label = $PhotoCard/Margin/Box/CreditLabel


var _exhibit := HeritageExhibit.new()
var _displayed_site: Dictionary

func _ready() -> void:
	JournalTheme.apply_explore(self)
	add_child(_exhibit)
	_exhibit.dismissed.connect(_close_exhibit)
	var toggle: Button = $SidePanel/Margin/Box/ListToggle
	var scroll: ScrollContainer = $SidePanel/Margin/Box/SiteScroll
	toggle.toggled.connect(func(open: bool) -> void:
		scroll.visible = open
		toggle.text = "Durakları gizle  −" if open else "Durakları göster  +"
		$SidePanel.reset_size.call_deferred()
	)
	var gallery_button := Button.new()
	gallery_button.text = "Fotoğraf galerisi"
	$PhotoCard/Margin/Box.add_child(gallery_button)
	gallery_button.pressed.connect(func(): _open_gallery(_displayed_site))

	Hud.show_bar(true)
	GameState.current_scene = scene_file_path
	$BottomBar/RoomButton.pressed.connect(_on_room_pressed)
	$BottomBar/CreditsButton.pressed.connect(_on_credits_pressed)
	map_frame.gui_input.connect(_on_map_input)
	photo_card.hide()
	_guide_name = str(ContentDB.heritage_rule("guide_name"))

	var country_id := GameState.country_id
	var country := ContentDB.country_name(country_id)
	title_label.text = ContentDB.text("heritage_title", {"ulke": country})
	_sites = ContentDB.sites_for_country(country_id)
	_entry = ContentDB.entry_point(country_id, str(GameState.transport.get("vehicle_id", "ucak")))
	map.selected_id = country_id
	map.show_selected_pin = false
	player.use_player_colors()
	guide.skin = PersonArt.SKIN[2]
	guide.hair = PersonArt.HAIR[0]
	guide.outfit = Color(0.15, 0.45, 0.45)
	guide.hat = Color(0.85, 0.75, 0.45)
	dialogue.portrait.portrait = true

	# Harita boyutu belli olunca ülkeye yakınlaş, iğneleri ve gezgini yerleştir.
	await get_tree().process_frame
	map_view.size = Vector2i(pin_layer.size)
	map.size = pin_layer.size
	pin_layer.hide()
	await get_tree().process_frame
	_focus_map(country_id)
	world.clear_spots.assign([_entry["lonlat"]])
	for site in _sites:
		world.clear_spots.append(_site_pos(site))
	world.build(country_id, _view_rect, _country_polys)
	_entry_point = map.lonlat_to_local(_entry["lonlat"])
	var icon_path: String = ENTRY_ICONS.get(str(_entry["tur"]), "")
	world.add_entry(_entry["lonlat"], ContentDB.load_image(icon_path) if icon_path != "" else null, str(_entry["ad"]))
	_build_pins()
	_refresh()
	_player_pos = _entry_point + Vector2(-24, 0)
	var pl := _look_of(player)
	pl["model"] = ContentDB.model_path(str(ContentDB.heritage_rule("player_model")))
	var gl := _look_of(guide)
	gl["model"] = ContentDB.model_path(str(ContentDB.heritage_rule("guide_model")))
	_p3 = world.add_person(pl, map.local_to_lonlat(_player_pos), true)
	_g3 = world.add_person(gl, map.local_to_lonlat(_entry_point + Vector2(18, 2)))
	world.follow = _p3
	_layout()
	world.snap_camera()
	await get_tree().create_timer(0.4).timeout
	if not GameState.is_site_completed(_intro_id()):
		await _talk_guide()


func _intro_id() -> String:
	return "ulke:" + GameState.country_id


# --- Yürüme ------------------------------------------------------------------

func _process(delta: float) -> void:
	_layout()
	if _busy or _exhibit.visible:
		player.walking = false
		return
	var dir := Vector2.ZERO
	if Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A):
		dir.x -= 1
	if Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D):
		dir.x += 1
	if Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W):
		dir.y -= 1
	if Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S):
		dir.y += 1
	if dir != Vector2.ZERO:
		_target = Vector2.INF
		_pending = -2
	elif _target != Vector2.INF:
		var to := _target - _player_pos
		if to.length() < 4.0:
			_target = Vector2.INF
			var arrived := _pending
			_pending = -2
			_talk_to(arrived)
		else:
			dir = to
	if dir == Vector2.ZERO:
		player.walking = false
		_update_hint()
		return
	_last_dir = dir.normalized()
	var step := dir.normalized() * walk_speed * delta
	if _target != Vector2.INF:
		step = step.limit_length((_target - _player_pos).length())
	var moved := false
	for s in [step, Vector2(step.x, 0), Vector2(0, step.y)]:   # duvara çarpınca kayarak ilerle
		if s != Vector2.ZERO and _can_walk(_player_pos + s):
			_player_pos += s
			moved = true
			break
	if not moved:
		_target = Vector2.INF
		_pending = -2
	player.walking = moved
	if absf(dir.x) > 0.1:
		player.facing = 1 if dir.x > 0 else -1
	_update_player()
	_update_hint()


## Gezgin sadece ülkenin karasında (ve giriş yeri ile iğnelerin hemen çevresinde) yürüyebilir.
func _can_walk(p: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, map.size).grow(-6).has_point(p):
		return false
	if p.distance_to(_entry_point) < 50.0:
		return true
	for sp in _site_points:
		if p.distance_to(sp) < 50.0:
			return true
	var ll := map.local_to_lonlat(p)
	for ring in _country_polys:
		if Geometry2D.is_point_in_polygon(ll, ring):
			return true
	return false


func _update_player() -> void:
	_layout()


## 3D yerleşim: düz haritadaki konumları 3D dünyaya taşır.
func _layout() -> void:
	if _p3 == null:
		return
	_p3.position = world.to_world(map.local_to_lonlat(_player_pos))
	_p3.walking = player.walking
	if _last_dir != Vector2.ZERO:
		_p3.face(Vector3(_last_dir.x, 0, _last_dir.y))
	_g3.face(_p3.position - _g3.position)
	for i in _npcs.size():
		if _npcs[i] != null and _p3.position.distance_to(_npcs[i].position) < 6.0:
			_npcs[i].face(_p3.position - _npcs[i].position)

## PersonArt'taki renkleri 3D karaktere aktarır.
func _look_of(art: PersonArt) -> Dictionary:
	return {"skin": art.skin, "hair": art.hair, "outfit": art.outfit, "hat": art.hat,
		"hat_style": art.hat_style, "beard": art.beard, "robe": art.robe}

func _nearby() -> int:
	var best := -2
	var best_d := talk_distance
	if _player_pos.distance_to(_entry_point) < best_d:
		best = -1
		best_d = _player_pos.distance_to(_entry_point)
	for i in _site_points.size():
		var d := _player_pos.distance_to(_site_points[i])
		if d < best_d:
			best = i
			best_d = d
	return best


func _update_hint() -> void:
	var n := _nearby()
	if _busy:
		hint_label.text = ""
	elif n == -1:
		hint_label.text = "%s: %s ile konuşmak için E veya Boşluk" % [_entry["ad"], _guide_name]
	elif n >= 0:
		var name := _short(_sites[n])
		if _is_unlocked(n):
			hint_label.text = "%s: keşfetmek için E veya Boşluk" % name
		else:
			hint_label.text = "%s kilitli. Önce %s" % [name, _unlock_hint(n)]
	else:
		hint_label.text = "Yürü: ok tuşları / WASD veya haritaya tıkla"


func _unhandled_input(event: InputEvent) -> void:
	if _busy or _exhibit.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_B:
			_exhibit.show_backpack(GameState.country_id)
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode in [KEY_F, KEY_Y]:
			var index := _nearby()
			if index >= 0:
				_exhibit.show_market(_sites[index], event.physical_keycode == KEY_Y)
				get_viewport().set_input_as_handled()
				return
	var interact: bool = event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E)
	if interact:
		var n := _nearby()
		if n != -2:
			get_viewport().set_input_as_handled()
			_talk_to(n)


func _on_map_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		world.zoom(0.9)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		world.zoom(1.1)
	elif event.button_index == MOUSE_BUTTON_LEFT and not _busy and not _exhibit.visible:
		var screen: Vector2 = event.position - $MapFrame/View3D.position
		# Önce fotoğraf panosuna tıklandı mı?
		for i in _pins3d.size():
			var top: Vector3 = _pins3d[i]["root"].position + Vector3(0, 2.25, 0)
			if not world.camera.is_position_behind(top) and world.camera.unproject_position(top).distance_to(screen) < 48.0:
				_open_gallery(_sites[i])
				return
		var hit := world.pick(screen)
		if hit != Vector3.INF:
			_walk_to(map.lonlat_to_local(world.to_lonlat(hit)), -2)

func _walk_to(p: Vector2, then_talk: int) -> void:
	_target = p
	_pending = then_talk


# --- Harita ve iğneler -----------------------------------------------------

## Ülkenin giriş yerini ve miras alanlarını içeren parçasına yakınlaşır (Fransa'nın denizaşırı toprakları hariç).
func _focus_map(country_id: String) -> void:
	var c := ContentDB.get_country(country_id)
	if c.is_empty():
		return
	var points: Array[Vector2] = [_entry["lonlat"]]
	for site in _sites:
		points.append(_site_pos(site))
	var rect := Rect2()
	var have := false
	_country_polys.clear()
	for ring in c["polygons"]:
		var r := _ring_rect(ring)
		var use := false
		for p in points:
			if r.grow(1.0).has_point(p):
				use = true
		if use:
			_country_polys.append(ring)
			rect = r if not have else rect.merge(r)
			have = true
	if not have:
		rect = c["bounds"]
		_country_polys.assign(c["polygons"])
	for p in points:
		rect = rect.expand(p)
	map.max_zoom = 60.0
	map.focus_rect(rect.grow(maxf(rect.size.x, rect.size.y) * 0.1), 0.88)
	_view_rect = rect.grow(maxf(rect.size.x, rect.size.y) * 0.1)


func _ring_rect(ring: PackedVector2Array) -> Rect2:
	var r := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		r = r.expand(p)
	return r


func _site_pos(site: Dictionary) -> Vector2:
	var p := ContentDB.site_lonlat(site)
	if p == Vector2.INF:
		p = ContentDB.get_country(GameState.country_id).get("label", Vector2.ZERO)
	return p


func _short(site: Dictionary) -> String:
	return str(site["ad"]).get_slice(" (", 0)


## Her miras alanı için 3D pano (fotoğraf + çerçeve rengi durumu gösterir) ve alanda bekleyen kişi.
func _build_pins() -> void:
	_pins3d.clear()
	_site_points.clear()
	_npcs.clear()
	_people.clear()
	for child in site_list.get_children():
		child.queue_free()
	for i in _sites.size():
		var site := _sites[i]
		var ll := _site_pos(site)
		_site_points.append(map.lonlat_to_local(ll))
		var tex := ContentDB.site_image(site)
		world.add_plaza(ll)
		_pins3d.append(world.add_pin(ll, tex if tex else placeholder_texture, _short(site)))
		HeritageMarket.add_stalls(world, world.to_world(ll) + Vector3(6.0, 0.0, 1.0), Vector3.BACK, site)
		var person := ContentDB.person_for_site(str(site["id"]))
		_people.append(person)
		if person.is_empty():
			_npcs.append(null)
		else:
			var npc := world.add_person(ContentDB.person_look(person), ll)
			npc.position += Vector3(0.75, 0, 0.35)
			_npcs.append(npc)
		var row := Button.new()
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_theme_font_size_override("font_size", 15)
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.pressed.connect(func(): _walk_to(_site_points[i] + Vector2(0, 6), i))
		site_list.add_child(row)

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


## İğnelerin rengini, listeyi ve ilerlemeyi günceller.
func _refresh() -> void:
	var done := 0
	for i in _sites.size():
		var completed := GameState.is_site_completed(str(_sites[i]["id"]))
		var unlocked := _is_unlocked(i)
		if completed:
			done += 1
		var color := done_color if completed else (open_color if unlocked else locked_color)
		var pin := _pins3d[i]
		(pin["frame"] as Sprite3D).modulate = color
		(pin["photo"] as Sprite3D).modulate = Color(1, 1, 1) if unlocked else Color(0.4, 0.4, 0.4)
		(pin["badge"] as Label3D).text = "✓" if completed else ("" if unlocked else "?")
		if _npcs[i] != null:
			_npcs[i].visible = unlocked or completed
		var row: Button = site_list.get_child(i)
		var mark := "✓ " if completed else ("● " if unlocked else "(kilitli) ")
		row.text = "%s%d. %s" % [mark, i + 1, _sites[i]["ad"]]
	var intro_done := GameState.is_site_completed(_intro_id())
	progress_label.text = "Çözülen miras alanı: %d / %d" % [done, _sites.size()]
	if not intro_done:
		help_label.text = ContentDB.text("heritage_help_intro", {"giris": _entry["ad"], "rehber": _guide_name})
	elif _sites.is_empty():
		help_label.text = ContentDB.text("heritage_empty", {"ulke": ContentDB.country_name(GameState.country_id)})
	elif done == _sites.size():
		help_label.text = ContentDB.text("heritage_all_done", {"ulke": ContentDB.country_name(GameState.country_id)})
	else:
		help_label.text = ContentDB.text("heritage_help")


# --- Diyaloglar -------------------------------------------------------------

func _talk_to(i: int) -> void:
	if _busy or i == -2:
		return
	if i == -1:
		await _talk_guide()
	elif _is_unlocked(i):
		await _talk_site(i)
	else:
		_busy = true
		await Hud.alert("%s şimdilik kilitli.\nÖnce %s" % [_short(_sites[i]), _unlock_hint(i)], "Bu durak kilitli", "kilit")
		_busy = false


## Girişte rehber: karşılama ve ülke soruları.
func _talk_guide() -> void:
	_busy = true
	_update_hint()
	var country := ContentDB.country_name(GameState.country_id)
	var vehicle := ContentDB.get_vehicle(str(GameState.transport.get("vehicle_id", "")))
	var traveler := str(GameState.player.get("name", ""))
	if traveler == "":
		traveler = "gezgin"
	if GameState.is_site_completed(_intro_id()):
		await _say({}, "Yine merhaba, %s! Haritadaki fotoğraflı iğnelere yürü; açık olan alanlarda seni bekliyorum." % traveler)
		_end_dialogue()
		return
	await _say({}, "Merhaba %s! %s ülkesine hoş geldin. Ben %s, bu yolculukta sana rehberlik edeceğim." % [traveler, country, _guide_name])
	var arrived := "%s ile geldin. Şu an buradasın: %s." % [vehicle.get("name", "Yolculuk"), _entry["ad"]]
	if _entry["yedek"]:
		arrived += " " + _entry_fallback_text()
	await _say({}, arrived)
	var questions := ContentDB.country_quiz(GameState.country_id)
	var passed := true
	if not questions.is_empty():
		var asker := ContentDB.person_for_country(GameState.country_id)
		if asker.is_empty():
			await _say({}, "Miras alanlarını gezmeden önce bakalım %s hakkında neler biliyorsun." % country)
		else:
			await _say({}, "Miras alanlarını gezmeden önce seni biriyle tanıştırayım: %s." % asker["ad"])
			if str(asker.get("tanitim", "")) != "":
				await _say(asker, str(asker["tanitim"]))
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
			await _say({}, "Harika! İlk miras alanımız %s. Haritadaki sarı çerçeveli fotoğrafa doğru yürü; orada buluşalım." % _short(_sites[0]))
	else:
		await _say({}, "Bu ülkeyi biraz daha tanıman gerek. Hazır olunca yanıma gel, soruları yeniden soracağım.")
	_end_dialogue()


func _entry_fallback_text() -> String:
	var wanted: String = ContentDB.ENTRY_TYPES.get(str(_entry["istenen"]), "")
	match str(_entry["tur"]):
		"liman":
			return "Bu ülkeye karayolu ya da demiryoluyla %s yok; son bölümü feribotla geçtin." % ("sınır kapısı" if wanted == "sınır kapısı" else "bağlantı")
		"":
			return "Bu ülke için giriş yeri henüz yazılmadı (data/giris_noktalari.csv); seni şehir merkezinden başlatıyorum."
	return "Bu ülkede %s olmadığı için giriş yerin: %s." % [wanted, ContentDB.ENTRY_TYPES.get(str(_entry["tur"]), "")]


## Miras alanında: rehber kişiyi tanıtır; kişi (yoksa rehber) alanı anlatır ve soruları sorar.
func _talk_site(i: int) -> void:
	_busy = true
	_update_hint()
	var site := _sites[i]
	var id := str(site["id"])
	var who: Dictionary = _people[i]
	GameState.mark_site_visited(id)
	_show_photo(site)
	var name := _short(site)
	var done := GameState.is_site_completed(id)
	if done:
		await _say({}, "Yeniden buradayız: %s!" % name)
	elif who.is_empty():
		await _say({}, "İşte %s! Fotoğrafa iyi bak." % name)
	else:
		await _say({}, "İşte %s! Fotoğrafa iyi bak. Burada seni biri bekliyor: %s." % [name, who["ad"]])
		if str(who.get("tanitim", "")) != "":
			await _say(who, str(who["tanitim"]))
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
		_complete(i, 0)
		_end_dialogue()
		return
	await _say(who, "Şimdi dedektiflik zamanı! Anlattıklarımı dinledin mi, bakalım.")
	var correct := await _ask_questions(questions, who)
	var passed := float(correct) / questions.size() >= float(ContentDB.heritage_rule("pass_ratio"))
	if passed:
		await _say(who, "%d sorudan %d tanesini bildin. %s çözüldü!" % [questions.size(), correct, name])
		if not done:
			await _reward(correct, who)
			_complete(i, correct)
			if i < _sites.size() - 1:
				await _say({}, "Sıradaki durağımız: %s. Haritada kilidi açıldı, oraya yürü!" % _short(_sites[i + 1]))
			else:
				await _say({}, ContentDB.text("heritage_all_done", {"ulke": ContentDB.country_name(GameState.country_id)}))
	else:
		await _say(who, "%d sorudan %d tanesini bildin. %s" % [questions.size(), correct, ContentDB.text("heritage_retry")])
	_end_dialogue()


## Konuşan: boş sözlük = rehber; değilse data/kisiler.csv'deki kişi.
func _say(who: Dictionary, text: String) -> void:
	_set_speaker(who)
	await dialogue.say(_speaker_name(who), text)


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


## Soruları diyalogla sorar; doğru sayısını döndürür.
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


func _complete(i: int, _correct: int) -> void:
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
	_displayed_site = site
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


func _end_dialogue() -> void:
	dialogue.close()
	photo_card.hide()
	_busy = false
	_update_hint()


func _on_room_pressed() -> void:
	# Odaya dönünce gezi biter ve yeni yolculuk planlanır (home.gd bunu yapar).
	SaveManager.save_game()
	_go_to(room_scene)


func _on_credits_pressed() -> void:
	SaveManager.save_game()
	get_tree().set_meta("credits_return", scene_file_path)
	_go_to(credits_scene)


func _go_to(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)


func _open_gallery(site: Dictionary) -> void:
	dialogue.set_process_unhandled_input(false)
	_exhibit.show_gallery(site)


func _close_exhibit() -> void:
	dialogue.set_process_unhandled_input(true)
	_update_hint()
