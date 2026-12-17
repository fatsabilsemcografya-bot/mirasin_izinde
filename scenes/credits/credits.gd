# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Görsel kaynakları ekranı: oyundaki bütün fotoğraf ve simgelerin yazarını, kaynağını ve lisansını listeler.
# Liste kendiliğinden data/miras_alanlari.csv ve data/gorsel_kaynaklari.csv dosyalarından oluşur;
# yeni bir resim eklediğinizde bu dosyalara satırını yazmanız yeterli.
extends Control

## Geri düğmesinin gideceği sahne (başka bir sahne bu ekranı açtıysa oraya döner).
@export_file("*.tscn") var back_scene: String = "res://scenes/intro/intro.tscn"

@onready var list: RichTextLabel = $Panel/Margin/Box/List


func _ready() -> void:
	JournalTheme.apply_tables(self)
	Hud.show_bar(false)
	if get_tree().has_meta("credits_return"):
		back_scene = str(get_tree().get_meta("credits_return"))
		get_tree().remove_meta("credits_return")
	$Panel/Margin/Box/BackButton.pressed.connect(_on_back_pressed)
	list.meta_clicked.connect(func(meta): OS.shell_open(str(meta)))
	list.text = build_text()
	list.add_theme_font_size_override("normal_font_size", 18)
	list.add_theme_font_size_override("bold_font_size", 18)
	list.add_theme_color_override("default_color", JournalTheme.INK)


## Ekranda görünen listeyi hazırlar (BBCode biçiminde).
func build_text() -> String:
	var lines: PackedStringArray = []
	lines.append(ContentDB.text("credits_intro"))
	lines.append("")
	lines.append("[b][font_size=22]Miras alanlarının fotoğrafları[/font_size][/b]")
	var any := false
	for site in ContentDB.heritage_sites:
		if str(site.get("gorsel", "")) == "":
			continue
		any = true
		lines.append(_entry(str(site.get("ad", "")), str(site.get("gorsel_yazar", "")),
				str(site.get("gorsel_lisans", "")), str(site.get("gorsel_lisans_url", "")),
				str(site.get("gorsel_kaynak", "")), str(site.get("gorsel_degisiklik", ""))))
	if not any:
		lines.append("Henüz fotoğraf yok.")
	var portraits := ContentDB.people.filter(func(p): return str(p.get("gorsel", "")) != "")
	if not portraits.is_empty():
		lines.append("")
		lines.append("[b][font_size=22]Kişi portreleri[/font_size][/b]")
		for p in portraits:
			lines.append(_entry(str(p.get("ad", "")), str(p.get("gorsel_yazar", "")),
					str(p.get("gorsel_lisans", "")), str(p.get("gorsel_lisans_url", "")),
					str(p.get("gorsel_kaynak", "")), ""))
	lines.append("")
	lines.append("[b][font_size=22]Simgeler ve öteki resimler[/font_size][/b]")
	for row in ContentDB.image_credits:
		var title := str(row.get("aciklama", "")) + "  (" + str(row.get("dosya", "")) + ")"
		lines.append(_entry(title, str(row.get("yazar", "")), str(row.get("lisans", "")),
				str(row.get("lisans_url", "")), str(row.get("kaynak", "")), str(row.get("degisiklik", ""))))
	return "\n".join(lines)


func _entry(title: String, author: String, license: String, license_url: String, source: String, change: String) -> String:
	var t := "• [b]%s[/b]\n    Yazar: %s  •  Lisans: %s" % [title, author if author != "" else "?",
			_link(license if license != "" else "EKSİK", license_url)]
	if source != "":
		t += "  •  Kaynak: " + _link(ContentDB.source_name(source), source)
	if change != "":
		t += "\n    Değişiklik: " + change
	return t


func _link(label: String, url: String) -> String:
	if url == "":
		return label
	return "[url=%s]%s[/url]" % [url, label]


func _on_back_pressed() -> void:
	if ResourceLoader.exists(back_scene):
		Gecis.git(back_scene)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
