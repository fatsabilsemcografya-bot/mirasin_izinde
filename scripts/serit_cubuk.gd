# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# SeritCubuk: tarihî şerit görünümlü yükleme çubuğu. İki ucu rulo yapılmış bir parşömen şeridin
# üstüne, yükleme ilerledikçe kilim deseni dokunur. value 0-100 arasıdır (ProgressBar gibi).
# Görseller: assets/ui/serit_*.png (araclar/logo_ve_serit_uret.py üretir). Web sürümünde oyun
# inerken görünen aynı şerit export_presets.cfg içindeki "html/head_include" kısmındadır.
class_name SeritCubuk
extends ProgressBar

const KILIM := "res://assets/ui/serit_kilim.png"
const PARSOMEN := "res://assets/ui/serit_parsomen.png"
const UC := "res://assets/ui/serit_ucu.png"


func _init(genislik := 420.0, yukseklik := 40.0) -> void:
	custom_minimum_size = Vector2(genislik, yukseklik)
	show_percentage = false
	min_value = 0.0
	max_value = 100.0
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for durum in ["background", "fill"]:
		add_theme_stylebox_override(durum, StyleBoxEmpty.new())


func _draw() -> void:
	var kilim := JournalTheme._res(KILIM) as Texture2D
	var parsomen := JournalTheme._res(PARSOMEN) as Texture2D
	var uc := JournalTheme._res(UC) as Texture2D
	if kilim == null or parsomen == null or uc == null:
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * ratio, size.y)), JournalTheme.BRASS)
		return
	var uc_en := size.y * uc.get_width() / uc.get_height()
	var bant := Rect2(uc_en * 0.5, size.y * 0.17, size.x - uc_en, size.y * 0.66)
	draw_rect(Rect2(bant.position + Vector2(0, 3), bant.size), Color(0, 0, 0, 0.3))
	_dose(parsomen, bant, bant.size.x)
	var dolu := bant.size.x * ratio
	_dose(kilim, bant, dolu)
	if ratio > 0.0 and ratio < 1.0:
		draw_rect(Rect2(bant.position.x + dolu - 1.5, bant.position.y, 3, bant.size.y), JournalTheme.BRASS)
	draw_texture_rect(uc, Rect2(0, 0, uc_en, size.y), false)
	draw_texture_rect(uc, Rect2(size.x - uc_en, 0, uc_en, size.y), false)


## Dokuyu şerit boyunca yan yana dizer; son parça tam genişlikte kesilir.
func _dose(doku: Texture2D, bant: Rect2, genislik: float) -> void:
	var olcek := bant.size.y / doku.get_height()
	var adim := doku.get_width() * olcek
	var x := 0.0
	while x < genislik:
		var w := minf(adim, genislik - x)
		draw_texture_rect_region(doku, Rect2(bant.position + Vector2(x, 0), Vector2(w, bant.size.y)), Rect2(0, 0, w / olcek, doku.get_height()))
		x += adim
