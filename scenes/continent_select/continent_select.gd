# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Kıta seçimi: odadaki Dünya Haritası'na tıklayınca açılır.
# Kıta düğmeleri data/continents.json dosyasından gelir ve haritada map_pos'taki yere konur.
# Kendi harita resminiz için: Map/MapImage öğesine tıklayın → Inspector → Texture.
extends Control

@export_file("*.tscn") var back_scene: String = "res://scenes/home/home.tscn"

## Haritadaki kıta düğmelerinin boyutu.
@export var pin_size: Vector2 = Vector2(170, 52)

var _selected_id: String = ""
var _pins: Dictionary = {}  # kıta id → düğmesi
var _group := ButtonGroup.new()

@onready var map: Control = $Map
@onready var pins: Control = $Map/Pins
@onready var info_label: Label = $BottomBar/InfoLabel
@onready var confirm_button: Button = $BottomBar/ConfirmButton


func _ready() -> void:
	$BottomBar/BackButton.pressed.connect(_go_to.bind(back_scene))
	confirm_button.pressed.connect(_on_confirm_pressed)
	map.resized.connect(_place_pins)

	if ContentDB.continents.is_empty():
		info_label.text = "data/continents.json içinde kıta yok."
		return
	for continent in ContentDB.continents:
		_add_pin(continent)
	_place_pins()

	# Daha önce seçilen kıta varsa seçili gelsin.
	if _pins.has(GameState.continent_id):
		_pins[GameState.continent_id].button_pressed = true
		_select(GameState.continent_id)


func _add_pin(continent: Dictionary) -> void:
	var id: String = continent["id"]
	var pin := Button.new()
	pin.text = continent["name"]
	pin.custom_minimum_size = pin_size
	pin.size = pin_size
	pin.toggle_mode = true
	pin.button_group = _group
	pin.add_theme_font_size_override("font_size", 20)
	if not continent.get("open", true):
		pin.disabled = true
		pin.text += " (Yakında)"
	pin.pressed.connect(_select.bind(id))
	pins.add_child(pin)
	_pins[id] = pin


## Düğmeleri haritanın o anki boyutuna göre yerleştirir (pencere büyüyünce de çalışır).
func _place_pins() -> void:
	for id in _pins:
		var pos: Array = ContentDB.get_continent(id)["map_pos"]
		var pin: Button = _pins[id]
		pin.position = Vector2(pos[0], pos[1]) * map.size - pin.size / 2.0


func _select(id: String) -> void:
	_selected_id = id
	info_label.text = "Seçilen kıta: %s" % ContentDB.continent_name(id)
	confirm_button.disabled = false


func _on_confirm_pressed() -> void:
	GameState.continent_id = _selected_id
	SaveManager.save_game()
	_go_to(back_scene)


func _go_to(scene_path: String) -> void:
	# Sahne henüz yapılmadıysa oyun çökmesin, ekranda uyarı görünsün.
	if not ResourceLoader.exists(scene_path):
		info_label.text = "Bu sahne henüz hazır değil: %s" % scene_path.get_file()
		return
	get_tree().change_scene_to_file(scene_path)
