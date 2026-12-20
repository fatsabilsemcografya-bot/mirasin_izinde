# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Yolculuk: seçilen araç haritada başlangıç ülkesinden (data/settings.json → start_country)
# gidilen ülkeye ilerler. Hızlı araç kısa sürer. Varınca özet ve puanlar görünür.
# Varınca birinci şahıs keşif sahnesi açılır (settings.json → heritage_rules.view = "harita" ise üstten bakışlı harita).
extends Control

@export_file("*.tscn") var room_scene: String = "res://scenes/home/home.tscn"
## Varıştan sonra açılacak sahne (miras alanı). Boşsa "henüz hazır değil" yazar.
@export_file("*.tscn") var next_scene: String = "res://scenes/explore/explore.tscn"
## settings.json → heritage_rules.view "harita" ise bu sahne (üstten bakışlı keşif haritası) açılır.
@export_file("*.tscn") var map_scene: String = "res://scenes/heritage/heritage.tscn"
## Bir yolculuk gününün ekranda kaç saniye süreceği.
@export var seconds_per_day: float = 0.9

var _progress: float = 0.0:
	set(value):
		_progress = value
		_update_traveler()
var _from: Vector2
var _to: Vector2
var _vehicle: Dictionary = {}
var _route_tween: Tween

@onready var map: WorldMap = $Map
@onready var vehicle_model: PropStage = $Map/VehicleModel
@onready var status_label: Label = $StatusPanel/StatusLabel
@onready var arrival_panel: PanelContainer = $ArrivalPanel
@onready var arrival_title: Label = $ArrivalPanel/Margin/Box/ArrivalTitle
@onready var arrival_text: Label = $ArrivalPanel/Margin/Box/ArrivalText
@onready var info_label: Label = $ArrivalPanel/Margin/Box/InfoLabel


func _ready() -> void:
	JournalTheme.apply_tables(self)
	Hud.show_bar(true, true)
	arrival_panel.hide()
	$ArrivalPanel/Margin/Box/Buttons/RoomButton.pressed.connect(_go_to.bind(room_scene))
	$ArrivalPanel/Margin/Box/Buttons/NextButton.pressed.connect(_on_next_pressed)
	$SkipButton.pressed.connect(_finish)

	_vehicle = ContentDB.get_vehicle(str(GameState.transport.get("vehicle_id", "")))
	if _vehicle.is_empty() or GameState.country_id == "":
		vehicle_model.hide()
		status_label.text = "Yolculuk bilgisi eksik. Odaya dönüp planını tamamla."
		Hud.alert("Ülke, tarih, bavul ya da seyahat aracı seçilmemiş. Odaya dönüp planını tamamla.", "Yolculuk bilgisi eksik")
		_show_arrival()
		return

	var start_id := str(ContentDB.setting("start_country"))
	var vehicle_id := str(_vehicle["id"])
	_from = ContentDB.entry_point(start_id, vehicle_id)["lonlat"]
	_to = ContentDB.entry_point(GameState.country_id, vehicle_id)["lonlat"]
	vehicle_model.set_vehicle(vehicle_id)
	map.resized.connect(_position_vehicle)
	_frame_route()
	_progress = 0.0
	map.selected_id = GameState.country_id
	map.markers = [
		{"lonlat": _from, "color": Color("#71cfdd"), "text": ContentDB.country_name(start_id)},
		{"lonlat": _to, "color": Color("#efbe67"), "text": ContentDB.country_name(GameState.country_id)},
	]
	map.route = PackedVector2Array([_from, _to])
	status_label.text = "%s  ›  %s   ·   %s" % [
		ContentDB.country_name(start_id), ContentDB.country_name(GameState.country_id), _vehicle["name"],
	]

	if GameState.trip_state == "arrived":
		_progress = 1.0
		$SkipButton.hide()
		_show_arrival()
		return
	_route_tween = create_tween()
	_route_tween.tween_property(self, "_progress", 1.0, maxf(3.4, float(_vehicle["days"]) * seconds_per_day)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_route_tween.finished.connect(_finish)


func _frame_route() -> void:
	map.focus_rect(Rect2(_from, Vector2.ZERO).expand(_to).grow(14.0), 0.76)


func _update_traveler() -> void:
	if map:
		map.traveler_lonlat = _to if _progress >= 1.0 else _from.lerp(_to, _progress)
		_position_vehicle()


func _position_vehicle() -> void:
	if map.traveler_lonlat == Vector2.INF or _vehicle.is_empty():
		return
	var point := map.lonlat_to_local(map.traveler_lonlat)
	vehicle_model.position = point - Vector2(vehicle_model.size.x * 0.5, vehicle_model.size.y * 0.87)


func _finish() -> void:
	if arrival_panel.visible:
		return
	if _route_tween and _route_tween.is_running():
		_route_tween.kill()
	_progress = 1.0
	GameState.trip_state = "arrived"
	GameState.arrive_in(GameState.country_id)
	status_label.text = ContentDB.text("travel_arrived", {"ulke": ContentDB.country_name(GameState.country_id)})
	$SkipButton.hide()
	SaveManager.save_game()
	_show_arrival()


func _show_arrival() -> void:
	var country := ContentDB.country_name(GameState.country_id)
	arrival_title.text = "İtalya’ya vardın!" if GameState.country_id == "ITA" else ContentDB.text("travel_arrived", {"ulke": country})
	var lines: PackedStringArray = []
	if not _vehicle.is_empty():
		var days := int(_vehicle["days"])
		var trip := GameState.duration_days
		lines.append("%s ile yolculuk %d gün sürdü." % [_vehicle["name"], days])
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
