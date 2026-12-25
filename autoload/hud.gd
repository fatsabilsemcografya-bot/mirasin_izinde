# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Hud: ekranın sağ üstündeki para ve puan barı. Her sahnenin üstünde durur.
# Görünüşünü autoload/hud.tscn dosyasını açıp Inspector'dan değiştirebilirsiniz.
# Giriş ve pasaport ekranlarında gizlenir (o sahneler Hud.show_bar(false) çağırır).
extends CanvasLayer

@onready var bar: PanelContainer = $Bar
@onready var _atlas_frame := bar.get_theme_stylebox("panel")
@onready var _museum_frame := JournalTheme.leather(0, 0)
@onready var money_label: Label = $Bar/Margin/Row/MoneyLabel
@onready var score_label: Label = $Bar/Margin/Row/ScoreLabel

var _last_money: int = -1
var _last_score: int = -1

## Uyarı penceresi ("Tamam, anladım"). Sahneler Hud.alert("metin", "Başlık") çağırır;
## istenirse `await Hud.alert(...)` ile pencere kapanana kadar beklenir.
signal alert_closed
signal _alert_step
var _alert_serial := 0
var _alert_layer: CanvasLayer
var _alert_root: Control
var _alert_title: Label
var _alert_text: Label
var _alert_icon: Label
var _alert_badge: PanelContainer
var _alert_button: Button
var _alert_queue: Array[Dictionary] = []
var _alert_mouse_mode := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	CanliDugme.baslat(get_tree())
	SusluPanel.baslat(get_tree())
	bar.theme = load("res://ui/atlas_theme.tres")
	GameState.stats_changed.connect(_refresh)
	_refresh()


## Oyun içi uyarıyı ekranın ortasında, okunaklı bir parşömen kartta gösterir.
## kind: "uyari" (turuncu ünlem), "bilgi" (yeşil i), "kilit" (kilitli alan).
func alert(text: String, title := "Dikkat", kind := "uyari") -> void:
	_alert_serial += 1
	var item := {"text": text, "title": title, "kind": kind, "id": _alert_serial}
	_alert_queue.append(item)
	if _alert_queue.size() == 1:
		_show_alert(item)
	while _alert_queue.has(item):
		await _alert_step


func is_alert_open() -> bool:
	return _alert_root != null and _alert_root.visible


func _build_alert() -> void:
	_alert_layer = CanvasLayer.new()
	_alert_layer.layer = 100
	get_tree().root.add_child(_alert_layer)
	_alert_root = Control.new()
	_alert_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alert_root.theme = JournalTheme.make_theme()
	_alert_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_alert_layer.add_child(_alert_root)
	var veil := ColorRect.new()
	veil.color = Color(0.09, 0.06, 0.03, 0.62)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alert_root.add_child(veil)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alert_root.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	var paper := JournalTheme.paper(34, 26)
	paper.set_border_width_all(4)
	paper.border_color = Color("#9c6738")
	paper.shadow_size = 18
	paper.shadow_color = Color(0, 0, 0, 0.45)
	card.add_theme_stylebox_override("panel", paper)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	_alert_badge = PanelContainer.new()
	_alert_badge.custom_minimum_size = Vector2(48, 48)
	_alert_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_alert_badge)
	_alert_icon = Label.new()
	_alert_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alert_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_alert_icon.add_theme_font_override("font", JournalTheme.EMPHASIS)
	_alert_icon.add_theme_font_size_override("font_size", 30)
	_alert_icon.add_theme_color_override("font_color", Color.WHITE)
	_alert_badge.add_child(_alert_icon)
	_alert_title = Label.new()
	_alert_title.add_theme_font_override("font", JournalTheme.TITLE)
	_alert_title.add_theme_font_size_override("font_size", 32)
	_alert_title.add_theme_color_override("font_color", JournalTheme.INK_RED)
	_alert_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_alert_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(_alert_title)
	var rule := ColorRect.new()
	rule.color = Color("#c9a46e")
	rule.custom_minimum_size = Vector2(0, 2)
	box.add_child(rule)
	_alert_text = Label.new()
	_alert_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_alert_text.custom_minimum_size = Vector2(490, 0)
	_alert_text.add_theme_font_override("font", JournalTheme.BODY)
	_alert_text.add_theme_font_size_override("font_size", 21)
	_alert_text.add_theme_color_override("font_color", JournalTheme.INK)
	_alert_text.add_theme_constant_override("line_spacing", 4)
	box.add_child(_alert_text)
	_alert_button = Button.new()
	_alert_button.text = "Tamam, anladım"
	_alert_button.custom_minimum_size = Vector2(240, 50)
	_alert_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_alert_button.add_theme_font_size_override("font_size", 21)
	JournalTheme.style_primary(_alert_button)
	_alert_button.pressed.connect(_close_alert)
	box.add_child(_alert_button)
	_alert_root.hide()


func _show_alert(item: Dictionary) -> void:
	if _alert_root == null:
		_build_alert()
	var kind := str(item["kind"])
	var badge := StyleBoxFlat.new()
	badge.set_corner_radius_all(24)
	badge.set_border_width_all(3)
	badge.border_color = Color("#fff2d7")
	badge.bg_color = {"bilgi": Color("#205947"), "kilit": Color("#7a5230")}.get(kind, Color("#c0612b"))
	_alert_badge.add_theme_stylebox_override("panel", badge)
	_alert_icon.text = {"bilgi": "i", "kilit": "🔒"}.get(kind, "!")
	if kind == "kilit":
		_alert_icon.add_theme_font_override("font", ThemeDB.fallback_font)
		_alert_icon.add_theme_font_size_override("font_size", 22)
	else:
		_alert_icon.add_theme_font_override("font", JournalTheme.EMPHASIS)
		_alert_icon.add_theme_font_size_override("font_size", 30)
	_alert_title.text = str(item["title"])
	_alert_text.text = str(item["text"])
	if not is_alert_open():
		_alert_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_alert_root.show()
	_alert_root.modulate.a = 0.0
	var card := _alert_button.get_parent().get_parent() as Control
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2(0.92, 0.92)
	var tw := _alert_root.create_tween().set_parallel()
	tw.tween_property(_alert_root, "modulate:a", 1.0, 0.15)
	tw.tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_alert_button.grab_focus.call_deferred()


func _close_alert() -> void:
	if not is_alert_open():
		return
	_alert_queue.pop_front()
	if not _alert_queue.is_empty():
		_show_alert(_alert_queue[0])
		_alert_step.emit()
		return
	_alert_root.hide()
	Input.mouse_mode = _alert_mouse_mode
	_alert_step.emit()
	alert_closed.emit()


func _input(event: InputEvent) -> void:
	if not is_alert_open():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_close_alert()


func show_bar(value: bool, museum := false) -> void:
	bar.add_theme_stylebox_override("panel", _museum_frame if museum else _atlas_frame)
	bar.theme = preload("res://ui/museum_theme.tres") if museum else preload("res://ui/atlas_theme.tres")
	visible = value
	_refresh()


func _refresh() -> void:
	var money := GameState.money
	var score := GameState.total_score()
	money_label.text = "%d" % money
	score_label.text = "%d" % score
	money_label.tooltip_text = ContentDB.setting("currency")
	var parts: PackedStringArray = []
	for key in GameState.SCORE_NAMES:
		parts.append("%s: %d" % [GameState.SCORE_NAMES[key], int(GameState.scores.get(key, 0))])
	bar.tooltip_text = "%s: %d\n%s" % [ContentDB.setting("currency"), money, "\n".join(parts)]
	if _last_money != -1 and money != _last_money:
		_pop(money_label, money > _last_money)
	if _last_score != -1 and score != _last_score:
		_pop(score_label, score > _last_score)
	_last_money = money
	_last_score = score


## Değer değişince yazı kısa bir an büyür ve yeşil (artış) ya da kırmızı (azalış) olur.
func _pop(label: Label, up: bool) -> void:
	if not is_inside_tree():
		return
	label.pivot_offset = label.size / 2.0
	label.modulate = Color(0.5, 1.0, 0.5) if up else Color(1.0, 0.5, 0.5)
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2(1.3, 1.3), 0.12)
	tween.tween_property(label, "scale", Vector2.ONE, 0.18)
	tween.parallel().tween_property(label, "modulate", Color.WHITE, 0.4)
