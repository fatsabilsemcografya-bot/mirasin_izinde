# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# DokunmatikKumanda: 3D keşif sahnesinin telefon/tablet kumandası.
#   Sol alt: yürüme çubuğu (sonuna kadar itince koşar). Ekranın geri kalanı: sürükleyince etrafa bakılır,
#   kısa dokunuş farenin tıklaması gibidir (pano, tezgâh). Sağ alt: duruma göre değişen düğmeler.
# Çoklu dokunuş için düğmeler Button değil, burada çizilir: bir parmak yürürken öbürü bakabilir ya da basabilir.
# Düğme listesini sahne verir: {"id", "yazi", "yer" (sağ alt köşeden uzaklık), "r", "ana"}.
class_name DokunmatikKumanda
extends Control

signal basildi(id: String)
signal dokunuldu(konum: Vector2)
signal bakildi(fark: Vector2)

const CUBUK_R := 92.0
const CUBUK_YER := Vector2(170, -150)   # sol alt köşeden
const KOSMA := 0.92
const DOKUNMA_PAY := 14.0

## Yürüme yönü (-1..1; y aşağı = geri).
var yon := Vector2.ZERO
var kos := false
var dugmeler: Array = []:
	set(deger):
		if deger != dugmeler:
			dugmeler = deger
			queue_redraw()

var _cubuk_parmak := -1
var _cubuk_merkez := Vector2.ZERO
var _bak: Dictionary = {}      # parmak -> {"ilk", "oynadi", "zaman"}
var _basili: Dictionary = {}   # parmak -> düğme id


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	resized.connect(queue_redraw)
	visibility_changed.connect(birak)


## Bütün parmakları bırakır (pencere açılınca yürüme sürüp gitmesin).
func birak() -> void:
	_cubuk_parmak = -1
	yon = Vector2.ZERO
	kos = false
	_bak.clear()
	_basili.clear()
	queue_redraw()


func _yer(d: Dictionary) -> Vector2:
	return size + (d["yer"] as Vector2)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_parmak_kondu(event.index, event.position)
		else:
			_parmak_kalkti(event.index, event.position, event.canceled)
		accept_event()
	elif event is InputEventScreenDrag:
		if event.index == _cubuk_parmak:
			_cubuk(event.position)
		elif _bak.has(event.index):
			var b: Dictionary = _bak[event.index]
			if not b["oynadi"] and event.position.distance_to(b["ilk"]) > DOKUNMA_PAY:
				b["oynadi"] = true
			if b["oynadi"]:
				bakildi.emit(event.relative)
		accept_event()


func _parmak_kondu(parmak: int, konum: Vector2) -> void:
	for d in dugmeler:
		if konum.distance_to(_yer(d)) <= float(d["r"]) + 8.0:
			_basili[parmak] = d["id"]
			queue_redraw()
			basildi.emit(str(d["id"]))
			return
	if _cubuk_parmak < 0 and konum.x < size.x * 0.4 and konum.y > size.y * 0.42:
		_cubuk_parmak = parmak
		_cubuk_merkez = konum
		_cubuk(konum)
		return
	_bak[parmak] = {"ilk": konum, "oynadi": false, "zaman": Time.get_ticks_msec()}


func _parmak_kalkti(parmak: int, konum: Vector2, iptal: bool) -> void:
	if parmak == _cubuk_parmak:
		_cubuk_parmak = -1
		yon = Vector2.ZERO
		kos = false
	elif _bak.has(parmak):
		var b: Dictionary = _bak[parmak]
		_bak.erase(parmak)
		if not iptal and not b["oynadi"] and Time.get_ticks_msec() - int(b["zaman"]) < 500:
			dokunuldu.emit(konum)
	_basili.erase(parmak)
	queue_redraw()


func _cubuk(konum: Vector2) -> void:
	var v := (konum - _cubuk_merkez) / CUBUK_R
	kos = v.length() >= KOSMA
	yon = v.limit_length(1.0) if v.length() > 0.15 else Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var tutuyor := _cubuk_parmak >= 0
	var m := _cubuk_merkez if tutuyor else Vector2(0, size.y) + CUBUK_YER
	draw_circle(m, CUBUK_R, Color(0.08, 0.2, 0.19, 0.45 if tutuyor else 0.32))
	draw_arc(m, CUBUK_R, 0, TAU, 48, Color(JournalTheme.BRASS, 0.95 if kos else 0.6), 6.0 if kos else 3.0, true)
	draw_circle(m + yon * CUBUK_R * 0.75, 40.0, Color(JournalTheme.BRASS, 0.85 if tutuyor else 0.6))
	if not tutuyor:
		_yazi("Yürü", m, 22, JournalTheme.INK)
	for d in dugmeler:
		var p := _yer(d)
		var r := float(d["r"])
		var ana := bool(d.get("ana", false))
		var basik := _basili.values().has(d["id"])
		var zemin := Color("#f0c776") if ana else Color("#1e4c4a")
		if basik:
			zemin = zemin.lightened(0.25)
		draw_circle(p + Vector2(0, 3), r, Color(0, 0, 0, 0.3))
		draw_circle(p, r, Color(zemin, 0.94 if ana else 0.86))
		draw_arc(p, r, 0, TAU, 48, Color("#8a5a2b") if ana else Color("#bd8c51"), 3.0, true)
		_yazi(str(d["yazi"]), p, 25 if ana else 20, JournalTheme.INK if ana else JournalTheme.BRASS)


func _yazi(t: String, orta: Vector2, px: int, renk: Color) -> void:
	var f := JournalTheme.EMPHASIS
	var satirlar := t.split("\n")
	var sy := f.get_height(px) * 0.86
	for i in satirlar.size():
		var w := f.get_string_size(satirlar[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var y := orta.y + (i - (satirlar.size() - 1) / 2.0) * sy + (f.get_ascent(px) - f.get_descent(px)) / 2.0
		draw_string(f, Vector2(orta.x - w / 2.0, y), satirlar[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, renk)
