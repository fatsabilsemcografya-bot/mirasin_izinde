# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# SusluPanel: oyundaki bütün pencere ve düğmelere eski kitap havası verir. Sahnelerde bir şey yapmak gerekmez;
# Hud açılışta SusluPanel.baslat() çağırır. Çerçevenin rengi, yazısı ve boyu olduğu gibi kalır, üstüne:
#   - açık renkli (parşömen) pencerelere kâğıt lekesi, yanık kenar ve köşe süsleri,
#   - koyu yeşil (deri) şeritlere deri dokusu ve dikiş izi,
#   - kahverengi (ahşap) çerçevelere ahşap damarı,
#   - deri ve altın düğmelere ince yaldız çizgi çizilir.
# Bir çerçevede istenmezse: cerceve.set_meta("sussuz", true)
# Resimler: assets/ui/doku_*.png, cerceve_susu.png (araclar/arayuz_dokusu_uret.py)
class_name SusluPanel
extends RefCounted

const KLASOR := "res://assets/ui/"
static var _sus: StyleBoxTexture
static var _yaldiz: StyleBoxFlat


static func baslat(agac: SceneTree) -> void:
	agac.node_added.connect(func(n: Node):
		if n is PanelContainer or n is Panel:
			_bagla(n, _panel_ciz)
		elif n is Button and not n is CheckBox and not n is CheckButton:
			_bagla(n, _dugme_ciz))


static func _bagla(c: Control, ciz: Callable) -> void:
	if not c.has_meta("suslu"):
		c.set_meta("suslu", true)
		c.draw.connect(ciz.bind(c))


static func _doku(ad: String) -> Texture2D:
	return JournalTheme._res(KLASOR + ad + ".png") as Texture2D


static func _panel_ciz(c: Control) -> void:
	var kutu := c.get_theme_stylebox("panel") as StyleBoxFlat
	if kutu == null or c.has_meta("sussuz") or not kutu.draw_center or kutu.bg_color.a < 0.5:
		return
	var renk := kutu.bg_color
	var isik := renk.get_luminance()
	var kenar := float(kutu.border_width_left)
	var ic := Rect2(Vector2.ZERO, c.size).grow(-maxf(kenar, kutu.corner_radius_top_left * 0.3))
	if isik > 0.66 and c.size.x >= 170.0 and c.size.y >= 70.0:
		_dose(c, "doku_parsomen", ic, Color.WHITE)
		if c.size.x >= 260.0 and c.size.y >= 150.0 and _bosluk(c, kutu) >= 22.0:
			if _sus == null:
				_sus = StyleBoxTexture.new()
				_sus.texture = _doku("cerceve_susu")
				_sus.set_texture_margin_all(38)
			c.draw_style_box(_sus, Rect2(Vector2.ZERO, c.size).grow(-kenar * 0.5))
	elif isik < 0.3 and c.size.x >= 110.0 and c.size.y >= 34.0:
		if renk.r > renk.g * 1.15:
			_dose(c, "doku_ahsap", ic, Color(1, 1, 1, 0.45))
		else:
			_dose(c, "doku_deri", ic, Color(1, 1, 1, 0.75))
			if c.size.y <= 90.0:
				_dikis(c, Rect2(Vector2.ZERO, c.size).grow(-kenar - 4.0))


## Yazının çerçeveye uzaklığı. Azsa köşe süsü yazıya değeceği için çizilmez.
static func _bosluk(c: Control, kutu: StyleBoxFlat) -> float:
	var bosluk := kutu.get_margin(SIDE_LEFT)
	for alt in c.get_children():
		if alt is MarginContainer:
			return bosluk + alt.get_theme_constant("margin_left")
	return bosluk if c is PanelContainer else 99.0


static func _dose(c: Control, ad: String, alan: Rect2, renk: Color) -> void:
	var doku := _doku(ad)
	if doku and alan.has_area():
		c.draw_texture_rect(doku, alan, true, renk)


## Şeridin üst ve alt kenarı boyunca altın renkli dikiş.
static func _dikis(c: Control, r: Rect2) -> void:
	for y in [r.position.y, r.end.y]:
		var x := r.position.x + 10.0
		while x < r.end.x - 14.0:
			c.draw_line(Vector2(x, y), Vector2(x + 6.0, y), Color("#d9b271", 0.55), 1.0)
			x += 11.0


static func _dugme_ciz(b: Button) -> void:
	if b.flat or b.disabled or b.has_meta("sussuz") or b.size.x < 64.0 or b.size.y < 32.0:
		return
	var kutu := b.get_theme_stylebox("normal") as StyleBoxFlat
	if kutu == null or not kutu.draw_center or kutu.bg_color.a < 0.5:
		return
	var renk := kutu.bg_color
	var deri := renk.get_luminance() < 0.3 and renk.g > renk.r
	var altin := renk.r > 0.8 and renk.b < 0.6
	if not deri and not altin:
		return
	if _yaldiz == null:
		_yaldiz = StyleBoxFlat.new()
		_yaldiz.draw_center = false
		_yaldiz.set_border_width_all(1)
	_yaldiz.set_corner_radius_all(maxi(2, kutu.corner_radius_top_left - 4))
	_yaldiz.border_color = Color("#e0ba78", 0.5) if deri else Color("#8a5a2b", 0.55)
	b.draw_style_box(_yaldiz, Rect2(Vector2.ZERO, b.size).grow(-4.0))
