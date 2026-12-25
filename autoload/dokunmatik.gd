# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Dokunmatik: telefon ve tablet desteğinin ortak parçası.
#   - Aygıtın telefon/tablet mi, bilgisayar mı olduğunu açılışta bir kez belirler (aktif) ve oyun boyunca
#     değiştirmez. Bilgisayarda dokunmatik kontroller hiç görünmez. Dokunmatik ekranlı dizüstü de
#     bilgisayar sayılır: ekrana dokunmak fareyle tıklamak gibidir, ekran klavyesi ve yürüme çubuğu çıkmaz.
#   - Yazı kutusuna dokununca ekran klavyesini açar (scripts/ekran_klavyesi.gd). Telefonun kendi
#     klavyesi itch.io çerçevesinde güvenilir açılmadığı için oyunun kendi klavyesi kullanılır.
#   - Telefon dik tutulursa "yan çevir" uyarısı gösterir.
#   - Telefonda 3B çözünürlüğü düşürür (akıcı çalışsın, ısınmasın).
# Keşif sahnesindeki yürüme/bakma düğmeleri: scripts/dokunmatik_kumanda.gd
extends CanvasLayer

## Tarayıcıda aygıt türünü anlayan sorgu. Windows ve Chromebook her zaman bilgisayardır, ekranı
## dokunmatik olsa bile. iPad kendini Mac gibi, "masaüstü sitesi" açık Android de Linux gibi tanıtır;
## bunlar parmak sayısıyla ve fare bulunmamasıyla ayırt edilir.
const WEB_SORGUSU := """(function () {
	var n = navigator, u = n.userAgent;
	if (/Windows|CrOS/i.test(u) && !/Phone/i.test(u)) return false;
	if (/Android|iPhone|iPad|iPod/i.test(u)) return true;
	if (/Mac/i.test(u)) return (n.maxTouchPoints || 0) > 1;
	return matchMedia('(pointer: coarse)').matches && !matchMedia('(any-pointer: fine)').matches;
})()"""

## Dokunmatik kontroller (yürüme çubuğu, ekran klavyesi, büyük düğmeler) açık mı? Yalnız telefon ve tablette.
var aktif := false
## Telefon ya da tablet mi? (3B ayrıntıyı düşürmek için kullanılır; aktif ile aynı değerdedir.)
var telefon := false

var _klavye: EkranKlavyesi
var _cevir: Control
var _dik_gec := false
var _tikla := RegEx.create_from_string("tıkla(?![a-zçğıöşü])")   # "tıklayınca" gibi ekli hâllere dokunmaz


func _ready() -> void:
	layer = 110   # Hud uyarısının (100) da üstünde
	process_mode = Node.PROCESS_MODE_ALWAYS
	telefon = OS.has_feature("mobile")
	if OS.has_feature("web"):
		telefon = bool(JavaScriptBridge.eval(WEB_SORGUSU, true))
	aktif = telefon
	if telefon:
		var kok := get_tree().root
		kok.scaling_3d_scale = 0.7
		kok.msaa_3d = Viewport.MSAA_DISABLED
	get_tree().root.size_changed.connect(_yon_denetle)
	get_tree().node_added.connect(func(n: Node): if n is BaseButton: _kaydirilabilir.call_deferred(n))
	_yon_denetle()


func _input(event: InputEvent) -> void:
	# Parmak kalkınca: dokunulan yer bir yazı kutusuysa ekran klavyesini aç.
	if aktif and event is InputEventScreenTouch and not event.pressed and not event.canceled:
		_kutuya_bak.call_deferred(event.position)


## Etrafa bakmak için fareyi oyuna kilitler. Dokunmatikte kilit yoktur (telefon tarayıcıları desteklemez).
func fareyi_yakala() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if aktif else Input.MOUSE_MODE_CAPTURED


## Bilgisayar ya da dokunmatik için yazılmış iki metinden uygun olanı.
func metin(bilgisayar: String, dokunma: String) -> String:
	return dokunma if aktif else bilgisayar


const DEGISIMLER := [
	["Boşluk tuşuna bas (ya da tıkla)", "ekrana dokun"],
	["Boşluk tuşunu (ya da fareyi) basılı tutunca", "Ekrana basılı tutunca"],
	["Acele edersen T tuşu seni", "Acele edersen \"Hedefe git\" düğmesi seni"],
	["T tuşuyla da", "\"Hedefe git\" düğmesiyle de"],
	["Klavyede 1-4 tuşlarıyla da cevaplayabilirsin.", "Cevabına dokun."],
	["orada E ile bilet alabilirsin", "orada \"Bilet al\" düğmesine dokunabilirsin"],
	["WASD veya ok tuşlarıyla yürü, E ile konuş ve T ile sıradaki hedefe git", "sol alttaki çubukla yürü, ekranı sürükleyerek etrafa bak; konuşmak ve hedefe gitmek için düğmelere dokun"],
	["+ düğmesini veya fare tekerleğini kullan", "+ düğmesine dokun"],
]


## Metindeki klavye/fare yönergelerini dokunmatiğe çevirir (bilgisayarda metin aynen kalır).
func uyarla(yazi: String) -> String:
	if aktif:
		for d in DEGISIMLER:
			yazi = yazi.replace(d[0], d[1])
		yazi = _tikla.sub(yazi, "dokun", true)
	return yazi


## Kaydırılan listelerdeki düğmeler parmak sürüklemesini listeye geçirsin; yoksa liste kaymaz.
func _kaydirilabilir(dugme: Variant) -> void:
	if not is_instance_valid(dugme) or dugme.mouse_filter != Control.MOUSE_FILTER_STOP:
		return
	var ust: Node = dugme.get_parent()
	while ust is Control:
		if ust is ScrollContainer:
			dugme.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		ust = ust.get_parent()


# --- Yazı kutuları ---------------------------------------------------------------

func _kutuya_bak(konum: Vector2) -> void:
	if Hud.is_alert_open() or (_klavye != null and _klavye.visible):
		return
	var kutu := get_viewport().gui_get_focus_owner() as LineEdit
	if kutu != null and kutu.editable and kutu.is_visible_in_tree() and kutu.get_global_rect().has_point(konum):
		klavye_ac(kutu)


func klavye_ac(kutu: LineEdit) -> void:
	if _klavye == null:
		_klavye = EkranKlavyesi.new()
		add_child(_klavye)
		move_child(_klavye, 0)
	_klavye.ac(kutu)


# --- Ekranın yönü ------------------------------------------------------------------

func _yon_denetle() -> void:
	var boyut := get_tree().root.size
	var dik := aktif and boyut.y > boyut.x
	if not dik:
		_dik_gec = false
	if dik and not _dik_gec and _cevir == null:
		_cevir_kur()
	if _cevir != null:
		_cevir.visible = dik and not _dik_gec


func _cevir_kur() -> void:
	_cevir = ColorRect.new()
	(_cevir as ColorRect).color = Color("#17403e")
	_cevir.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cevir.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_cevir)
	var kutu := VBoxContainer.new()
	kutu.set_anchors_preset(Control.PRESET_FULL_RECT)
	kutu.alignment = BoxContainer.ALIGNMENT_CENTER
	kutu.add_theme_constant_override("separation", 40)
	kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cevir.add_child(kutu)
	for satir in [["Telefonu yan çevir", 110, JournalTheme.TITLE], ["Oyun yatay ekranda oynanır.", 60, JournalTheme.BODY]]:
		var l := Label.new()
		l.text = satir[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", satir[2])
		l.add_theme_font_size_override("font_size", satir[1])
		l.add_theme_color_override("font_color", JournalTheme.BRASS)
		kutu.add_child(l)
	var gec := Button.new()
	gec.text = "Böyle devam et"
	gec.custom_minimum_size = Vector2(560, 130)
	gec.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gec.focus_mode = Control.FOCUS_NONE
	gec.add_theme_font_size_override("font_size", 52)
	JournalTheme.style_primary(gec)
	gec.pressed.connect(func():
		_dik_gec = true
		_cevir.hide())
	kutu.add_child(gec)
