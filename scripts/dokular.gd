# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Dokular: yapılara gerçekçi yüzey dokusu (taş, tuğla, kiremit, sıva, mermer, ahşap, toprak,
# taş döşeme) giydirir. Dokular assets/dokular/ içindedir; araclar/doku_uret.py ile SIFIRDAN
# ya da Poly Haven fotoğraflarından (CC0) araclar/arayuz_dokusu_uret.py ile hazırlanmıştır. Dokular gri tonludur; yapının rengiyle çarpılır.
# Hangi rengin hangi dokuyu alacağına kind_for() karar verir. Doku kapatmak için:
# data/settings.json → heritage_rules → "realistic_textures": false
class_name Dokular
extends RefCounted

static var enabled := true
static var _cache: Dictionary = {}

## Doku başına ölçek: büyük sayı = daha sık tekrar (daha küçük taş/tuğla).
const SCALE := {
	"tas": 0.22, "tugla": 0.34, "kiremit": 0.24, "siva": 0.16, "mermer": 0.12,
	"ahsap": 0.5, "toprak": 0.16, "kaldirim": 0.26, "cimen": 0.035,
}
const NORMAL_STRENGTH := {
	"tas": 0.8, "tugla": 0.8, "kiremit": 0.9, "siva": 0.4, "ahsap": 0.6, "toprak": 0.5, "kaldirim": 0.9,
}


static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		var path := "res://assets/dokular/%s.jpg" % name
		if not ResourceLoader.exists(path):
			path = "res://assets/dokular/%s.png" % name
		_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[name]


## Renge (ve kullanıldığı yere) göre doku adı; "" = dokusuz (pencere, su, yaprak, cam...).
## hint: "roof" (çatı/kubbe/külah), "floor" (meydan zemini), "path" (patika), "plain" (dokusuz).
static func kind_for(c: Color, hint := "") -> String:
	if c.a < 1.0 or hint == "plain":
		return ""
	if hint == "path":
		return "toprak"
	var h := c.h
	var s := c.s
	var v := c.v
	if v < 0.28:
		return ""                       # koyu pencere, kapı boşluğu
	if h > 0.2 and h < 0.75 and s > 0.15:
		return ""                       # yeşil (bitki), mavi (su, cam)
	if hint == "floor":
		return "kaldirim" if s < 0.45 else "toprak"
	var reddish := (h < 0.075 or h > 0.95) and s > 0.35
	if hint == "roof":
		if reddish:
			return "kiremit"
		if s < 0.12 and v > 0.85:
			return "mermer"
		return "tas" if s < 0.5 else "siva"
	if reddish:
		# Landmarks.TUGLA rengi ve koyu kırmızılar tuğla; diğer kırmızımsı duvarlar
		# (ör. Alhambra'nın sıkıştırılmış toprak duvarları) sıva dokusu alır.
		var brick := Color(0.72, 0.39, 0.27)
		var near := absf(c.r - brick.r) + absf(c.g - brick.g) + absf(c.b - brick.b) < 0.05
		return "tugla" if near or v < 0.6 else "siva"
	if s < 0.1 and v > 0.86:
		return "mermer"
	if h >= 0.04 and h <= 0.12 and s > 0.35 and v < 0.6:
		return "ahsap"
	if s < 0.42:
		return "tas"
	return "siva"


## Malzemeye dokuyu dünya koordinatlı (UV gerektirmeyen) üç yönlü izdüşümle giydirir.
static func apply(m: StandardMaterial3D, kind: String) -> void:
	if not enabled or kind == "":
		return
	var t := tex(kind)
	if t == null:
		return
	m.albedo_texture = t
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE * float(SCALE.get(kind, 0.2))
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if kind == "cimen" and tex("cimen_ince") != null:
		# Uzaktan bakınca lekeler (cimen), yakından bakınca yaprak ayrıntısı (cimen_ince) görünür.
		m.detail_enabled = true
		m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		m.detail_albedo = tex("cimen_ince")
		m.uv2_triplanar = true
		m.uv2_world_triplanar = true
		m.uv2_scale = Vector3.ONE * 0.3
	var c := m.albedo_color * 1.12           # doku ortalaması ~0.88; rengi korumak için
	m.albedo_color = Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0), m.albedo_color.a)
	var n := tex(kind + "_n")
	if n != null and NORMAL_STRENGTH.has(kind):
		m.normal_enabled = true
		m.normal_texture = n
		m.normal_scale = float(NORMAL_STRENGTH[kind])
