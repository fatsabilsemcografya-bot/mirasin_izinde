# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Oda sahnesi: oyunun başladığı ve yolculuğa hazırlanılan oda. Odadaki her eşya bir adıma götürür:
#   Duvardaki Dünya Haritası → ülke seçimi, Duvar Takvimi → tarih ve gezi süresi,
#   Dolap ve Bavul → bavul hazırlama (ızgara envanter), Kapı → ulaşım aracı seçimi ve yola çıkış.
# Hangi eşyanın hangi sahneyi açacağını Inspector'dan (Home öğesine tıklayarak) değiştirebilirsiniz.
extends Control

@export_file("*.tscn") var map_scene: String = "res://scenes/continent_select/continent_select.tscn"
@export_file("*.tscn") var calendar_scene: String = "res://scenes/calendar/calendar.tscn"
@export_file("*.tscn") var wardrobe_scene: String = "res://scenes/wardrobe/wardrobe.tscn"
## Kapıdan çıkınca açılacak sahne (ulaşım aracı seçimi).
@export_file("*.tscn") var door_scene: String = "res://scenes/transport/transport.tscn"

## Fare bir eşyanın üstüne gelince ne kadar parlasın (1 = hiç).
@export var hover_brightness: float = 1.15

@onready var hotspots: Control = $Hotspots
@onready var wall_map: WorldMap = $Hotspots/WallMap/Map
@onready var welcome_label: Label = $PlanPanel/Margin/Box/Welcome
@onready var country_label: Label = $PlanPanel/Margin/Box/CountryLabel
@onready var date_label: Label = $PlanPanel/Margin/Box/DateLabel
@onready var suitcase_label: Label = $PlanPanel/Margin/Box/SuitcaseLabel
@onready var hint_label: Label = $HintLabel


func _ready() -> void:
	JournalTheme.apply_tables(self)
	Hud.show_bar(true, true)
	hint_label.add_theme_stylebox_override("normal", JournalTheme.leather(16, 6))
	# Bir yolculuk bittiyse odaya dönünce yeni yolculuk planlanır (para, puan ve bavul kalır).
	if GameState.trip_state == "arrived":
		GameState.reset_trip()

	$Hotspots/WallMap.pressed.connect(_open_atlas)
	$Hotspots/Calendar.pressed.connect(_go_to.bind(calendar_scene))
	$Hotspots/Wardrobe.pressed.connect(_go_to.bind(wardrobe_scene))
	$Hotspots/Suitcase.pressed.connect(_go_to.bind(wardrobe_scene))
	$Hotspots/Door.pressed.connect(_on_door_pressed)

	for spot in hotspots.get_children():
		if spot is BaseButton:
			spot.mouse_entered.connect(_on_spot_hover.bind(spot, true))
			spot.mouse_exited.connect(_on_spot_hover.bind(spot, false))

	# "Devam Et" denince oyun bu odadan açılsın.
	GameState.current_scene = scene_file_path
	SaveManager.save_game()

	wall_map.selected_id = GameState.country_id
	_update_plan()
	hint_label.text = ContentDB.text("room_hint")


func _open_atlas() -> void:
	GameState.atlas_continent_id = GameState.continent_id
	_go_to(map_scene)


func _update_plan() -> void:
	var traveler := str(GameState.player.get("name", ""))
	welcome_label.text = "Hoş geldin, %s!" % (traveler if traveler != "" else "gezgin")

	var country := GameState.country_id
	country_label.text = "Ülke: %s" % (ContentDB.country_name(country) if country != "" else "seçilmedi")

	if GameState.has_date():
		date_label.text = "Gidiş: %s (%d gün)" % [GameState.date_text(), GameState.duration_days]
	else:
		date_label.text = "Tarih: seçilmedi"

	var count := GameState.suitcase.size()
	if count == 0:
		suitcase_label.text = "Bavul: boş"
	else:
		var weight := ContentDB.total_weight(GameState.suitcase)
		suitcase_label.text = "Bavul: %d eşya, %s kg" % [count, ContentDB.format_kg(weight)]


func _on_spot_hover(spot: BaseButton, entered: bool) -> void:
	var b := hover_brightness if entered else 1.0
	spot.modulate = Color(b, b, b)
	hint_label.text = spot.tooltip_text if entered else ContentDB.text("room_hint")


## Kapı sadece ülke, tarih ve bavul hazırsa açılır; eksikleri oyuncuya söyler.
func _on_door_pressed() -> void:
	var missing: PackedStringArray = []
	if GameState.country_id == "":
		missing.append("haritadan ülke seç")
	if not GameState.has_date():
		missing.append("takvimden tarih ve gezi süresi seç")
	if GameState.suitcase.is_empty():
		missing.append("dolaptan bavulunu hazırla")
	if not missing.is_empty():
		Hud.alert("Yola çıkmadan önce şunları tamamla:\n•  " + "\n•  ".join(missing), "Yolculuğa henüz hazır değilsin")
		return
	if GameState.packing.is_empty():
		# Bavul hazır ama kontrol edilmedi: bavul ekranında "Seyahat Aracı Seç"e basılmalı.
		_go_to(wardrobe_scene)
		return
	_go_to(door_scene)


func _go_to(scene_path: String) -> void:
	# Sahne henüz yapılmadıysa oyun çökmesin, ekranda uyarı görünsün.
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)
