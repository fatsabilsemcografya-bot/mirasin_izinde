# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Giriş sahnesi: oyun açılınca ilk görülen ekran. Menü, keşif masası üzerinde açılır.
# Yazıları, renkleri ve düğmelerin yerini Godot editöründe intro.tscn içinden değiştirebilirsiniz.
# Bu dosyada sadece düğmelere basınca ne olacağı yazılıdır.
extends Control

## "Yeni Yolculuk" düğmesine basınca açılacak sahne (karakter oluşturma).
@export_file("*.tscn") var new_game_scene: String = "res://scenes/character/character.tscn"

## Menünün ekrana yavaşça gelme süresi (saniye). 0 yaparsanız hemen görünür.
@export var fade_in_seconds: float = 0.8

## "Görsel Kaynakları" düğmesinin açacağı sahne (fotoğraf ve simgelerin lisans listesi).
@export_file("*.tscn") var credits_scene: String = "res://scenes/credits/credits.tscn"

## "Test Grubu Girişi" düğmesinin açacağı sahne (öğretmen oda açma / öğrenci kod-QR ile katılma).
@export_file("*.tscn") var test_group_scene: String = "res://scenes/test_group/test_group.tscn"

@onready var menu: VBoxContainer = $Center/Menu
@onready var new_button: Button = $Center/Menu/NewButton
@onready var continue_button: Button = $Center/Menu/ContinueButton
@onready var test_group_button: Button = $Center/Menu/TestGroupButton
@onready var how_to_button: Button = $Center/Menu/Links/HowToButton
@onready var quit_button: Button = $Center/Menu/Links/QuitButton
@onready var info_label: Label = $Center/Menu/InfoLabel
@onready var how_to_panel: PanelContainer = $HowToPanel
@onready var dim: ColorRect = $Dim
@onready var close_how_to_button: Button = $HowToPanel/Margin/Box/CloseButton


func _ready() -> void:
	JournalTheme.apply_tables(self)
	Hud.show_bar(false)
	new_button.pressed.connect(_on_new_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	test_group_button.pressed.connect(_go_to.bind(test_group_scene))
	how_to_button.pressed.connect(_on_how_to_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	# Tarayıcıda (itch.io) oyun kapatılamaz; sekme kapatılır. Çıkış düğmesi gizlenir.
	quit_button.visible = not OS.has_feature("web")
	$Center/Menu/Links/CreditsButton.pressed.connect(_go_to.bind(credits_scene))
	close_how_to_button.pressed.connect(_on_close_how_to_pressed)
	var atlas := $AtlasPopup as PopupPanel
	var world_map := $AtlasPopup/Box/Map as WorldMap
	$AtlasCard.add_theme_stylebox_override("panel", JournalTheme.leather(0, 0))
	$AtlasCard/Margin/Box/Open.pressed.connect(func():
		atlas.popup_centered(Vector2i(1080, 640))
		world_map.reset_view()
		$AtlasPopup/Box/Header/Close.grab_focus()
	)
	$AtlasPopup/Box/Header/Close.pressed.connect(atlas.hide)
	$AtlasPopup/Box/Header/ZoomIn.pressed.connect(func(): world_map.zoom_by(1.4))
	$AtlasPopup/Box/Header/ZoomOut.pressed.connect(func(): world_map.zoom_by(1.0 / 1.4))
	atlas.popup_hide.connect(func(): $AtlasCard/Margin/Box/Open.grab_focus())

	# Daha önce kaydedilmiş bir yolculuk yoksa "Devam Et" basılamaz.
	continue_button.disabled = not SaveManager.has_save()
	info_label.text = ""
	var how_to_text := $HowToPanel/Margin/Box/HowToText as RichTextLabel
	how_to_text.text = Dokunmatik.uyarla(how_to_text.text)
	$AtlasPopup/Box/Help.text = Dokunmatik.uyarla($AtlasPopup/Box/Help.text)
	how_to_panel.hide()

	_play_fade_in()
	new_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	# Esc tuşu "Nasıl Oynanır?" penceresini kapatır.
	if event.is_action_pressed("ui_cancel") and how_to_panel.visible:
		_on_close_how_to_pressed()
		get_viewport().set_input_as_handled()


func _play_fade_in() -> void:
	if fade_in_seconds <= 0.0:
		return
	menu.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(menu, "modulate:a", 1.0, fade_in_seconds)


func _on_new_pressed() -> void:
	GameState.reset()
	_go_to(new_game_scene)


func _on_continue_pressed() -> void:
	if not SaveManager.load_game():
		Hud.alert("Bu bilgisayarda kayıtlı bir yolculuk bulunamadı. \"Yeni yolculuk\" ile başlayabilirsin.", "Kayıt bulunamadı")
		return
	var target := GameState.current_scene
	if target == "":
		target = new_game_scene
	_go_to(target)


func _on_how_to_pressed() -> void:
	# Dim: arkadaki menüyü karartır ve pencere açıkken menüye tıklanmasını engeller.
	dim.show()
	how_to_panel.show()
	close_how_to_button.grab_focus()


func _on_close_how_to_pressed() -> void:
	dim.hide()
	how_to_panel.hide()
	how_to_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _go_to(scene_path: String) -> void:
	# Sahne henüz yapılmadıysa oyun çökmesin, ekranda uyarı görünsün.
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)
