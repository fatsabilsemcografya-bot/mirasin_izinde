# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Ülke seçimi: odadaki Dünya Haritası'na tıklayınca açılır.
# Ülkeler data/world_countries.geojson dosyasından çizilir. Hangi ülkelerin seçilebileceği
# data/settings.json → enabled_countries listesindedir (boş liste = bütün ülkeler).
extends Control

@export_file("*.tscn") var back_scene: String = "res://scenes/home/home.tscn"

var _selected_id: String = ""
var _continent_id: String = ""

@onready var map: WorldMap = $MapFrame/Map
@onready var title_label: Label = $Title
@onready var help_label: Label = $Help
@onready var info_label: Label = $BottomBar/InfoLabel
@onready var confirm_button: Button = $BottomBar/ConfirmButton
@onready var search_edit: LineEdit = $BottomBar/SearchEdit


func _ready() -> void:
	JournalTheme.apply_tables(self)
	Hud.show_bar(true)
	_continent_id = GameState.atlas_continent_id
	if _continent_id == "":
		_continent_id = GameState.continent_id
	if _continent_id == "":
		Gecis.git.call_deferred("res://scenes/continent_select/continent_select.tscn")
		return
	map.continent_scope = _continent_id
	title_label.text = ContentDB.continent_name(_continent_id) + " atlası"
	help_label.text = "Altın noktalar miras alanlarını, açık sarı etiketler miras ülkelerini gösterir"
	$BottomBar/BackButton.pressed.connect(_go_to.bind("res://scenes/continent_select/continent_select.tscn"))
	$BottomBar/SearchButton.pressed.connect(_on_search)
	$ZoomBox/ZoomIn.pressed.connect(func(): map.zoom_by(1.5))
	$ZoomBox/ZoomOut.pressed.connect(func(): map.zoom_by(1.0 / 1.5))
	$ZoomBox/ZoomReset.pressed.connect(_focus_region)
	_focus_region.call_deferred()
	search_edit.text_submitted.connect(func(_t): _on_search())
	confirm_button.pressed.connect(_on_confirm_pressed)
	map.country_clicked.connect(_on_pick_country)
	map.country_hovered.connect(_on_hover)
	confirm_button.disabled = true

	if ContentDB.countries.is_empty():
		info_label.text = "data/world_countries.geojson okunamadı."
		return
	var pins := []
	for site in ContentDB.heritage_sites:
		var lonlat := ContentDB.site_lonlat(site)
		if lonlat != Vector2.INF and _in_continent(str(site["ulke_kodu"])) \
				and ContentDB.is_country_enabled(str(site["ulke_kodu"])) and ContentDB.is_site_enabled(str(site["id"])):
			pins.append({
				"lonlat": lonlat,
				"name": site["ad"],
				"country": site["ulke_kodu"],
				"color": Color("#f5c554"),
			})
	map.markers = pins
	# Daha önce seçilen ülke varsa seçili gelsin.
	if _in_continent(GameState.country_id):
		_select(GameState.country_id)
	else:
		info_label.text = "Henüz ülke seçmedin."


func _in_continent(id: String) -> bool:
	return ContentDB.get_country(id).get("continent", "") == _continent_id


func _focus_region() -> void:
	map.focus_continent(_continent_id)


func _on_pick_country(id: String) -> void:
	if not _in_continent(id):
		return
	_select(id)
	if map.zoom <= 2.0:
		_focus_destination(id)


func _focus_destination(id: String) -> void:
	var sites := ContentDB.sites_for_country(id)
	if sites.size() < 2:
		map.focus_country(id)
		return
	var bounds := Rect2()
	for site in sites:
		var lonlat := ContentDB.site_lonlat(site)
		if lonlat != Vector2.INF:
			bounds = Rect2(lonlat, Vector2.ZERO) if bounds == Rect2() else bounds.expand(lonlat)
	if bounds == Rect2():
		map.focus_country(id)
	else:
		map.focus_rect(bounds.grow(1.9))


func _select(id: String) -> void:
	_selected_id = id
	map.selected_id = id
	var c := ContentDB.get_country(id)
	info_label.text = str(c["name"])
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
		Hud.alert("\"%s\" adında bir ülke bulamadık. Yazımı kontrol et ya da haritada ülkeye tıkla." % search_edit.text, "Ülke bulunamadı")
		return
	if not _in_continent(id):
		Hud.alert("%s bu kıtada yer almıyor. Kıtalar ekranına dönüp doğru kıtayı seçebilirsin." % ContentDB.country_name(id), "Başka bir kıtada")
		return
	if not ContentDB.is_country_enabled(id):
		Hud.alert("%s şimdilik oyunda seçilemiyor. Altın noktalı (miras alanı olan) bir ülke seç." % ContentDB.country_name(id), "Bu ülke kapalı")
		return
	_select(id)
	_focus_destination(id)


func _on_confirm_pressed() -> void:
	if not _in_continent(_selected_id) or not ContentDB.is_country_enabled(_selected_id):
		return
	GameState.set_country(_selected_id)
	SaveManager.save_game()
	_go_to(back_scene)


func _go_to(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)
