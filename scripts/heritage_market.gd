class_name HeritageMarket
extends RefCounted

const CATALOG_PATH := "res://data/yerel_pazar.json"
const SIGN_Y := 2.37
const SIGN_Z := 1.17
static var _catalog: Dictionary = {}


static func items(site: Dictionary, food: bool) -> Array[Dictionary]:
	if _catalog.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
		if data is Dictionary:
			_catalog = data
	var site_id := str(site["id"])
	var names: Array = _catalog.get(site_id, [])
	if names.size() != 3:
		return []
	var region := str(site.get("sehir", ""))
	if food:
		return [
			{"id": site_id + "|yemek|0", "name": names[1], "cost": 12, "region": region, "category": "Yöresel yemek"},
			{"id": site_id + "|yemek|1", "name": names[2], "cost": 9, "region": region, "category": "Yöresel tat"},
		]
	return [
		{"id": site_id + "|hediye|0", "name": names[0], "cost": 18, "region": region, "category": "Hatıra eşyası"},
		{"id": site_id + "|hediye|1", "name": "Miras kartpostalı", "cost": 8, "region": str(site["ad"]), "category": "Kartpostal"},
	]


static func country_progress(country: String) -> Vector2i:
	var progress := Vector2i.ZERO
	for site in ContentDB.sites_for_country(country):
		for food in [false, true]:
			var options := items(site, food)
			if options.is_empty():
				continue
			progress.y += 1
			if options.any(func(item): return GameState.market_log.has(item["id"])):
				progress.x += 1
	return progress


static func backpack(country: String) -> Array[Dictionary]:
	var bag: Array[Dictionary] = []
	for key in GameState.market_log:
		var parts := str(key).split("|")
		if parts.size() != 3 or not parts[2].is_valid_int():
			continue
		var site := ContentDB.get_site(parts[0])
		if site.is_empty() or site["ulke_kodu"] != country:
			continue
		var options := items(site, parts[1] == "yemek")
		var index := parts[2].to_int()
		if index >= 0 and index < options.size() and options[index]["id"] == key:
			bag.append(options[index])
	return bag


## Tezgâhların pazar merkezine göre yan uzaklığı (m). İki tezgâh arasında rahat yürüme boşluğu kalır.
const STALL_X := 3.6


static func sign_position(market: Node3D, food: bool) -> Vector3:
	return market.to_global(Vector3(STALL_X if food else -STALL_X, SIGN_Y, SIGN_Z))


## Tezgâhın ortası (tıklama ve "yakında mı?" denetimi için).
static func stall_center(market: Node3D, food: bool) -> Vector3:
	return market.to_global(Vector3(STALL_X if food else -STALL_X, 1.0, 0.4))


static func add_stalls(parent: Node3D, at: Vector3, front: Vector3, site: Dictionary = {}, size := 1.0) -> void:
	var market := Node3D.new()
	market.scale = Vector3.ONE * size
	market.name = "Pazar"
	market.position = at
	market.rotation.y = atan2(front.x, front.z)
	parent.add_child(market)
	_stall(market, Vector3(-STALL_X, 0, 0), Color("#146f6a"), "Hediyelik Eşya")
	_stall(market, Vector3(STALL_X, 0, 0), Color("#a04b32"), "Yöresel Yemek")
	_gift_props(market, Vector3(-STALL_X, 0, 0), site)
	_food_props(market, Vector3(STALL_X, 0, 0))


static func _stall(parent: Node3D, center: Vector3, accent: Color, title: String) -> void:
	var wood := Color("#754d38")
	var counter := TravelModels.box(parent, Vector3(3.1, 0.9, 1.9), center + Vector3(0, 0.45, 0), wood)
	Dokular.apply(counter.material_override, "ahsap")
	var top := TravelModels.box(parent, Vector3(3.25, 0.12, 2.0), center + Vector3(0, 0.96, 0), Color("#e9c189"))
	Dokular.apply(top.material_override, "ahsap")
	for x in [-1.41, 1.41]:
		TravelModels.box(parent, Vector3(0.13, 2.7, 0.13), center + Vector3(x, 1.35, -0.75), wood)
	for i in range(7):
		TravelModels.box(parent, Vector3(0.47, 0.18, 2.1), center + Vector3((i - 3) * 0.47, 2.66, 0), accent if i % 2 == 0 else Color("#f5d9a3"))
	var board := center + Vector3(0, SIGN_Y, SIGN_Z)
	TravelModels.box(parent, Vector3(3.22, 0.48, 0.12), board - Vector3(0, 0, 0.08), Color("#caa266"))
	TravelModels.box(parent, Vector3(3.08, 0.37, 0.065), board - Vector3(0, 0, 0.03), accent.darkened(0.23))
	for x in [-1.42, 1.42]:
		TravelModels.cylinder(parent, 0.036, 0.03, board + Vector3(x, 0, 0.017), Color("#e2bd78")).rotation_degrees.x = 90
	var sign := Label3D.new()
	sign.text = title
	sign.font = JournalTheme.EMPHASIS
	sign.font_size = 34
	sign.pixel_size = 0.009
	sign.modulate = Color("#fff4d8")
	sign.outline_size = 2
	sign.position = board + Vector3(0, 0, 0.028)
	parent.add_child(sign)


## Yemek tezgâhı: tabaklarda yöresel yemekler, ekmek sepeti, tencere (uzaktan "büfe" olduğu anlaşılsın).
static func _food_props(parent: Node3D, c: Vector3) -> void:
	var top := 1.02
	var plate := Color("#f4efe4")
	var dishes := [
		[Vector3(-0.95, 0, 0.45), Color("#d9a441"), Color("#b5462c")],   # makarna / sos
		[Vector3(-0.05, 0, 0.55), Color("#c9822f"), Color("#e9c46a")],   # kızarmış / hamur işi
		[Vector3(0.85, 0, 0.45), Color("#7a9a3a"), Color("#e8dcc0")],    # sebze / peynir
	]
	for d in dishes:
		var p: Vector3 = c + d[0] + Vector3(0, top, 0)
		TravelModels.cylinder(parent, 0.34, 0.035, p, plate)
		TravelModels.cylinder(parent, 0.26, 0.02, p + Vector3(0, 0.03, 0), (d[1] as Color).darkened(0.15))
		for k in 5:
			var a := TAU * k / 5.0
			var ball := SphereMesh.new()
			ball.radius = 0.07
			ball.height = 0.1
			TravelModels.mesh_part(parent, ball, p + Vector3(cos(a) * 0.14, 0.07, sin(a) * 0.14), d[2] if k % 2 == 0 else d[1])
	# Ekmek sepeti
	var basket_at := c + Vector3(0.6, top + 0.12, -0.35)
	TravelModels.cylinder(parent, 0.36, 0.24, basket_at, Color("#a67c46"))
	for k in 3:
		var loaf := CapsuleMesh.new()
		loaf.radius = 0.09
		loaf.height = 0.42
		var l := TravelModels.mesh_part(parent, loaf, basket_at + Vector3(-0.15 + k * 0.15, 0.16, 0), Color("#d49a52"))
		l.rotation_degrees = Vector3(90, 20 * (k - 1), 0)
	# Buharı tüten tencere
	var pot_at := c + Vector3(-0.6, top + 0.2, -0.4)
	TravelModels.cylinder(parent, 0.3, 0.38, pot_at, Color("#6f4a33"))
	TravelModels.cylinder(parent, 0.27, 0.02, pot_at + Vector3(0, 0.2, 0), Color("#b8572f"))


## Hediyelik tezgâhı: alanın fotoğraflı kartpostal standı, seramik testiler, küçük maket.
static func _gift_props(parent: Node3D, c: Vector3, site: Dictionary) -> void:
	var top := 1.02
	var tex: Texture2D = ContentDB.site_image(site) if not site.is_empty() else null
	# Kartpostal standı (eğik ahşap pano, üstünde üç kartpostal)
	var rack_at := c + Vector3(0.75, top + 0.42, -0.25)
	var rack := TravelModels.box(parent, Vector3(1.2, 0.85, 0.06), rack_at, Color("#8a5a3c"))
	rack.rotation_degrees.x = -14
	for k in 3:
		var card_at := rack_at + Vector3(-0.38 + k * 0.38, 0.05 - (k % 2) * 0.06, 0.06)
		var frame := TravelModels.box(parent, Vector3(0.34, 0.25, 0.012), card_at, Color("#fbf4e4"))
		frame.rotation_degrees.x = -14
		if tex:
			var pic := Sprite3D.new()
			pic.texture = tex
			pic.pixel_size = 0.3 / float(tex.get_width())
			pic.position = card_at + Vector3(0, 0.0, 0.012)
			pic.rotation_degrees.x = -14
			pic.shaded = false
			pic.double_sided = false
			parent.add_child(pic)
	# Seramik testiler
	var jar_colors := [Color("#2f6f8f"), Color("#c06a3c"), Color("#e3d3a8")]
	for k in 3:
		var jar := SphereMesh.new()
		jar.radius = 0.16 + k * 0.02
		jar.height = 0.42 + k * 0.06
		var at := c + Vector3(-1.05 + k * 0.33, top + jar.height * 0.5, 0.45)
		TravelModels.mesh_part(parent, jar, at, jar_colors[k])
		TravelModels.cylinder(parent, 0.07, 0.1, at + Vector3(0, jar.height * 0.5, 0), (jar_colors[k] as Color).darkened(0.2))
	# Küçük maket (sütunlu yapı)
	var base_at := c + Vector3(-0.25, top + 0.04, -0.35)
	TravelModels.box(parent, Vector3(0.6, 0.06, 0.4), base_at, Color("#e9e0cc"))
	for k in 4:
		TravelModels.cylinder(parent, 0.035, 0.32, base_at + Vector3(-0.22 + k * 0.146, 0.19, 0.12), Color("#f2ead8"))
	TravelModels.box(parent, Vector3(0.62, 0.07, 0.42), base_at + Vector3(0, 0.38, 0), Color("#e9e0cc"))


static var _product_photos: Dictionary = {}
static var _product_photos_loaded := false


static func item_image_credit(item: Dictionary) -> Dictionary:
	if not _product_photos_loaded:
		_product_photos_loaded = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/pazar_gorselleri.json"))
		if data is Dictionary:
			_product_photos = data
	return _product_photos.get(str(item["id"]), {})


static func item_image(item: Dictionary) -> Texture2D:
	var credit := item_image_credit(item)
	if not credit.is_empty():
		return ContentDB.load_image("res://assets/items/pazar/" + str(credit["file"]))
	var name := str(item["name"]).to_lower()
	var index := 0
	if "|yemek|" in str(item["id"]):
		index = 8
		if "pilav" in name or "pirinç" in name:
			index = 10
		elif "ekmek" in name or "peynir" in name:
			index = 11
		elif str(item["category"]) == "Yöresel tat":
			index = 9
	elif str(item["category"]) == "Kartpostal":
		index = 2
	elif "maket" in name or "minyatür" in name or "taş" in name:
		index = 3
	elif "dokuma" in name or "işleme" in name or "örme" in name:
		index = 1
	elif "ahşap" in name or "kutu" in name:
		index = 4
	elif "boncuk" in name or "cam" in name:
		index = 5
	elif "baskı" in name or "gravür" in name:
		index = 6
	return ContentDB.load_image("res://assets/items/pazar/temsil_%02d.webp" % index)
