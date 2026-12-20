# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Ulaşım aracı seçimi: oyuncu bir coğrafya sıralama sorusunu cevaplar (data/questions.json).
# Doğru yere konan kartların oranı hangi araçların açılacağını belirler (data/vehicles.json → min_ratio).
# En hızlı açılan araç önerilir; oyuncu açık olan başka bir aracı da seçebilir. Bilet parası düşer.
# Soru her yolculukta bir kez cevaplanır; sahneden çıkıp dönmek soruyu değiştirmez.
extends Control

@export_file("*.tscn") var back_scene: String = "res://scenes/home/home.tscn"
@export_file("*.tscn") var travel_scene: String = "res://scenes/travel/travel.tscn"
@export var correct_color: Color = Color(0.75, 0.92, 0.75)
@export var wrong_color: Color = Color(0.98, 0.78, 0.75)
@export var card_color: Color = Color(1, 0.98, 0.92)

var _question: Dictionary = {}
var _order: Array = []          # kartların şu anki sırası
var _answered: bool = false
var _ratio: float = 0.0
var _selected_vehicle: String = ""
var _vehicle_group := ButtonGroup.new()
var _free_ticket: bool = false

@onready var prompt_label: Label = $QuestionPanel/Margin/Box/Prompt
@onready var card_list: VBoxContainer = $QuestionPanel/Margin/Box/Cards
@onready var check_button: Button = $QuestionPanel/Margin/Box/CheckButton
@onready var result_label: Label = $QuestionPanel/Margin/Box/ResultLabel
@onready var vehicle_list: VBoxContainer = $VehiclePanel/Margin/Box/Vehicles
@onready var vehicle_info: Label = $VehiclePanel/Margin/Box/VehicleInfo
@onready var go_button: Button = $VehiclePanel/Margin/Box/GoButton
@onready var info_label: Label = $BottomBar/InfoLabel


func _ready() -> void:
	JournalTheme.apply_tables(self)
	Hud.show_bar(true, true)
	$Title.text = ContentDB.text("transport_title") + "  ·  Türkiye › " + ContentDB.country_name(GameState.country_id)
	$Help.text = ContentDB.text("transport_help")
	$BottomBar/BackButton.pressed.connect(_go_to.bind(back_scene))
	check_button.pressed.connect(_on_check_pressed)
	go_button.pressed.connect(_on_go_pressed)
	go_button.disabled = true

	# Bilet zaten alındıysa (yolculuk başladıysa) doğrudan yolculuk sahnesine geç.
	if GameState.transport.has("vehicle_id"):
		_go_to.call_deferred(travel_scene)
		return
	if GameState.packing.is_empty():
		prompt_label.text = "Önce bavulunu hazırla ve bavul ekranında \"Seyahat Aracı Seç\" düğmesine bas."
		Hud.alert("Araç seçmeden önce bavulunu hazırla ve bavul ekranında \"Seyahat aracı seç\" düğmesine bas.", "Bavul hazır değil")
		check_button.disabled = true
		_build_vehicles()
		return

	_load_or_pick_question()
	if _question.is_empty():
		prompt_label.text = "data/questions.json içinde bu yolculuğa uygun soru yok."
		check_button.disabled = true
		_answered = true
		_ratio = 1.0
	prompt_label.text = str(_question.get("prompt", prompt_label.text))
	if GameState.transport.has("ratio"):
		_answered = true
		_ratio = float(GameState.transport["ratio"])
		check_button.disabled = true
		_show_result()
	_build_cards()
	_build_vehicles()


# --- Soru ------------------------------------------------------------------

func _load_or_pick_question() -> void:
	var saved := ContentDB.get_question(str(GameState.transport.get("question_id", "")))
	if not saved.is_empty() and (saved.get("scope", "") == "turkiye" or GameState.transport.has("ratio")):
		_question = saved
		_order = GameState.transport.get("order", [])
		if _order.size() == _question["items"].size():
			return
	var candidates := ContentDB.questions.filter(func(q): return q.get("scope", "") == "turkiye")
	if candidates.is_empty():
		return
	var fresh := candidates.filter(func(q): return not GameState.asked_questions.has(q["id"]))
	if fresh.is_empty():
		fresh = candidates
	_question = fresh.pick_random()
	_order = _question["items"].duplicate()
	while _order == _question["items"]:
		_order.shuffle()
	GameState.transport = {"question_id": _question["id"], "order": _order}
	SaveManager.save_game()


func _build_cards() -> void:
	for child in card_list.get_children():
		child.queue_free()
	var correct: Array = _question.get("items", [])
	for i in _order.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var num := Label.new()
		num.text = "%d." % (i + 1)
		num.custom_minimum_size = Vector2(34, 0)
		num.add_theme_font_size_override("font_size", 22)
		num.add_theme_color_override("font_color", Color(0.36, 0.2, 0.12))
		row.add_child(num)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = card_color
		if _answered:
			sb.bg_color = correct_color if _order[i] == correct[i] else wrong_color
		sb.set_border_width_all(2)
		sb.border_color = Color(0.45, 0.3, 0.18)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", sb)
		var text := Label.new()
		text.text = str(_order[i])
		if _answered and _order[i] != correct[i]:
			text.text += "   (doğrusu %d. sıra)" % (correct.find(_order[i]) + 1)
		text.add_theme_font_size_override("font_size", 20)
		text.add_theme_color_override("font_color", Color(0.2, 0.15, 0.1))
		card.add_child(text)
		row.add_child(card)

		for dir in [-1, 1]:
			var b := Button.new()
			b.text = "↑" if dir < 0 else "↓"
			b.accessibility_name = "Yukarı taşı" if dir < 0 else "Aşağı taşı"
			b.custom_minimum_size = Vector2(44, 40)
			b.add_theme_font_size_override("font_size", 18)
			b.disabled = _answered or (dir < 0 and i == 0) or (dir > 0 and i == _order.size() - 1)
			b.pressed.connect(_move_card.bind(i, dir))
			row.add_child(b)
		card_list.add_child(row)


func _move_card(index: int, dir: int) -> void:
	var j := index + dir
	if j < 0 or j >= _order.size():
		return
	var tmp = _order[index]
	_order[index] = _order[j]
	_order[j] = tmp
	GameState.transport["order"] = _order
	_build_cards()


func _on_check_pressed() -> void:
	var correct: Array = _question["items"]
	var right := 0
	for i in correct.size():
		if _order[i] == correct[i]:
			right += 1
	_ratio = float(right) / float(correct.size())
	_answered = true
	GameState.transport["ratio"] = _ratio
	GameState.transport["order"] = _order
	if not GameState.asked_questions.has(_question["id"]):
		GameState.asked_questions.append(_question["id"])
	GameState.set_score("planlama", roundi(_ratio * 100.0))
	SaveManager.save_game()
	check_button.disabled = true
	_show_result()
	_build_cards()
	_build_vehicles()


func _show_result() -> void:
	var n: int = _question.get("items", []).size()
	var right := roundi(_ratio * n)
	result_label.text = "%d karttan %d tanesi doğru yerde (%%%d). %s" % [
		n, right, roundi(_ratio * 100.0), str(_question.get("explanation", ""))]


# --- Yolculuk seçenekleri ----------------------------------------------------
# Her seçenek tek araçlı ya da iki araçlı (aktarmalı) gerçek bir rotadır (scripts/rota.gd).
# Seçeneğin bütün araçlarının kilidi açık olmalı, bilet parası yetmeli ve yolculuk gezi süresine sığmalı.

var _options: Array = []
var _gift_id: String = ""


func _wrap_vehicle_list() -> void:
	if vehicle_list.get_parent() is ScrollContainer:
		return
	var box := vehicle_list.get_parent()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 262)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	box.move_child(scroll, vehicle_list.get_index())
	vehicle_list.reparent(scroll, false)
	vehicle_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vehicle_info.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	vehicle_info.add_theme_font_size_override("font_size", 15)
	var title := box.get_node_or_null("VehicleTitle") as Label
	if title:
		title.text = "Yolculuk seçenekleri (gerçek rotalar)"


func _build_vehicles() -> void:
	_wrap_vehicle_list()
	for child in vehicle_list.get_children():
		child.queue_free()
	_selected_vehicle = ""
	_options = Rota.options(GameState.country_id)
	# Önce yapılabilenler, sonra süreye göre.
	_free_ticket = false
	_gift_id = ""
	if _answered:
		var usable := _options.filter(func(o): return _state(o) in ["ok", "money"])
		if usable.is_empty() or usable.all(func(o): return _state(o) == "money"):
			_free_ticket = true
			# Paran yetmiyorsa açık olan seçeneklerin en ucuzu; hiçbiri yoksa uçak hediye edilir.
			var pool := usable if not usable.is_empty() else _options.filter(func(o): return o["ok"] and o["vehicles"] == ["ucak"])
			pool.sort_custom(func(a, b): return int(a["cost"]) < int(b["cost"]))
			if not pool.is_empty():
				_gift_id = pool[0]["id"]
	var rank := {"ok": 0, "money": 1, "sure": 2, "kilit": 3, "yok": 4}
	_options.sort_custom(func(a, b):
		var ra: int = -1 if a["id"] == _gift_id else rank[_state(a)]
		var rb: int = -1 if b["id"] == _gift_id else rank[_state(b)]
		if ra != rb:
			return ra < rb
		return int(a.get("days", 99)) < int(b.get("days", 99)))
	var best := ""
	for o in _options:
		var b := _option_button(o)
		vehicle_list.add_child(b)
		if not b.disabled and best == "":
			best = o["id"]
	if best != "":
		for b in vehicle_list.get_children():
			if b.get_meta("route_id", "") == best:
				b.button_pressed = true
		_select_vehicle(best)
	elif _answered:
		vehicle_info.text = "Bu ülkeye uygun bir yolculuk seçeneği bulunamadı."
	else:
		vehicle_info.text = "Soruyu cevapla, araçların kilidi açılsın. Uçak dünyanın yuvarlaklığına göre en kısa yoldan (büyük daire) uçar; gemi boğazlardan ve kanallardan, tren ve otobüs kara yollarından gider."


## Seçeneğin durumu: ok, kilit, para, sure, yok
func _state(o: Dictionary) -> String:
	if not o["ok"]:
		return "yok"
	if not _answered or _ratio + 0.0001 < float(o["min_ratio"]):
		return "kilit"
	var trip := GameState.duration_days
	if trip > 0 and int(o["days"]) >= trip:
		return "sure"
	if GameState.money < int(o["cost"]):
		return "money"
	return "ok"


func _option_button(o: Dictionary) -> Button:
	var state := _state(o)
	var gift: bool = o["id"] == _gift_id
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = _vehicle_group
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_font_size_override("font_size", 16)
	b.set_meta("route_id", o["id"])
	var head := Rota.vehicles_label(o)
	var line2 := ""
	match "gift" if gift else state:
		"gift":
			line2 = Rota.path_label(o)
		"yok":
			line2 = str(o["neden"])
		"kilit":
			line2 = ("kilitli: en az %%%d doğru gerekir" if _answered else "en az %%%d doğru") % roundi(float(o["min_ratio"]) * 100.0)
		"sure":
			line2 = "%d gün sürer: %d günlük gezine sığmaz" % [int(o["days"]), GameState.duration_days]
		_:
			line2 = Rota.path_label(o)
	if o["ok"]:
		head += "   •   %d gün   •   %s km   •   %s" % [int(o["days"]), _thousands(int(o["km"])),
			"hediye" if gift else "%d para" % int(o["cost"])]
	b.text = head + "\n" + line2
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.clip_text = true
	var base := Color.from_string(str(ContentDB.get_vehicle(o["vehicles"][-1]).get("color", "#888888")), Color.GRAY)
	var sb := StyleBoxFlat.new()
	sb.bg_color = base.lerp(Color("#142e2a"), 0.63)
	var usable: bool = state == "ok" or gift
	if not usable:
		sb.bg_color = sb.bg_color.lerp(Color("#424642"), 0.7)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12 + 74 * o["vehicles"].size()
	var sb_pressed := sb.duplicate()
	sb_pressed.set_border_width_all(4)
	sb_pressed.border_color = Color(1, 0.95, 0.4)
	for key in ["normal", "hover", "disabled", "focus"]:
		b.add_theme_stylebox_override(key, sb)
	b.add_theme_stylebox_override("pressed", sb_pressed)
	b.add_theme_stylebox_override("hover_pressed", sb_pressed)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color("#d9d3c4"))
	b.disabled = not usable
	b.pressed.connect(_select_vehicle.bind(o["id"]))
	for i in o["vehicles"].size():
		var preview := PropStage.new()
		preview.display = "vehicle"
		preview.vehicle_id = str(o["vehicles"][i])
		preview.position = Vector2(6 + i * 74, 6)
		preview.size = Vector2(72, 50)
		b.add_child(preview)
		if i > 0:
			var plus := Label.new()
			plus.text = "+"
			plus.position = Vector2(i * 74 - 2, 14)
			plus.add_theme_font_size_override("font_size", 20)
			plus.add_theme_color_override("font_color", Color("#f3d28c"))
			b.add_child(plus)
	return b


func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _option(id: String) -> Dictionary:
	for o in _options:
		if o["id"] == id:
			return o
	return {}


func _cost(o: Dictionary) -> int:
	return 0 if (_free_ticket and o.get("id", "") == _gift_id) else int(o.get("cost", 0))


func _select_vehicle(id: String) -> void:
	_selected_vehicle = id
	var o := _option(id)
	if o.is_empty():
		return
	var lines: PackedStringArray = []
	var legs: PackedStringArray = []
	for l in o["legs"]:
		legs.append("%s: %s › %s (%s km, %d gün)" % [ContentDB.get_vehicle(l["vehicle"]).get("name", ""),
			l["from_name"], l["to_name"], _thousands(int(l["km"])), int(l["days"])])
	lines.append("\n".join(legs))
	if str(o.get("note", "")) != "":
		lines.append(str(o["note"]))
	if int(o.get("bonus", 0)) != 0:
		lines.append("Bu yolculukla +%d puan (düşük karbon)." % int(o["bonus"]))
	if _free_ticket and id == _gift_id:
		lines.append("Paran ya da açılan araçlar yetmediği için bu bilet hediye!")
	var trip := GameState.duration_days
	if trip > 0:
		lines.append("Gezinin %d gününden %d günü yolda geçecek." % [trip, mini(int(o["days"]), trip)])
	vehicle_info.text = "\n".join(lines)
	go_button.disabled = false


func _on_go_pressed() -> void:
	var o := _option(_selected_vehicle)
	if o.is_empty():
		return
	GameState.add_money(-_cost(o))
	GameState.set_score("planlama", roundi(_ratio * 100.0) + int(o.get("bonus", 0)))
	var arrival: Dictionary = o["arrival"]
	GameState.transport["route_id"] = o["id"]
	GameState.transport["vehicles"] = o["vehicles"]
	GameState.transport["vehicle_id"] = o["vehicles"][-1]
	GameState.transport["days"] = int(o["days"])
	GameState.transport["km"] = int(o["km"])
	GameState.transport["arrival"] = {"tur": str(arrival.get("tur", "")), "ad": str(arrival.get("ad", "")),
		"lon": arrival["lonlat"].x, "lat": arrival["lonlat"].y}
	SaveManager.save_game()
	_go_to(travel_scene)


func _go_to(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)
