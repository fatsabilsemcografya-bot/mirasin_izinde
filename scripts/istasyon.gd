# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Keşif sahnesindeki şehirlerarası toplu taşıma istasyonları.
#  - build_model(): peron, saçaklı bekleme yeri, bilet gişesi, sefer tablosu, tabela ve bekleyen otobüs/tren.
#  - Bilet penceresi (bu sınıfın kendisi, CanvasLayer): gidilebilecek duraklar, araç, gerçek mesafe,
#    yaklaşık süre ve ücret listelenir; seçilen seçeneğin dizini "chosen" sinyaliyle döner (-1 = vazgeç).
# Mesafe miras alanlarının gerçek enlem/boylamından büyük daire formülüyle hesaplanır (oyundaki
# yerleşim sıkıştırılmış olduğundan dünya koordinatı kullanılmaz). Ücretler settings.json →
# heritage_rules.istasyon içinden ayarlanabilir.
class_name Istasyon
extends CanvasLayer

signal chosen(index: int)

const DEFAULTS := {
	"otobus": {"ad": "Şehirlerarası otobüs", "taban": 10, "km_basina": 0.08, "hiz": 70.0, "en_az_km": 0},
	"tren": {"ad": "Tren", "taban": 15, "km_basina": 0.10, "hiz": 110.0, "en_az_km": 120},
}

var title := ""
var subtitle := ""
var options: Array = []   # [{text, detail, price, enabled}]
var _panel: PanelContainer


## Ücret kuralları (ayar dosyası → varsayılan).
static func rule(kind: String) -> Dictionary:
	var r: Dictionary = DEFAULTS[kind].duplicate()
	var custom = ContentDB.heritage_rule("istasyon") if ContentDB.has_method("heritage_rule") else null
	if typeof(custom) == TYPE_DICTIONARY and typeof(custom.get(kind)) == TYPE_DICTIONARY:
		r.merge(custom[kind], true)
	return r


## İki enlem/boylam arası büyük daire uzaklığı (km). Karayolu/demiryolu biraz daha uzun olduğundan ×1.25.
static func road_km(a: Vector2, b: Vector2) -> int:
	var la1 := deg_to_rad(a.y)
	var la2 := deg_to_rad(b.y)
	var dl := deg_to_rad(b.x - a.x)
	var h := sin((la2 - la1) / 2.0) ** 2 + cos(la1) * cos(la2) * sin(dl / 2.0) ** 2
	return roundi(2.0 * 6371.0 * asin(minf(1.0, sqrt(h))) * 1.25)


static func price(kind: String, km: int) -> int:
	var r := rule(kind)
	return int(roundf((float(r["taban"]) + km * float(r["km_basina"])) / 5.0) * 5.0)


static func hours_text(kind: String, km: int) -> String:
	var h := km / float(rule(kind)["hiz"])
	if h < 1.0:
		return "%d dk" % maxi(10, roundi(h * 60.0 / 5.0) * 5)
	return "%.1f saat" % h if h < 10.0 else "%d saat" % roundi(h)


## Bilet penceresini aç; seçilen seçeneğin dizini döner, vazgeçilirse -1.
static func ask(host: Node, title_text: String, subtitle_text: String, opts: Array) -> int:
	var w := Istasyon.new()
	w.title = title_text
	w.subtitle = subtitle_text
	w.options = opts
	host.add_child(w)
	var i: int = await w.chosen
	w.queue_free()
	return i


func _ready() -> void:
	layer = 95
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.03, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.theme = JournalTheme.make_theme()
	_panel.add_theme_stylebox_override("panel", JournalTheme.table(24, 16))
	_panel.custom_minimum_size = Vector2(720, 0)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	var head := Label.new()
	head.text = title
	head.add_theme_font_override("font", JournalTheme.TITLE)
	head.add_theme_font_size_override("font_size", 30)
	head.add_theme_color_override("font_color", JournalTheme.INK_RED)
	box.add_child(head)
	var sub := Label.new()
	sub.text = subtitle
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(670, 0)
	sub.add_theme_font_override("font", JournalTheme.BODY)
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", JournalTheme.INK_SOFT)
	box.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, mini(420, 58 * maxi(1, options.size())))
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	if options.is_empty():
		var none := Label.new()
		none.text = "Şu an gidilebilecek başka durak yok. Yeni miras alanlarının kilidini açtıkça seferler eklenir."
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none.add_theme_font_size_override("font_size", 16)
		none.add_theme_color_override("font_color", JournalTheme.INK)
		list.add_child(none)
	for i in options.size():
		var o: Dictionary = options[i]
		var b := Button.new()
		b.text = "%s\n%s" % [o["text"], o["detail"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 15)
		b.disabled = not bool(o.get("enabled", true))
		b.pressed.connect(func() -> void: chosen.emit(i))
		list.add_child(b)
	var cancel := Button.new()
	cancel.text = "Vazgeç"
	JournalTheme.style_primary(cancel)
	cancel.pressed.connect(func() -> void: chosen.emit(-1))
	box.add_child(cancel)
	_recenter.call_deferred()
	get_viewport().size_changed.connect(_recenter)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		chosen.emit(-1)


func _recenter() -> void:
	_panel.reset_size()
	_panel.position = ((get_viewport().get_visible_rect().size - _panel.size) * 0.5).max(Vector2(8, 8))


# --- 3B istasyon modeli --------------------------------------------------------------------

## Önü +Z. Peron yaklaşık 16 × 7 birim; aracın yanaştığı yol peronun arkasında (−Z).
static func build_model(station_name: String, has_rail: bool) -> Node3D:
	var root := Node3D.new()
	var stone := Color("#c9c2b4")
	var dark := Color("#3e4a52")
	var roof := Color("#8e3b2e")
	# Peron ve kaldırım kenarı
	_box(root, Vector3(16, 0.35, 6), Vector3(0, 0.17, 0), stone, "path")
	_box(root, Vector3(16, 0.4, 0.3), Vector3(0, 0.2, -3.0), Color("#e6d36a"))
	# Araç yolu (asfalt ya da raylar)
	_box(root, Vector3(22, 0.06, 4.5), Vector3(0, 0.03, -5.4), Color("#4d4f50"), "path")
	if has_rail:
		for x in [-0.72, 0.72]:
			_box(root, Vector3(22, 0.12, 0.1), Vector3(0, 0.12, -5.4 + x), Color("#9aa3a8"))
		for k in 22:
			_box(root, Vector3(0.25, 0.06, 2.0), Vector3(-10.5 + k, 0.06, -5.4), Color("#5b4632"))
	# Saçaklı bekleme yeri: direkler + eğimli çatı
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_box(root, Vector3(0.22, 3.2, 0.22), Vector3(x, 1.95, -1.4), dark)
		_box(root, Vector3(0.22, 3.2, 0.22), Vector3(x, 1.95, 1.6), dark)
	var r := _box(root, Vector3(14.5, 0.22, 4.4), Vector3(0, 3.65, 0.1), roof, "roof")
	r.rotation.x = deg_to_rad(-6)
	_box(root, Vector3(14.6, 0.35, 0.15), Vector3(0, 3.4, 2.3), Color("#f1e0b8"))
	# Banklar
	for x in [-4.0, 0.0, 4.0]:
		_box(root, Vector3(2.0, 0.1, 0.5), Vector3(x, 0.85, 0.9), Color("#a4733e"))
		_box(root, Vector3(2.0, 0.5, 0.08), Vector3(x, 1.15, 1.15), Color("#a4733e"))
		for dx in [-0.85, 0.85]:
			_box(root, Vector3(0.08, 0.5, 0.45), Vector3(x + dx, 0.6, 0.9), dark)
	# Bilet gişesi
	_box(root, Vector3(2.6, 2.6, 2.2), Vector3(-9.6, 1.65, 0.6), Color("#e9dcc0"))
	_box(root, Vector3(2.9, 0.25, 2.5), Vector3(-9.6, 3.05, 0.6), roof, "roof")
	var win := _box(root, Vector3(1.4, 0.8, 0.05), Vector3(-9.6, 1.9, 1.72), Color("#9fc4d6"))
	win.material_override = Landmarks.mat(Color("#9fc4d6"), 0.3, true)
	_label(root, "BİLET", Vector3(-9.6, 2.6, 1.74), 48, Color("#30271d"))
	# Sefer tablosu
	_box(root, Vector3(0.12, 2.4, 0.12), Vector3(8.4, 1.4, 1.2), dark)
	var board := _box(root, Vector3(2.2, 1.3, 0.1), Vector3(8.4, 2.4, 1.25), Color("#1d2a30"))
	board.material_override = Landmarks.mat(Color("#1d2a30"), 0.6, true)
	_label(root, "SEFERLER\n→ ŞEHİRLERARASI", Vector3(8.4, 2.4, 1.32), 36, Color("#f3c74f"))
	# Tabela (çatının önünde)
	_label(root, station_name, Vector3(0, 3.42, 2.4), 62, Color("#30271d"), 900)
	# Bekleyen araç
	var vehicle := TravelModels.build("tren" if has_rail else "otobus")
	vehicle.rotation.y = PI / 2.0
	vehicle.position = Vector3(0, 0.15, -5.4)
	var aabb := _aabb(vehicle, Transform3D.IDENTITY)
	var s := 1.0
	if aabb.size.x > 0.01:
		s = clampf((14.0 if has_rail else 10.0) / maxf(aabb.size.x, aabb.size.z), 0.3, 6.0)
	vehicle.scale = Vector3.ONE * s
	root.add_child(vehicle)
	# Görünür direk + ikon (uzaktan seçilsin)
	_box(root, Vector3(0.18, 5.5, 0.18), Vector3(7.6, 2.75, 2.6), dark)
	var sign_bg := _box(root, Vector3(1.4, 1.4, 0.12), Vector3(7.6, 5.4, 2.6), Color("#2e6da4"))
	sign_bg.material_override = Landmarks.mat(Color("#2e6da4"), 0.5, true)
	_label(root, "T" if has_rail else "O", Vector3(7.6, 5.4, 2.69), 110, Color.WHITE)
	return root


static func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, hint := "plain") -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Landmarks.mat(color, 0.85, false, hint)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _label(parent: Node3D, text: String, pos: Vector3, px: int, color: Color, width := 400) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = JournalTheme.font("Bold")
	l.font_size = px
	l.pixel_size = 0.006
	l.modulate = color
	l.outline_size = 0
	l.width = width
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = pos
	parent.add_child(l)
	return l


static func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var t := xf * (n as Node3D).transform if n is Node3D else xf
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var box: AABB = t * (n as MeshInstance3D).mesh.get_aabb()
		out = box
		first = false
	for c in n.get_children():
		var sub := _aabb(c, t)
		if sub.size == Vector3.ZERO:
			continue
		out = sub if first else out.merge(sub)
		first = false
	return out
