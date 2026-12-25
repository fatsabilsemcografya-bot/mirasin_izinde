# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# TakvimYapragi: odadaki duvar takviminin üstündeki yazılar. Seçilen gidiş gününü daire içine alır.
class_name TakvimYapragi
extends Control

const GUNLER := ["P", "S", "Ç", "P", "C", "C", "P"]


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var secili := GameState.has_date()
	var yil := GameState.year if secili else int(ContentDB.setting("first_year"))
	var ay := GameState.month if secili else int(Time.get_date_dict_from_system()["month"])
	var f := JournalTheme.EMPHASIS
	_orta(JournalTheme.TITLE, "%s %d" % [GameState.MONTH_NAMES[ay - 1], yil], 20, 21, 0, size.x, JournalTheme.INK_RED)
	draw_line(Vector2(8, 28), Vector2(size.x - 8, 28), Color("#9c6738"), 1.5)
	var ilk := Time.get_unix_time_from_datetime_dict({"year": yil, "month": ay, "day": 1})
	var sonraki := Time.get_unix_time_from_datetime_dict({"year": yil + int(ay == 12), "month": ay % 12 + 1, "day": 1})
	var bos := posmod(int(Time.get_datetime_dict_from_unix_time(ilk)["weekday"]) - 1, 7)
	var en := (size.x - 8.0) / 7.0
	for i in 7:
		_orta(f, GUNLER[i], 42, 11, 4 + i * en, en, JournalTheme.INK_SOFT)
	for gun in range(1, int((sonraki - ilk) / 86400.0) + 1):
		var yer := bos + gun - 1
		var x := 4 + (yer % 7) * en
		var y := 58.0 + floorf(yer / 7.0) * 17.0
		var bu := secili and GameState.day == gun
		if bu:
			draw_circle(Vector2(x + en / 2.0, y - 4), 9, JournalTheme.INK_RED, true, -1.0, true)
		_orta(f, str(gun), y, 13, x, en, JournalTheme.PAPER if bu else (JournalTheme.INK_RED if yer % 7 == 6 else JournalTheme.INK))


func _orta(f: Font, yazi: String, y: float, boy: int, x: float, en: float, renk: Color) -> void:
	draw_string(f, Vector2(x, y), yazi, HORIZONTAL_ALIGNMENT_CENTER, en, boy, renk)
