# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Açılış ekranı: oyun açılınca ilk görünen, çok hafif sahne.
# Ağır giriş sahnesi (büyük dünya haritası, fotoğraflar, yazı tipleri) arka planda yüklenirken
# burada dönen bir pusula, ilerleme çubuğu ve "Biliyor muydun?" kartı görünür. Kart, oyundaki
# miras alanlarının kısa bilgilerinden (data/miras_alanlari.csv → kisa_bilgi) rastgele seçilir;
# böylece bekleme süresi de öğrenmeye dönüşür.
# Bu sahne resim dosyası kullanmaz; her şey kodla çizildiği için pencere hemen dolar.
extends Control

## Yükleme bitince açılacak sahne.
@export_file("*.tscn") var next_scene: String = "res://scenes/intro/intro.tscn"

## Açılış ekranının en az kaç saniye görüneceği (bilgi kartı okunabilsin diye). 0 = beklemeden geç.
@export var min_seconds: float = 0.8

var _pusula: Control
var _cubuk: ProgressBar
var _durum: Label
var _aci := 0.0
var _bitti := false
var _baslangic := 0


func _ready() -> void:
	_baslangic = Time.get_ticks_msec()
	if has_node("/root/Hud"):
		Hud.show_bar(false)
	_kur()
	Gecis.yukle(next_scene)


func _process(delta: float) -> void:
	_aci += delta * 2.4
	_pusula.queue_redraw()
	if _bitti:
		return
	var oran := Gecis.ilerleme(next_scene)
	_cubuk.value = lerpf(_cubuk.value, oran * 100.0, 0.25)
	var gecen := (Time.get_ticks_msec() - _baslangic) / 1000.0
	if oran >= 1.0 and gecen >= min_seconds:
		_bitti = true
		_cubuk.value = 100.0
		_durum.text = "Hazır! İyi yolculuklar."
		Gecis.git(next_scene)


func _kur() -> void:
	var zemin := ColorRect.new()
	zemin.color = Color("#1e4c4a")
	zemin.set_anchors_preset(PRESET_FULL_RECT)
	zemin.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(zemin)
	var orta := CenterContainer.new()
	orta.set_anchors_preset(PRESET_FULL_RECT)
	add_child(orta)
	var kutu := VBoxContainer.new()
	kutu.alignment = BoxContainer.ALIGNMENT_CENTER
	kutu.add_theme_constant_override("separation", 16)
	orta.add_child(kutu)

	_pusula = Control.new()
	_pusula.custom_minimum_size = Vector2(130, 130)
	_pusula.draw.connect(func(): Pusula.ciz(_pusula, _aci))
	kutu.add_child(_pusula)

	var baslik := Label.new()
	baslik.text = "Mirasın İzinde"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_color_override("font_color", Pusula.PIRINC)
	baslik.add_theme_font_size_override("font_size", 56)
	if JournalTheme.TITLE:
		baslik.add_theme_font_override("font", JournalTheme.TITLE)
	kutu.add_child(baslik)

	_cubuk = Pusula.cubuk(420)
	var cubuk_orta := CenterContainer.new()
	cubuk_orta.add_child(_cubuk)
	kutu.add_child(cubuk_orta)

	_durum = Label.new()
	_durum.text = "Harita ve pasaport hazırlanıyor…"
	_durum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_durum.add_theme_color_override("font_color", Color(Pusula.PIRINC, 0.8))
	_durum.add_theme_font_size_override("font_size", 18)
	kutu.add_child(_durum)

	var bilgi := _bilgi_karti()
	if bilgi:
		kutu.add_child(bilgi)


## "Biliyor muydun?" kartı: rastgele bir miras alanının kısa bilgisi.
func _bilgi_karti() -> Control:
	var adaylar: Array = []
	for site in ContentDB.heritage_sites:
		if str(site.get("kisa_bilgi", "")).strip_edges() != "":
			adaylar.append(site)
	if adaylar.is_empty():
		return null
	var site: Dictionary = adaylar.pick_random()
	var kart := PanelContainer.new()
	kart.custom_minimum_size = Vector2(620, 0)
	kart.add_theme_stylebox_override("panel", JournalTheme.paper(26, 18))
	var ic := VBoxContainer.new()
	ic.add_theme_constant_override("separation", 6)
	kart.add_child(ic)
	var ust := Label.new()
	ust.text = "Biliyor muydun?  ·  %s" % str(site.get("ad", ""))
	ust.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ust.add_theme_color_override("font_color", JournalTheme.INK_RED)
	ust.add_theme_font_size_override("font_size", 20)
	if JournalTheme.EMPHASIS:
		ust.add_theme_font_override("font", JournalTheme.EMPHASIS)
	ic.add_child(ust)
	var metin := Label.new()
	metin.text = str(site.get("kisa_bilgi", ""))
	metin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	metin.add_theme_color_override("font_color", JournalTheme.INK)
	metin.add_theme_font_size_override("font_size", 18)
	if JournalTheme.BODY:
		metin.add_theme_font_override("font", JournalTheme.BODY)
	ic.add_child(metin)
	return kart
