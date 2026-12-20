# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Öğrenci listesindeki Afrika ve Asya miras alanlarının alana özgü minyatür modelleri.
# Her işlev alanın en tanınır öğesini gösterir (ör. Ebu Simbel'in oturan dev heykelleri, Lalibela'nın
# haç biçimli kaya kilisesi, Itsukushima'nın sudaki torii kapısı). Oranlar sadeleştirilmiştir.
extends RefCounted

const K = preload("res://scripts/miras_kit.gd")


# --- MISIR ------------------------------------------------------------------------

## Antik Teb (Luksor/Karnak): pilon kapısı, dikilitaşlar, sfenks yolu ve hipostil salon sütunları.
func build_unesco_87(b: Landmarks) -> void:
	var stone := Color("#d6b98a")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#d9c08f"))
	for side in [-1.0, 1.0]:
		var pylon := b.box(Vector3(6.0, 8.0, 2.4), Vector3(side * 4.2, 0, 3.5), stone, 0, true)
	b.opening(1.8, 4.0, Vector3(0, 0, 4.72))
	b.box(Vector3(2.4, 5.0, 2.4), Vector3(0, 0, 3.5), stone)
	for x in [-2.0, 2.0]:
		K.obelisk(b, Vector3(x, 0, 6.6), 8.5, Color("#c9a27a"))
	for k in 5:
		for side in [-1.0, 1.0]:
			var p := Vector3(side * 2.2, 0, 8.0 + k * 0.9)
			b.box(Vector3(0.6, 0.5, 0.8), p, stone)
			b.box(Vector3(0.4, 0.5, 0.35), p + Vector3(0, 0.5, 0.25), stone)
	for i in 5:
		for j in 3:
			var p := Vector3(-4.0 + i * 2.0, 0, -1.5 - j * 2.4)
			b.cyl(0.62, 0.55, 6.0, p, stone.darkened(0.04), 12, true)
			b.cyl(0.85, 0.62, 0.6, p + Vector3.UP * 6.0, stone, 12)
	b.box(Vector3(11, 0.6, 8), Vector3(0, 6.6, -4), stone.darkened(0.06))


## Tarihî Kahire: kubbeler ve ince minarelerle dolu ortaçağ şehri, Sultan Hasan Camii.
func build_unesco_89(b: Landmarks) -> void:
	var r := K.rng_for("kahire")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#cdb48e"))
	var stone := Color("#d8c3a0")
	b.box(Vector3(10, 7.0, 8), Vector3(-2, 0, -3), stone, 0, true)
	K.domed(b, Vector3(-2, 7, -6), 5.0, 2.0, 2.6, stone, Color("#b8a385"), 1.3)
	K.minaret(b, Vector3(-6.5, 0, -6.5), 14.0, stone, false, stone)
	K.minaret(b, Vector3(2.5, 0, -6.5), 11.0, stone, false, stone)
	b.opening(2.0, 5.0, Vector3(-2, 0, 1.06))
	K.town(b, r, 10, Vector3(3, 0, 5), Vector2(16, 8), Color("#cfae86"), stone, true, 1.8, 3.4, Rect2(-8, -8, 12, 10))
	for k in 3:
		K.domed(b, Vector3(-9 + k * 9.0, 0, 9), 2.4, 2.2, 1.2, stone, stone.darkened(0.12), 1.1)


## Ebu Mina: erken Hristiyan hac şehri kalıntıları; bazilika temelleri ve sütun dipleri.
func build_unesco_90(b: Landmarks) -> void:
	var r := K.rng_for("ebumina")
	var col := Color("#d4c09a")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#dcc99f"))
	for z in [-7.0, 3.0]:
		b.box(Vector3(14, 0.9, 0.7), Vector3(0, 0, z), col, 0, true)
	for x in [-7.0, 7.0]:
		b.box(Vector3(0.7, 0.9, 10), Vector3(x, 0, -2), col, 0, true)
	for i in 6:
		for side in [-1.0, 1.0]:
			b.cyl(0.35, 0.3, r.randf_range(0.6, 2.4), Vector3(-5 + i * 2.0, 0, -2 + side * 2.0), Landmarks.MERMER, 10, true)
	b.cyl(2.6, 2.6, 0.9, Vector3(0, 0, 6.5), col, 8, true)
	K.ruins(b, r, 10, Vector3(0, 0, 8), Vector2(20, 5), col, Rect2(-3, 4, 6, 5))


## Azize Katerina Manastırı: Sina Dağı eteğinde kalın surlu manastır, bazilika çan kulesi.
func build_unesco_954(b: Landmarks) -> void:
	var rock := Color("#a9715a")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#c69a72"))
	K.mountain(b, Vector3(-6, 0, -8), 6.0, 13.0, rock)
	K.mountain(b, Vector3(6, 0, -9), 6.5, 15.0, rock.darkened(0.08))
	var wall := Color("#c2a581")
	for p in [[Vector3(-5, 0, 5), Vector3(5, 0, 5)], [Vector3(5, 0, 5), Vector3(5, 0, -3)], [Vector3(5, 0, -3), Vector3(-5, 0, -3)], [Vector3(-5, 0, -3), Vector3(-5, 0, 5)]]:
		K.wall_line(b, p[0], p[1], 5.0, 1.2, wall, false)
	b.box(Vector3(3.4, 5.5, 5), Vector3(0, 0, 1), wall.lightened(0.05))
	b.roof(Vector3(3.6, 1.2, 5.2), Vector3(0, 5.5, 1), K.SLATE, 0)
	K.tower(b, Vector3(1.6, 0, 3.4), 1.3, 8.0, wall.lightened(0.05), "pyramid", K.SLATE)
	K.minaret(b, Vector3(-3, 0, 0), 7.0, Color("#e3d2b4"), true, Color("#e3d2b4"), 0.4)


## Vadi'l-Hitan (Balinalar Vadisi): çölde bacaklı ilk balinaların fosil iskeleti, rüzgârın oyduğu kayalar.
func build_unesco_1186(b: Landmarks) -> void:
	var r := K.rng_for("hitan")
	b.floor_disc(12.5, Color("#e2c99a"))
	for k in 5:
		var p := Vector3(r.randf_range(-9, 9), 0, r.randf_range(-9, -3))
		K.rock(b, p, r.randf_range(1.4, 2.4), r.randf_range(2.5, 5.0), Color("#c9a77a"), 7)
		b.cyl(r.randf_range(1.6, 2.6), r.randf_range(1.4, 2.0), 0.8, p + Vector3.UP * 4.0, Color("#b8956a"), 7)
	var bone := Color("#f1ead8")
	for k in 22:
		var t := float(k) / 21.0
		var p := Vector3(-8 + t * 15.0, 0.25 + sin(t * PI) * 0.4, 4.0 + sin(t * 4.0) * 0.6)
		b.ball(0.32 - t * 0.12, p, bone)
		if k > 3 and k < 15:
			for side in [-1.0, 1.0]:
				var rib := b.box(Vector3(0.08, 0.08, 1.3 - abs(t - 0.4)), p + Vector3(0, 0.1, side * 0.6), bone)
				rib.rotation_degrees.x = side * 30
	b.box(Vector3(1.4, 0.5, 0.8), Vector3(-9, 0.1, 4.0), bone)


## Ebu Simbel ve Nübye anıtları: kayaya oyulmuş tapınak, cephede dört dev oturan heykel.
func build_unesco_88(b: Landmarks) -> void:
	var rock := Color("#c99c6c")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#dcc08f"))
	K.water(b, Vector2(24, 5), Vector3(0, 0, 9.5), Color("#3f8fb0"))
	b.box(Vector3(22, 12, 6), Vector3(0, 0, -6), rock.darkened(0.05), 0, true)
	b.box(Vector3(16, 11, 1.4), Vector3(0, 0, -2.4), rock, 0, true)
	for i in 4:
		var x := -6.0 + i * 4.0
		if i == 1 or i == 2:
			x += (1.0 if i == 2 else -1.0) * 0.6
		K.figure(b, Vector3(x, 0, -1.2), 8.5, Color("#d4a877"), true)
		b.box(Vector3(1.6, 1.4, 1.0), Vector3(x, 8.0, -1.4), Color("#d4a877"))
	b.opening(1.6, 3.2, Vector3(0, 0, -1.65))


# --- KENYA ------------------------------------------------------------------------

## Fort Jesus (Mombasa): Portekizlilerin 1593'te yaptığı, kuşbakışı insan biçimli kale.
func build_unesco_1295(b: Landmarks) -> void:
	var col := Color("#d9a06b")
	K.water(b, Vector2(24, 6), Vector3(0, 0, 9))
	b.floor_rect(Vector2(24, 18), Vector3(0, 0, -3), Color("#c9b48a"))
	K.wall_line(b, Vector3(-5, 0, 4), Vector3(5, 0, 4), 5.0, 1.2, col, true)
	K.wall_line(b, Vector3(-5, 0, -6), Vector3(5, 0, -6), 5.0, 1.2, col, true)
	K.wall_line(b, Vector3(-5, 0, -6), Vector3(-5, 0, 4), 5.0, 1.2, col, true)
	K.wall_line(b, Vector3(5, 0, -6), Vector3(5, 0, 4), 5.0, 1.2, col, true)
	for c in [Vector3(-6, 0, 5), Vector3(6, 0, 5), Vector3(-6, 0, -7), Vector3(6, 0, -7)]:
		b.cyl(2.2, 2.2, 5.2, c, col, 4, true).rotation_degrees.y = 45
	b.box(Vector3(3, 6, 3), Vector3(0, 0, 5.5), col.darkened(0.06), 0, true)
	b.opening(1.2, 2.6, Vector3(0, 0, 7.06))
	b.cyl(0.25, 0.25, 2.4, Vector3(-2, 5.0, 4.6), K.BASALT, 8).rotation_degrees.x = 90
	b.cyl(0.25, 0.25, 2.4, Vector3(2, 5.0, 4.6), K.BASALT, 8).rotation_degrees.x = 90


## Büyük Rift Vadisi gölleri: Nakuru, Bogoria, Elmenteita; pembe flamingo sürüleri, kaplıcalar.
func build_unesco_1060(b: Landmarks) -> void:
	var r := K.rng_for("rift")
	b.floor_disc(12.5, Color("#b5a46c"))
	K.water_disc(b, 7.0, Vector3(0, 0, 1), Color("#6a9a8f"))
	for k in 40:
		var a := r.randf() * TAU
		var d := r.randf_range(4.5, 6.8)
		var p := Vector3(cos(a) * d, 0.05, 1 + sin(a) * d)
		b.cyl(0.03, 0.03, 0.6, p, Color("#d77a88"), 4)
		b.ball(0.18, p + Vector3.UP * 0.7, Color("#f19aa8"))
	for side in [-1.0, 1.0]:
		b.box(Vector3(4, 5, 24), Vector3(side * 11, 0, 0), Color("#8b7a55"), 0, true)
	K.forest(b, r, 8, Vector3(0, 0, -9), Vector2(16, 3), "akasya", 2.5, 3.5)
	for k in 3:
		var steam := b.ball(0.6, Vector3(-4 + k * 1.2, 1.2 + k * 0.4, -4), Color(1, 1, 1, 0.5))


## Lamu Eski Şehri: Svahili taş evleri, dar sokaklar, ahşap oymalı kapılar ve yelkenli dhow tekneleri.
func build_unesco_1055(b: Landmarks) -> void:
	var r := K.rng_for("lamu")
	K.water(b, Vector2(24, 7), Vector3(0, 0, 8.5))
	b.floor_rect(Vector2(24, 17), Vector3(0, 0, -3.5), Color("#d6c6a4"))
	K.town(b, r, 16, Vector3(0, 0, -3), Vector2(22, 12), Color("#efe7d6"), K.WHITE, true, 2.2, 3.8)
	K.minaret(b, Vector3(4, 0, -5), 8.0, K.WHITE, false, K.WHITE)
	for k in 2:
		var x := -5.0 + k * 8.0
		b.box(Vector3(1.2, 0.6, 4.5), Vector3(x, 0, 9), K.WOOD)
		b.cyl(0.08, 0.08, 4.0, Vector3(x, 0.6, 9.4), K.WOOD, 6)
		var sail := b.cyl(1.8, 0.0, 3.2, Vector3(x + 0.1, 1.2, 9.0), Color("#efe6d2"), 3)
		sail.scale = Vector3(0.1, 1, 1)
	K.forest(b, r, 4, Vector3(0, 0, 3.5), Vector2(22, 1), "palmiye", 3.5, 5.0)


## Kenya Dağı: Afrika'nın ikinci yüksek dağı; Ekvator'da olmasına rağmen karlı zirve, orman kuşakları.
func build_unesco_800(b: Landmarks) -> void:
	var r := K.rng_for("kenyadagi")
	b.floor_disc(12.5, Color("#5f8445"))
	b.cyl(9.5, 6.0, 4.0, Vector3(0, 0, -2), Color("#4d6e3a"), 10, true)
	b.cyl(6.0, 2.6, 5.0, Vector3(0, 4, -2), Color("#7a7a62"), 9)
	K.rock(b, Vector3(-0.6, 9, -2), 1.8, 3.6, Color("#55524d"), 6)
	K.rock(b, Vector3(1.0, 9, -1.4), 1.2, 4.6, Color("#55524d"), 6)
	b.cone(1.0, 1.6, Vector3(1.0, 13.6, -1.4), K.SNOW, 6)
	b.cone(1.5, 1.2, Vector3(-0.6, 12.6, -2), K.SNOW, 6)
	K.forest(b, r, 26, Vector3(0, 0, 3), Vector2(22, 14), "yuvarlak", 2.2, 3.6, Rect2(-7, -9, 14, 13))


## Kutsal Mijikenda Kaya Ormanları: sık kıyı ormanı içinde açıklık, kutsal köy girişi ve totem direkleri.
func build_unesco_1231(b: Landmarks) -> void:
	var r := K.rng_for("kaya")
	b.floor_disc(12.5, Color("#5c7a3c"))
	K.forest(b, r, 40, Vector3.ZERO, Vector2(24, 24), "yuvarlak", 3.0, 5.5, Rect2(-4, -4, 8, 12))
	b.floor_disc(4.0, Color("#a98a5c"))
	for k in 6:
		var a := TAU * k / 6.0
		var p := Vector3(cos(a) * 3.0, 0, sin(a) * 3.0)
		b.box(Vector3(0.35, 2.2, 0.2), p, Color("#6a4628"), -rad_to_deg(a), true)
		b.ball(0.2, p + Vector3.UP * 2.3, Color("#6a4628"))
	b.box(Vector3(3, 2.0, 3), Vector3(0, 0, -1.2), Color("#a4865c"), 0, true)
	b.cone(2.5, 2.2, Vector3(0, 2.0, -1.2), Color("#b89a5c"), 10)


## Thimlich Ohinga: harçsız kuru taş duvarlarla çevrili yuvarlak yerleşim (MÖ 15. yy sonrası).
func build_unesco_1450(b: Landmarks) -> void:
	var r := K.rng_for("thimlich")
	b.floor_disc(12.5, Color("#8d9c5c"))
	var stone := Color("#8c857a")
	for k in 32:
		var a := TAU * k / 32.0
		if k == 8:
			continue
		var seg := b.box(Vector3(1.6, 2.4, 1.0), Vector3(cos(a) * 7.8, 0, sin(a) * 7.8), stone.lerp(stone.lightened(0.15), r.randf()), 0, true)
		seg.rotation.y = -a + PI / 2.0
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var p := Vector3(cos(a) * 3.6, 0, sin(a) * 3.6)
		b.cyl(1.6, 1.6, 1.4, p, stone, 14, true)
		b.cone(1.8, 1.6, p + Vector3.UP * 1.4, Color("#b99d62"), 12)
	K.forest(b, r, 6, Vector3(0, 0, -10), Vector2(20, 3), "akasya", 2.5, 3.5)


# --- FAS --------------------------------------------------------------------------

## Fez Medinası: dar sokaklı yoğun şehir, Kairaouine Camii'nin yeşil kiremitli avlusu, deri boyahaneleri.
func build_unesco_170(b: Landmarks) -> void:
	var r := K.rng_for("fez")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#c9ab83"))
	K.town(b, r, 20, Vector3(0, 0, 0), Vector2(22, 22), Color("#d8bd94"), K.WHITE, true, 2.0, 3.6, Rect2(-4, 1, 9, 7))
	b.box(Vector3(8, 3.0, 6), Vector3(0.5, 0, 4.5), Color("#e6d4b2"), 0, true)
	for x in [-2.5, 0.5, 3.5]:
		b.roof(Vector3(2.4, 1.0, 6.0), Vector3(x, 3.0, 4.5), Color("#2f7a55"), 0)
	K.minaret(b, Vector3(-3, 0, 2), 9.0, Color("#e6d4b2"), true, Color("#2f7a55"), 0.6)
	for k in 9:
		var c: Color = [Color("#c43c2f"), Color("#e0b040"), Color("#7a4d2a"), Color("#c47c3a"), Color("#4f7f9f")][k % 5]
		b.cyl(0.6, 0.6, 0.3, Vector3(-8 + (k % 3) * 1.4, 0, -7 + int(k / 3) * 1.4), K.WHITE, 10)
		K.water_disc(b, 0.5, Vector3(-8 + (k % 3) * 1.4, 0.26, -7 + int(k / 3) * 1.4), c)


## Marakeş Medinası: Kutubiye Camii minaresi (kare gövde, kubbecik), Cemaa el-Fna meydanı.
func build_unesco_331(b: Landmarks) -> void:
	var r := K.rng_for("marakes")
	var red := Color("#c47a55")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#d39a72"))
	b.box(Vector3(2.6, 13.0, 2.6), Vector3(-4, 0, -3), red, 0, true)
	b.box(Vector3(2.8, 0.3, 2.8), Vector3(-4, 10.5, -3), K.TURQUOISE)
	b.box(Vector3(1.4, 2.2, 1.4), Vector3(-4, 13, -3), red)
	for k in 3:
		b.ball(0.35 - k * 0.08, Vector3(-4, 15.6 + k * 0.6, -3), K.GOLD)
	b.box(Vector3(8, 3, 6), Vector3(1.5, 0, -5), red.lightened(0.08), 0, true)
	b.floor_rect(Vector2(12, 8), Vector3(2, 0, 5), Color("#e6c39a"))
	for k in 8:
		var p := Vector3(-2 + (k % 4) * 2.6, 0, 3.5 + int(k / 4) * 3.0)
		b.box(Vector3(1.5, 1.6, 1.5), p, Color("#efe4d0"))
		b.roof(Vector3(1.7, 0.4, 1.7), p + Vector3.UP * 1.6, [Color("#c43c2f"), Color("#e0b040"), Color("#3f7f9f")][k % 3], 0)
	K.town(b, r, 8, Vector3(-6, 0, 6), Vector2(10, 10), red, red, true, 2.0, 3.2, Rect2(-3, 0, 12, 10))
	K.forest(b, r, 5, Vector3(7, 0, -9), Vector2(10, 4), "palmiye", 3.5, 5.0)


## Ait-Ben-Haddou: Atlas Dağları eteğinde kerpiç ksar; kuleli kerpiç evler tepeye doğru basamaklanır.
func build_unesco_444(b: Landmarks) -> void:
	var r := K.rng_for("aitbenhaddou")
	var mud := Color("#b77a4f")
	b.floor_disc(12.5, Color("#c59466"))
	b.cyl(9.0, 4.0, 6.0, Vector3(0, 0, -4), Color("#a87650"), 10, true)
	for k in 12:
		var a := r.randf() * TAU
		var d := r.randf_range(4.0, 8.0)
		var p := Vector3(cos(a) * d, 0, -1 + sin(a) * d * 0.6)
		if p.z < -6:
			continue
		var h := r.randf_range(3.0, 5.5)
		b.box(Vector3(2.4, h, 2.4), p, mud.lerp(mud.lightened(0.15), r.randf()), r.randf_range(-8, 8), true)
		for c in 4:
			var off := Vector3((c % 2 - 0.5) * 2.0, h, (int(c / 2) - 0.5) * 2.0)
			b.box(Vector3(0.5, 0.8, 0.5), p + off, mud.darkened(0.05))
	b.box(Vector3(2.4, 3.0, 2.4), Vector3(0, 6.0, -4), mud.darkened(0.08))
	K.water(b, Vector2(24, 2.4), Vector3(0, 0, 10))
	K.forest(b, r, 5, Vector3(0, 0, 8), Vector2(20, 1.5), "palmiye", 3.0, 4.5)


## Meknes: Bab Mansur kapısı (yeşil çinili büyük kapı) ve uzun surlar.
func build_unesco_793(b: Landmarks) -> void:
	var r := K.rng_for("meknes")
	var wall := Color("#c99a6c")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#d0ae84"))
	K.wall_line(b, Vector3(-12, 0, 2), Vector3(12, 0, 2), 5.0, 1.6, wall, true)
	b.box(Vector3(10, 8.0, 3.0), Vector3(0, 0, 3), wall.lightened(0.05), 0, true)
	b.box(Vector3(9.2, 6.8, 0.1), Vector3(0, 0.6, 4.55), Color("#3f7f6a"))
	b.opening(3.0, 5.6, Vector3(0, 0, 4.62))
	for x in [-3.8, 3.8]:
		b.box(Vector3(1.6, 7.0, 3.6), Vector3(x, 0, 3.2), wall, 0, true)
		b.cyl(0.35, 0.35, 5.0, Vector3(x * 0.72, 0, 4.7), Landmarks.MERMER, 10)
	b.crenels(10, 8.0, Vector3(0, 0, 3), wall, 0, 3.0)
	K.town(b, r, 10, Vector3(0, 0, -6), Vector2(22, 9), Color("#e7d8bc"), K.WHITE, true, 2.0, 3.2)


## Volubilis: Roma şehri kalıntıları; Caracalla Zafer Takı, bazilika sütunları, zeytinlikler.
func build_unesco_836(b: Landmarks) -> void:
	var r := K.rng_for("volubilis")
	var col := Color("#d4c09c")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#b9b077"))
	K.triumphal_arch(b, Vector3(-4, 0, 4), 6.0, 6.5, 1.8, col, 0)
	for k in 7:
		b.cyl(0.4, 0.36, 6.0, Vector3(1.5 + k * 1.4, 0, -3), col, 12, true)
		b.box(Vector3(0.9, 0.3, 0.9), Vector3(1.5 + k * 1.4, 6, -3), col)
	b.box(Vector3(9.4, 0.6, 1.2), Vector3(5.7, 6.3, -3), col)
	K.ruins(b, r, 14, Vector3(0, 0, -6), Vector2(22, 8), col, Rect2(0, -4, 11, 2))
	K.forest(b, r, 10, Vector3(0, 0, 9), Vector2(22, 4), "yuvarlak", 1.8, 2.6, Rect2(-7, 3, 6, 3))


## Tetuan Medinası: beyaz badanalı evler, Endülüs etkili kapılar; Rif Dağları eteğinde.
func build_unesco_837(b: Landmarks) -> void:
	var r := K.rng_for("tetuan")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#ddd6c6"))
	K.town(b, r, 22, Vector3(0, 0, 1), Vector2(22, 18), K.WHITE, K.WHITE, true, 2.0, 3.6, Rect2(-2, -2, 5, 5))
	K.minaret(b, Vector3(0.5, 0, 0.5), 9.0, K.WHITE, true, Color("#2f7a55"), 0.55)
	b.box(Vector3(1.4, 0.2, 1.4), Vector3(0.5, 7.0, 0.5), Color("#2f7a55"))
	K.mountain(b, Vector3(-6, 0, -10), 5.0, 9.0, Color("#7d8a62"))
	K.mountain(b, Vector3(6, 0, -10.5), 6.0, 10.5, Color("#7d8a62"))


## Essaouira (Mogador): okyanus kıyısında 18. yy deniz surları (Skala), toplar, mavi balıkçı tekneleri.
func build_unesco_753(b: Landmarks) -> void:
	var r := K.rng_for("essaouira")
	var wall := Color("#c8b089")
	K.water(b, Vector2(24, 8), Vector3(0, 0, 8))
	b.floor_rect(Vector2(24, 16), Vector3(0, 0, -4), Color("#d9cbb0"))
	b.box(Vector3(22, 4.0, 2.8), Vector3(0, 0, 2.6), wall, 0, true)
	b.crenels(22, 4.0, Vector3(0, 0, 3.8), wall, 0, 0.6)
	for k in 7:
		var c := b.cyl(0.25, 0.2, 1.6, Vector3(-9 + k * 3.0, 4.2, 3.6), K.BASALT, 8)
		c.rotation_degrees.x = 80
	K.round_tower(b, Vector3(9.5, 0, 2.6), 2.4, 6.0, wall, "crenel")
	K.town(b, r, 12, Vector3(0, 0, -6), Vector2(22, 8), K.WHITE, K.WHITE, true, 2.0, 3.2)
	for k in 4:
		b.box(Vector3(0.9, 0.5, 2.4), Vector3(-6 + k * 3.5, 0, 8.5), Color("#2f6f9f"))


# --- ETİYOPYA ---------------------------------------------------------------------

## Simien Dağları: derin vadilerle bölünmüş sarp platolar (escarpment), gelada maymunları.
func build_unesco_9(b: Landmarks) -> void:
	var r := K.rng_for("simien")
	b.floor_disc(12.5, Color("#7f9055"))
	for k in 4:
		var p := Vector3(-8 + k * 5.2, 0, -5 + (k % 2) * 2.0)
		b.box(Vector3(4.6, 8 + k * 1.5, 7.0), p, Color("#7d6a55").lerp(Color("#8a7a5f"), r.randf()), r.randf_range(-10, 10), true)
		b.box(Vector3(4.8, 0.4, 7.2), p + Vector3.UP * (8 + k * 1.5), Color("#8ba05a"))
	for k in 6:
		var p := Vector3(r.randf_range(-6, 6), 0, r.randf_range(4, 9))
		b.ball(0.35, p + Vector3.UP * 0.35, Color("#6b4f35"))
		b.ball(0.22, p + Vector3(0, 0.8, 0.2), Color("#a7744a"))
	K.forest(b, r, 8, Vector3(0, 0, 7), Vector2(22, 6), "yuvarlak", 1.6, 2.6)


## Lalibela: tek kaya bloğundan aşağı doğru oyulmuş haç planlı Bete Giyorgis kilisesi.
func build_unesco_18(b: Landmarks) -> void:
	var rock := Color("#a0644a")
	b.floor_rect(Vector2(24, 24), Vector3(0, 0, 0), Color("#8f8c5e"))
	for side in [-1.0, 1.0]:
		b.box(Vector3(24, 1.0, 6), Vector3(0, 0, side * 9), Color("#8f8c5e"), 0, true)
		b.box(Vector3(6, 1.0, 12), Vector3(side * 9, 0, 0), Color("#8f8c5e"), 0, true)
	b.box(Vector3(12.5, 0.05, 12.5), Vector3(0, -0.02, 0), rock.darkened(0.25))
	for rot in [0.0, 90.0]:
		b.box(Vector3(8.0, 5.0, 3.0), Vector3(0, 0, 0), rock, rot, true)
		b.roof(Vector3(3.0, 0.3, 8.0), Vector3(0, 5.0, 0), rock.lightened(0.05), rot + 90.0)
	for rot in [0.0, 90.0]:
		b.box(Vector3(5.6, 0.15, 0.7), Vector3(0, 5.32, 0), rock.darkened(0.15), rot)
	for k in 4:
		b.opening(0.6, 1.4, Vector3(0, 2.0, 0).rotated(Vector3.UP, k * PI / 2.0) + Vector3(0, 0, 0) + Vector3(0, 0, 4.02).rotated(Vector3.UP, k * PI / 2.0), k * 90.0)


## Fasil Ghebbi (Gondar): 17. yy imparatorluk kalesi; yuvarlak köşe kuleleri ve kubbeleri olan Fasiladas Kalesi.
func build_unesco_19(b: Landmarks) -> void:
	var r := K.rng_for("gondar")
	var col := Color("#8b7a62")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, K.GRASS)
	b.box(Vector3(9, 8.0, 6), Vector3(0, 0, -2), col, 0, true)
	b.crenels(9, 8.0, Vector3(0, 0, 1), col, 0, 0.6)
	for c in [Vector3(-4.5, 0, 1), Vector3(4.5, 0, 1), Vector3(-4.5, 0, -5), Vector3(4.5, 0, -5)]:
		K.round_tower(b, c, 1.6, 9.5, col, "dome", col.darkened(0.1))
	K.tower(b, Vector3(2, 0, -2), 2.6, 12.0, col, "crenel")
	b.window_row(4, 7, 3.0, 0.8, 1.6, Vector3(0, 0, -2), 3.0, 0, Landmarks.KOYU, true)
	K.wall_line(b, Vector3(-11, 0, 9), Vector3(11, 0, 9), 3.0, 1.0, col, true)
	K.forest(b, r, 6, Vector3(0, 0, 6), Vector2(22, 3), "yuvarlak", 2.4, 3.6)


## Aksum: Aksum Krallığı'nın oyma granit dikilitaşları (steller); en büyüğü katlı bina gibi işlenmiştir.
func build_unesco_15(b: Landmarks) -> void:
	var granite := Color("#8e8a82")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#b6a77d"))
	var specs := [Vector3(-4, 21, 2.2), Vector3(0, 24, 2.6), Vector3(4.5, 15, 1.8), Vector3(-7.5, 9, 1.2), Vector3(7.5, 7, 1.0)]
	for s in specs:
		var p := Vector3(s.x, 0, -2)
		var w: float = s.z
		var h: float = s.y * 0.6
		b.box(Vector3(w, h, w * 0.5), p, granite, 0, true)
		b.cyl(w * 0.5, w * 0.5, w * 0.5, p + Vector3(0, h, 0), granite, 12).rotation_degrees.x = 90
		for f in int(h / 2.2):
			b.window_row(2, w * 0.6, 1.0 + f * 2.2, w * 0.18, 0.6, p, w * 0.25, 0, granite.darkened(0.3), false)
	b.box(Vector3(4, 0.8, 3), Vector3(0, 0, 4), granite.darkened(0.1))


## Awash Vadisi'nin Aşağı Kısmı: Lucy (Australopithecus afarensis) fosilinin bulunduğu çorak tepeler.
func build_unesco_10(b: Landmarks) -> void:
	var r := K.rng_for("awash")
	b.floor_disc(12.5, Color("#c7a777"))
	for k in 9:
		var p := Vector3(r.randf_range(-9, 9), 0, r.randf_range(-9, -1))
		var hill := b.dome(r.randf_range(2.0, 3.6), p, Color("#b78f62").lerp(Color("#a17b55"), r.randf()), 0.7)
	K.water(b, Vector2(3, 24), Vector3(9, 0, 0), Color("#6e8f7f"))
	b.floor_rect(Vector2(5, 4), Vector3(-1, 0, 5), Color("#d4b98d"))
	for k in 4:
		b.cyl(0.05, 0.05, 0.6, Vector3(-3.5 + (k % 2) * 5.0, 0, 3 + int(k / 2) * 4.0), K.WOOD, 4)
	var bone := Color("#efe6cc")
	for p in [Vector3(-2, 0.1, 5), Vector3(-1.2, 0.1, 5.4), Vector3(-0.4, 0.1, 4.8), Vector3(0.2, 0.1, 5.2)]:
		b.box(Vector3(0.5, 0.1, 0.15), p, bone, r.randf_range(0, 180))
	b.ball(0.25, Vector3(-1, 0.2, 6), bone)


## Tiya: üzerine kılıç simgeleri oyulmuş tarih öncesi dikili taşlar.
func build_unesco_12(b: Landmarks) -> void:
	var r := K.rng_for("tiya")
	b.floor_disc(12.5, Color("#8e9c5e"))
	for k in 12:
		var p := Vector3(-8 + (k % 6) * 3.2, 0, -2 + int(k / 6) * 4.0 + r.randf_range(-0.6, 0.6))
		var h := r.randf_range(1.8, 4.2)
		var s := b.box(Vector3(0.9, h, 0.35), p, Color("#8c8579"), r.randf_range(-8, 8), true)
		s.rotation_degrees.z = r.randf_range(-6, 6)
		for k2 in 2:
			b.box(Vector3(0.08, h * 0.35, 0.02), p + Vector3(-0.2 + k2 * 0.4, h * 0.4, 0.19), Color("#5c564d"))
	K.forest(b, r, 6, Vector3(0, 0, -9), Vector2(22, 3), "akasya", 2.5, 3.5)


## Konso Kültürel Peyzajı: yamaçlarda kuru taş teraslar, surlu köyler ve ahşap waka anıt heykelleri.
func build_unesco_1333(b: Landmarks) -> void:
	var r := K.rng_for("konso")
	b.floor_disc(12.5, Color("#6f8a45"))
	for k in 6:
		b.box(Vector3(22 - k * 2.0, 0.9, 2.4), Vector3(0, k * 0.9, -8 + k * 2.2), Color("#8b8270").lerp(Color("#6f8a45"), 0.3), 0, true)
		b.box(Vector3(21.6 - k * 2.0, 0.08, 1.8), Vector3(0, k * 0.9 + 0.9, -7.8 + k * 2.2), Color("#8aa04f"))
	for k in 4:
		var p := Vector3(-6 + k * 4.0, 0, 7.0)
		b.cyl(1.2, 1.2, 1.6, p, Color("#9a7a52"), 12, true)
		b.cone(1.5, 1.8, p + Vector3.UP * 1.6, Color("#b4985a"), 12)
	for k in 5:
		var p := Vector3(-3 + k * 1.3, 0, 3.0)
		b.box(Vector3(0.45, 1.8, 0.3), p, K.WOOD, 0, true)
		b.ball(0.24, p + Vector3.UP * 2.0, K.WOOD)


# --- CEZAYİR ----------------------------------------------------------------------

## Beni Hammad Kalesi: Hammadi başkentinin kalıntıları; yüksek kare minare (25 m).
func build_unesco_102(b: Landmarks) -> void:
	var r := K.rng_for("benihammad")
	var col := Color("#b99a73")
	b.floor_disc(12.5, Color("#a39a6c"))
	b.box(Vector3(3.0, 14.0, 3.0), Vector3(0, 0, -2), col, 0, true)
	for k in 3:
		b.box(Vector3(2.4, 2.6, 0.08), Vector3(0, 2.5 + k * 4.0, -0.46), col.darkened(0.1))
		b.opening(0.8, 2.0, Vector3(0, 2.8 + k * 4.0, -0.42))
	K.ruins(b, r, 18, Vector3(0, 0, 2), Vector2(22, 14), col, Rect2(-2.5, -4.5, 5, 5))
	K.mountain(b, Vector3(-7, 0, -10), 4.5, 7.0, Color("#8a8462"))
	K.mountain(b, Vector3(7, 0, -10), 5.0, 8.0, Color("#8a8462"))


## Tassili n'Ajjer: Sahra'da kumtaşı orman gibi kaya sütunları, kemerler ve tarih öncesi kaya resimleri.
func build_unesco_179(b: Landmarks) -> void:
	var r := K.rng_for("tassili")
	b.floor_disc(12.5, Color("#d9a46a"))
	for k in 14:
		var p := Vector3(r.randf_range(-10, 10), 0, r.randf_range(-10, 4))
		var h := r.randf_range(3.0, 8.0)
		b.cyl(r.randf_range(0.8, 1.6), r.randf_range(1.0, 2.0), h, p, Color("#7d5a3e").lerp(Color("#9d6c45"), r.randf()), 7, true)
	b.box(Vector3(1.2, 5.0, 1.2), Vector3(-3, 0, 5), Color("#8a6141"), 0, true)
	b.box(Vector3(1.2, 5.0, 1.2), Vector3(3, 0, 5), Color("#8a6141"), 0, true)
	b.box(Vector3(7.2, 1.4, 1.4), Vector3(0, 5.0, 5), Color("#8a6141"))
	var wall := b.box(Vector3(6, 3, 0.4), Vector3(0, 0, 9), Color("#b78258"), 0, true)
	for k in 5:
		b.box(Vector3(0.5, 0.25, 0.04), Vector3(-2 + k, 1.2 + (k % 2) * 0.6, 9.22), Color("#7a2f20"))
		b.box(Vector3(0.06, 0.3, 0.04), Vector3(-2 + k - 0.1, 0.9 + (k % 2) * 0.6, 9.22), Color("#7a2f20"))


## M'zab Vadisi (Gardaya): tepeye doğru yığılan pastel kübik evler ve sivri piramit minare.
func build_unesco_188(b: Landmarks) -> void:
	var r := K.rng_for("mzab")
	b.floor_disc(12.5, Color("#d6b58b"))
	for k in 5:
		b.cyl(11.0 - k * 2.0, 11.0 - k * 2.0, 1.2, Vector3(0, k * 1.2, 0), Color("#c9a479"), 18, true)
	for k in 28:
		var a := r.randf() * TAU
		var ring := r.randi_range(0, 4)
		var d := 10.0 - ring * 2.0 - 0.9
		var p := Vector3(cos(a) * d, ring * 1.2 + 1.2, sin(a) * d)
		var c: Color = [Color("#e8d8c4"), Color("#c9d9e8"), Color("#e8cfa8"), Color("#d8e4cf")][k % 4]
		K.house(b, p, Vector3(1.6, 1.4, 1.6), c, c, true, -rad_to_deg(a))
	b.cyl(1.0, 0.25, 9.0, Vector3(0, 6, 0), Color("#d8c6a8"), 4, true).rotation_degrees.y = 45
	for k in 4:
		b.cone(0.18, 0.7, Vector3(0, 15.0, 0) + Vector3(0.45, 0, 0.45).rotated(Vector3.UP, k * PI / 2.0), Color("#d8c6a8"), 4)


## Djemila: dağ sırtında Roma şehri; Septimius Severus tapınağı, Caracalla takı, forum.
func build_unesco_191(b: Landmarks) -> void:
	var r := K.rng_for("djemila")
	var col := Color("#d0b892")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#a8a46c"))
	K.temple(b, Vector3(-3, 0, -5), 6.0, 8.0, 5.0, col, 6, 6, true)
	K.triumphal_arch(b, Vector3(5, 0, 2), 5.0, 6.5, 1.6, col, 0)
	b.floor_rect(Vector2(10, 6), Vector3(-2, 0, 4), Color("#d8c9a8"))
	K.ruins(b, r, 16, Vector3(0, 0, 6), Vector2(22, 8), col, Rect2(3, 0, 5, 4))


## Tipasa: Akdeniz kıyısında Fenike, Roma ve erken Hristiyan kalıntıları; deniz kenarında sütunlar.
func build_unesco_193(b: Landmarks) -> void:
	var r := K.rng_for("tipasa")
	var col := Color("#d2bf9a")
	K.water(b, Vector2(24, 8), Vector3(0, 0, 8))
	b.floor_rect(Vector2(24, 16), Vector3(0, 0, -4), Color("#9fae6a"))
	for k in 6:
		b.cyl(0.35, 0.3, r.randf_range(2.0, 4.5), Vector3(-6 + k * 2.2, 0, 2.5), col, 10, true)
	b.box(Vector3(12, 0.6, 1.2), Vector3(-0.5, 4.5, 2.5), col)
	K.theatre(b, Vector3(5, 0, -5), 4.0, col, 4, true, 0)
	K.ruins(b, r, 10, Vector3(-4, 0, -5), Vector2(10, 8), col)
	K.forest(b, r, 8, Vector3(0, 0, -10), Vector2(22, 3), "servi", 3.0, 5.0)


## Timgad: dama tahtası planlı Roma askerî kenti; Trajan Takı (üç kemerli), dik kesişen sütunlu yollar.
func build_unesco_194(b: Landmarks) -> void:
	var col := Color("#d3be98")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#c6b48a"))
	for i in 5:
		for j in 5:
			var p := Vector3(-9 + i * 4.5, 0, -9 + j * 4.5)
			b.box(Vector3(3.6, 0.6, 3.6), p, col.darkened(0.1), 0, true)
	for k in 10:
		b.cyl(0.25, 0.22, 3.0, Vector3(-9 + k * 2.0, 0, 0.6), col, 10)
		b.cyl(0.25, 0.22, 3.0, Vector3(-9 + k * 2.0, 0, -0.6 - 1.2), col, 10)
	K.triumphal_arch(b, Vector3(0, 0, 6), 7.0, 7.0, 2.0, col, 0, true)
	b.opening(1.2, 2.6, Vector3(-2.4, 0, 7.04))
	b.opening(1.2, 2.6, Vector3(2.4, 0, 7.04))


## Cezayir Kasbahı: denize bakan yamaçta beyaz, iç içe geçmiş düz damlı evler ve Ketchaoua Camii.
func build_unesco_565(b: Landmarks) -> void:
	var r := K.rng_for("kasbah")
	K.water(b, Vector2(24, 5), Vector3(0, 0, 9.5))
	for k in 5:
		b.box(Vector3(24, 1.5, 3.2), Vector3(0, k * 1.5, 5.5 - k * 3.2), Color("#cbb89c"), 0, true)
		K.town(b, r, 6, Vector3(0, k * 1.5 + 1.5, 5.5 - k * 3.2), Vector2(22, 1.6), K.WHITE, K.WHITE, true, 1.6, 2.6)
	K.minaret(b, Vector3(-5, 7.5, -8), 6.0, K.WHITE, true, K.WHITE, 0.5)
	K.minaret(b, Vector3(-2, 7.5, -8), 6.0, K.WHITE, true, K.WHITE, 0.5)


# --- JAPONYA ----------------------------------------------------------------------

## Yakuşima: binlerce yıllık dev Japon sediri (Jōmon Sugi), yosunlu orman, dağ.
func build_unesco_662(b: Landmarks) -> void:
	var r := K.rng_for("yakusima")
	b.floor_disc(12.5, Color("#4f7a3c"))
	b.cyl(2.2, 1.4, 9.0, Vector3(0, 0, 0), Color("#6d4b33"), 12, true)
	for k in 5:
		var a := TAU * k / 5.0
		var br := b.cyl(0.5, 0.3, 4.0, Vector3(cos(a) * 0.8, 7.0, sin(a) * 0.8), Color("#6d4b33"), 8)
		br.rotation = Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7)
		b.ball(2.4, Vector3(cos(a) * 3.0, 10.5, sin(a) * 3.0), Color("#2f5a2c"))
	b.ball(3.0, Vector3(0, 12.0, 0), Color("#2f5a2c"))
	K.forest(b, r, 22, Vector3.ZERO, Vector2(24, 24), "cam", 3.5, 6.0, Rect2(-5, -5, 10, 10))
	K.mountain(b, Vector3(0, 0, -11), 6.0, 10.0, Color("#5f6e58"))


## Shirakami-Sanchi: Doğu Asya'nın en büyük el değmemiş kayın ormanı, şelale.
func build_unesco_663(b: Landmarks) -> void:
	var r := K.rng_for("shirakami")
	b.floor_disc(12.5, Color("#5c8445"))
	K.forest(b, r, 42, Vector3.ZERO, Vector2(24, 24), "yuvarlak", 3.0, 5.5, Rect2(-2.5, -11, 5, 22))
	b.box(Vector3(6, 7, 3), Vector3(0, 0, -9), Color("#6a6a5e"), 0, true)
	K.water(b, Vector2(1.6, 0.1), Vector3(0, 0, -7.4))
	var fall := b.box(Vector3(1.4, 6.8, 0.1), Vector3(0, 0, -7.45), Color("#d8eef4"))
	K.water(b, Vector2(2.4, 18), Vector3(0, 0, 1), Color("#4f9ab0"))


## Hiroşima Barış Anıtı (Genbaku Kubbesi): 1945 atom bombasından kalan kubbe iskeleti.
func build_unesco_775(b: Landmarks) -> void:
	var col := Color("#b9ab92")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, K.GRASS)
	K.water(b, Vector2(24, 4), Vector3(0, 0, 8.5))
	b.box(Vector3(10, 5.0, 6), Vector3(0, 0, -2), col, 0, true)
	b.box(Vector3(4, 8.0, 4), Vector3(0, 0, -2), col.darkened(0.05), 0, true)
	b.window_row(7, 9, 1.0, 0.7, 1.6, Vector3(0, 0, -2), 3.0, 0, Landmarks.KOYU, true)
	var iron := Color("#3a3634")
	for k in 12:
		var a := TAU * k / 12.0
		var rib := b.box(Vector3(0.12, 3.0, 0.12), Vector3(cos(a) * 1.4, 8.0, -2 + sin(a) * 1.4), iron)
		rib.rotation = Vector3(-sin(a) * 0.5, 0, cos(a) * 0.5)
	b.cyl(1.9, 1.9, 0.2, Vector3(0, 8.0, -2), iron, 16)
	b.cyl(0.5, 0.5, 0.15, Vector3(0, 10.6, -2), iron, 12)
	K.ruins(b, K.rng_for("hiroshima"), 6, Vector3(0, 0, 3), Vector2(14, 3), col)


## Antik Nara: Tōdai-ji Büyük Buda Salonu (dünyanın en büyük ahşap yapılarından) ve beş katlı pagoda.
func build_unesco_870(b: Landmarks) -> void:
	var r := K.rng_for("nara")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#cdbf9e"))
	b.box(Vector3(13, 5.0, 9), Vector3(-2, 0, -3), Color("#7a4a2a"), 0, true)
	b.box(Vector3(13.2, 1.0, 9.2), Vector3(-2, 2.6, -3), Color("#e7dcc2"))
	var roof1 := b.roof(Vector3(10.5, 3.4, 15.5), Vector3(-2, 5.0, -3), Color("#3b3a3a"), 90)
	b.box(Vector3(15, 0.4, 11), Vector3(-2, 4.8, -3), Color("#3b3a3a"))
	for x in [-6.5, 2.5]:
		b.cone(0.4, 0.9, Vector3(x, 8.2, -3), K.GOLD, 6)
	K.pagoda(b, Vector3(8, 0, 5), 5, 3.6, Color("#9b3b2a"), Color("#3b3a3a"), 1.4)
	for k in 6:
		var p := Vector3(r.randf_range(-8, 2), 0, r.randf_range(4, 10))
		b.box(Vector3(0.4, 0.5, 0.9), p + Vector3.UP * 0.5, Color("#9b6a3a"))
		for l in 4:
			b.cyl(0.05, 0.05, 0.5, p + Vector3((l % 2 - 0.5) * 0.3, 0, (int(l / 2) - 0.5) * 0.7), Color("#9b6a3a"), 4)
		b.ball(0.16, p + Vector3(0, 1.1, 0.45), Color("#9b6a3a"))


## Itsukushima Şinto Tapınağı: denizin içinde duran büyük kırmızı torii kapısı ve kazıklar üstündeki tapınak.
func build_unesco_776(b: Landmarks) -> void:
	K.water(b, Vector2(24, 24), Vector3(0, -0.02, 0), Color("#4a8fa8"))
	K.torii(b, Vector3(0, 0, 7), 2.0)
	var red := K.VERMILION
	b.box(Vector3(16, 0.4, 5), Vector3(0, 0.8, -5), Color("#8a5a35"))
	for i in 6:
		for j in 2:
			b.cyl(0.18, 0.18, 1.0, Vector3(-7 + i * 2.8, 0, -7 + j * 4.0), red, 8)
	for x in [-5.0, 0.0, 5.0]:
		b.box(Vector3(4.0, 2.4, 3.6), Vector3(x, 1.2, -5.5), K.WHITE, 0, true)
		for k in 3:
			b.cyl(0.14, 0.14, 2.4, Vector3(x - 1.6 + k * 1.6, 1.2, -3.65), red, 8)
		b.roof(Vector3(4.4, 1.2, 4.6), Vector3(x, 3.6, -5.5), Color("#5d4f45"), 90)
	K.mountain(b, Vector3(0, 0, -11), 7.0, 9.0, Color("#3f6b3a"))


## Ogasavara Adaları: Pasifik'te volkanik adalar, mercan kıyıları, endemik ormanlar.
func build_unesco_1362(b: Landmarks) -> void:
	var r := K.rng_for("ogasawara")
	K.water(b, Vector2(24, 24), Vector3(0, -0.02, 0), Color("#2f8fb3"))
	for spec in [Vector3(-4, 0, -3), Vector3(5, 0, 4), Vector3(6, 0, -6)]:
		var size := 6.0 if spec == Vector3(-4, 0, -3) else 3.2
		b.cyl(size, size * 0.6, size * 0.6, spec, Color("#5e7d45"), 10, true)
		K.water_disc(b, size + 0.8, spec - Vector3(0, 0.03, 0), Color("#7fd1d1"))
		K.forest(b, r, int(size * 2), spec + Vector3.UP * size * 0.6, Vector2(size, size), "palmiye", 2.0, 3.0)
	K.rock(b, Vector3(-9, 0, 7), 0.8, 3.0, Color("#5a5450"))


# --- İRAN -------------------------------------------------------------------------

## Çoğa Zanbil: Elam döneminin kerpiç ziguratı (MÖ 13. yy), basamaklı kule tapınak.
func build_unesco_113(b: Landmarks) -> void:
	var mud := Color("#c09369")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#cdb08a"))
	for k in 4:
		var s := 18.0 - k * 3.6
		b.box(Vector3(s, 2.6, s), Vector3(0, k * 2.6, -1), mud.darkened(k * 0.03), 0, true)
	K.stairs(b, Vector3(0, 0, 9), Vector3(0, 7.8, 1.6), 2.0, 14, mud.lightened(0.05))
	b.box(Vector3(3.2, 2.2, 3.2), Vector3(0, 10.4, -1), mud.lightened(0.05))


## Persepolis: Apadana sarayının ince uzun sütunları, Milletler Kapısı'ndaki kanatlı boğa heykelleri.
func build_unesco_114(b: Landmarks) -> void:
	var r := K.rng_for("persepolis")
	var col := Color("#c9b593")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#c4ad85"))
	b.box(Vector3(22, 1.2, 15), Vector3(0, 0, -3), col.darkened(0.08), 0, true)
	K.stairs(b, Vector3(0, 0, 7.5), Vector3(0, 1.2, 4.5), 6.0, 6, col)
	for i in 6:
		for j in 4:
			var h := 7.5 if (i + j) % 3 != 0 else r.randf_range(1.0, 3.0)
			var p := Vector3(-7.5 + i * 3.0, 1.2, -8 + j * 2.6)
			b.cyl(0.32, 0.28, h, p, col, 12, true)
			if h > 7.0:
				b.box(Vector3(1.1, 0.7, 0.5), p + Vector3.UP * h, col.darkened(0.05))
	for x in [-2.0, 2.0]:
		b.box(Vector3(1.4, 6.0, 2.8), Vector3(x, 1.2, 3.2), col, 0, true)
		b.box(Vector3(1.2, 1.6, 2.2), Vector3(x, 1.2, 3.6), col.darkened(0.08))


## Nakş-ı Cihan Meydanı (İsfahan): dev dikdörtgen meydan; Şah Camii'nin turkuaz kubbesi, Ali Kapu sarayı.
func build_unesco_115(b: Landmarks) -> void:
	var col := Color("#d6c4a2")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#cdbf9e"))
	for rot in [0.0, 180.0]:
		b.lbox(Vector3(22, 2.4, 1.2), Vector3.ZERO, Vector3(0, 0, 10.5), col, rot)
	for rot in [90.0, -90.0]:
		b.lbox(Vector3(20, 2.4, 1.2), Vector3.ZERO, Vector3(0, 0, 10.5), col, rot)
	K.water(b, Vector2(4, 12), Vector3(0, 0, 0), Color("#4fa0b8"))
	K.iwan(b, Vector3(0, 0, -9), 6.0, 7.0, col, K.BLUE_TILE)
	K.domed(b, Vector3(0, 0, -13.5), 5.0, 4.0, 3.2, col, K.TURQUOISE, 1.35)
	for x in [-2.4, 2.4]:
		K.minaret(b, Vector3(x, 0, -9.6), 10.0, K.BLUE_TILE, false, K.TURQUOISE, 0.45)
	b.box(Vector3(5, 7, 4), Vector3(-10, 0, 0), col, 0, true)
	b.box(Vector3(5.2, 0.3, 4.2), Vector3(-10, 4.5, 0), Color("#7a5a3a"))
	for z in [-1.4, 0.0, 1.4]:
		b.cyl(0.15, 0.15, 2.5, Vector3(-7.6, 4.5, z), K.WOOD, 8)
	K.domed(b, Vector3(10, 0, 0), 4.0, 3.0, 2.2, col, Color("#c7b48c"), 1.0)


## Taht-ı Süleyman: volkanik krater gölünün çevresinde Sasani ateş tapınağı ve sur kalıntıları.
func build_unesco_1077(b: Landmarks) -> void:
	var r := K.rng_for("takhtsoleyman")
	var col := Color("#b59f7e")
	b.floor_disc(12.5, Color("#9aa268"))
	K.water_disc(b, 3.0, Vector3(0, 0, -2), Color("#3f9fae"))
	for k in 24:
		var a := TAU * k / 24.0
		if k % 6 == 0:
			b.cyl(1.0, 1.0, 4.0, Vector3(cos(a) * 9.5, 0, -2 + sin(a) * 8.0), col, 10, true)
		else:
			var seg := b.box(Vector3(2.6, 3.0, 1.0), Vector3(cos(a) * 9.5, 0, -2 + sin(a) * 8.0), col, 0, true)
			seg.rotation.y = -a + PI / 2.0
	b.box(Vector3(4, 4, 4), Vector3(4, 0, 3), col.darkened(0.05), 0, true)
	b.dome(1.8, Vector3(4, 4, 3), col.darkened(0.1), 0.8)
	K.ruins(b, r, 8, Vector3(-3, 0, 4), Vector2(8, 4), col)


## Pasargad: Pers İmparatorluğu'nun ilk başkenti; altı basamaklı kaide üstünde Büyük Kiros'un mezarı.
func build_unesco_1106(b: Landmarks) -> void:
	var r := K.rng_for("pasargad")
	var col := Color("#d9cfba")
	b.floor_disc(12.5, Color("#b9ac80"))
	for k in 6:
		var s := 9.0 - k * 0.9
		b.box(Vector3(s, 0.7, s * 0.85), Vector3(0, k * 0.7, -1), col.darkened(k * 0.01), 0, true)
	b.box(Vector3(3.2, 2.4, 2.6), Vector3(0, 4.2, -1), col, 0, true)
	b.roof(Vector3(3.4, 1.3, 2.8), Vector3(0, 6.6, -1), col, 90)
	b.opening(0.7, 1.4, Vector3(0, 4.2, 0.32))
	K.ruins(b, r, 8, Vector3(0, 0, 7), Vector2(20, 4), col)


## Sultaniye: İlhanlı hükümdarı Olcaytu'nun türbesi; dünyanın en büyük tuğla kubbelerinden, sekiz minare.
func build_unesco_1188(b: Landmarks) -> void:
	var brick := Color("#c29a74")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#c9b48f"))
	b.cyl(7.0, 7.0, 9.0, Vector3(0, 0, -1), brick, 8, true).rotation_degrees.y = 22.5
	b.cyl(5.5, 5.5, 1.5, Vector3(0, 9, -1), brick, 16)
	b.dome(5.0, Vector3(0, 10.5, -1), K.TURQUOISE, 0.62)
	for k in 8:
		var a := TAU * k / 8.0 + PI / 8.0
		K.minaret(b, Vector3(cos(a) * 6.6, 9.0, -1 + sin(a) * 6.6), 3.2, brick, false, brick, 0.35)
	for k in 8:
		var a := TAU * k / 8.0
		b.opening(1.6, 5.0, Vector3(cos(a) * 6.5, 1.0, -1 + sin(a) * 6.5), -rad_to_deg(a) + 90.0)


## Bisutun: Behistun Dağı'ndaki yüksek kaya kabartması ve üç dilli Darius yazıtı.
func build_unesco_1222(b: Landmarks) -> void:
	var r := K.rng_for("bisutun")
	var rock := Color("#8f8170")
	b.floor_disc(12.5, Color("#a3a174"))
	K.cliff(b, Vector3(0, 0, -6), 24.0, 14.0, 8.0, rock, r)
	b.box(Vector3(6, 3.2, 0.3), Vector3(0, 6.0, -1.85), rock.lightened(0.15))
	for k in 6:
		K.figure(b, Vector3(-2.2 + k * 0.9, 6.2, -1.6), 2.0, rock.darkened(0.12))
	for row in 4:
		b.box(Vector3(5.4, 0.12, 0.05), Vector3(0, 4.0 + row * 0.4, -1.68), rock.darkened(0.3))
	b.box(Vector3(3.0, 1.6, 1.2), Vector3(-6, 0, 2), rock.lightened(0.08), 15, true)
	K.water_disc(b, 2.0, Vector3(5, 0, 4))


# --- HİNDİSTAN --------------------------------------------------------------------

## Ajanta Mağaraları: at nalı biçimli vadi yamacına oyulmuş Budist mağara tapınakları.
func build_unesco_242(b: Landmarks) -> void:
	var r := K.rng_for("ajanta")
	var rock := Color("#7f6e5c")
	b.floor_disc(12.5, Color("#6f8a45"))
	for k in 9:
		var a := PI * (0.15 + 0.7 * k / 8.0)
		var p := Vector3(cos(a) * 9.0, 0, -sin(a) * 7.0 + 1.0)
		b.box(Vector3(3.4, 8.0, 3.0), p, rock.lerp(rock.lightened(0.1), r.randf()), -rad_to_deg(a) + 90.0, true)
		var face := p - Vector3(cos(a), 0, -sin(a)) * 1.55
		b.opening(1.4, 2.8, face + Vector3.UP * 1.5, -rad_to_deg(a) - 90.0)
		b.box(Vector3(2.4, 0.3, 0.3), face + Vector3.UP * 4.6, rock.lightened(0.2), -rad_to_deg(a) - 90.0)
	K.water(b, Vector2(3, 10), Vector3(0, 0, 5), Color("#4f8a9b"))
	K.forest(b, r, 10, Vector3(0, 0, 8), Vector2(22, 6), "yuvarlak", 2.5, 3.5, Rect2(-2, 1, 4, 10))


## Ellora: tek kayadan yukarıdan aşağı oyulmuş Kailasa Tapınağı (Hindu), çevresinde kaya duvarları.
func build_unesco_243(b: Landmarks) -> void:
	var r := K.rng_for("ellora")
	var rock := Color("#8a7362")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#9c8670"))
	K.cliff(b, Vector3(0, 0, -10), 24.0, 9.0, 4.0, rock, r)
	for side in [-1.0, 1.0]:
		b.box(Vector3(4, 9, 16), Vector3(side * 10, 0, -2), rock, 0, true)
	b.box(Vector3(8, 4.0, 10), Vector3(0, 0, -2), rock.lightened(0.08), 0, true)
	for k in 4:
		var s := 6.0 - k * 1.3
		b.box(Vector3(s, 1.0, s), Vector3(0, 4.0 + k * 1.0, -4), rock.lightened(0.1), 0, true)
	b.cyl(0.8, 0.0, 1.6, Vector3(0, 8.0, -4), rock.lightened(0.12), 8)
	for k in 6:
		b.cyl(0.3, 0.3, 3.6, Vector3(-3 + k * 1.2, 0, 3.2), rock.lightened(0.06), 8)
	for side in [-1.0, 1.0]:
		K.figure(b, Vector3(side * 5.5, 0, 4), 2.2, rock.darkened(0.1))


## Agra Kalesi: kırmızı kumtaşı surlar, Amar Singh Kapısı, içeride beyaz mermer köşkler.
func build_unesco_251(b: Landmarks) -> void:
	var red := Color("#a9553d")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#c49a72"))
	K.wall_line(b, Vector3(-11, 0, 4), Vector3(11, 0, 4), 6.0, 1.6, red, true)
	for x in [-11.0, -3.5, 3.5, 11.0]:
		K.round_tower(b, Vector3(x, 0, 4), 1.6, 7.5, red, "crenel")
	b.box(Vector3(5, 8.0, 2.4), Vector3(0, 0, 4.4), red.lightened(0.05), 0, true)
	b.opening(2.0, 4.8, Vector3(0, 0, 5.62))
	for x in [-2.0, 2.0]:
		b.cyl(0.6, 0.6, 1.4, Vector3(x, 8.0, 4.4), red)
		b.dome(0.7, Vector3(x, 9.4, 4.4), K.WHITE)
	b.box(Vector3(8, 3.5, 5), Vector3(0, 0, -5), K.WHITE, 0, true)
	for x in [-3.0, 0.0, 3.0]:
		b.dome(1.0, Vector3(x, 3.5, -5), K.WHITE, 1.2)


## Konark Güneş Tapınağı: güneş tanrısı Surya'nın, 24 taş tekerlekli ve atlarla çekilen arabası biçiminde.
func build_unesco_246(b: Landmarks) -> void:
	var stone := Color("#9b7f63")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#b6a07f"))
	b.box(Vector3(10, 3.0, 14), Vector3(0, 0, -1), stone, 0, true)
	for k in 5:
		var s := 8.0 - k * 1.4
		b.box(Vector3(s, 1.2, s), Vector3(0, 3.0 + k * 1.2, -3), stone.lightened(k * 0.03), 0, true)
	b.cyl(1.2, 0.4, 2.0, Vector3(0, 9.0, -3), stone.lightened(0.1), 8)
	for side in [-1.0, 1.0]:
		for k in 6:
			var w := b.cyl(1.0, 1.0, 0.25, Vector3(side * 5.15, 0.3, -6.5 + k * 2.2), stone.darkened(0.15), 16)
			w.rotation_degrees.z = 90
			w.position.y = 1.2
			for sp in 4:
				var spoke := b.box(Vector3(0.06, 1.8, 0.1), Vector3(side * 5.3, 0.3, -6.5 + k * 2.2), stone.darkened(0.25))
				spoke.rotation_degrees.x = sp * 45.0
	for k in 3:
		var hp := Vector3(-2 + k * 2.0, 0, 8)
		b.box(Vector3(0.6, 1.2, 2.0), hp, stone.darkened(0.05), 0, true)
		b.box(Vector3(0.5, 0.9, 0.6), hp + Vector3(0, 1.2, 0.9), stone.darkened(0.05))


## Mahabalipuram: deniz kıyısındaki Kıyı Tapınağı, beş Ratha (tek kayadan araba tapınaklar), Arjuna kabartması.
func build_unesco_249(b: Landmarks) -> void:
	var r := K.rng_for("mahabalipuram")
	var granite := Color("#a49380")
	K.water(b, Vector2(24, 6), Vector3(0, 0, 9))
	b.floor_rect(Vector2(24, 18), Vector3(0, 0, -3), Color("#d8c9a8"))
	for p in [Vector3(-3, 0, 3.5), Vector3(1.5, 0, 4.5)]:
		for k in 4:
			var s := 3.4 - k * 0.7
			b.box(Vector3(s, 1.6, s), p + Vector3.UP * k * 1.6, granite, 0, k == 0)
		b.cyl(0.4, 0.0, 1.0, p + Vector3.UP * 6.4, granite, 8)
	for k in 5:
		var p := Vector3(-8 + k * 3.6, 0, -6)
		b.box(Vector3(2.2, 2.4 + k * 0.3, 2.6), p, granite.darkened(0.05), 0, true)
		b.roof(Vector3(2.4, 1.2, 2.8), p + Vector3.UP * (2.4 + k * 0.3), granite, 0)
	b.box(Vector3(2.2, 1.6, 3.0), Vector3(6, 0, -2), Color("#8f8378"), 0, true)


## Kaziranga Milli Parkı: Brahmaputra kıyısında uzun otlu bataklıklar, tek boynuzlu Hint gergedanı.
func build_unesco_337(b: Landmarks) -> void:
	var r := K.rng_for("kaziranga")
	b.floor_disc(12.5, Color("#8fa64f"))
	K.water(b, Vector2(24, 5), Vector3(0, 0, -8), Color("#5f8f9a"))
	for k in 60:
		var p := Vector3(r.randf_range(-11, 11), 0, r.randf_range(-5, 11))
		b.box(Vector3(0.08, r.randf_range(0.8, 1.6), 0.08), p, Color("#b4b25a"), r.randf_range(0, 90))
	for k in 2:
		var p := Vector3(-3 + k * 6.0, 0, 2 + k * 2.0)
		var body := b.ball(1.2, p + Vector3.UP * 1.1, Color("#77736c"))
		body.scale = Vector3(0.8, 0.75, 1.4)
		b.ball(0.55, p + Vector3(0, 1.1, 1.7), Color("#77736c"))
		b.cone(0.15, 0.5, p + Vector3(0, 1.3, 2.15), Color("#5a5650"), 6)
		for l in 4:
			b.cyl(0.2, 0.2, 0.7, p + Vector3((l % 2 - 0.5) * 1.0, 0, (int(l / 2) - 0.5) * 1.6), Color("#6b675f"), 6)
	K.forest(b, r, 6, Vector3(0, 0, -11), Vector2(22, 2), "yuvarlak", 3.0, 4.0)


# --- ÇİN --------------------------------------------------------------------------

## İlk Çin İmparatoru'nun Mozolesi: pişmiş toprak ordu (Terracotta askerleri) çukurlarda sıra sıra.
func build_unesco_441(b: Landmarks) -> void:
	var clay := Color("#a9876a")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#b59a7e"))
	b.box(Vector3(20, 0.05, 14), Vector3(0, -0.02, 1), Color("#8f7258"))
	for k in 5:
		b.box(Vector3(20, 1.0, 0.6), Vector3(0, 0, -5 + k * 3.0), Color("#9c7f63"), 0, true)
	for row in 4:
		for i in 12:
			var p := Vector3(-8.8 + i * 1.6, 0, -3.5 + row * 3.0)
			b.cyl(0.28, 0.32, 1.3, p, clay, 8)
			b.ball(0.2, p + Vector3.UP * 1.5, clay.darkened(0.05))
	b.box(Vector3(22, 4.0, 2), Vector3(0, 0, -10), Color("#7f8a5a"), 0, true)
	b.dome(6.0, Vector3(0, 4, -11.5), Color("#7f8a5a"), 0.4)


## Mogao Mağaraları (Dunhuang): kumtaşı yamaca oyulmuş yüzlerce mağara ve dokuz katlı pagoda cephesi.
func build_unesco_440(b: Landmarks) -> void:
	var r := K.rng_for("mogao")
	var cliff := Color("#c9a77d")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#dcc39a"))
	K.cliff(b, Vector3(0, 0, -7), 24.0, 10.0, 6.0, cliff, r)
	for row in 3:
		for k in 8:
			b.opening(0.9, 1.6, Vector3(-9.5 + k * 2.7 + (row % 2) * 1.2, 1.0 + row * 2.8, -3.95))
	var red := Color("#a8392b")
	for k in 5:
		var s := 4.6 - k * 0.4
		b.box(Vector3(s, 2.0, 1.6), Vector3(0, k * 2.0, -3.3), red, 0, k == 0)
		var eave := b.box(Vector3(s + 1.4, 0.25, 2.4), Vector3(0, k * 2.0 + 2.0, -3.1), Color("#3b4a4a"))
		eave.rotation_degrees.x = 10
	b.roof(Vector3(3.0, 1.2, 2.2), Vector3(0, 10.2, -3.3), Color("#3b4a4a"), 0)


## Tai Dağı: Çin'in kutsal dağı; zirveye çıkan binlerce basamaklı merdiven, Güney Göksel Kapı.
func build_unesco_437(b: Landmarks) -> void:
	var r := K.rng_for("taishan")
	b.floor_disc(12.5, Color("#6d8a52"))
	b.cyl(11.0, 3.0, 12.0, Vector3(0, 0, -3), Color("#7b7a66"), 9, true)
	K.stairs(b, Vector3(0, 0, 8.5), Vector3(0, 12.0, -1.5), 1.6, 26, Color("#cfc6b0"))
	var red := Color("#b03c2c")
	b.box(Vector3(4.0, 2.2, 2.0), Vector3(0, 12.0, -3), red, 0, true)
	b.roof(Vector3(2.4, 1.0, 4.8), Vector3(0, 14.2, -3), Color("#c9a13c"), 90)
	K.forest(b, r, 16, Vector3(0, 0, 0), Vector2(22, 22), "cam", 2.0, 3.4, Rect2(-1.5, -4, 3, 14))


## Huangshan (Sarı Dağ): sis denizinden yükselen granit iğneler, kayalara tutunmuş çamlar.
func build_unesco_547(b: Landmarks) -> void:
	var r := K.rng_for("huangshan")
	b.floor_disc(12.5, Color("#6f8a6a"))
	for k in 9:
		var p := Vector3(r.randf_range(-9, 9), 0, r.randf_range(-9, 4))
		var h := r.randf_range(6.0, 13.0)
		b.cyl(r.randf_range(1.4, 2.2), r.randf_range(0.5, 0.9), h, p, Color("#9a9a92").lerp(Color("#7d7d76"), r.randf()), 7, true)
		K.pine(b, p + Vector3.UP * h, 1.6, Color("#2f5a3a"))
	for k in 8:
		var c := b.ball(3.0, Vector3(r.randf_range(-10, 10), r.randf_range(1.5, 3.0), r.randf_range(-10, 8)), Color(1, 1, 1, 0.45))
		c.scale = Vector3(1.8, 0.35, 1.4)


## Lushan: bulutlu dağlar, şelaleler, Budist ve Taocu tapınakları, Çin manzara resminin ilham kaynağı.
func build_unesco_778(b: Landmarks) -> void:
	var r := K.rng_for("lushan")
	b.floor_disc(12.5, Color("#5d8150"))
	K.mountain(b, Vector3(-5, 0, -6), 6.0, 12.0, Color("#5f7458"))
	K.mountain(b, Vector3(5, 0, -7), 6.0, 14.0, Color("#5f7458"))
	b.box(Vector3(1.2, 9.0, 0.1), Vector3(0, 0, -3.6), Color("#e3f1f5"))
	K.water_disc(b, 2.0, Vector3(0, 0, -2.0), Color("#5fa0b0"))
	b.box(Vector3(4, 2.2, 3), Vector3(5, 0, 5), Color("#a94a35"), 0, true)
	var eave := b.cyl(3.2, 1.4, 1.2, Vector3(5, 2.2, 5), Color("#3b4a4a"), 4)
	eave.rotation_degrees.y = 45
	K.pagoda(b, Vector3(-6, 0, 5), 3, 2.8, Color("#d8cdb6"), Color("#3b4a4a"), 1.3)
	K.forest(b, r, 14, Vector3(0, 0, 4), Vector2(22, 12), "cam", 2.0, 3.4, Rect2(-8.5, 2, 16, 6))


## Pingyao Antik Şehri: Ming dönemi tuğla surları, kapı kuleleri ve avlulu evler; Çin'in en iyi korunmuş eski şehri.
func build_unesco_812(b: Landmarks) -> void:
	var r := K.rng_for("pingyao")
	var brick := Color("#7d7a74")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#a9a08c"))
	K.wall_line(b, Vector3(-11, 0, 6), Vector3(11, 0, 6), 4.5, 2.0, brick, true, 5.5, 2.2)
	b.box(Vector3(5, 3.0, 3.6), Vector3(0, 4.5, 6), Color("#9b3b2a"), 0, true)
	b.roof(Vector3(4.2, 1.6, 6.0), Vector3(0, 7.5, 6), Color("#3b3e40"), 90)
	b.opening(1.8, 3.4, Vector3(0, 0, 7.02))
	for k in 6:
		var p := Vector3(-8 + (k % 3) * 8.0, 0, -2 - int(k / 3) * 5.5)
		for side in 4:
			var off := Vector3(0, 0, 1.7).rotated(Vector3.UP, side * PI / 2.0)
			b.box(Vector3(3.6, 2.2, 0.8), p + off, Color("#8e8a82"), side * 90.0, true)
			b.roof(Vector3(1.4, 0.7, 3.8), p + off + Vector3.UP * 2.2, Color("#3b3e40"), side * 90.0 + 90.0)
	b.box(Vector3(3, 6, 3), Vector3(0, 0, -3), Color("#8e8a82"), 0, true)
	b.roof(Vector3(3.6, 1.6, 3.6), Vector3(0, 6, -3), Color("#3b3e40"), 0)
