# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Yolculuk: seçilen rota (scripts/rota.gd) haritada gerçek yolu boyunca canlandırılır.
# Uçak büyük daire yayıyla uçar (gölgesi yerde kalır, arkasında iz bırakır), gemi boğaz ve kanallardan
# geçer (dümen suyu), tren ve otobüs kara yollarını izler. İki araçlı rotalarda aktarma yerinde araç değişir.
# Adı olan yerlerden (Süveyş Kanalı, Cebelitarık Boğazı...) geçerken kısa bilgi kartı çıkar.
# Varınca birinci şahıs keşif sahnesi açılır (settings.json → heritage_rules.view = "harita" ise üstten bakışlı harita).
extends Control

@export_file("*.tscn") var room_scene: String = "res://scenes/home/home.tscn"
## Varıştan sonra açılacak sahne (miras alanı). Boşsa "henüz hazır değil" yazar.
@export_file("*.tscn") var next_scene: String = "res://scenes/explore/explore.tscn"
## settings.json → heritage_rules.view "harita" ise bu sahne (üstten bakışlı keşif haritası) açılır.
@export_file("*.tscn") var map_scene: String = "res://scenes/heritage/heritage.tscn"
## Bir yolculuk gününün ekranda kaç saniye süreceği.
@export var seconds_per_day: float = 1.1
## Bir etabın en kısa ve bütün yolculuğun en uzun ekran süresi (saniye).
@export var min_leg_seconds: float = 3.2
@export var max_total_seconds: float = 18.0
## Aktarmada beklenen süre (saniye).
@export var transfer_seconds: float = 1.6

const LEG_COLORS := {"gemi": Color("#2f7f9c"), "otobus": Color("#b0703c"), "tren": Color("#3c7a55"),
	"hizli_tren": Color("#a8473a"), "ucak": Color("#4a5a86")}

var _option: Dictionary = {}
var _legs: Array = []            # [{vehicle, points, cum (km), km, secs, stops}]
var _leg_index: int = 0
var _leg_t: float = 0.0          # 0..1 etap içinde
var _elapsed: float = 0.0
var _pause: float = 0.0
var _running: bool = false
var _shown_stops: Dictionary = {}
var _trail: Array = []           # son konumlar (boylam/enlem)
var _pos: Vector2 = Vector2.INF
var _heading: float = 0.0
var _time: float = 0.0

@onready var map: WorldMap = $Map
@onready var status_label: Label = $StatusPanel/StatusLabel
@onready var arrival_panel: PanelContainer = $ArrivalPanel
@onready var arrival_title: Label = $ArrivalPanel/Margin/Box/ArrivalTitle
@onready var arrival_text: Label = $ArrivalPanel/Margin/Box/ArrivalText
@onready var info_label: Label = $ArrivalPanel/Margin/Box/InfoLabel

var _route_layer: Control
var _vehicle: PropStage
var _leg_panel: PanelContainer
var _leg_label: Label
var _day_label: Label
var _bar: ProgressBar
var _toast: PanelContainer
var _toast_title: Label
var _toast_text: Label
var _toast_tween: Tween


func _ready() -> void:
	JournalTheme.apply_tables(self)
	Hud.show_bar(true, true)
	arrival_panel.hide()
	$Map/VehicleModel.hide()
	$ArrivalPanel/Margin/Box/Buttons/RoomButton.pressed.connect(_go_to.bind(room_scene))
	$ArrivalPanel/Margin/Box/Buttons/NextButton.pressed.connect(_on_next_pressed)
	$SkipButton.pressed.connect(_finish)

	var vehicle_id := str(GameState.transport.get("vehicle_id", ""))
	if vehicle_id == "" or GameState.country_id == "":
		status_label.text = "Yolculuk bilgisi eksik. Odaya dönüp planını tamamla."
		Hud.alert("Ülke, tarih, bavul ya da seyahat aracı seçilmemiş. Odaya dönüp planını tamamla.", "Yolculuk bilgisi eksik")
		_show_arrival()
		return

	var route_id := str(GameState.transport.get("route_id", vehicle_id))
	_option = Rota.find_option(GameState.country_id, route_id)
	if _option.is_empty() or not _option["ok"]:
		_option = Rota.find_option(GameState.country_id, "ucak")
	_build_legs()
	_build_overlay()
	_frame_route()

	var start_id := str(ContentDB.setting("start_country"))
	var markers: Array = []
	for i in _legs.size():
		var l: Dictionary = _legs[i]
		var color := Color("#71cfdd") if i == 0 else Color("#f3a65a")
		markers.append({"lonlat": l["points"][0], "color": color, "text": str(l["from_name"])})
	if not _legs.is_empty():
		var last: Dictionary = _legs[-1]
		markers.append({"lonlat": last["points"][-1], "color": Color("#efbe67"), "text": str(last["to_name"])})
	map.markers = markers
	map.selected_id = GameState.country_id
	map.route = PackedVector2Array()
	status_label.text = "%s  ›  %s   ·   %s" % [ContentDB.country_name(start_id),
		ContentDB.country_name(GameState.country_id), Rota.vehicles_label(_option)]
	map.resized.connect(_layout)

	if GameState.trip_state == "arrived" or _legs.is_empty():
		_leg_index = maxi(_legs.size() - 1, 0)
		_leg_t = 1.0
		$SkipButton.hide()
		_show_arrival()
		return
	_set_vehicle(0)
	_update_position()
	_running = true
	_show_leg_text()


func _build_legs() -> void:
	_legs.clear()
	if _option.is_empty():
		return
	var total_km := maxf(float(_option.get("km", 1.0)), 1.0)
	var total_secs := clampf(float(_option.get("days", 1)) * seconds_per_day, maxf(6.5, min_leg_seconds * _option["legs"].size()), max_total_seconds)
	for l in _option["legs"]:
		var points: PackedVector2Array = l["points"]
		var cum := PackedFloat32Array([0.0])
		for i in range(1, points.size()):
			cum.append(cum[i - 1] + Rota.km(points[i - 1], points[i]))
		var leg: Dictionary = l.duplicate()
		leg["cum"] = cum
		leg["secs"] = maxf(min_leg_seconds, total_secs * float(l["km"]) / total_km)
		_legs.append(leg)


func _frame_route() -> void:
	var rect := Rect2()
	var first := true
	for l in _legs:
		for p in l["points"]:
			if first:
				rect = Rect2(p, Vector2.ZERO)
				first = false
			else:
				rect = rect.expand(p)
	if first:
		return
	map.focus_rect(rect.grow(maxf(6.0, rect.size.length() * 0.08)), 0.74)


# --- Kaplama: rota çizgisi, araç, etap paneli, bilgi kartı --------------------

func _build_overlay() -> void:
	_route_layer = Control.new()
	_route_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_route_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_route_layer.draw.connect(_draw_route)
	map.add_child(_route_layer)

	_vehicle = PropStage.new()
	_vehicle.display = "vehicle"
	_vehicle.top_view = true
	_vehicle.size = Vector2(112, 112)
	_vehicle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(_vehicle)

	_leg_panel = PanelContainer.new()
	_leg_panel.add_theme_stylebox_override("panel", JournalTheme.table(18, 12))
	_leg_panel.position = Vector2(20, 0)
	_leg_panel.custom_minimum_size = Vector2(470, 0)
	add_child(_leg_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_leg_panel.add_child(box)
	_leg_label = _label(19, JournalTheme.EMPHASIS)
	_leg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_leg_label.custom_minimum_size = Vector2(434, 0)
	box.add_child(_leg_label)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 12)
	_bar.max_value = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#e3cfa4")
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = JournalTheme.INK_GREEN
	fill.set_corner_radius_all(6)
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_bar)
	_day_label = _label(17, JournalTheme.BODY)
	box.add_child(_day_label)

	_toast = PanelContainer.new()
	var ts := JournalTheme.table(20, 12)
	ts.border_color = Color("#8a5a2b")
	_toast.add_theme_stylebox_override("panel", ts)
	_toast.custom_minimum_size = Vector2(560, 0)
	_toast.modulate.a = 0.0
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)
	var tb := VBoxContainer.new()
	_toast.add_child(tb)
	_toast_title = _label(22, JournalTheme.TITLE)
	_toast_title.add_theme_color_override("font_color", JournalTheme.INK_RED)
	tb.add_child(_toast_title)
	_toast_text = _label(17, JournalTheme.BODY)
	_toast_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_text.custom_minimum_size = Vector2(520, 0)
	tb.add_child(_toast_text)
	_layout.call_deferred()


func _label(size_px: int, font: Font) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", JournalTheme.INK)
	return l


func _layout() -> void:
	if _leg_panel:
		_leg_panel.position = Vector2(20, size.y - _leg_panel.size.y - 20)
	if _toast:
		_toast.position = Vector2(510, size.y - _toast.size.y - 20)
	_update_position()


func _set_vehicle(index: int) -> void:
	_vehicle.set_vehicle(str(_legs[index]["vehicle"]))
	_trail.clear()


func _show_leg_text() -> void:
	if _legs.is_empty():
		return
	var l: Dictionary = _legs[_leg_index]
	var name := str(ContentDB.get_vehicle(l["vehicle"]).get("name", ""))
	var prefix := "%d. etap · " % (_leg_index + 1) if _legs.size() > 1 else ""
	_leg_label.text = "%s%s: %s  ›  %s" % [prefix, name, l["from_name"], l["to_name"]]
	_leg_panel.reset_size()
	_layout.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if not _running:
		if _vehicle and _vehicle.visible and _pos != Vector2.INF:
			_animate_idle()
		return
	if _pause > 0.0:
		_pause -= delta
		_animate_idle()
		if _pause <= 0.0 and _leg_t >= 1.0:
			_leg_index += 1
			_leg_t = 0.0
			_set_vehicle(_leg_index)
			_show_leg_text()
		return
	var l: Dictionary = _legs[_leg_index]
	_leg_t = minf(1.0, _leg_t + delta / float(l["secs"]))
	_elapsed += delta
	_update_position()
	_check_stops()
	if _leg_t >= 1.0:
		if _leg_index >= _legs.size() - 1:
			_running = false
			_finish()
		else:
			_pause = transfer_seconds
			var next: Dictionary = _legs[_leg_index + 1]
			_show_toast("Aktarma: %s" % l["to_name"], "%s yolculuğu bitti. Yola %s ile devam ediyorsun." % [
				ContentDB.get_vehicle(l["vehicle"]).get("name", ""),
				str(ContentDB.get_vehicle(next["vehicle"]).get("name", "")).to_lower()])


## Etap içindeki konum: yumuşak kalkış ve yavaş varış (sinüs), mesafeye göre.
func _eased(t: float) -> float:
	return 0.5 - 0.5 * cos(PI * t)


func _point_at(l: Dictionary, t: float) -> Array:
	var cum: PackedFloat32Array = l["cum"]
	var points: PackedVector2Array = l["points"]
	var target := _eased(t) * cum[cum.size() - 1]
	for i in range(1, cum.size()):
		if cum[i] >= target or i == cum.size() - 1:
			var seg := maxf(cum[i] - cum[i - 1], 0.0001)
			var f := clampf((target - cum[i - 1]) / seg, 0.0, 1.0)
			return [points[i - 1].lerp(points[i], f), i]
	return [points[points.size() - 1], points.size() - 1]


func _update_position() -> void:
	if _legs.is_empty() or _vehicle == null:
		return
	var l: Dictionary = _legs[_leg_index]
	var res := _point_at(l, _leg_t)
	var p: Vector2 = res[0]
	var screen := map.lonlat_to_local(p)
	if _pos != Vector2.INF:
		var prev := map.lonlat_to_local(_pos)
		var d := screen - prev
		if d.length() > 0.05:
			var target := atan2(d.x, d.y)
			_heading = lerp_angle(_heading, target, 0.25)
	elif l["points"].size() > 1:
		var d0 := map.lonlat_to_local(l["points"][1]) - screen
		_heading = atan2(d0.x, d0.y)
	_pos = p
	_trail.append(p)
	if _trail.size() > 46:
		_trail.pop_front()
	_animate_idle()
	# Gün ve kilometre sayacı
	var done_km := 0.0
	var done_days := 0.0
	for i in _leg_index:
		done_km += float(_legs[i]["km"])
		done_days += float(_legs[i]["days"])
	var cum: PackedFloat32Array = l["cum"]
	done_km += _eased(_leg_t) * cum[cum.size() - 1]
	done_days += _eased(_leg_t) * float(l["days"])
	var total_km := maxf(float(_option.get("km", 1.0)), 1.0)
	_bar.value = done_km / total_km
	_day_label.text = "Gün %d / %d   ·   %s / %s km" % [clampi(ceili(done_days), 1, int(_option["days"])), int(_option["days"]),
		_thousands(int(done_km)), _thousands(int(total_km))]
	_route_layer.queue_redraw()


func _animate_idle() -> void:
	if _pos == Vector2.INF:
		return
	var vid := str(_legs[_leg_index]["vehicle"]) if not _legs.is_empty() else ""
	var screen := map.lonlat_to_local(_pos)
	var lift := 0.0
	var roll := 0.0
	var pitch := 0.0
	match vid:
		"gemi":
			roll = sin(_time * 1.7) * 0.07
			pitch = sin(_time * 1.1) * 0.03
		"ucak":
			lift = sin(PI * clampf(_leg_t, 0.0, 1.0)) * 22.0
			roll = sin(_time * 0.8) * 0.06
		"otobus":
			lift = absf(sin(_time * 9.0)) * 0.8
		_:
			lift = 0.0
	_vehicle.set_pose(_heading, roll, pitch)
	_vehicle.position = screen - _vehicle.size * 0.5 - Vector2(0, lift)


func _check_stops() -> void:
	var l: Dictionary = _legs[_leg_index]
	var t := _eased(_leg_t)
	for s in l.get("stops", []):
		var key := "%d:%s" % [_leg_index, s["ad"]]
		if _shown_stops.has(key) or t < float(s["t"]) - 0.01:
			continue
		_shown_stops[key] = true
		_show_toast(str(s["ad"]), str(s["bilgi"]))


func _show_toast(title: String, text: String) -> void:
	_toast_title.text = title
	_toast_text.text = text
	_toast.reset_size()
	_layout()
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.25)
	_toast_tween.tween_interval(3.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


func _draw_route() -> void:
	for i in _legs.size():
		var l: Dictionary = _legs[i]
		var color: Color = LEG_COLORS.get(str(l["vehicle"]), Color("#30271d"))
		var line := PackedVector2Array()
		for p in l["points"]:
			line.append(map.lonlat_to_local(p))
		# Kalan yol kesikli, gidilen yol dolu çizilir.
		for k in line.size() - 1:
			_route_layer.draw_dashed_line(line[k], line[k + 1], Color(color, 0.85), 3.0, 9.0, true)
		var done := 1.0 if i < _leg_index else (_leg_t if i == _leg_index else 0.0)
		if done > 0.0:
			var res := _point_at(l, done)
			var solid := PackedVector2Array()
			for k in int(res[1]):
				solid.append(line[k])
			solid.append(map.lonlat_to_local(res[0]))
			if solid.size() >= 2:
				_route_layer.draw_polyline(solid, Color("#fff6e0"), 7.0, true)
				_route_layer.draw_polyline(solid, color, 4.0, true)
	_draw_effects()


func _draw_effects() -> void:
	if _pos == Vector2.INF or _legs.is_empty() or not _running and _leg_t < 1.0 and _trail.is_empty():
		return
	var vid := str(_legs[_leg_index]["vehicle"])
	var here := map.lonlat_to_local(_pos)
	var n := _trail.size()
	match vid:
		"gemi":
			# Dümen suyu: geride açılan köpüklü V izi.
			for k in range(0, n - 1, 2):
				var a := float(k) / maxf(n, 1)
				var p := map.lonlat_to_local(_trail[k])
				var back := (here - p)
				var side := back.orthogonal().normalized() * minf(here.distance_to(p) * 0.3, 12.0)
				_route_layer.draw_circle(p + side, 1.6, Color(1, 1, 1, a * 0.55), true, -1.0, true)
				_route_layer.draw_circle(p - side, 1.6, Color(1, 1, 1, a * 0.55), true, -1.0, true)
		"ucak":
			# Yerdeki gölge ve arkada kalan beyaz yoğuşma izi.
			_route_layer.draw_set_transform(here + Vector2(6, 4), 0.0, Vector2(1.0, 0.45))
			_route_layer.draw_circle(Vector2.ZERO, 16.0, Color(0, 0, 0, 0.22), true, -1.0, true)
			_route_layer.draw_set_transform(Vector2.ZERO)
			var lift := sin(PI * clampf(_leg_t, 0.0, 1.0)) * 22.0
			var pts := PackedVector2Array()
			var cols := PackedColorArray()
			for k in n:
				pts.append(map.lonlat_to_local(_trail[k]) - Vector2(0, lift))
				cols.append(Color(1, 1, 1, float(k) / maxf(n, 1) * 0.8))
			if pts.size() >= 2:
				_route_layer.draw_polyline_colors(pts, cols, 3.0, true)
		"tren", "hizli_tren", "otobus":
			# Hız çizgileri / egzoz bulutçukları.
			for k in range(0, n - 1, 5):
				var a := float(k) / maxf(n, 1)
				var p := map.lonlat_to_local(_trail[k])
				var r := 2.0 + (1.0 - a) * 3.0
				var c := Color(0.95, 0.92, 0.85, a * 0.5) if vid != "otobus" else Color(0.6, 0.5, 0.4, a * 0.45)
				_route_layer.draw_circle(p, r, c, true, -1.0, true)


func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _finish() -> void:
	if arrival_panel.visible:
		return
	_running = false
	if not _legs.is_empty():
		_leg_index = _legs.size() - 1
		_leg_t = 1.0
		_update_position()
	GameState.trip_state = "arrived"
	GameState.arrive_in(GameState.country_id)
	status_label.text = ContentDB.text("travel_arrived", {"ulke": ContentDB.country_name(GameState.country_id)})
	$SkipButton.hide()
	SaveManager.save_game()
	_show_arrival()


func _show_arrival() -> void:
	var country := ContentDB.country_name(GameState.country_id)
	arrival_title.text = ContentDB.text("travel_arrived", {"ulke": country})
	var lines: PackedStringArray = []
	if not _option.is_empty():
		var days := int(_option.get("days", 1))
		var trip := GameState.duration_days
		lines.append("%s ile %s km yol, %d gün sürdü." % [Rota.vehicles_label(_option), _thousands(int(_option.get("km", 0))), days])
		if _option["legs"].size() > 1:
			lines.append("Aktarma: %s." % str(_option.get("aktarma", _option["legs"][0]["to_name"])))
		lines.append("Varış: %s." % str(_option["arrival"].get("ad", "")))
		if trip > 0:
			lines.append("Gezinin %d gününden geriye %d gün kaldı." % [trip, maxi(trip - days, 0)])
	var packing := GameState.packing
	if not packing.is_empty():
		lines.append("Bavul: %d uygun, %d uygun olmayan eşya (%s)." % [
			packing["correct"].size(), packing["wrong"].size(), Season.season_name(packing["season"])])
	arrival_text.text = "\n".join(lines)
	var scores := $ArrivalPanel/Margin/Box/Scores as GridContainer
	for child in scores.get_children():
		scores.remove_child(child)
		child.queue_free()
	for key in GameState.SCORE_NAMES:
		_add_score_cell(scores, GameState.SCORE_NAMES[key], int(GameState.scores.get(key, 0)))
	_add_score_cell(scores, "Toplam puan", GameState.total_score())
	_add_score_cell(scores, "Kalan gezi parası", GameState.money)
	$ArrivalBackdrop.show()
	map.hide()
	$StatusPanel.hide()
	if _leg_panel:
		_leg_panel.hide()
	if _toast:
		_toast.hide()
	arrival_panel.show()
	$ArrivalPanel/Margin/Box/Buttons/NextButton.grab_focus()


func _add_score_cell(grid: GridContainer, title: String, value: int) -> void:
	var row := Label.new()
	row.text = "%s  ·  %d" % [title, value]
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_font_override("font", JournalTheme.EMPHASIS)
	row.add_theme_font_size_override("font_size", 25)
	row.add_theme_color_override("font_color", JournalTheme.INK)
	var chip := JournalTheme.table(16, 8)
	chip.bg_color = Color("#f3e3bd")
	chip.set_border_width_all(2)
	chip.shadow_size = 0
	row.add_theme_stylebox_override("normal", chip)
	grid.add_child(row)


func _on_next_pressed() -> void:
	if str(ContentDB.heritage_rule("view")) == "harita" and ResourceLoader.exists(map_scene):
		Gecis.git(map_scene)
		return
	if next_scene == "" or not ResourceLoader.exists(next_scene):
		info_label.text = ContentDB.text("next_scene_missing")
		return
	Gecis.git(next_scene)


func _go_to(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)
