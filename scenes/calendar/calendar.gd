# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Duvar takvimi: odadaki takvime tıklayınca açılır. Oyuncu ◀ ▶ ile ayları çevirir,
# gidiş gününe tıklar ve sağdan gezi süresini (data/settings.json → trip_lengths) seçer.
# Bilerek mevsim adı (yaz, kış…) YAZILMAZ: hangi mevsimin yaşandığı gidilen yerin yarım küresine
# bağlıdır ve bunu oyuncunun kendisinin düşünmesi oyunun öğrenme hedeflerinden biridir.
extends Control

@export_file("*.tscn") var back_scene: String = "res://scenes/home/home.tscn"
@export var day_button_size: Vector2 = Vector2(74, 52)
@export var selected_color: Color = Color(0.15, 0.33, 0.28)
@export var range_color: Color = Color(0.76, 0.85, 0.74)
@export var day_color: Color = Color("#fff8ea")
@export var weekend_color: Color = Color("#eee1c9")

const WEEKDAYS := ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]
const DAY_SECONDS := 86400

var _view_year: int = 2027
var _view_month: int = 1
var _sel_year: int = 0
var _sel_month: int = 0
var _sel_day: int = 0
var _duration: int = 0
var _duration_group := ButtonGroup.new()

@onready var month_title: Label = $Page/Margin/Box/Header/MonthTitle
@onready var weekday_row: GridContainer = $Page/Margin/Box/WeekdayRow
@onready var day_grid: GridContainer = $Page/Margin/Box/DayGrid
@onready var duration_box: HBoxContainer = $Side/Margin/Box/DurationBox
@onready var start_label: Label = $Side/Margin/Box/StartLabel
@onready var end_label: Label = $Side/Margin/Box/EndLabel
@onready var info_label: Label = $Side/Margin/Box/InfoLabel
@onready var confirm_button: Button = $Side/Margin/Box/ConfirmButton


func _ready() -> void:
	JournalTheme.apply_tables(self)
	Hud.show_bar(true, true)
	$Title.text = ContentDB.text("calendar_title")
	$Help.text = ContentDB.text("calendar_help")
	$Page/Margin/Box/Header/PrevButton.pressed.connect(_change_month.bind(-1))
	$Page/Margin/Box/Header/NextButton.pressed.connect(_change_month.bind(1))
	$Side/Margin/Box/BackButton.pressed.connect(_go_to.bind(back_scene))
	confirm_button.pressed.connect(_on_confirm_pressed)

	for wd in WEEKDAYS:
		var l := Label.new()
		l.text = wd
		l.custom_minimum_size = Vector2(day_button_size.x, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", Color(0.45, 0.33, 0.25))
		weekday_row.add_child(l)

	for days in ContentDB.setting("trip_lengths"):
		var b := Button.new()
		b.text = "%d gün" % int(days)
		b.toggle_mode = true
		b.button_group = _duration_group
		b.custom_minimum_size = Vector2(110, 56)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_set_duration.bind(int(days)))
		duration_box.add_child(b)
		if int(days) == GameState.duration_days:
			b.button_pressed = true

	# Daha önce seçilen tarih varsa o ay açılsın.
	_view_year = int(ContentDB.setting("first_year"))
	_view_month = int(Time.get_date_dict_from_system()["month"])
	if GameState.month > 0 and GameState.day > 0:
		_sel_year = GameState.year
		_sel_month = GameState.month
		_sel_day = GameState.day
		_view_year = _sel_year
		_view_month = _sel_month
	_duration = GameState.duration_days
	_apply_fixed_month()
	_build_month()
	_update_summary()


## Araştırma sürümünde her ülkenin gidiş ayı sabittir (settings.json → country_months); öğrenci günü seçer.
func _apply_fixed_month() -> void:
	if not ContentDB.has_fixed_months():
		return
	$Page/Margin/Box/Header/PrevButton.disabled = true
	$Page/Margin/Box/Header/NextButton.disabled = true
	var fixed := ContentDB.fixed_month(GameState.country_id)
	if fixed == 0:
		$Help.text = "Önce odadaki dünya haritasından gideceğin ülkeyi seç."
		return
	_view_year = int(ContentDB.setting("first_year"))
	_view_month = fixed
	$Help.text = "%s gezin %s ayında. Takvimden gidiş gününü, sağdan gezi süresini seç." % [
		ContentDB.country_name(GameState.country_id), GameState.MONTH_NAMES[fixed - 1]]


func _change_month(step: int) -> void:
	_view_month += step
	if _view_month < 1:
		_view_month = 12
		_view_year -= 1
	elif _view_month > 12:
		_view_month = 1
		_view_year += 1
	_build_month()


## Görünen ayın günlerini oluşturur (Pazartesi ilk gün).
func _build_month() -> void:
	month_title.text = "%s %d" % [GameState.MONTH_NAMES[_view_month - 1], _view_year]
	for child in day_grid.get_children():
		child.queue_free()
	var first_weekday := _weekday(_view_year, _view_month, 1)  # 0 = Pazartesi
	var days := _days_in_month(_view_year, _view_month)
	var selected := _sel_day if _sel_year == _view_year and _sel_month == _view_month else -1
	for i in first_weekday:
		var spacer := Control.new()
		spacer.custom_minimum_size = day_button_size
		day_grid.add_child(spacer)
	var start := _unix(_sel_year, _sel_month, _sel_day) if _sel_day > 0 else -1
	var end := start + _duration * DAY_SECONDS
	for d in range(1, days + 1):
		var b := Button.new()
		b.text = str(d)
		b.custom_minimum_size = day_button_size
		b.add_theme_font_size_override("font_size", 22)
		var t := _unix(_view_year, _view_month, d)
		var color := day_color
		var font_color := Color(0.25, 0.18, 0.12)
		if (first_weekday + d - 1) % 7 >= 5:
			color = weekend_color
		if start >= 0 and t > start and t <= end:
			color = range_color
		if t == start:
			color = selected_color
			font_color = Color.WHITE
		_style_day(b, color, font_color)
		b.pressed.connect(_select_day.bind(d))
		day_grid.add_child(b)


func _style_day(b: Button, color: Color, font_color: Color) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = color.darkened(0.08) if state == "hover" else color
		sb.set_corner_radius_all(6)
		sb.set_border_width_all(1)
		sb.border_color = Color(0.8, 0.72, 0.62)
		if state == "focus":
			sb.draw_center = false
			sb.set_border_width_all(3)
			sb.border_color = Color("#9b552d")
		b.add_theme_stylebox_override(state, sb)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, font_color)


func _select_day(d: int) -> void:
	_sel_year = _view_year
	_sel_month = _view_month
	_sel_day = d
	_build_month()
	_update_summary()


func _set_duration(days: int) -> void:
	_duration = days
	_build_month()
	_update_summary()


func _update_summary() -> void:
	if _sel_day > 0:
		start_label.text = "Gidiş: %s" % _date_text(_sel_year, _sel_month, _sel_day)
	else:
		start_label.text = "Gidiş: takvimden bir gün seç"
	if _sel_day > 0 and _duration > 0:
		var end := Time.get_date_dict_from_unix_time(_unix(_sel_year, _sel_month, _sel_day) + _duration * DAY_SECONDS)
		end_label.text = "Dönüş: %s" % _date_text(end["year"], end["month"], end["day"])
	else:
		end_label.text = "Dönüş: gezi süresini seç"
	confirm_button.disabled = _sel_day == 0 or _duration == 0 or (ContentDB.has_fixed_months() and ContentDB.fixed_month(GameState.country_id) == 0)
	info_label.text = ""


func _on_confirm_pressed() -> void:
	GameState.set_date(_sel_year, _sel_month, _sel_day, _duration)
	SaveManager.save_game()
	_go_to(back_scene)


# --- Tarih yardımcıları ------------------------------------------------------

func _unix(y: int, m: int, d: int) -> int:
	return Time.get_unix_time_from_datetime_dict({"year": y, "month": m, "day": d, "hour": 12, "minute": 0, "second": 0})


## 0 = Pazartesi ... 6 = Pazar
func _weekday(y: int, m: int, d: int) -> int:
	var wd: int = Time.get_datetime_dict_from_unix_time(_unix(y, m, d))["weekday"]  # 0 = Pazar
	return (wd + 6) % 7


func _days_in_month(y: int, m: int) -> int:
	if m == 2:
		var leap := (y % 4 == 0 and y % 100 != 0) or y % 400 == 0
		return 29 if leap else 28
	return 30 if m in [4, 6, 9, 11] else 31


func _date_text(y: int, m: int, d: int) -> String:
	return "%d %s %d" % [d, GameState.MONTH_NAMES[m - 1], y]


func _go_to(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)
