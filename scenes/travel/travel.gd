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

@onready var map: WorldMap = $Map
@onready var status_label: Label = $StatusPanel/StatusLabel
@onready var arrival_panel: PanelContainer = $ArrivalPanel
@onready var arrival_title: Label = $ArrivalPanel/Margin/Box/ArrivalTitle
@onready var arrival_text: Label = $ArrivalPanel/Margin/Box/ArrivalText
@onready var info_label: Label = $ArrivalPanel/Margin/Box/InfoLabel


func _ready() -> void:
	Hud.show_bar(true)
	arrival_panel.hide()
	$ArrivalPanel/Margin/Box/Buttons/RoomButton.pressed.connect(_go_to.bind(room_scene))
	$ArrivalPanel/Margin/Box/Buttons/NextButton.pressed.connect(_on_next_pressed)
	$SkipButton.pressed.connect(_finish)

	_vehicle = ContentDB.get_vehicle(str(GameState.transport.get("vehicle_id", "")))
	if _vehicle.is_empty() or GameState.country_id == "":
		status_label.text = "Yolculuk bilgisi eksik. Odaya dönüp planını tamamla."
		_show_arrival()
		return

	var start_id := str(ContentDB.setting("start_country"))
	_from = ContentDB.get_country(start_id).get("label", Vector2(32.8, 39.9))
	_to = ContentDB.get_country(GameState.country_id)["label"]
	map.selected_id = GameState.country_id
	map.markers = [{"lonlat": _from, "color": Color(0.2, 0.45, 0.8), "text": ContentDB.country_name(start_id)}]
	map.route = PackedVector2Array([_from, _to])
	map.traveler_text = str(_vehicle["name"])
	status_label.text = "%s ile %s yolundasın..." % [_vehicle["name"], ContentDB.country_name(GameState.country_id)]

	if GameState.trip_state == "arrived":
		_progress = 1.0
		$SkipButton.hide()
		_show_arrival()
		return
	var tween := create_tween()
	tween.tween_property(self, "_progress", 1.0, maxf(0.5, float(_vehicle["days"]) * seconds_per_day)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(_finish)


func _update_traveler() -> void:
	if map:
		map.traveler_lonlat = _from.lerp(_to, _progress)
		map.queue_redraw()


func _finish() -> void:
	if arrival_panel.visible:
		return
	_progress = 1.0
	GameState.trip_state = "arrived"
	status_label.text = ContentDB.text("travel_arrived", {"ulke": ContentDB.country_name(GameState.country_id)})
	$SkipButton.hide()
	SaveManager.save_game()
	_show_arrival()


func _show_arrival() -> void:
	var country := ContentDB.country_name(GameState.country_id)
	arrival_title.text = ContentDB.text("travel_arrived", {"ulke": country})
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
	lines.append("")
	for key in GameState.SCORE_NAMES:
		lines.append("%s puanı: %d" % [GameState.SCORE_NAMES[key], int(GameState.scores.get(key, 0))])
	lines.append("Toplam puan: %d   •   Kalan para: %d" % [GameState.total_score(), GameState.money])
	arrival_text.text = "\n".join(lines)
	arrival_panel.show()


func _on_next_pressed() -> void:
	if str(ContentDB.heritage_rule("view")) == "harita" and ResourceLoader.exists(map_scene):
		get_tree().change_scene_to_file(map_scene)
		return
	if next_scene == "" or not ResourceLoader.exists(next_scene):
		info_label.text = ContentDB.text("next_scene_missing")
		return
	get_tree().change_scene_to_file(next_scene)


func _go_to(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		info_label.text = "Bu sahne henüz hazır değil: %s" % scene_path.get_file()
		return
	get_tree().change_scene_to_file(scene_path)
