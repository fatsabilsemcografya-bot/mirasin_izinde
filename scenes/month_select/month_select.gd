# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Ay seçimi: odadaki Takvim'e tıklayınca açılır.
# Bilerek mevsim adı (yaz, kış…) YAZILMAZ: hangi mevsimin yaşandığı gidilen yerin yarım küresine
# bağlıdır ve bunu oyuncunun kendisinin düşünmesi oyunun öğrenme hedeflerinden biridir.
extends Control

@export_file("*.tscn") var back_scene: String = "res://scenes/home/home.tscn"

## Takvimdeki her ay düğmesinin boyutu.
@export var month_button_size: Vector2 = Vector2(200, 80)

var _selected_month: int = 0
var _group := ButtonGroup.new()

@onready var month_grid: GridContainer = $Center/Page/MonthGrid
@onready var subtitle: Label = $Subtitle
@onready var info_label: Label = $BottomBar/InfoLabel
@onready var confirm_button: Button = $BottomBar/ConfirmButton


func _ready() -> void:
	theme = JournalTheme.make_theme()
	JournalTheme.apply_tables(self)
	$BottomBar/BackButton.pressed.connect(_go_to.bind(back_scene))
	confirm_button.pressed.connect(_on_confirm_pressed)

	if GameState.continent_id != "":
		subtitle.text = "Gideceğin kıta: %s" % ContentDB.continent_name(GameState.continent_id)

	for i in GameState.MONTH_NAMES.size():
		var month := i + 1
		var button := Button.new()
		button.text = GameState.MONTH_NAMES[i]
		button.custom_minimum_size = month_button_size
		button.toggle_mode = true
		button.button_group = _group
		button.add_theme_font_size_override("font_size", 26)
		button.pressed.connect(_select.bind(month))
		month_grid.add_child(button)
		# Daha önce seçilen ay varsa seçili gelsin.
		if month == GameState.month:
			button.button_pressed = true
			_select(month)


func _select(month: int) -> void:
	_selected_month = month
	info_label.text = "Seçilen ay: %s" % GameState.MONTH_NAMES[month - 1]
	confirm_button.disabled = false


func _on_confirm_pressed() -> void:
	GameState.month = _selected_month
	SaveManager.save_game()
	_go_to(back_scene)


func _go_to(scene_path: String) -> void:
	# Sahne henüz yapılmadıysa oyun çökmesin, ekranda uyarı görünsün.
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)
