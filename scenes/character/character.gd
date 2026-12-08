# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Karakter oluşturma: Gezgin Pasaportu.
# Oyuncu görünüşünü seçer, takma adını ve katılımcı kodunu yazar.
# Renk seçeneklerini kodu değiştirmeden, Inspector'dan (Character öğesine tıklayarak) ekleyip silebilirsiniz.
extends Control

## "Yolculuğa Başla" düğmesine basınca açılacak sahne (ev içi).
@export_file("*.tscn") var next_scene: String = "res://scenes/home/home.tscn"

## "Geri" düğmesine basınca dönülecek sahne.
@export_file("*.tscn") var back_scene: String = "res://scenes/intro/intro.tscn"

@export var skin_colors: Array[Color] = [
	Color(0.98, 0.87, 0.75), Color(0.95, 0.8, 0.65), Color(0.85, 0.65, 0.48),
	Color(0.65, 0.45, 0.3), Color(0.45, 0.3, 0.2),
]
@export var hair_colors: Array[Color] = [
	Color(0.1, 0.07, 0.05), Color(0.25, 0.15, 0.08), Color(0.55, 0.35, 0.15),
	Color(0.85, 0.7, 0.4), Color(0.7, 0.3, 0.15),
]
@export var outfit_colors: Array[Color] = [
	Color(0.2, 0.5, 0.7), Color(0.75, 0.25, 0.2), Color(0.3, 0.6, 0.35),
	Color(0.95, 0.7, 0.2), Color(0.5, 0.35, 0.65),
]

@export var max_name_length: int = 15

## Katılımcı kodu: 2–6 karakter, sadece büyük harf ve rakam (ör. A07).
const CODE_PATTERN := "^[A-Z0-9]{2,6}$"

const LOOK_PATH := "Main/LookPanel/Margin/LookBox/"
const FIELDS_PATH := "Main/Passport/Margin/PassBox/PassRow/Fields/"
const AVATAR_PATH := "Main/Passport/Margin/PassBox/PassRow/Photo/Avatar/"

## Her parçada kaçıncı seçeneğin seçili olduğu.
var _choice: Dictionary = {"skin": 0, "hair": 0, "outfit": 0}
var _code_regex := RegEx.new()

@onready var name_edit: LineEdit = get_node(FIELDS_PATH + "NameEdit")
@onready var code_edit: LineEdit = get_node(FIELDS_PATH + "CodeEdit")
@onready var head: Panel = get_node(AVATAR_PATH + "Head")
@onready var hair: Panel = get_node(AVATAR_PATH + "Hair")
@onready var body: Panel = get_node(AVATAR_PATH + "Body")
@onready var info_label: Label = $BottomBar/InfoLabel
@onready var back_button: Button = $BottomBar/BackButton
@onready var start_button: Button = $BottomBar/StartButton


func _ready() -> void:
	Hud.show_bar(false)
	_code_regex.compile(CODE_PATTERN)
	name_edit.max_length = max_name_length
	code_edit.max_length = 6

	for part in ["skin", "hair", "outfit"]:
		var row := get_node(LOOK_PATH + _row_name(part))
		row.get_node("Prev").pressed.connect(_cycle.bind(part, -1))
		row.get_node("Next").pressed.connect(_cycle.bind(part, 1))

	name_edit.text_changed.connect(_on_field_changed)
	code_edit.text_changed.connect(_on_code_changed)
	back_button.pressed.connect(_on_back_pressed)
	start_button.pressed.connect(_on_start_pressed)

	_restore_from_state()
	_apply_avatar()
	_update_start_button()
	name_edit.grab_focus()


func _row_name(part: String) -> String:
	return {"skin": "SkinRow", "hair": "HairRow", "outfit": "OutfitRow"}[part]


func _options(part: String) -> Array[Color]:
	match part:
		"skin":
			return skin_colors
		"hair":
			return hair_colors
		_:
			return outfit_colors


func _cycle(part: String, step: int) -> void:
	var count := _options(part).size()
	if count == 0:
		return
	_choice[part] = posmod(_choice[part] + step, count)
	_apply_avatar()


## Seçilen renkleri hem avatara hem de soldaki renk kutularına uygular.
func _apply_avatar() -> void:
	var targets := {"skin": head, "hair": hair, "outfit": body}
	for part in targets:
		var options := _options(part)
		if options.is_empty():
			continue
		var color: Color = options[_choice[part] % options.size()]
		var style := targets[part].get_theme_stylebox("panel") as StyleBoxFlat
		style.bg_color = color
		get_node(LOOK_PATH + _row_name(part) + "/Swatch").color = color


## Pasaporttan geri gelindiyse önceki seçimleri ekrana geri koyar.
func _restore_from_state() -> void:
	var player := GameState.player
	name_edit.text = str(player.get("name", ""))
	code_edit.text = GameState.participant_code
	for part in _choice:
		_choice[part] = int(player.get(part, 0))


func _on_code_changed(new_text: String) -> void:
	# Kod her zaman büyük harfle yazılsın (a07 → A07). Türkçe "i" sorun çıkarmasın diye "I" yapılır.
	var upper := new_text.replace("i", "I").replace("ı", "I").to_upper()
	if upper != new_text:
		var caret := code_edit.caret_column
		code_edit.text = upper
		code_edit.caret_column = caret
	_update_start_button()


func _on_field_changed(_new_text: String) -> void:
	_update_start_button()


## "Yolculuğa Başla" sadece ad ve kod doğru yazılınca basılabilir.
func _update_start_button() -> void:
	var problem := ""
	if name_edit.text.strip_edges() == "":
		problem = "Bir takma ad yaz."
	elif _code_regex.search(code_edit.text) == null:
		problem = "Katılımcı kodu 2–6 harf/rakam olmalı (ör. A07)."
	info_label.text = problem
	start_button.disabled = problem != ""


func _on_back_pressed() -> void:
	_go_to(back_scene)


func _on_start_pressed() -> void:
	GameState.participant_code = code_edit.text
	GameState.player = {
		"name": name_edit.text.strip_edges(),
		"skin": _choice["skin"],
		"hair": _choice["hair"],
		"outfit": _choice["outfit"],
		"stamps": GameState.player.get("stamps", []),
	}
	GameState.current_scene = next_scene
	SaveManager.save_game()
	_go_to(next_scene)


func _go_to(scene_path: String) -> void:
	# Sahne henüz yapılmadıysa oyun çökmesin, ekranda uyarı görünsün.
	if not ResourceLoader.exists(scene_path):
		info_label.text = "Bu sahne henüz hazır değil: %s" % scene_path.get_file()
		return
	get_tree().change_scene_to_file(scene_path)
