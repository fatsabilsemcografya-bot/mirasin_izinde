# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Gecis: sahneler arası geçiş ve "arka planda hazırlık".
#
# Eskiden her düğme get_tree().change_scene_to_file(...) ile yeni sahneyi o anda, oyunu
# dondurarak yüklüyordu (büyük harita resimleri, 3D modeller...). Şimdi:
#   1) Gecis.git("res://...tscn") sahneyi ayrı bir iş parçacığında (thread) yükler.
#      Yükleme kısa sürerse oyuncu hiçbir şey fark etmez; uzun sürerse parşömen renkli
#      bir perde ve ilerleme çubuğu görünür, oyun donmaz.
#   2) Bir sahne açılınca, oyuncunun büyük olasılıkla gideceği sonraki sahneler (SONRAKI
#      listesi) arka planda sessizce hazırlanır. Oyuncu düğmeye bastığında sahne çoğunlukla
#      zaten hazırdır ve anında açılır.
#
# Yeni bir sahne eklerseniz SONRAKI listesine "bu sahneden sonra hangi sahneler açılabilir"
# bilgisini yazmanız yeterlidir. Yazmasanız da oyun çalışır, sadece önceden hazırlanmaz.
extends CanvasLayer

const SONRAKI := {
	"res://scenes/intro/intro.tscn": [
		"res://scenes/character/character.tscn",
		"res://scenes/home/home.tscn",
		"res://scenes/test_group/test_group.tscn",
	],
	"res://scenes/character/character.tscn": ["res://scenes/home/home.tscn", "res://scenes/test/test.tscn"],
	"res://scenes/test/test.tscn": ["res://scenes/home/home.tscn"],
	"res://scenes/test_group/test_group.tscn": ["res://scenes/intro/intro.tscn", "res://scenes/test/test.tscn"],
	"res://scenes/home/home.tscn": [
		"res://scenes/calendar/calendar.tscn",
		"res://scenes/wardrobe/wardrobe.tscn",
		"res://scenes/continent_select/continent_select.tscn",
		"res://scenes/transport/transport.tscn",
	],
	"res://scenes/calendar/calendar.tscn": ["res://scenes/home/home.tscn"],
	"res://scenes/wardrobe/wardrobe.tscn": ["res://scenes/home/home.tscn", "res://scenes/transport/transport.tscn"],
	"res://scenes/continent_select/continent_select.tscn": ["res://scenes/country_select/country_select.tscn", "res://scenes/home/home.tscn"],
	"res://scenes/country_select/country_select.tscn": ["res://scenes/home/home.tscn", "res://scenes/continent_select/continent_select.tscn"],
	"res://scenes/month_select/month_select.tscn": ["res://scenes/home/home.tscn"],
	"res://scenes/transport/transport.tscn": ["res://scenes/travel/travel.tscn", "res://scenes/home/home.tscn"],
	"res://scenes/travel/travel.tscn": ["res://scenes/explore/explore.tscn", "res://scenes/home/home.tscn"],
	"res://scenes/explore/explore.tscn": ["res://scenes/home/home.tscn"],
	"res://scenes/heritage/heritage.tscn": ["res://scenes/home/home.tscn"],
	"res://scenes/credits/credits.tscn": ["res://scenes/intro/intro.tscn"],
}

## Yükleme bu süreden (milisaniye) kısa sürerse perde hiç gösterilmez.
const PERDE_GECIKMESI_MS := 120
## Bellekte tutulacak en fazla hazır sahne sayısı (eski sahneler diskten tekrar okunmasın).
const MAX_CACHED_SCENES := 16

var _istekler: Dictionary = {}      # yol -> true: arka planda yükleniyor
var _hazir: Dictionary = {}         # yol -> Resource: yüklendi, bellekte tutuluyor
var _sahne_sirasi: Array[String] = [] # LRU kullanım sırası (en eski başta)
var _gecis_suruyor := false
var _hazirlik_sirasi := 0

var _perde: Control
var _cubuk: ProgressBar
var _yazi: Label
var _pusula: Control
var _aci := 0.0


func _ready() -> void:
	layer = 90  # Hud uyarı penceresinin (100) altında, sahnelerin üstünde.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_perde_kur()


func _process(delta: float) -> void:
	if _perde.visible:
		_aci += delta * 2.4
		_pusula.queue_redraw()


func _isaret_kullanildi(path: String) -> void:
	if not path.ends_with(".tscn"):
		return
	var idx := _sahne_sirasi.find(path)
	if idx >= 0:
		_sahne_sirasi.remove_at(idx)
	_sahne_sirasi.append(path)
	while _sahne_sirasi.size() > MAX_CACHED_SCENES:
		var eski: String = _sahne_sirasi.pop_front()
		_hazir.erase(eski)


## Sahneyi (ya da herhangi bir kaynağı) arka planda yüklemeye başlar. Tekrar çağırmak zararsızdır.
func yukle(path: String) -> void:
	if path == "" or _hazir.has(path) or _istekler.has(path):
		return
	if not ResourceLoader.exists(path):
		return
	if ResourceLoader.load_threaded_request(path, "", true) == OK:
		_istekler[path] = true
	else:
		_hazir[path] = load(path)
		_isaret_kullanildi(path)


## 0.0 – 1.0 arasında yükleme ilerlemesi. 1.0 ise kaynak hazırdır.
func ilerleme(path: String) -> float:
	if _hazir.has(path):
		return 1.0
	if not _istekler.has(path):
		return 0.0
	var oran := []
	match ResourceLoader.load_threaded_get_status(path, oran):
		ResourceLoader.THREAD_LOAD_LOADED:
			_hazir[path] = ResourceLoader.load_threaded_get(path)
			_istekler.erase(path)
			_isaret_kullanildi(path)
			return 1.0
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_istekler.erase(path)
			_hazir[path] = null
			return 1.0
	return float(oran[0]) if not oran.is_empty() else 0.0


## Kaynağı hemen ister: hazırsa verir, yükleniyorsa bitmesini bekler, istenmemişse yükler.
func al(path: String) -> Resource:
	if _istekler.has(path):
		_hazir[path] = ResourceLoader.load_threaded_get(path)
		_istekler.erase(path)
		_isaret_kullanildi(path)
	var res: Resource = _hazir.get(path)
	if res == null and ResourceLoader.exists(path):
		res = load(path)
		if res != null:
			_hazir[path] = res
			_isaret_kullanildi(path)
	return res


## Sahne değiştirir. Eski get_tree().change_scene_to_file(yol) yerine kullanılır.
func git(path: String) -> void:
	if _gecis_suruyor:
		return
	if not ResourceLoader.exists(path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % path.get_file(), "Sahne bulunamadı")
		return
	_gecis_suruyor = true
	_hazirlik_sirasi += 1
	var my_seq := _hazirlik_sirasi
	yukle(path)
	var baslangic := Time.get_ticks_msec()
	var hazirdi := _hazir.has(path)
	while ilerleme(path) < 1.0:
		if not _perde.visible and Time.get_ticks_msec() - baslangic > PERDE_GECIKMESI_MS:
			_perde_goster()
		_cubuk.value = ilerleme(path) * 100.0
		await get_tree().process_frame
	var sahne := _hazir.get(path) as PackedScene
	if sahne == null:
		sahne = load(path) as PackedScene
		if sahne != null:
			_hazir[path] = sahne
	if sahne == null:
		_perde.hide()
		_gecis_suruyor = false
		Hud.alert("Sahne açılamadı: %s\nDosya bozuk olabilir; Godot'ta açıp hata mesajına bakın." % path.get_file(), "Sahne açılamadı")
		return
	_isaret_kullanildi(path)
	_cubuk.value = 100.0
	get_tree().change_scene_to_packed(sahne)
	await get_tree().process_frame
	if not hazirdi:
		await get_tree().process_frame
	_gecis_suruyor = false
	if _perde.visible:
		var tw := create_tween()
		tw.tween_property(_perde, "modulate:a", 0.0, 0.22)
		tw.tween_callback(_perde.hide)
	_sonrakileri_hazirla_gecikmeli(path, my_seq)


## Yeni sahneden sonra gidilebilecek sahneleri kısa bir gecikmeyle arka planda hazırlar;
## böylece geçiş anında işlemci/ekran kartı yüklenmez. Hazır sahneler LRU önbellekte kalır.
func _sonrakileri_hazirla_gecikmeli(path: String, seq: int) -> void:
	await get_tree().create_timer(0.18).timeout
	if seq != _hazirlik_sirasi:
		return
	_sonrakileri_hazirla(path)


func _sonrakileri_hazirla(path: String) -> void:
	var liste: Array = SONRAKI.get(path, [])
	for yol in liste:
		yukle(yol)


func _perde_goster() -> void:
	_perde.modulate.a = 0.0
	_perde.show()
	create_tween().tween_property(_perde, "modulate:a", 1.0, 0.15)


func _perde_kur() -> void:
	_perde = Control.new()
	_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perde.mouse_filter = Control.MOUSE_FILTER_STOP
	_perde.hide()
	add_child(_perde)
	var zemin := ColorRect.new()
	zemin.color = Color("#1e4c4a")
	zemin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perde.add_child(zemin)
	var orta := CenterContainer.new()
	orta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perde.add_child(orta)
	var kutu := VBoxContainer.new()
	kutu.alignment = BoxContainer.ALIGNMENT_CENTER
	kutu.add_theme_constant_override("separation", 14)
	orta.add_child(kutu)
	_pusula = Control.new()
	_pusula.custom_minimum_size = Vector2(90, 90)
	_pusula.draw.connect(func(): Pusula.ciz(_pusula, _aci))
	kutu.add_child(_pusula)
	_yazi = Label.new()
	_yazi.text = "Yolculuk hazırlanıyor…"
	_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yazi.add_theme_color_override("font_color", JournalTheme.BRASS)
	_yazi.add_theme_font_size_override("font_size", 22)
	var baslik_yazi := JournalTheme.EMPHASIS
	if baslik_yazi:
		_yazi.add_theme_font_override("font", baslik_yazi)
	kutu.add_child(_yazi)
	_cubuk = Pusula.cubuk()
	kutu.add_child(_cubuk)
