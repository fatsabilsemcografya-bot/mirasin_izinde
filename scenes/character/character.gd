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

const LOOK_PATH := "Page/Layout/Appearance/"
const FIELDS_PATH := "Page/Layout/Passport/"

## Her parçada kaçıncı seçeneğin seçili olduğu.
var _choice: Dictionary = {"skin": 0, "hair": 0, "outfit": 0}
var _code_regex := RegEx.new()

@onready var name_edit: LineEdit = get_node(FIELDS_PATH + "NameEdit")
@onready var code_edit: LineEdit = get_node(FIELDS_PATH + "CodeEdit")
@onready var avatar: PropStage = get_node(LOOK_PATH + "Avatar")
@onready var info_label: Label = get_node(FIELDS_PATH + "InfoLabel")
@onready var back_button: Button = $Page/Layout/BackButton
@onready var start_button: Button = $Page/Layout/StartButton


func _ready() -> void:
	JournalTheme.apply_tables(self)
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
	# Kod kutusunda Enter'a basmak da "Yolculuğa başla" gibi çalışır.
	code_edit.text_submitted.connect(func(_t): _on_start_pressed())
	name_edit.text_submitted.connect(func(_t): code_edit.grab_focus())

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
	var colors := {}
	for part in _choice:
		var options := _options(part)
		if options.is_empty():
			continue
		var color := options[posmod(_choice[part], options.size())]
		colors[part] = color
		get_node(LOOK_PATH + _row_name(part) + "/Swatch").color = color
	avatar.set_portrait(colors)


## Pasaporttan geri gelindiyse önceki seçimleri ekrana geri koyar.
func _restore_from_state() -> void:
	var player := GameState.player
	name_edit.text = str(player.get("name", ""))
	# Araştırma sürümünde öğrenci adını yazmasın diye takma ad hazır gelir ve değiştirilemez.
	if ContentDB.is_research():
		name_edit.text = "Gezgin"
		name_edit.editable = false
		name_edit.add_theme_color_override("font_uneditable_color", JournalTheme.INK)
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


## "Yolculuğa Başla" her zaman tıklanabilir. Ad veya kod eksikse tıklayınca
## açılan pencere neyin eksik olduğunu söyler (eskiden düğme sahnede "kapalı" kalıyor,
## hiçbir şey yapmıyordu). Eksik bilgi varken düğme biraz soluk görünür.
func _update_start_button() -> void:
	var problem := ""
	if name_edit.text.strip_edges() == "":
		problem = "Bir takma ad yaz."
	elif _code_regex.search(code_edit.text) == null:
		problem = "Katılımcı kodu 2–6 harf/rakam olmalı (ör. A07)."
	info_label.text = problem
	_problem = problem
	start_button.disabled = false
	start_button.modulate.a = 0.75 if problem != "" else 1.0


func _on_back_pressed() -> void:
	_go_to(back_scene)


var _problem := ""


func _on_start_pressed() -> void:
	if _problem != "":
		Hud.alert(_problem + "\nBilgileri tamamlayınca yolculuğa başlayabilirsin.", "Pasaport eksik")
		return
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
	# Ön test: yolculuğa başlamadan önce (bir kez). Son test odadan açılır.
	if not ContentDB.is_research() and bool(ContentDB.question_rule("require_pretest")) and not GameState.has_pretest():
		get_tree().set_meta("test_mode", "on")
		_go_to("res://scenes/test/test.tscn")
		return
	_go_to(next_scene)


func _go_to(scene_path: String) -> void:
	# Sahne henüz yapılmadıysa oyun çökmesin, ekranda uyarı görünsün.
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)
