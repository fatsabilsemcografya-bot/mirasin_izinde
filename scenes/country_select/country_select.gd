# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Ülke seçimi: odadaki Dünya Haritası'na tıklayınca açılır.
# Ülkeler data/world_countries.geojson dosyasından çizilir. Hangi ülkelerin seçilebileceği
# data/settings.json → enabled_countries listesindedir (boş liste = bütün ülkeler).
extends Control

@export_file("*.tscn") var back_scene: String = "res://scenes/home/home.tscn"

var _selected_id: String = ""

@onready var map: WorldMap = $MapFrame/Map
@onready var title_label: Label = $Title
@onready var help_label: Label = $Help
@onready var info_label: Label = $BottomBar/InfoLabel
@onready var confirm_button: Button = $BottomBar/ConfirmButton
@onready var search_edit: LineEdit = $BottomBar/SearchEdit


func _ready() -> void:
	Hud.show_bar(true)
	title_label.text = ContentDB.text("map_title")
	help_label.text = ContentDB.text("map_help")
	$BottomBar/BackButton.pressed.connect(_go_to.bind(back_scene))
	$BottomBar/SearchButton.pressed.connect(_on_search)
	$ZoomBox/ZoomIn.pressed.connect(func(): map.zoom_by(1.5))
	$ZoomBox/ZoomOut.pressed.connect(func(): map.zoom_by(1.0 / 1.5))
	$ZoomBox/ZoomReset.pressed.connect(map.reset_view)
	search_edit.text_submitted.connect(func(_t): _on_search())
	confirm_button.pressed.connect(_on_confirm_pressed)
	map.country_clicked.connect(_select)
	map.country_hovered.connect(_on_hover)
	confirm_button.disabled = true

	if ContentDB.countries.is_empty():
		info_label.text = "data/world_countries.geojson okunamadı."
		return
	# Miras listesinde (data/miras_alanlari.csv) alanı olan ülkelere altın renkli iğne konur.
	var pins := []
	for id in ContentDB.countries_with_sites():
		if ContentDB.has_country(id):
			pins.append({"lonlat": ContentDB.get_country(id)["label"], "color": Color(0.95, 0.75, 0.2), "text": ""})
	map.markers = pins
	# Daha önce seçilen ülke varsa seçili gelsin.
	if ContentDB.has_country(GameState.country_id):
		_select(GameState.country_id)
	else:
		info_label.text = "Henüz ülke seçmedin."


func _select(id: String) -> void:
	_selected_id = id
	map.selected_id = id
	var c := ContentDB.get_country(id)
	info_label.text = "Seçilen: %s (%s)" % [c["name"], ContentDB.continent_name(c["continent"])]
	var site_count := ContentDB.sites_for_country(id).size()
	if site_count > 0:
		info_label.text += " • %d miras alanı" % site_count
	confirm_button.disabled = false


func _on_hover(id: String) -> void:
	if id == "" and _selected_id == "":
		info_label.text = "Henüz ülke seçmedin."


func _on_search() -> void:
	var id := ContentDB.find_country(search_edit.text)
	if id == "":
		info_label.text = "\"%s\" bulunamadı." % search_edit.text
		return
	if not ContentDB.is_country_enabled(id):
		info_label.text = "%s şimdilik seçilemiyor." % ContentDB.country_name(id)
		return
	_select(id)
	map.focus_country(id)


func _on_confirm_pressed() -> void:
	GameState.set_country(_selected_id)
	SaveManager.save_game()
	_go_to(back_scene)


func _go_to(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		info_label.text = "Bu sahne henüz hazır değil: %s" % scene_path.get_file()
		return
	get_tree().change_scene_to_file(scene_path)
