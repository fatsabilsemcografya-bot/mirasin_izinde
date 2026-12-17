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


# --- Araçlar ---------------------------------------------------------------

func _build_vehicles() -> void:
	for child in vehicle_list.get_children():
		child.queue_free()
	_selected_vehicle = ""
	var best := ""
	var any_affordable := false
	for v in ContentDB.vehicles:
		if _unlocked(v) and GameState.money >= int(v["cost"]):
			any_affordable = true
	_free_ticket = _answered and not any_affordable
	for v in ContentDB.vehicles:
		var unlocked := _unlocked(v)
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = _vehicle_group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 56)
		b.add_theme_font_size_override("font_size", 18)
		var cost := _cost(v)
		if unlocked:
			b.text = "%s   •   %d gün   •   %d %s" % [v["name"], int(v["days"]), cost, "para"]
		elif _answered:
			b.text = "%s   •   kilitli: en az %%%d doğru gerekir" % [v["name"], roundi(float(v["min_ratio"]) * 100.0)]
		else:
			b.text = "%s   •   en az %%%d doğru" % [v["name"], roundi(float(v["min_ratio"]) * 100.0)]
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.from_string(str(v.get("color", "#888888")), Color.GRAY).lerp(Color("#142e2a"), 0.63)
		if not unlocked:
			sb.bg_color = sb.bg_color.lerp(Color("#424642"), 0.65)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 104
		var sb_pressed := sb.duplicate()
		sb_pressed.set_border_width_all(4)
		sb_pressed.border_color = Color(1, 0.95, 0.4)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("disabled", sb)
		b.add_theme_stylebox_override("pressed", sb_pressed)
		b.add_theme_stylebox_override("hover_pressed", sb_pressed)
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(key, Color.WHITE)
		b.add_theme_color_override("font_disabled_color", Color("#e8e2d4"))
		b.disabled = not _answered or not unlocked or GameState.money < cost
		b.pressed.connect(_select_vehicle.bind(v["id"]))
		vehicle_list.add_child(b)
		var preview := PropStage.new()
		preview.display = "vehicle"
		preview.vehicle_id = str(v["id"])
		preview.position = Vector2(5, 2)
		preview.size = Vector2(91, 52)
		b.add_child(preview)
		if not b.disabled:
			best = v["id"]
			b.set_meta("vehicle_id", v["id"])
	if best != "":
		for b in vehicle_list.get_children():
			if b.get_meta("vehicle_id", "") == best:
				b.button_pressed = true
		_select_vehicle(best)
	elif _answered:
		vehicle_info.text = "Açılan araçlar için paran yetmiyor."
		Hud.alert("Kilidi açılan araçların biletine paran yetmiyor. Miras alanlarında soruları cevaplayarak ve gizli gezi paralarını toplayarak para kazanabilirsin.", "Gezi paran yetersiz")
	else:
		vehicle_info.text = "Soruyu cevapla, araçların kilidi açılsın."


func _unlocked(v: Dictionary) -> bool:
	return _answered and _ratio + 0.0001 >= float(v["min_ratio"])


func _cost(v: Dictionary) -> int:
	return 0 if _free_ticket else int(v["cost"])


func _select_vehicle(id: String) -> void:
	_selected_vehicle = id
	var v := ContentDB.get_vehicle(id)
	var lines: PackedStringArray = []
	lines.append("%s: yolculuk %d gün sürer, bilet %d para." % [v["name"], int(v["days"]), _cost(v)])
	if str(v.get("note", "")) != "":
		lines.append(str(v["note"]))
	if int(v.get("bonus", 0)) != 0:
		lines.append("Bu araçla +%d puan." % int(v["bonus"]))
	if _free_ticket:
		lines.append("Paran yetmediği için bu bilet hediye!")
	var trip := GameState.duration_days
	if trip > 0:
		lines.append("Gezinin %d gününden %d gün yolda geçecek." % [trip, mini(int(v["days"]), trip)])
	vehicle_info.text = "\n".join(lines)
	go_button.disabled = false


func _on_go_pressed() -> void:
	var v := ContentDB.get_vehicle(_selected_vehicle)
	if v.is_empty():
		return
	GameState.add_money(-_cost(v))
	GameState.set_score("planlama", roundi(_ratio * 100.0) + int(v.get("bonus", 0)))
	GameState.transport["vehicle_id"] = _selected_vehicle
	SaveManager.save_game()
	_go_to(travel_scene)


func _go_to(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)
