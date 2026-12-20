# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Gerçek rotalar: uçak büyük daire (küre üzerindeki en kısa yol) boyunca uçar; gemi deniz yollarını
# (boğazlar, Süveyş/Panama kanalları), tren ve otobüs kara ağını izler (data/ulasim_aglari.json).
# İki araçlı seçenekler data/rotalar.csv dosyasındadır (ör. gemi + tren, aktarma: Cibuti Limanı).
# options(varış_ülkesi) yolculuk seçeneklerini, mesafeyi (km), gün sayısını ve bilet parasını verir.
class_name Rota
extends RefCounted

const NETWORK_PATH := "res://data/ulasim_aglari.json"
const COMBOS_PATH := "res://data/rotalar.csv"
const EARTH_KM := 6371.0
## Liman/gar ağa en fazla bu kadar uzaksa bağlanır (km).
const ATTACH_KM := {"deniz": 520.0, "kara": 480.0}
## Ülke içi kısa yolculuklar ağ olmadan düz gidilir (km).
const LOCAL_KM := 260.0

static var _net: Dictionary = {}
static var _combos: Array[Dictionary] = []
static var _cache: Dictionary = {}


static func _load() -> void:
	if not _net.is_empty():
		return
	var file := FileAccess.open(NETWORK_PATH, FileAccess.READ)
	if file:
		var data = JSON.parse_string(file.get_as_text())
		if typeof(data) == TYPE_DICTIONARY:
			_net = data
	if _net.is_empty():
		_net = {"deniz": {"nodes": {}, "edges": []}, "kara": {"nodes": {}, "edges": []}}
	for key in ["deniz", "kara"]:
		var graph: Dictionary = _net.get(key, {})
		var adj := {}
		for id in graph.get("nodes", {}):
			adj[id] = []
		for e in graph.get("edges", []):
			if e.size() < 2 or not adj.has(e[0]) or not adj.has(e[1]):
				push_warning("Ulaşım ağı: bilinmeyen düğüm %s" % str(e))
				continue
			var mode := str(e[2]) if e.size() > 2 else ""
			adj[e[0]].append([e[1], mode])
			adj[e[1]].append([e[0], mode])
		graph["adj"] = adj
	_combos = ContentDB.read_csv(COMBOS_PATH)


static func speed(vehicle_id: String) -> float:
	_load()
	return float(_net.get("speed_km_per_day", {}).get(vehicle_id, 700.0))


static func node_point(graph: Dictionary, id: String) -> Vector2:
	var n: Array = graph["nodes"][id]
	return Vector2(float(n[0]), float(n[1]))


## İki nokta arası büyük daire uzaklığı (km). Noktalar Vector2(boylam, enlem).
static func km(a: Vector2, b: Vector2) -> float:
	var la1 := deg_to_rad(a.y)
	var la2 := deg_to_rad(b.y)
	var dla := la2 - la1
	var dlo := deg_to_rad(b.x - a.x)
	var h := sin(dla / 2.0) ** 2 + cos(la1) * cos(la2) * sin(dlo / 2.0) ** 2
	return 2.0 * EARTH_KM * asin(minf(1.0, sqrt(h)))


static func path_km(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += km(points[i - 1], points[i])
	return total


## Büyük daire yayı: haritada eğri görünür ama küre üzerinde en kısa yoldur.
static func great_circle(a: Vector2, b: Vector2, steps := 48) -> PackedVector2Array:
	var pa := _to_vec(a)
	var pb := _to_vec(b)
	var omega := acos(clampf(pa.dot(pb), -1.0, 1.0))
	var out := PackedVector2Array()
	if omega < 0.0001:
		out.append(a)
		out.append(b)
		return out
	var last_lon := a.x
	for i in steps + 1:
		var t := float(i) / steps
		var p := (pa * sin((1.0 - t) * omega) + pb * sin(t * omega)) / sin(omega)
		var ll := _to_lonlat(p)
		# Tarih değiştirme çizgisini geçince boylamı sürekli tut (harita çizimi için).
		while ll.x - last_lon > 180.0:
			ll.x -= 360.0
		while ll.x - last_lon < -180.0:
			ll.x += 360.0
		last_lon = ll.x
		out.append(ll)
	return out


static func _to_vec(ll: Vector2) -> Vector3:
	var lat := deg_to_rad(ll.y)
	var lon := deg_to_rad(ll.x)
	return Vector3(cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat))


static func _to_lonlat(v: Vector3) -> Vector2:
	return Vector2(rad_to_deg(atan2(v.y, v.x)), rad_to_deg(asin(clampf(v.z, -1.0, 1.0))))


## Noktaya en yakın (en çok 3) düğüm: [[id, km], ...], yakından uzağa.
static func _nearest_list(graph: Dictionary, p: Vector2, max_km: float) -> Array:
	var all: Array = []
	for id in graph["nodes"]:
		var d := km(p, node_point(graph, id))
		if d <= max_km:
			all.append([id, d])
	all.sort_custom(func(x, y): return x[1] < y[1])
	return all.slice(0, 3)


## Ağ içinde en kısa yol (Dijkstra). mode_block: bu kipteki kenarlar kullanılmaz ("r" otobüs, "y" tren için).
static func _shortest(graph: Dictionary, from_id: String, to_id: String, mode_block: String) -> Array:
	var dist := {from_id: 0.0}
	var prev := {}
	var open := [from_id]
	var done := {}
	while not open.is_empty():
		var best_i := 0
		for i in open.size():
			if dist[open[i]] < dist[open[best_i]]:
				best_i = i
		var u: String = open[best_i]
		open.remove_at(best_i)
		if u == to_id:
			break
		if done.has(u):
			continue
		done[u] = true
		for pair in graph["adj"][u]:
			var v: String = pair[0]
			if mode_block != "" and pair[1] == mode_block:
				continue
			var nd: float = dist[u] + km(node_point(graph, u), node_point(graph, v))
			if nd < dist.get(v, INF):
				dist[v] = nd
				prev[v] = u
				if not open.has(v):
					open.append(v)
	if not dist.has(to_id):
		return []
	var path := [to_id]
	while path[0] != from_id:
		path.push_front(prev[path[0]])
	return path


## Bir aracın iki nokta arasındaki rotası. {ok, points, km, stops: [{t, ad, bilgi}], neden}
static func leg(vehicle_id: String, from: Vector2, to: Vector2) -> Dictionary:
	_load()
	var key := "%s|%s|%s" % [vehicle_id, from, to]
	if _cache.has(key):
		return _cache[key]
	var result := _leg(vehicle_id, from, to)
	_cache[key] = result
	return result


static func _leg(vehicle_id: String, from: Vector2, to: Vector2) -> Dictionary:
	var points := PackedVector2Array()
	var named: Array = []
	if vehicle_id == "ucak":
		points = great_circle(from, to)
		return _finish(points, named)
	var direct := km(from, to)
	if direct <= LOCAL_KM:
		points.append(from)
		points.append(to)
		return _finish(points, named)
	var net_key := "deniz" if vehicle_id == "gemi" else "kara"
	var graph: Dictionary = _net[net_key]
	var cand_a := _nearest_list(graph, from, ATTACH_KM[net_key])
	var cand_b := _nearest_list(graph, to, ATTACH_KM[net_key])
	if cand_a.is_empty() or cand_b.is_empty():
		return {"ok": false, "neden": "Bu araç için yakında %s yok." % ("liman" if net_key == "deniz" else "yol / demiryolu")}
	var block := ""
	if vehicle_id == "otobus":
		block = "r"
	elif vehicle_id in ["tren", "hizli_tren"]:
		block = "y"
	# En yakın 3 düğümü dene: karşı kıyıdaki bir düğüme (ör. Tanca yerine Algeciras) bağlanmasın.
	var ids: Array = []
	var best := INF
	for a in cand_a:
		for b in cand_b:
			var path := _shortest(graph, a[0], b[0], block)
			if path.is_empty():
				continue
			var total: float = a[1] + b[1]
			for i in range(1, path.size()):
				total += km(node_point(graph, path[i - 1]), node_point(graph, path[i]))
			if total < best:
				best = total
				ids = path
	if ids.is_empty():
		var why := "Deniz yoluyla bağlantı yok." if net_key == "deniz" else "Karadan bağlantı yok (deniz ya da okyanus aşılmalı)."
		return {"ok": false, "neden": why}
	points.append(from)
	for id in ids:
		var n: Array = graph["nodes"][id]
		var p := Vector2(float(n[0]), float(n[1]))
		if points[points.size() - 1].distance_to(p) > 0.05:
			points.append(p)
		if n.size() >= 4:
			named.append({"point": p, "ad": str(n[2]), "bilgi": str(n[3])})
	if points[points.size() - 1].distance_to(to) > 0.05:
		points.append(to)
	# Kara yolu, ağdaki ilk düğüm hedefin gerisindeyse ileri-geri gitmesin: aradaki gereksiz ucu at.
	return _finish(points, named)


static func _finish(points: PackedVector2Array, named: Array) -> Dictionary:
	var total := path_km(points)
	var stops: Array = []
	if not named.is_empty():
		var run := 0.0
		var ni := 0
		for i in range(1, points.size()):
			run += km(points[i - 1], points[i])
			while ni < named.size() and points[i].distance_to(named[ni]["point"]) < 0.01:
				stops.append({"t": run / maxf(total, 1.0), "ad": named[ni]["ad"], "bilgi": named[ni]["bilgi"]})
				ni += 1
	return {"ok": true, "points": points, "km": total, "stops": stops}


static func days_for(vehicle_id: String, distance_km: float) -> int:
	if vehicle_id == "ucak":
		return 1 if distance_km < 12000.0 else 2
	return maxi(1, ceili(distance_km / speed(vehicle_id)))


static func cost_for(vehicle: Dictionary, distance_km: float) -> int:
	var factor := clampf(0.45 + distance_km / 5000.0, 0.5, 1.5)
	return int(round(float(vehicle.get("cost", 200)) * factor / 10.0)) * 10


static func _entry(country: String, vehicle_id: String) -> Dictionary:
	return ContentDB.entry_point(country, vehicle_id)


## Başlangıç yeri: kara araçları gar (Ankara), gemi liman, uçak havalimanından kalkar.
static func _start(vehicle_id: String) -> Dictionary:
	var start := str(ContentDB.setting("start_country"))
	var id := "tren" if vehicle_id == "otobus" else vehicle_id
	return _entry(start, id)


## Varış ülkesine bütün yolculuk seçenekleri: tek araçlı ve iki araçlı (rotalar.csv).
static func options(dest: String) -> Array:
	_load()
	var out: Array = []
	for v in ContentDB.vehicles:
		var vid := str(v["id"])
		var start := _start(vid)
		var arrive := _entry(dest, vid)
		var opt := {"id": vid, "vehicles": [vid], "legs": [], "arrival": arrive, "note": str(v.get("note", ""))}
		if arrive.get("yedek", false) and vid != "ucak":
			opt["ok"] = false
			opt["neden"] = "%s ülkesinde bu araç için %s yok." % [ContentDB.country_name(dest),
				ContentDB.ENTRY_TYPES.get(str(arrive.get("istenen", "")), "giriş yeri")]
			out.append(opt)
			continue
		var l := leg(vid, start["lonlat"], arrive["lonlat"])
		opt["legs"] = [_leg_info(vid, start, arrive, l)]
		_total(opt)
		out.append(opt)
	for c in _combos:
		if str(c.get("ulke_kodu", "")).to_upper() != dest:
			continue
		var v1 := str(c.get("arac_1", ""))
		var v2 := str(c.get("arac_2", ""))
		if ContentDB.get_vehicle(v1).is_empty() or ContentDB.get_vehicle(v2).is_empty():
			continue
		var hub_ll := ContentDB.site_lonlat({"enlem": c.get("aktarma_enlem", ""), "boylam": c.get("aktarma_boylam", "")})
		if hub_ll == Vector2.INF:
			continue
		var hub := {"ad": str(c.get("aktarma_adi", "")), "lonlat": hub_ll, "tur": "aktarma"}
		var arrive := _entry(dest, v2)
		var over := ContentDB.site_lonlat({"enlem": c.get("varis_enlem", ""), "boylam": c.get("varis_boylam", "")})
		if over != Vector2.INF:
			arrive = {"tur": str(c.get("varis_tur", "liman")), "ad": str(c.get("varis_adi", "")), "lonlat": over, "yedek": false}
		var start := _start(v1)
		var l1 := leg(v1, start["lonlat"], hub_ll)
		var l2 := leg(v2, hub_ll, arrive["lonlat"])
		var opt := {"id": "%s+%s@%s" % [v1, v2, hub["ad"]], "vehicles": [v1, v2], "arrival": arrive,
			"note": str(c.get("aciklama", "")), "aktarma": hub["ad"],
			"legs": [_leg_info(v1, start, hub, l1), _leg_info(v2, hub, arrive, l2)]}
		_total(opt)
		out.append(opt)
	return out


static func find_option(dest: String, id: String) -> Dictionary:
	for o in options(dest):
		if o["id"] == id:
			return o
	return {}


static func _leg_info(vid: String, from: Dictionary, to: Dictionary, l: Dictionary) -> Dictionary:
	var v := ContentDB.get_vehicle(vid)
	var info := {"vehicle": vid, "from_name": str(from.get("ad", "")), "to_name": str(to.get("ad", "")),
		"ok": bool(l.get("ok", false)), "neden": str(l.get("neden", ""))}
	if info["ok"]:
		info["points"] = l["points"]
		info["km"] = float(l["km"])
		info["stops"] = l["stops"]
		info["days"] = days_for(vid, info["km"])
		info["cost"] = cost_for(v, info["km"])
	return info


static func _total(opt: Dictionary) -> void:
	var ok := true
	var why := ""
	var total_km := 0.0
	var days := 0
	var cost := 0
	var bonus := 0
	var need := 0.0
	for l in opt["legs"]:
		var v := ContentDB.get_vehicle(l["vehicle"])
		need = maxf(need, float(v.get("min_ratio", 0.0)))
		bonus += int(v.get("bonus", 0))
		if not l["ok"]:
			ok = false
			why = "%s: %s" % [v.get("name", l["vehicle"]), l["neden"]]
			continue
		total_km += l["km"]
		days += int(l["days"])
		cost += int(l["cost"])
	opt["ok"] = ok
	opt["neden"] = why
	opt["km"] = total_km
	opt["days"] = days
	opt["cost"] = cost
	opt["bonus"] = bonus
	opt["min_ratio"] = need


static func vehicles_label(opt: Dictionary) -> String:
	var names: PackedStringArray = []
	for vid in opt["vehicles"]:
		names.append(str(ContentDB.get_vehicle(vid).get("name", vid)))
	return " + ".join(names)


static func path_label(opt: Dictionary) -> String:
	var parts: PackedStringArray = []
	for l in opt["legs"]:
		if parts.is_empty():
			parts.append(l["from_name"])
		parts.append(l["to_name"])
	return "  ›  ".join(parts)
