# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Öğrenci listesindeki Türkiye ve Avrupa miras alanlarının alana özgü minyatür modelleri.
# Her işlev alanın en tanınır öğesini gösterir (ör. Pont du Gard'ın üç katlı kemerleri, Efes'te Celsus
# Kütüphanesi cephesi). Oranlar sadeleştirilmiştir. Yeni model: func build_<miras id>(b) -> void
extends RefCounted

const K = preload("res://scripts/miras_kit.gd")


# --- TÜRKİYE ---------------------------------------------------------------------

## Afrodisias: Tetrapylon (dört sıra sütunlu anıtsal kapı) ve stadyum.
func build_unesco_1519(b: Landmarks) -> void:
	var r := K.rng_for("afrodisias")
	b.floor_rect(Vector2(24, 22), Vector3.ZERO, K.PALE)
	for row in 4:
		for i in 4:
			var p := Vector3(-3.3 + i * 2.2, 0.4, -1.6 + row * 1.1)
			b.cyl(0.32, 0.28, 5.0, p, Landmarks.MERMER, 12, true)
	b.box(Vector3(8.8, 0.4, 4.6), Vector3.ZERO, K.STONE)
	b.box(Vector3(8.4, 0.7, 1.0), Vector3(0, 5.4, 1.1), Landmarks.MERMER)
	b.roof(Vector3(4.0, 1.3, 1.0), Vector3(0, 6.1, 1.1), Landmarks.MERMER, 0)
	b.box(Vector3(8.4, 0.7, 1.0), Vector3(0, 5.4, -1.1), Landmarks.MERMER)
	K.ruins(b, r, 14, Vector3(0, 0, -7), Vector2(20, 6), Landmarks.MERMER)
	for side in [-1.0, 1.0]:
		b.box(Vector3(1.2, 1.2, 14), Vector3(side * 10.5, 0, -2), K.STONE, 0, true)


## Nemrut Dağı: taş yığını tümülüs ve terasta dizili dev baş heykelleri.
func build_unesco_448(b: Landmarks) -> void:
	b.floor_rect(Vector2(24, 22), Vector3.ZERO, Color("#b8a88c"))
	b.cyl(10.0, 1.5, 9.0, Vector3(0, 0, -5), Color("#9c917f"), 20, true)
	b.box(Vector3(16, 0.6, 4), Vector3(0, 0, 4), K.STONE)
	for i in 5:
		var x := -6.0 + i * 3.0
		b.box(Vector3(1.8, 2.6, 1.2), Vector3(x, 0.6, 3.2), Color("#c9b48f"), 0, true)
		b.box(Vector3(1.6, 1.4, 1.2), Vector3(x, 3.2, 3.2), Color("#c9b48f"))
	for i in 4:
		var hp := Vector3(-5.0 + i * 3.4, 0.6, 6.6)
		b.ball(0.95, hp + Vector3.UP * 0.9, Color("#cdb995"))
		b.cone(0.75, 1.5, hp + Vector3.UP * 1.6, Color("#cdb995"), 10)


## Divriği Ulu Camii ve Darüşşifası: taş külliye, zengin oymalı taçkapılar, sekizgen külah.
func build_unesco_358(b: Landmarks) -> void:
	b.floor_rect(Vector2(24, 20), Vector3.ZERO, K.STONE)
	b.box(Vector3(18, 5.0, 11), Vector3(0, 0, -1), Color("#b7a78d"), 0, true)
	b.cyl(2.2, 2.2, 1.4, Vector3(-4, 5.0, -2), Color("#b7a78d"), 8)
	b.cyl(2.4, 0, 2.8, Vector3(-4, 6.4, -2), K.SLATE, 8)
	for x in [-5.5, 0.5, 6.0]:
		b.box(Vector3(3.4, 6.2, 0.9), Vector3(x, 0, 4.7), Color("#c8b694"), 0, true)
		b.box(Vector3(2.8, 5.6, 0.12), Vector3(x, 0.3, 5.18), Color("#9e8a6b"))
		b.opening(1.3, 3.0, Vector3(x, 0.3, 5.26))
		for k in 6:
			b.ball(0.18, Vector3(x - 1.1 + k * 0.44, 4.6, 5.25), Color("#d8c7a3"))
	K.minaret(b, Vector3(7.5, 0, -4), 9.0, Color("#b7a78d"), false, K.SLATE)


## Efes: Celsus Kütüphanesi'nin iki katlı sütunlu cephesi ve büyük tiyatro.
func build_unesco_1018(b: Landmarks) -> void:
	b.floor_rect(Vector2(24, 23), Vector3.ZERO, K.PALE)
	var c := Vector3(-3, 0, 3)
	b.box(Vector3(10, 0.6, 2.2), c, Landmarks.MERMER)
	b.box(Vector3(9.6, 8.5, 0.8), c + Vector3(0, 0, -1.4), Color("#e0d6c2"), 0, true)
	for k in 8:
		var x := -4.2 + k * 1.2
		b.cyl(0.22, 0.2, 3.6, c + Vector3(x, 0.6, 0.6), Landmarks.MERMER, 10)
		b.cyl(0.2, 0.18, 3.0, c + Vector3(x, 4.6, 0.3), Landmarks.MERMER, 10)
	for z in [0.6, 0.3]:
		pass
	b.box(Vector3(9.8, 0.4, 1.3), c + Vector3(0, 4.2, 0.4), Landmarks.MERMER)
	b.box(Vector3(9.8, 0.4, 1.1), c + Vector3(0, 7.6, 0.2), Landmarks.MERMER)
	for x in [-2.4, 0.0, 2.4]:
		b.opening(1.0, 2.6, c + Vector3(x, 0.6, -0.95))
	K.theatre(b, Vector3(6, 0, -5), 6.5, K.STONE, 6, true, 0)
	K.ruins(b, K.rng_for("efes"), 8, Vector3(-4, 0, -6), Vector2(8, 6), Landmarks.MERMER)


## Gordion: Frig başkenti; büyük höyük (Midas Tümülüsü) ve kale kapısı kalıntıları.
func build_unesco_1669(b: Landmarks) -> void:
	b.floor_disc(12.5, Color("#9aa86b"))
	b.dome(7.5, Vector3(-3, 0, -4), Color("#8c9a5e"), 0.55)
	b._collider_box(Vector3(10, 3.6, 10), Vector3(-3, 1.8, -4))
	b.dome(3.2, Vector3(7, 0, -6), Color("#94a065"), 0.5)
	for side in [-1.0, 1.0]:
		b.box(Vector3(3.0, 3.6, 5.0), Vector3(4 + side * 2.6, 0, 5), Color("#b9a27a"), 0, true)
	b.box(Vector3(9, 1.6, 1.2), Vector3(4, 0, 2.2), Color("#a99273"), 0, true)
	b.opening(1.4, 2.8, Vector3(4, 0, 7.52))


## Hierapolis-Pamukkale: beyaz traverten basamakları, sığ turkuaz havuzlar ve antik tiyatro.
func build_unesco_485(b: Landmarks) -> void:
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#e9ecec"))
	for i in 5:
		var z := 6.5 - i * 2.4
		var w := 22.0 - i * 2.0
		b.box(Vector3(w, 0.7 * (i + 1), 2.6), Vector3(0, 0, z), Color("#f3f5f4").darkened(i * 0.015), 0, true)
		for k in 5:
			K.water(b, Vector2(w / 5.0 - 0.6, 1.6), Vector3(-w * 0.4 + k * w / 5.0, 0.7 * (i + 1) - 0.04, z), Color("#7fd0d6"))
	K.theatre(b, Vector3(0, 3.5, -8.5), 4.0, K.STONE, 4, true, 0)


# --- İTALYA ---------------------------------------------------------------------

## Crespi d'Adda: işçi köyü; uzun dokuma fabrikası, yüksek baca ve sıra sıra bahçeli evler.
func build_unesco_730(b: Landmarks) -> void:
	b.floor_rect(Vector2(24, 23), Vector3.ZERO, K.GRASS)
	b.box(Vector3(16, 4.0, 5), Vector3(0, 0, -6), K.BRICK, 0, true)
	for k in 8:
		b.roof(Vector3(2.0, 1.0, 5.0), Vector3(-7 + k * 2.0, 4.0, -6), K.SLATE, 0)
	b.window_row(10, 15, 1.4, 0.5, 1.4, Vector3(0, 0, -6), 2.5, 0, Landmarks.KOYU, true)
	b.cyl(0.8, 0.55, 13.0, Vector3(8.5, 0, -8), K.RED_BRICK, 12, true)
	for row in 2:
		for i in 4:
			K.house(b, Vector3(-7.5 + i * 5.0, 0, 2.5 + row * 5.0), Vector3(3.0, 2.6, 3.0), Color("#efe2c6"), K.TILE)
			b.tree(Vector3(-5.3 + i * 5.0, 0, 3.8 + row * 5.0), 2.2)


## Castel del Monte: sekiz köşeli kale, her köşede sekizgen kule.
func build_unesco_398(b: Landmarks) -> void:
	b.floor_disc(12.5, Color("#b9c08a"))
	var col := Color("#e3d4b4")
	b.cyl(7.0, 7.0, 6.5, Vector3.ZERO, col, 8, true).rotation_degrees.y = 22.5
	b.cyl(3.6, 3.6, 6.6, Vector3.ZERO, Color("#cfc09e"), 8).rotation_degrees.y = 22.5
	for k in 8:
		var a := TAU * k / 8.0
		var p := Vector3(cos(a), 0, sin(a)) * 7.2
		b.cyl(1.4, 1.4, 7.4, p, col, 8, true).rotation_degrees.y = 22.5
	b.box(Vector3(2.4, 4.2, 0.6), Vector3(0, 0, 6.6), Color("#d8bfa1"))
	b.roof(Vector3(2.6, 1.0, 0.6), Vector3(0, 4.2, 6.6), Color("#d8bfa1"), 0)
	b.opening(1.1, 2.6, Vector3(0, 0, 6.95))
	for x in [-1.6, 1.6]:
		b.cyl(0.12, 0.12, 4.0, Vector3(x * 0.8, 0, 6.95), Color("#b56e5e"), 8)


## Amalfi Sahili: denize inen dik yamaçta teraslara dizilmiş renkli evler ve kubbeli katedral.
func build_unesco_830(b: Landmarks) -> void:
	var r := K.rng_for("amalfi")
	K.water(b, Vector2(24, 7), Vector3(0, 0, 8.5))
	for i in 5:
		b.box(Vector3(24, 2.4, 3.4), Vector3(0, i * 2.4, 3.5 - i * 3.0), Color("#8d8a6c").lerp(Color("#6b7a4f"), i / 5.0), 0, true)
		for k in 5:
			var col: Color = [Color("#f2d6a2"), Color("#f4b4a0"), Color("#f7e9c9"), Color("#e8c07a"), Color("#f0f0e6")][(i + k) % 5]
			K.house(b, Vector3(-9.0 + k * 4.4 + r.randf_range(-0.6, 0.6), i * 2.4 + 2.4, 3.0 - i * 3.0), Vector3(2.6, 2.0, 2.0), col, K.TILE, true)
		K.forest(b, r, 2, Vector3(0, i * 2.4 + 2.4, 4.4 - i * 3.0), Vector2(22, 0.4), "yuvarlak", 1.2, 1.8)
	b.box(Vector3(4, 4.5, 3), Vector3(5, 2.4, 2.4), Color("#efe1c6"), 0, true)
	b.dome(1.6, Vector3(5, 6.9, 2.4), Color("#4d8a63"))
	b.box(Vector3(1.4, 7, 1.4), Vector3(7.6, 2.4, 2.0), Color("#e8cf9e"))
	b.dome(0.8, Vector3(7.6, 9.4, 2.0), Color("#4d8a63"))


## Agrigento Tapınaklar Vadisi: Concordia Tapınağı (Dor düzeni, 6x13 sütun) ve zeytinlikler.
func build_unesco_831(b: Landmarks) -> void:
	var r := K.rng_for("agrigento")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#c9b37b"))
	K.temple(b, Vector3(0, 0, -1), 7.5, 15.0, 4.6, Color("#d6b47c"), 6, 13, true)
	K.temple(b, Vector3(-8.5, 0, 6), 4.0, 6.0, 3.0, Color("#d6b47c"), 4, 6, false, 0.7, r)
	K.forest(b, r, 9, Vector3(0, 0, 7), Vector2(22, 8), "yuvarlak", 1.6, 2.4, Rect2(-11, 3, 6, 6))


## Valcamonica: buzulların düzlediği kaya yüzeylerine kazınmış binlerce figür.
func build_unesco_94(b: Landmarks) -> void:
	var r := K.rng_for("valcamonica")
	b.floor_disc(12.5, K.GRASS)
	for k in 3:
		var p := Vector3(-6 + k * 6.0, 0, -2 + (k % 2) * 3.0)
		var slab := b.box(Vector3(5.5, 0.8, 4.0), p, Color("#7f8a8c"), r.randf_range(-15, 15), true)
		slab.rotation_degrees.x = -12
		for f in 6:
			var fp := p + Vector3(r.randf_range(-2, 2), 0.95, r.randf_range(-1.4, 1.4))
			b.box(Vector3(0.08, 0.02, 0.5), fp, Color("#d8d4c8"), 0)
			b.box(Vector3(0.4, 0.02, 0.08), fp + Vector3(0, 0, -0.1), Color("#d8d4c8"), 0)
	K.mountain(b, Vector3(-7, 0, -9), 5.0, 9.0, Color("#6c7468"), true)
	K.mountain(b, Vector3(6, 0, -9.5), 5.5, 11.0, Color("#6c7468"), true)
	K.forest(b, r, 10, Vector3(0, 0, -6), Vector2(22, 4), "cam", 2.5, 4.0)


# --- İSPANYA ---------------------------------------------------------------------

## Burgos Katedrali: Gotik, cephede iki ince oymalı sivri kule.
func build_unesco_316(b: Landmarks) -> void:
	b.floor_rect(Vector2(22, 24), Vector3.ZERO, K.STONE)
	K.cathedral(b, Vector3(0, 0, -1), 15.0, 5.5, 8.0, Color("#e6dcc6"), K.SLATE, 2, "spire", 1.65, true, true)
	b.cyl(1.6, 1.6, 3.0, Vector3(0, 8, -3), Color("#e6dcc6"), 8)
	for k in 8:
		var a := TAU * k / 8.0
		b.cone(0.2, 2.4, Vector3(cos(a) * 1.5, 11, -3 + sin(a) * 1.5), Color("#e6dcc6"), 6)


## El Escorial: dikdörtgen planlı dev manastır-saray, köşe kuleleri ve ortada kubbeli bazilika.
func build_unesco_318(b: Landmarks) -> void:
	var col := Color("#b8b2a4")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#cfc8b5"))
	for z in [-7.0, 7.0]:
		b.box(Vector3(20, 4.5, 1.6), Vector3(0, 0, z), col, 0, true)
	for x in [-9.2, 9.2]:
		b.box(Vector3(1.6, 4.5, 14), Vector3(x, 0, 0), col, 0, true)
	for c in [Vector3(-9.2, 0, -7), Vector3(9.2, 0, -7), Vector3(-9.2, 0, 7), Vector3(9.2, 0, 7)]:
		K.tower(b, c, 2.2, 6.0, col, "spire", K.SLATE)
	b.box(Vector3(6, 7, 6), Vector3(0, 0, -1), col, 0, true)
	b.cyl(2.2, 2.2, 2.4, Vector3(0, 7, -1), col)
	b.dome(2.2, Vector3(0, 9.4, -1), K.SLATE, 1.15)
	for x in [-3.5, 3.5]:
		K.tower(b, Vector3(x, 0, 2.2), 1.6, 8.5, col, "spire", K.SLATE)
	b.window_row(12, 18, 1.4, 0.4, 0.9, Vector3(0, 0, 7), 0.8, 0, Landmarks.KOYU, false)
	b.window_row(12, 18, 2.9, 0.4, 0.9, Vector3(0, 0, 7), 0.8, 0, Landmarks.KOYU, false)


## Oviedo ve Asturias anıtları: Santa María del Naranco (dikdörtgen Romanesk öncesi salon, dış merdivenler).
func build_unesco_312(b: Landmarks) -> void:
	var r := K.rng_for("oviedo")
	b.floor_disc(12.5, K.GRASS)
	var col := Color("#b8aa8e")
	b.box(Vector3(11, 6.0, 4.6), Vector3(0, 0, 0), col, 0, true)
	b.roof(Vector3(4.9, 1.6, 11.2), Vector3(0, 6.0, 0), K.TILE, 90)
	for x in [-4.8, 4.8]:
		b.box(Vector3(0.9, 6.0, 0.6), Vector3(x, 0, 2.5), col.darkened(0.05))
	for x in [-3.0, -1.5, 1.5, 3.0]:
		b.box(Vector3(0.6, 4.8, 0.4), Vector3(x, 0, 2.45), col.darkened(0.05))
	b.opening(1.0, 2.0, Vector3(0, 3.0, 2.38))
	for side in [-1.0, 1.0]:
		K.stairs(b, Vector3(side * 3.2, 0, 4.6), Vector3(side * 1.2, 2.6, 2.6), 1.2, 7, col)
	K.forest(b, r, 8, Vector3(0, 0, -7), Vector2(22, 6), "yuvarlak", 2.5, 4.0)


## Garajonay Milli Parkı (La Gomera): sisli defne ormanı ve volkanik kaya sütunu Roque de Agando.
func build_unesco_380(b: Landmarks) -> void:
	var r := K.rng_for("garajonay")
	b.floor_disc(12.5, Color("#5e7d45"))
	K.rock(b, Vector3(2, 0, -3), 2.6, 10.0, Color("#6d5e52"), 7)
	b.cone(1.8, 2.4, Vector3(2, 10, -3), Color("#6d5e52"), 7)
	K.forest(b, r, 26, Vector3.ZERO, Vector2(22, 22), "yuvarlak", 2.6, 4.6, Rect2(-1.5, -6.5, 7, 7))
	for k in 5:
		var fog := b.ball(2.4, Vector3(r.randf_range(-9, 9), 5.5, r.randf_range(-9, 6)), Color(1, 1, 1, 0.35))
		fog.scale = Vector3(1.6, 0.5, 1.2)


## Cáceres eski şehri: surlar, kuleli soylu evleri, leylek yuvaları.
func build_unesco_384(b: Landmarks) -> void:
	var r := K.rng_for("caceres")
	var col := Color("#c3a57a")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#b59a74"))
	K.wall_line(b, Vector3(-11, 0, 9), Vector3(11, 0, 9), 4.0, 1.0, col, true, 7.0, 1.8)
	K.town(b, r, 12, Vector3(0, 0, -1), Vector2(20, 14), Color("#d9c4a0"), K.TILE, false, 2.0, 3.6, Rect2(-3, -3, 6, 6))
	for p in [Vector3(-1.5, 0, 0), Vector3(2.5, 0, -2.0)]:
		K.tower(b, p, 2.0, 8.5, col, "crenel")
		b.cyl(0.7, 0.9, 0.4, p + Vector3.UP * 9.0, Color("#5e4a35"), 10)


## Salamanca eski şehri: altın renkli kumtaşı; Yeni Katedral'in kubbe ve kulesi, Plaza Mayor.
func build_unesco_381(b: Landmarks) -> void:
	var gold := Color("#dcb36e")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#d3b989"))
	K.cathedral(b, Vector3(-3, 0, -3), 13.0, 5.0, 7.0, gold, gold.darkened(0.25), 1, "dome", 1.9, false, true, true)
	b.cyl(1.8, 1.8, 2.0, Vector3(-3, 7, -6), gold)
	b.dome(1.8, Vector3(-3, 9, -6), gold.darkened(0.2), 1.2)
	for k in 4:
		var rot := k * 90.0
		var c := Vector3(7, 0, 4)
		b.lbox(Vector3(7, 4.0, 1.4), c, Vector3(0, 0, 3.3), gold, rot)
	b.floor_rect(Vector2(5.4, 5.4), Vector3(7, 0, 4), Color("#e8d6ae"))


# --- FRANSA ---------------------------------------------------------------------

## Chartres Katedrali: biri sade (Romanesk) biri süslü (Gotik) iki farklı kule, uçan payandalar.
func build_unesco_81(b: Landmarks) -> void:
	b.floor_rect(Vector2(22, 24), Vector3.ZERO, K.STONE)
	var col := Color("#d4ccb8")
	K.cathedral(b, Vector3(0, 0, -1), 16.0, 5.6, 8.5, col, K.COPPER, 0, "spire", 1.0, true, true)
	K.tower(b, Vector3(-3.1, 0, 6.4), 2.7, 13.0, col, "spire", K.SLATE)
	K.tower(b, Vector3(3.1, 0, 6.4), 2.7, 14.0, col, "none")
	b.cyl(1.6, 0, 7.0, Vector3(3.1, 14, 6.4), col.darkened(0.05), 8).rotation_degrees.y = 22.5
	for k in 4:
		b.cone(0.18, 2.6, Vector3(3.1 + (k % 2 - 0.5) * 2.2, 14, 6.4 + (int(k / 2) - 0.5) * 2.2), col, 6)


## Versay Sarayı: uzun simetrik cephe, Mermer Avlu, Fransız bahçesi ve havuzlar.
func build_unesco_83(b: Landmarks) -> void:
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#d9cfb5"))
	K.palace(b, Vector3(0, 0, -7), 20.0, 3.6, 4.2, Color("#efe4cc"), K.SLATE, true, false, 0.0, true)
	for x in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		b.box(Vector3(0.5, 0.25, 0.5), Vector3(x, 5.25, -5.2), K.GOLD)
	b.floor_rect(Vector2(20, 10), Vector3(0, 0, 6), K.GRASS)
	K.water(b, Vector2(3, 9), Vector3(0, 0, 6.5))
	K.water_disc(b, 2.0, Vector3(0, 0, 1.2))
	for x in [-7.5, -4.5, 4.5, 7.5]:
		for z in [3.0, 6.0, 9.0]:
			b.cone(0.55, 1.8, Vector3(x, 0, z), K.PINE, 8)


## Fontainebleau Sarayı: at nalı biçimli dış merdiven, kırma çatılı kanatlar, park.
func build_unesco_160(b: Landmarks) -> void:
	var r := K.rng_for("fontainebleau")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#d8cfb7"))
	K.palace(b, Vector3(0, 0, -6), 16.0, 4.0, 4.6, Color("#e8dcc0"), K.SLATE, true, false, 0.0, false)
	for x in [-6.0, 0.0, 6.0]:
		K.tower(b, Vector3(x, 0, -4.2), 2.0, 6.5, Color("#e8dcc0"), "pyramid", K.SLATE)
	for side in [-1.0, 1.0]:
		for k in 6:
			var a := PI * k / 5.0
			b.box(Vector3(1.2, 0.3 + k * 0.4, 0.8), Vector3(side * (1.8 + sin(a) * 1.6), 0, -3.2 + k * 0.5), Color("#e6dac0"), 0, true)
	K.forest(b, r, 12, Vector3(0, 0, 7), Vector2(22, 8), "yuvarlak", 2.5, 4.0, Rect2(-3, 1, 6, 12))


## Amiens Katedrali: Fransa'nın en büyük Gotik katedrali; çok yüksek nef ve ince sivri kule.
func build_unesco_162(b: Landmarks) -> void:
	b.floor_rect(Vector2(22, 24), Vector3.ZERO, K.STONE)
	var col := Color("#d9d1bd")
	K.cathedral(b, Vector3(0, 0, -0.5), 17.0, 5.6, 10.5, col, K.SLATE, 2, "crenel", 1.35, true, true)
	b.cyl(0.6, 0, 8.0, Vector3(0, 15.4, -3), K.SLATE, 8)


## Arles: Roma amfitiyatrosu (arena) ve antik tiyatro.
func build_unesco_164(b: Landmarks) -> void:
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#d6c8a8"))
	K.amphitheatre(b, Vector3(-2, 0, -3), 8.0, 6.0, 4.4, Color("#d9c6a0"), 28)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		K.tower(b, Vector3(-2 + cos(a) * 8.4, 0, -3 + sin(a) * 6.4), 1.8, 6.5, Color("#d2bc94"), "crenel")
	K.theatre(b, Vector3(7, 0, 7.5), 3.6, K.STONE, 4, true, 180)


## Pont du Gard: Gardon Nehri üstünde üç katlı Roma su kemeri.
func build_unesco_344(b: Landmarks) -> void:
	var r := K.rng_for("pontdugard")
	var col := Color("#d8bf8f")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#a8b37a"))
	K.water(b, Vector2(24, 6), Vector3(0, -0.04, 1))
	b.arcade(22.0, 6.0, 2.0, 3.6, 1.2, 4.2, Vector3(0, 0, 1), col, 0, true)
	b.arcade(22.0, 4.8, 1.8, 3.6, 1.0, 3.2, Vector3(0, 6.0, 1), col, 0, false)
	b.arcade(22.0, 2.0, 1.4, 1.0, 0.4, 1.4, Vector3(0, 10.8, 1), col, 0, false)
	b.box(Vector3(22, 0.6, 1.5), Vector3(0, 12.8, 1), col.darkened(0.05))
	K.forest(b, r, 12, Vector3(0, 0, -7), Vector2(22, 6), "yuvarlak", 2.4, 3.6)


# --- BİRLEŞİK KRALLIK ------------------------------------------------------------

## Devler Kaldırımı: denize inen altıgen bazalt sütunları.
func build_unesco_369(b: Landmarks) -> void:
	var r := K.rng_for("giants")
	K.water(b, Vector2(24, 9), Vector3(0, 0, 8))
	b.floor_rect(Vector2(24, 15), Vector3(0, 0, -4.5), K.GRASS)
	for i in 10:
		for j in 8:
			var x := -9.0 + i * 1.6 + (j % 2) * 0.8
			var z := -2.0 + j * 1.4
			var dist := Vector2(x * 0.6, z - 3).length()
			if dist > 9.5:
				continue
			var h := maxf(0.3, 4.0 - z * 0.35 + r.randf_range(-0.4, 0.4))
			b.cyl(0.82, 0.82, h, Vector3(x, 0, z), K.BASALT.lightened(r.randf() * 0.12), 6, true)
	b.box(Vector3(24, 6, 3), Vector3(0, 0, -10.5), Color("#6b6560"), 0, true)


## Durham Kalesi ve Katedrali: nehir kıvrımında tepe; Romanesk katedralin üç kare kulesi.
func build_unesco_370(b: Landmarks) -> void:
	var r := K.rng_for("durham")
	var col := Color("#c4b195")
	K.water(b, Vector2(24, 4), Vector3(0, 0, 9.5))
	b.cyl(11.0, 9.5, 2.0, Vector3(0, 0, -1), K.GRASS, 24, true)
	K.cathedral(b, Vector3(-2, 2, -2), 14.0, 5.0, 7.0, col, K.SLATE, 2, "crenel", 1.4, false, false, true)
	K.tower(b, Vector3(-2, 2, -4.2), 3.4, 11.0, col, "crenel")
	K.round_tower(b, Vector3(6.5, 2, -1), 2.2, 5.0, col, "crenel")
	K.forest(b, r, 10, Vector3(0, 0, 6.5), Vector2(22, 3), "yuvarlak", 2.4, 3.6)


## Ironbridge Vadisi: 1779'da yapılan dünyanın ilk dökme demir köprüsü.
func build_unesco_371(b: Landmarks) -> void:
	var r := K.rng_for("ironbridge")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, K.GRASS)
	K.water(b, Vector2(6, 24), Vector3(0, -0.04, 0))
	var iron := Color("#3f3a36")
	for side in [-1.0, 1.0]:
		b.box(Vector3(3.5, 3.2, 4.2), Vector3(side * 4.8, 0, 0), Color("#9d8f7b"), 0, true)
	for k in 5:
		var rr := 3.6 - k * 0.15
		for s in 16:
			var a := PI * (s + 0.5) / 16.0
			var seg := b.box(Vector3(rr * PI / 16.0 + 0.05, 0.14, 0.12), Vector3(cos(a) * rr, 3.2 + sin(a) * rr * 0.55 - rr * 0.55 + 1.6, -1.8 + k * 0.9), iron)
			seg.rotation.z = atan2(cos(a) * 0.55, -sin(a))
	b.box(Vector3(9.8, 0.3, 4.4), Vector3(0, 4.7, 0), iron)
	K.forest(b, r, 12, Vector3(0, 0, 0), Vector2(22, 22), "yuvarlak", 2.4, 3.8, Rect2(-7, -3, 14, 6))
	b.cyl(0.6, 0.45, 6.0, Vector3(-8, 0, -8), K.RED_BRICK, 10)


## St Kilda: Atlantik'te sarp adalar, deniz kayalıkları ve taş barınaklar (cleit).
func build_unesco_387(b: Landmarks) -> void:
	var r := K.rng_for("stkilda")
	K.water(b, Vector2(24, 24), Vector3(0, -0.04, 0))
	b.cyl(8.0, 5.0, 6.0, Vector3(-2, 0, -3), Color("#6e7d4f"), 9, true)
	b.cyl(5.0, 2.0, 4.0, Vector3(-2, 6, -3), Color("#7a8857"), 9)
	K.rock(b, Vector3(8, 0, 4), 1.8, 7.0, Color("#5e5a55"), 6)
	K.rock(b, Vector3(6, 0, 8), 1.2, 4.0, Color("#5e5a55"), 6)
	for k in 7:
		var p := Vector3(-6 + r.randf() * 8, 6.0 + 0.2, -6 + r.randf() * 6)
		var c := b.dome(0.7, p, Color("#8a8378"), 0.8)
	for k in 6:
		b.box(Vector3(1.8, 1.4, 1.4), Vector3(-5 + k * 1.9, 0, 4.2), Color("#9a9182"), 0, true)


## Blenheim Sarayı: İngiliz Barok sarayı; iki yan avlu, kuleli köşeler, geniş park.
func build_unesco_425(b: Landmarks) -> void:
	var r := K.rng_for("blenheim")
	var col := Color("#d9c393")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, K.GRASS)
	K.palace(b, Vector3(0, 0, -6), 12.0, 4.0, 5.0, col, col.darkened(0.3), true, false, 0.0, false)
	b.box(Vector3(5, 1.5, 0.6), Vector3(0, 5, -3.7), col)
	b.roof(Vector3(5.2, 1.6, 0.6), Vector3(0, 6.5, -3.7), col, 0)
	for x in [-6.5, 6.5]:
		K.tower(b, Vector3(x, 0, -6), 2.2, 7.5, col, "pyramid", col.darkened(0.25))
	K.forest(b, r, 10, Vector3(0, 0, 7), Vector2(22, 8), "yuvarlak", 3.0, 4.5, Rect2(-3, 1, 6, 12))
	K.water(b, Vector2(22, 2.2), Vector3(0, 0, 10.5))


## Bath: Roma hamamı (Büyük Havuz) ve Bath Manastır Kilisesi, Georgian taş evler.
func build_unesco_428(b: Landmarks) -> void:
	var col := Color("#dcc596")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#d0bd92"))
	b.box(Vector3(10, 0.6, 7), Vector3(-4, 0, 3), col)
	K.water(b, Vector2(7.6, 4.6), Vector3(-4, 0.55, 3), Color("#5d9e86"))
	for x in [-8.0, -6.0, -4.0, -2.0, 0.0]:
		for z in [0.0, 6.0]:
			b.cyl(0.25, 0.22, 2.6, Vector3(x, 0.6, z), col, 10)
			b.box(Vector3(0.4, 0.4, 0.4), Vector3(x, 3.2, z), Color("#c9b083"))
	K.cathedral(b, Vector3(5, 0, -3), 11.0, 4.4, 6.0, col, col.darkened(0.25), 0, "spire", 1.0, false, true, true)
	K.tower(b, Vector3(5, 0, -3), 2.6, 9.0, col, "crenel")
	for k in 5:
		K.house(b, Vector3(-10 + k * 3.0, 0, -9), Vector3(2.8, 4.0, 2.4), col, K.SLATE)


## Roma İmparatorluğu Sınırları (Hadrian Duvarı): tepeleri izleyen taş duvar, kale-kule (milecastle).
func build_unesco_430(b: Landmarks) -> void:
	var r := K.rng_for("hadrian")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, K.GRASS)
	var pts := [Vector3(-12, 0, 2), Vector3(-6, 1.2, -1), Vector3(0, 2.2, 1.5), Vector3(6, 1.0, -0.5), Vector3(12, 0, 1)]
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[i + 1]
		b.cyl(4.0, 3.0, a.y + 0.2, Vector3(a.x, 0, a.z - 2.5), Color("#83935a"), 8)
		K.wall_line(b, a, c, 1.8, 1.0, Color("#a09783"), false)
	b.box(Vector3(5, 2.4, 4), Vector3(0, 2.2, 3.2), Color("#a09783"), 0, true)
	b.box(Vector3(4.2, 2.5, 3.2), Vector3(0, 2.2, 3.2), K.GRASS)
	K.forest(b, r, 6, Vector3(0, 0, -7), Vector2(22, 6), "yuvarlak", 2.0, 3.0)


# --- ALMANYA ---------------------------------------------------------------------

## Aachen Katedrali: Şarlman'ın sekizgen Palatin Şapeli (kubbeli) ve Gotik koro.
func build_unesco_3(b: Landmarks) -> void:
	var col := Color("#d3c4a6")
	b.floor_rect(Vector2(22, 24), Vector3.ZERO, K.STONE)
	b.cyl(4.6, 4.6, 7.0, Vector3(0, 0, 0), col, 8, true).rotation_degrees.y = 22.5
	b.cyl(3.4, 2.0, 3.0, Vector3(0, 7, 0), K.SLATE, 8).rotation_degrees.y = 22.5
	b.dome(2.0, Vector3(0, 10, 0), K.COPPER, 1.2)
	b.box(Vector3(5, 10, 8), Vector3(0, 0, -7.5), col, 0, true)
	b.roof(Vector3(5.3, 3.0, 8.2), Vector3(0, 10, -7.5), K.SLATE, 0)
	b.window_row(4, 7, 2.5, 0.8, 6.0, Vector3(0, 0, -7.5), 2.55, 90, Landmarks.KOYU, true)
	b.window_row(4, 7, 2.5, 0.8, 6.0, Vector3(0, 0, -7.5), 2.55, -90, Landmarks.KOYU, true)
	K.tower(b, Vector3(0, 0, 5.2), 2.4, 12.0, col, "spire", K.SLATE)


## Speyer Katedrali: dünyanın en büyük Romanesk kiliselerinden; dört kule, iki kubbe.
func build_unesco_168(b: Landmarks) -> void:
	var col := Color("#c99a7a")
	b.floor_rect(Vector2(22, 24), Vector3.ZERO, K.STONE)
	K.cathedral(b, Vector3(0, 0, 0), 17.0, 5.0, 7.0, col, K.SLATE, 0, "spire", 1.0, false, false, true)
	for z in [7.6, -7.0]:
		for x in [-2.6, 2.6]:
			K.tower(b, Vector3(x, 0, z), 1.8, 12.0, col, "pyramid", K.SLATE)
		b.cyl(1.8, 1.8, 2.0, Vector3(0, 7, z - (0.6 if z > 0 else -0.6)), col, 8)
		b.cyl(2.0, 0.2, 2.2, Vector3(0, 9, z - (0.6 if z > 0 else -0.6)), K.SLATE, 8)


## Wies Hac Kilisesi: Bavyera çayırında beyaz Rokoko kilisesi, kırmızı çatı ve kule.
func build_unesco_271(b: Landmarks) -> void:
	var r := K.rng_for("wies")
	b.floor_disc(12.5, K.GRASS)
	b.cyl(4.2, 4.2, 6.0, Vector3(0, 0, 1.5), K.LIME, 20, true).scale = Vector3(1, 1, 1.35)
	b.dome(4.2, Vector3(0, 6, 1.5), K.TILE, 0.55).scale = Vector3(1, 0.55, 1.35)
	b.box(Vector3(4, 6, 6), Vector3(0, 0, -5), K.LIME, 0, true)
	b.roof(Vector3(4.3, 2.0, 6.2), Vector3(0, 6, -5), K.TILE, 0)
	K.tower(b, Vector3(2.6, 0, -7), 1.6, 9.0, K.LIME, "onion", K.COPPER)
	b.window_row(4, 6, 2.5, 0.8, 2.0, Vector3(0, 0, 1.5), 5.6, 0, Color("#b9cbd8"), true)
	K.mountain(b, Vector3(-6, 0, -10), 5.0, 8.0, Color("#6f7d6a"), true)
	K.mountain(b, Vector3(6, 0, -10.5), 5.0, 9.0, Color("#6f7d6a"), true)
	K.forest(b, r, 6, Vector3(0, 0, 9), Vector2(22, 3), "cam", 2.5, 4.0)


## Lübeck: Hansa şehri; iki konik kuleli Holstentor kapısı ve tuğla Gotik kiliseler.
func build_unesco_272(b: Landmarks) -> void:
	var r := K.rng_for("lubeck")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#a39a8a"))
	var brick := K.RED_BRICK
	b.box(Vector3(5.0, 6.0, 3.6), Vector3(0, 0, 4), brick, 0, true)
	b.roof(Vector3(3.8, 2.0, 5.2), Vector3(0, 6, 4), K.SLATE, 90)
	for x in [-3.6, 3.6]:
		K.round_tower(b, Vector3(x, 0, 4), 1.9, 7.0, brick, "cone", K.SLATE)
	b.opening(1.6, 3.0, Vector3(0, 0, 5.84))
	b.window_row(4, 4, 3.6, 0.4, 0.8, Vector3(0, 0, 4), 1.8, 0, Landmarks.KOYU, true)
	K.cathedral(b, Vector3(0, 0, -5), 10.0, 4.4, 7.0, brick, K.COPPER, 2, "spire", 2.0, false, true, false)
	K.town(b, r, 8, Vector3(0, 0, -2), Vector2(22, 8), Color("#b85a3e"), K.TILE, false, 3.0, 4.5, Rect2(-4, -11, 8, 18))


## Potsdam ve Berlin sarayları: Sanssouci; teraslı bağların tepesinde tek katlı Rokoko saray.
func build_unesco_532(b: Landmarks) -> void:
	var col := Color("#f0dc9a")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, K.GRASS)
	for k in 6:
		b.box(Vector3(16 - k * 0.4, 0.9, 2.2), Vector3(0, k * 0.9, 6.0 - k * 2.2), Color("#9a8c6f"), 0, true)
		for x in 7:
			b.box(Vector3(0.6, 0.5, 0.3), Vector3(-6 + x * 2.0, k * 0.9 + 0.9, 6.6 - k * 2.2), K.LEAF)
	K.stairs(b, Vector3(0, 0, 8.0), Vector3(0, 5.4, -5.0), 2.0, 14, Color("#c9bea3"))
	b.box(Vector3(14, 3.2, 3.0), Vector3(0, 5.4, -7.4), col, 0, true)
	b.box(Vector3(14.2, 0.9, 3.2), Vector3(0, 8.6, -7.4), K.COPPER)
	b.cyl(1.6, 1.6, 1.5, Vector3(0, 8.6, -6.6), col)
	b.dome(1.6, Vector3(0, 10.1, -6.6), K.COPPER, 1.1)
	K.water_disc(b, 1.8, Vector3(0, 0, 10.0))


## Lorsch Manastırı: Karolenj dönemi "Kral Salonu" (Torhalle): renkli taş kakmalı kapı yapısı.
func build_unesco_515(b: Landmarks) -> void:
	var r := K.rng_for("lorsch")
	b.floor_disc(12.5, K.GRASS)
	b.box(Vector3(7, 4.0, 3.2), Vector3(0, 0, 2), Color("#d9c8a8"), 0, true)
	b.arcade(7.0, 2.6, 3.3, 1.4, 0.6, 1.6, Vector3(0, 0, 2), Color("#d9c8a8"), 0, false)
	for row in 2:
		for k in 10:
			var c := Color("#b5574a") if (k + row) % 2 == 0 else Color("#efe4cf")
			var tile := b.box(Vector3(0.5, 0.5, 0.05), Vector3(-2.7 + k * 0.6, 2.8 + row * 0.55, 3.62), c)
			tile.rotation_degrees.z = 45
	b.roof(Vector3(3.4, 2.2, 7.2), Vector3(0, 4.0, 2), K.TILE, 90)
	b.box(Vector3(8, 1.0, 3), Vector3(0, 0, -6), Color("#cdbd9c"), 0, true)
	K.forest(b, r, 8, Vector3(0, 0, -8), Vector2(22, 6), "yuvarlak", 3.0, 4.5)


## Bamberg: nehrin ortasında köprü üstündeki Eski Belediye binası, dört kuleli katedral.
func build_unesco_624(b: Landmarks) -> void:
	var r := K.rng_for("bamberg")
	b.floor_rect(Vector2(24, 24), Vector3.ZERO, Color("#b4ab98"))
	K.water(b, Vector2(24, 5), Vector3(0, -0.02, 5))
	b.arcade(10.0, 1.6, 3.0, 1.6, 0.6, 1.0, Vector3(0, 0, 5), K.STONE, 90, true)
	b.box(Vector3(3.0, 4.0, 4.6), Vector3(0, 1.6, 5), Color("#f2e3c2"), 0, true)
	b.roof(Vector3(3.2, 1.8, 4.8), Vector3(0, 5.6, 5), K.TILE, 0)
	K.tower(b, Vector3(0, 1.6, 5), 1.4, 6.5, Color("#f2e3c2"), "onion", K.COPPER)
	K.cathedral(b, Vector3(0, 0, -6), 10.0, 4.0, 6.0, Color("#c7b48f"), K.COPPER, 2, "spire", 1.8, false, false, true)
	for x in [-2.2, 2.2]:
		K.tower(b, Vector3(x, 0, -10.5), 1.4, 10.0, Color("#c7b48f"), "spire", K.COPPER)
	K.town(b, r, 8, Vector3(0, 0, 10.0), Vector2(22, 3), Color("#e9d7b3"), K.TILE, false, 2.4, 3.6)
