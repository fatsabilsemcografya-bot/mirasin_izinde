class_name HeritageExhibit
extends Control

signal dismissed

const PHOTOS := "res://assets/miras/galeri/"
var _frame: VBoxContainer
var _paper_panel: PanelContainer
var _caption_scroll: ScrollContainer
var _caption: Label
var _credit: Label
var _source: LinkButton
var _image: TextureRect
var _previous: Button
var _next: Button
var _detail: Button
var _site: Dictionary
var _photos: Array
var _index := 0
var _store_country := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = JournalTheme.make_theme()
	var veil := TextureRect.new()
	veil.texture = JournalTheme._res("res://assets/ui/miras_sergisi.webp") as Texture2D
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(veil)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.offset_top = 60  # üstteki Para/Puan çubuğunun altında kalmasın
	_paper_panel = PanelContainer.new()
	_paper_panel.custom_minimum_size.x = 760
	center.add_child(_paper_panel)
	_frame = VBoxContainer.new()
	_frame.add_theme_constant_override("separation", 10)
	_paper_panel.add_child(_frame)
	hide()


func _reset(title: String, edge := Color("#a77d4e")) -> void:
	_store_country = ""
	var frame := JournalTheme.paper(28, 20)
	frame.border_color = edge
	frame.set_border_width_all(3)
	_paper_panel.add_theme_stylebox_override("panel", frame)
	for child in _frame.get_children():
		_frame.remove_child(child)
		child.queue_free()
	var title_label := _label(title, 34)
	title_label.add_theme_font_override("font", JournalTheme.EMPHASIS)
	show()


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", JournalTheme.INK)
	_frame.add_child(label)
	return label


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 56 if Dokunmatik.aktif else 40
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func show_gallery(site: Dictionary) -> void:
	_site = site
	_photos = ContentDB.photos_for_site(str(site["id"])).duplicate()
	var cover_source := str(site.get("gorsel_kaynak", ""))
	if _photos.size() < 10 and ContentDB.site_image(site) and not _photos.any(func(photo): return photo.get("source", "") == cover_source):
		_photos.push_front({"title": str(site["ad"]), "cover": true, "credit": ContentDB.site_credit_line(site), "source": cover_source})
	_index = 0
	_reset(str(site["ad"]))
	_image = TextureRect.new()
	_image.custom_minimum_size = Vector2(0, 280)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.gui_input.connect(_on_image_input)
	_frame.add_child(_image)
	_credit = _label("", 13)
	_source = LinkButton.new()
	_source.text = "Fotoğraf kaynağı ve lisansı ›"
	_source.add_theme_color_override("font_color", JournalTheme.INK_GREEN)
	_source.add_theme_color_override("font_hover_color", JournalTheme.INK_RED)
	_frame.add_child(_source)
	_caption_scroll = ScrollContainer.new()
	_caption_scroll.custom_minimum_size = Vector2(700, 144)
	_caption_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_frame.add_child(_caption_scroll)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caption_scroll.add_child(details)
	_caption = _label(HeritageNotes.describe(site), 17)
	_caption.reparent(details)
	var official := LinkButton.new()
	official.text = "UNESCO kaydını incele"
	official.uri = str(site.get("bilgi_kaynagi", ""))
	official.add_theme_color_override("font_color", JournalTheme.INK_GREEN)
	official.visible = not official.uri.is_empty()
	details.add_child(official)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_frame.add_child(bar)
	_previous = _button(bar, "‹ Önceki", _advance.bind(-1))
	_next = _button(bar, "Sonraki ›", _advance.bind(1))
	_detail = _button(bar, "Alanı tanı", _toggle_caption)
	_button(bar, "Kapat", close).grab_focus()
	_render()


func _advance(step: int) -> void:
	_index = posmod(_index + step, _photos.size())
	_render()


func _render() -> void:
	var available := not _photos.is_empty()
	_image.visible = available
	_source.hide()
	_previous.disabled = _photos.size() < 2
	_next.disabled = _photos.size() < 2
	_caption_scroll.visible = not available
	_detail.text = "Alanı tanı"
	if not available:
		_credit.text = "Bu alan için fotoğraf henüz eklenmedi."
		return
	var item: Dictionary = _photos[_index]
	_image.texture = ContentDB.site_image(_site) if item.get("cover", false) else ContentDB.load_image(PHOTOS + str(item["file"]))
	var credit := str(item.get("credit", "%s · %s" % [item.get("author", ""), item.get("license", "")]))
	_credit.text = "%d / %d  ·  %s" % [_index + 1, _photos.size(), credit]
	_source.uri = str(item.get("source", ""))
	_source.visible = not _source.uri.is_empty()
	_credit.tooltip_text = str(item.get("title", ""))
	_image.tooltip_text = "Alanla ilgili bilgi için fotoğrafa tıkla"


func _on_image_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_toggle_caption()


func _toggle_caption() -> void:
	_caption_scroll.visible = not _caption_scroll.visible
	_detail.text = "Bilgiyi gizle" if _caption_scroll.visible else "Alanı tanı"


func show_market(site: Dictionary, food: bool) -> void:
	var country := str(site["ulke_kodu"])
	_reset("Yöresel yemek büfesi" if food else "Hediyelik eşya dükkânı",
		Color("#a5563c") if food else Color("#3d7665"))
	_store_country = country
	_label(str(site["ad"]), 21)
	_label("%d Gezi Parası  ·  %s" % [GameState.money, _mission_text(country)], 17)
	var shop_grid := _item_grid(330, 2)
	for item in HeritageMarket.items(site, food):
		var cell := _item_card(shop_grid, item, 170)
		var owned := GameState.market_log.has(item["id"])
		var buy := _button(cell, "Çantada" if owned else "%d Gezi Parası · Al" % item["cost"], _buy.bind(site, food, item))
		buy.disabled = owned
	var controls := HBoxContainer.new()
	_frame.add_child(controls)
	_button(controls, Dokunmatik.metin("Sırt çantasını aç  [B]", "Sırt çantasını aç"), show_backpack.bind(country))
	_button(controls, "Kapat", close).grab_focus()


func show_backpack(country: String) -> void:
	_reset("Sırt çantası", Color("#7a603b"))
	var countries: Array[String] = [GameState.country_id]
	for key in GameState.market_log:
		var site := ContentDB.get_site(str(key).get_slice("|", 0))
		if site and str(site["ulke_kodu"]) not in countries:
			countries.append(str(site["ulke_kodu"]))
	var picker := OptionButton.new()
	for code in countries:
		picker.add_item(ContentDB.country_name(code))
	picker.select(countries.find(country))
	picker.item_selected.connect(func(index): show_backpack(countries[index]))
	_frame.add_child(picker)
	_label(_mission_text(country), 18)
	var owned := HeritageMarket.backpack(country)
	_label("%d eşya" % owned.size() if not owned.is_empty() else "Bu ülkeye ait koleksiyon henüz boş.", 17)
	var grid := _item_grid(350, 4)
	for item in owned:
		_item_card(grid, item, 72)
	if owned.size() < 8:
		for i in range(8 - owned.size()):
			var empty := PanelContainer.new()
			empty.custom_minimum_size = Vector2(155, 100)
			empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var lining := JournalTheme.paper(0, 0)
			lining.bg_color = Color("#e4d4ad")
			lining.border_color = Color("#ad9669")
			empty.add_theme_stylebox_override("panel", lining)
			grid.add_child(empty)
	_button(_frame, "Kapat", close).grab_focus()


func _item_grid(view_height: int, columns: int) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, view_height)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_frame.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	return grid


func _item_card(grid: GridContainer, item: Dictionary, image_height: int) -> VBoxContainer:
	var cell := PanelContainer.new()
	cell.custom_minimum_size.x = 155
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_stylebox_override("panel", JournalTheme.paper(10, 8))
	grid.add_child(cell)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	cell.add_child(box)
	if str(item.get("category", "")) == "Kartpostal":
		# Miras kartpostalı: alanın kendi fotoğrafıyla çizilir.
		var postcard := Kartpostal.for_site(ContentDB.get_site(str(item["id"]).get_slice("|", 0)))
		postcard.custom_minimum_size.y = image_height
		box.add_child(postcard)
	else:
		var photo := TextureRect.new()
		photo.custom_minimum_size.y = image_height
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		photo.texture = HeritageMarket.item_image(item)
		box.add_child(photo)
	var label := Label.new()
	label.text = str(item["name"])
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", JournalTheme.EMPHASIS)
	label.add_theme_font_size_override("font_size", 20 if image_height > 80 else 17)
	label.add_theme_color_override("font_color", JournalTheme.INK)
	label.tooltip_text = str(item["region"])
	box.add_child(label)
	if image_height > 80:
		var credit := HeritageMarket.item_image_credit(item)
		var caption := Label.new()
		caption.text = str(item["region"])
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.add_theme_color_override("font_color", JournalTheme.INK_SOFT)
		box.add_child(caption)
		if str(item.get("category", "")) == "Kartpostal":
			caption.text = "Alanın fotoğrafıyla basılmış hatıra kartı"
		elif not credit.is_empty():
			var source := LinkButton.new()
			source.uri = str(credit["source"])
			source.text = "Tematik fotoğraf ve lisans"
			source.tooltip_text = "%s · %s" % [credit["author"], credit["license"]]
			source.add_theme_color_override("font_color", JournalTheme.INK_GREEN)
			box.add_child(source)
		else:
			caption.text += "  ·  Temsilî çizim"
	return box


func _mission_text(country: String) -> String:
	var progress := HeritageMarket.country_progress(country)
	if progress.y == 0:
		return "Bu ülkede koleksiyon görevi bulunmuyor."
	if progress.x == progress.y:
		return "Yan görev tamamlandı · %d / %d koleksiyon hedefi" % [progress.x, progress.y]
	return "Yan görev · %d / %d  |  Her duraktan bir hediyelik ve bir tat topla." % [progress.x, progress.y]


func _buy(site: Dictionary, food: bool, item: Dictionary) -> void:
	var country := str(site["ulke_kodu"])
	var before := HeritageMarket.country_progress(country)
	if GameState.money < int(item["cost"]):
		Hud.alert("%s için %d Gezi Parası gerekiyor; sende %d var. Alanlardaki soruları cevaplayarak ve gizli paraları toplayarak para kazanabilirsin." % [item["name"], int(item["cost"]), GameState.money], "Gezi paran yetersiz")
		return
	if not GameState.buy_market_item(str(item["id"]), int(item["cost"])):
		return
	var after := HeritageMarket.country_progress(country)
	if before.x < before.y and after.x == after.y:
		GameState.add_score("bilgi", 20)
	SaveManager.save_game()
	show_market(site, food)


func close() -> void:
	hide()
	dismissed.emit()


func _input(event: InputEvent) -> void:
	if not visible or Hud.is_alert_open():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif not _store_country.is_empty() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B:
		get_viewport().set_input_as_handled()
		show_backpack(_store_country)
