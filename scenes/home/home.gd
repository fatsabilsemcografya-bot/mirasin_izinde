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

## Odadaki eşyaların oda_maske.png içindeki renkleri. Oda görseli araclar/oda_gorseli_uret.py ile üretilir.
const MASKE := {
	"Door": Vector3(1, 0, 0), "Wardrobe": Vector3(0, 1, 0), "Suitcase": Vector3(0, 0, 1),
	"WallMap": Vector3(1, 1, 0), "Calendar": Vector3(0, 1, 1),
}
const YOK := Vector3(-9, -9, -9)
## Hazırlığın dört adımı: vurgulanacak eşyalar, isim levhaları ve oyuncuya söylenecek cümle.
const ADIMLAR := [
	{"esya": ["WallMap"], "levha": ["Harita"], "yazi": "Dünya haritasına tıkla ve gideceğin ülkeyi seç."},
	{"esya": ["Calendar"], "levha": ["Takvim"], "yazi": "Takvime tıkla; gidiş gününü ve gezi süresini seç."},
	{"esya": ["Wardrobe", "Suitcase"], "levha": ["Dolap", "Bavul"], "yazi": "Dolaba ya da bavula tıkla ve bavulunu hazırla."},
	{"esya": ["Door"], "levha": ["Kapi"], "yazi": "Her şey hazır! Kapıya tıkla ve yola çık."},
]

@onready var hotspots: Control = $Hotspots
@onready var wall_map: WorldMap = $Hotspots/WallMap/Map
@onready var welcome_label: Label = $PlanPanel/Margin/Box/Welcome
@onready var country_label: Label = $PlanPanel/Margin/Box/CountryLabel
@onready var date_label: Label = $PlanPanel/Margin/Box/DateLabel
@onready var suitcase_label: Label = $PlanPanel/Margin/Box/SuitcaseLabel
@onready var door_label: Label = $PlanPanel/Margin/Box/DoorLabel
@onready var hint_label: Label = $HintLabel

var _tamam: Array[bool] = [false, false, false, false]
var _sirada := 0


func _ready() -> void:
	JournalTheme.apply_tables(self)
	Hud.show_bar(true, true)
	hint_label.add_theme_stylebox_override("normal", JournalTheme.leather(16, 6))
	_add_test_buttons()
	# Bir yolculuk bittiyse odaya dönünce önce bölüm sonu soruları, sonra yeni yolculuk planı.
	if GameState.gate_pending != "":
		_gate_then_reset.call_deferred()
	elif GameState.trip_state == "arrived":
		GameState.reset_trip()

	$Hotspots/WallMap.pressed.connect(_open_atlas)
	$Hotspots/Calendar.pressed.connect(_go_to.bind(calendar_scene))
	$Hotspots/Wardrobe.pressed.connect(_go_to.bind(wardrobe_scene))
	$Hotspots/Suitcase.pressed.connect(_go_to.bind(wardrobe_scene))
	$Hotspots/Door.pressed.connect(_on_door_pressed)

	for spot in hotspots.get_children():
		if spot is BaseButton:
			spot.set_meta("canli_degil", true)   # üstündeki harita da büyümesin
			# Açıklama alttaki yönerge şeridinde gösterilir; ayrıca gri ipucu kutusu çıkmasın.
			spot.set_meta("aciklama", spot.tooltip_text)
			spot.tooltip_text = ""
			spot.mouse_entered.connect(_on_spot_hover.bind(spot, true))
			spot.mouse_exited.connect(_on_spot_hover.bind(spot, false))

	# "Devam Et" denince oyun bu odadan açılsın.
	GameState.current_scene = scene_file_path
	SaveManager.save_game()

	wall_map.selected_id = GameState.country_id
	var satirlar := [country_label, date_label, suitcase_label, door_label]
	for i in satirlar.size():
		var satir: Label = satirlar[i]
		var bosluk := StyleBoxEmpty.new()
		bosluk.content_margin_left = 27
		satir.add_theme_stylebox_override("normal", bosluk)
		satir.draw.connect(func(): PirincLevha.adim_isareti(satir, Vector2(11, 11), 9.5, i + 1, _tamam[i]))
	_update_plan()


## Son test ve sonuç düğmeleri (plan panelinin altında).
func _add_test_buttons() -> void:
	var box := $PlanPanel/Margin/Box
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var post := Button.new()
	post.text = "Son test"
	post.tooltip_text = "Oyunda ulaştığın konulardan son testi çöz ve ön testle karşılaştır."
	post.pressed.connect(_open_test.bind("son"))
	row.add_child(post)
	var rep := Button.new()
	rep.text = "Sonuçlar"
	rep.tooltip_text = "Ön test / son test sonuçlarını gör ve CSV-JSON olarak dışa aktar."
	rep.pressed.connect(_open_test.bind("rapor"))
	row.add_child(rep)
	if not GameState.has_pretest():
		var pre := Button.new()
		pre.text = "Ön test"
		pre.pressed.connect(_open_test.bind("on"))
		row.add_child(pre)


func _open_test(mode: String) -> void:
	if mode == "son" and GameState.gates_passed.is_empty() and GameState.visited_sites.is_empty():
		Hud.alert("Son test, oyunda gezdiğin yerlerin konularından hazırlanır. Önce en az bir ülkeye gidip miras alanlarını keşfet.", "Son test için erken", "bilgi")
		return
	if mode == "son" and not GameState.posttest.is_empty():
		var again := await QuizPanel.message(self, "Son test", "Son testi daha önce çözdün. Yeniden çözersen yeni sonuç eskisinin yerine geçer (eski sonuç dışa aktarılan dosyalarda kalır).", ["Sonuçları göster", "Yeniden çöz"])
		if again == 0:
			mode = "rapor"
	get_tree().set_meta("test_mode", mode)
	_go_to("res://scenes/test/test.tscn")


## Bir ülkeden dönünce: bölüm sonu soruları geçilmeden yeni ülke seçilemez.
func _gate_then_reset() -> void:
	var c := GameState.gate_pending
	while GameState.gate_pending == c and c != "":
		var ok := await BolumSonu.run(self, c)
		if ok:
			break
		var pick := await QuizPanel.message(self, "Bölüm sonu",
			"Yeni bir ülkeye gidebilmek için bu soruları geçmen gerekiyor. Sorular her denemede değişir.",
			["Tekrar dene", "%s ülkesine geri dön ve alanları yeniden gez" % ContentDB.country_name(c)])
		if pick == 1:
			GameState.country_id = c
			GameState.trip_state = "arrived"
			SaveManager.save_game()
			_go_to("res://scenes/explore/explore.tscn")
			return
	GameState.reset_trip()
	SaveManager.save_game()
	wall_map.selected_id = ""
	_update_plan()


func _open_atlas() -> void:
	if GameState.gate_pending != "":
		Hud.alert("Önce %s bölüm sonu sorularını tamamla." % ContentDB.country_name(GameState.gate_pending), "Bölüm sonu", "kilit")
		return
	GameState.atlas_continent_id = GameState.continent_id
	_go_to(map_scene)


func _update_plan() -> void:
	var traveler := str(GameState.player.get("name", ""))
	welcome_label.text = "Hoş geldin, %s!" % (traveler if traveler != "" else "gezgin")

	var country := GameState.country_id
	country_label.text = "Ülke: %s" % (ContentDB.country_name(country) if country != "" else "seçilmedi")

	if GameState.has_date():
		date_label.text = "%s (%d gün)" % [GameState.date_text(), GameState.duration_days]
	else:
		date_label.text = "Tarih: seçilmedi"

	var count := GameState.suitcase.size()
	if count == 0:
		suitcase_label.text = "Bavul: boş"
	else:
		var weight := ContentDB.total_weight(GameState.suitcase)
		suitcase_label.text = "Bavul: %d eşya, %s kg" % [count, ContentDB.format_kg(weight)]

	_tamam = [country != "", GameState.has_date(), count > 0 and not GameState.packing.is_empty(), false]
	_sirada = _tamam.find(false)
	door_label.text = "Kapı: yola çıkabilirsin!" if _sirada == 3 else "Kapı: önce hazırlan"
	for i in ADIMLAR.size():
		for ad in ADIMLAR[i]["levha"]:
			var levha := get_node("Levhalar/" + ad) as PirincLevha
			levha.bitti = _tamam[i]
			levha.sirada = i == _sirada
	for satir in [country_label, date_label, suitcase_label, door_label]:
		satir.queue_redraw()
	$Takvim.queue_redraw()
	var esyalar: Array = ADIMLAR[_sirada]["esya"]
	_isik("sirada", esyalar[0])
	_isik("sirada2", esyalar[1] if esyalar.size() > 1 else "")
	hint_label.text = _adim_yazisi()


func _adim_yazisi() -> String:
	return Dokunmatik.uyarla("%d. adım: %s" % [_sirada + 1, ADIMLAR[_sirada]["yazi"]])


## Oda görselinde bir eşyanın kenarını parlatır ("" = kapat).
func _isik(ayar: String, esya: String) -> void:
	($RoomArt.material as ShaderMaterial).set_shader_parameter(ayar, MASKE.get(esya, YOK))


func _on_spot_hover(spot: BaseButton, entered: bool) -> void:
	_isik("uzerinde", String(spot.name) if entered else "")
	hint_label.text = str(spot.get_meta("aciklama")) if entered else _adim_yazisi()


## Kapı sadece ülke, tarih ve bavul hazırsa açılır; eksikleri oyuncuya söyler.
func _on_door_pressed() -> void:
	if GameState.gate_pending != "":
		Hud.alert("Önce %s bölüm sonu sorularını tamamla." % ContentDB.country_name(GameState.gate_pending), "Bölüm sonu", "kilit")
		return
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
