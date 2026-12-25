# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Dolap ve bavul: ızgara envanter. Her eşya birkaç kare kaplar (data/items.json → size).
#   Sol tık: eşyayı al / bırak.   Taşırken sağ tık veya R: döndür.   Esc: geri koy.
#   Eşyaya sağ tık: dolap ↔ bavul arasında hızlıca taşı.
# Bavulun hem yer (ızgara) hem ağırlık sınırı vardır (data/settings.json → max_weight, suitcase_grid).
# "Seyahat Aracı Seç" düğmesi bavulu gidilen yerin mevsimine göre puanlar (scripts/season.gd).
extends Control

@export_file("*.tscn") var back_scene: String = "res://scenes/home/home.tscn"
@export_file("*.tscn") var transport_scene: String = "res://scenes/transport/transport.tscn"
## Izgaradaki bir karenin boyutu (piksel).
@export var cell_size: int = 48

## Elde taşınan eşya: {"id", "rotated", "from" (InventoryGrid), "from_cell", "from_rotated", "grab"}.
var _held: Dictionary = {}
var _max_weight: float = 0.0
var _opened_ms: int = 0

@onready var closet: InventoryGrid = $Main/ClosetPanel/Margin/Box/ClosetGrid
@onready var suitcase: InventoryGrid = $Main/SuitcasePanel/Margin/Box/SuitcaseGrid
@onready var weight_bar: ProgressBar = $Main/SuitcasePanel/Margin/Box/WeightBar
@onready var weight_label: Label = $Main/SuitcasePanel/Margin/Box/WeightLabel
@onready var think_label: Label = $Think
@onready var help_label: Label = $PackingBubble/Row/Help
@onready var held_layer: HeldItemLayer = $HeldLayer
@onready var dim: ColorRect = $Dim
@onready var result_panel: PanelContainer = $ResultPanel
@onready var result_title: Label = $ResultPanel/Margin/Box/ResultTitle
@onready var result_text: RichTextLabel = $ResultPanel/Margin/Box/ResultText


func _ready() -> void:
	_opened_ms = Time.get_ticks_msec()
	JournalTheme.apply_tables(self)
	Hud.show_bar(true, true)
	$BottomBar/BackButton.pressed.connect(_on_back_pressed)
	$BottomBar/TravelButton.pressed.connect(_on_travel_pressed)
	$Main/SuitcasePanel/Margin/Box/HintButton.pressed.connect(_on_hint_pressed)
	$ResultPanel/Margin/Box/Buttons/EditButton.pressed.connect(_close_result)
	$ResultPanel/Margin/Box/Buttons/ContinueButton.pressed.connect(_go_to.bind(transport_scene))

	_max_weight = float(ContentDB.setting("max_weight"))
	weight_bar.max_value = _max_weight if _max_weight > 0.0 else 1.0
	for grid in [closet, suitcase]:
		grid.cell_size = cell_size
		grid.cell_clicked.connect(_on_cell_clicked)
		grid.cell_hovered.connect(_on_cell_hovered)
	var cs := ContentDB.grid_size("wardrobe_grid")
	closet.columns = cs.x
	closet.rows = cs.y
	var ss := ContentDB.grid_size("suitcase_grid")
	suitcase.columns = ss.x
	suitcase.rows = ss.y
	held_layer.cell_size = cell_size

	_say_packing("")
	_update_think()
	_load_layouts()
	dim.hide()
	result_panel.hide()
	_sync_state(false)


func _say_packing(message: String) -> void:
	help_label.text = message if message != "" else ContentDB.text("wardrobe_help")


func _update_think() -> void:
	if GameState.country_id == "" or not GameState.has_date():
		think_label.text = "Önce odadaki haritadan ülke, takvimden tarih seç. Sonra bavulunu o yerin mevsimine göre hazırla."
		return
	think_label.text = ContentDB.text("wardrobe_think", {
		"ulke": ContentDB.country_name(GameState.country_id),
		"ay": GameState.month_name(),
	})


## Kayıtlı yerleşimi yükler; hiçbir yerde olmayan eşyaları dolaba koyar.
func _load_layouts() -> void:
	var failed: Array = suitcase.load_layout(GameState.suitcase_layout)
	# Eski kayıtlarda sadece eşya listesi vardı: onları bavula otomatik yerleştir.
	if GameState.suitcase_layout.is_empty():
		for id in GameState.suitcase:
			if ContentDB.has_item(id) and not suitcase.auto_place(id):
				failed.append(id)
	var in_suitcase := suitcase.item_ids()
	var layout := GameState.wardrobe_layout.filter(func(e): return typeof(e) == TYPE_DICTIONARY and not in_suitcase.has(e.get("id", "")))
	failed.append_array(closet.load_layout(layout))
	# Dolaba sığdırırken büyük eşyalar önce yerleşsin.
	var rest: Array = []
	for item in ContentDB.items:
		var id: String = item["id"]
		if not in_suitcase.has(id) and not closet.item_ids().has(id):
			rest.append(id)
	rest.sort_custom(func(a, b):
		var sa := ContentDB.item_size(a)
		var sb := ContentDB.item_size(b)
		return sa.x * sa.y > sb.x * sb.y)
	for id in rest:
		if not closet.auto_place(id):
			push_warning("Dolaba sığmayan eşya: %s (settings.json → wardrobe_grid'i büyütün)" % id)
	if ContentDB.items.is_empty():
		_say_packing("data/items.json içinde eşya yok.")


# --- Fare ve klavye --------------------------------------------------------

func _on_cell_clicked(grid: InventoryGrid, cell: Vector2i, button: int) -> void:
	if result_panel.visible:
		return
	if _held.is_empty():
		var p := grid.placement_at(cell)
		if p.is_empty():
			return
		if button == MOUSE_BUTTON_RIGHT:
			_quick_move(grid, p)
			return
		grid.remove(p)
		_held = {
			"id": p["id"], "rotated": p["rotated"], "from": grid,
			"from_cell": p["cell"], "from_rotated": p["rotated"], "grab": cell - p["cell"],
		}
		_update_held_layer()
		_update_preview()
		_say_packing("")
	elif button == MOUSE_BUTTON_RIGHT:
		_rotate_held()
	else:
		_try_drop(grid, cell)


func _on_cell_hovered(grid: InventoryGrid, cell: Vector2i) -> void:
	if not _held.is_empty():
		_update_preview()
		return
	var p := grid.placement_at(cell)
	if p.is_empty():
		return
	var item := ContentDB.get_item(p["id"])
	var s := ContentDB.item_size(p["id"])
	_say_packing("%s: %s kg, %d×%d kare" % [item["name"], ContentDB.format_kg(item["weight"]), s.x, s.y])


func _input(event: InputEvent) -> void:
	if _held.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_rotate_held()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			_cancel_held()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		_update_preview()


## Izgaraların dışına tıklanınca taşınan eşya geri yerine konur.
func _gui_input(event: InputEvent) -> void:
	if not _held.is_empty() and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_rotate_held()
		else:
			_cancel_held()


# --- Taşıma ----------------------------------------------------------------

func _try_drop(grid: InventoryGrid, cell: Vector2i) -> void:
	var id: String = _held["id"]
	var target: Vector2i = cell - _held["grab"]
	var item_size := ContentDB.item_size(id, _held["rotated"])
	if grid == suitcase and not _weight_ok(id):
		Hud.alert("Bavulun ağırlık sınırını aşıyor: %s sığmıyor. Önce gereksiz bir eşyayı dolaba geri koy." % ContentDB.get_item(id)["name"], "Bavul çok ağır")
		return
	if not grid.can_place(item_size, target):
		_say_packing("Buraya sığmıyor. Başka bir yer dene ya da döndür (sağ tık / R).")
		return
	grid.place(id, target, _held["rotated"])
	_held = {}
	_update_held_layer()
	_clear_previews()
	_sync_state(true)


func _rotate_held() -> void:
	if _held.is_empty():
		return
	_held["rotated"] = not _held["rotated"]
	var g: Vector2i = _held["grab"]
	_held["grab"] = Vector2i(g.y, g.x)
	_update_held_layer()
	_update_preview()


func _cancel_held() -> void:
	if _held.is_empty():
		return
	var from: InventoryGrid = _held["from"]
	if not from.place(_held["id"], _held["from_cell"], _held["from_rotated"]):
		from.auto_place(_held["id"])
	_held = {}
	_update_held_layer()
	_clear_previews()
	_sync_state(false)


## Eşyaya sağ tıklanınca öbür ızgaradaki ilk boş yere taşır.
func _quick_move(grid: InventoryGrid, p: Dictionary) -> void:
	var other := suitcase if grid == closet else closet
	var id: String = p["id"]
	if other == suitcase and not _weight_ok(id):
		Hud.alert("Bavulun ağırlık sınırını aşıyor: %s sığmıyor. Önce gereksiz bir eşyayı dolaba geri koy." % ContentDB.get_item(id)["name"], "Bavul çok ağır")
		return
	grid.remove(p)
	if other.auto_place(id):
		_say_packing("")
		_sync_state(true)
	else:
		grid.place(id, p["cell"], p["rotated"])
		_say_packing("%s için %s içinde yer yok." % [ContentDB.get_item(id)["name"], "bavul" if other == suitcase else "dolap"])


func _weight_ok(id: String) -> bool:
	if _max_weight <= 0.0:
		return true
	return ContentDB.total_weight(suitcase.item_ids()) + float(ContentDB.get_item(id)["weight"]) <= _max_weight + 0.001


func _update_held_layer() -> void:
	held_layer.item_id = _held.get("id", "")
	held_layer.rotated = _held.get("rotated", false)
	held_layer.grab_cell = _held.get("grab", Vector2i.ZERO)
	held_layer.queue_redraw()


## Fare hangi ızgaranın üstündeyse orada eşyanın düşeceği yeri yeşil/kırmızı gösterir.
func _update_preview() -> void:
	if _held.is_empty():
		_clear_previews()
		return
	var mouse := get_global_mouse_position()
	var item_size := ContentDB.item_size(_held["id"], _held["rotated"])
	for grid in [closet, suitcase]:
		if grid.get_global_rect().has_point(mouse):
			var target: Vector2i = grid.cell_at_global(mouse) - _held["grab"]
			var ok: bool = grid.can_place(item_size, target) and (grid != suitcase or _weight_ok(_held["id"]))
			grid.set_preview(item_size, target, ok)
		else:
			grid.clear_preview()


func _clear_previews() -> void:
	closet.clear_preview()
	suitcase.clear_preview()


## Bavulun son hâlini GameState'e yazar ve ağırlık çubuğunu günceller.
func _sync_state(changed: bool) -> void:
	GameState.suitcase = suitcase.item_ids()
	$Main/SuitcasePanel/Margin/Box/Header/Model.set_packed_items(GameState.suitcase.size())
	GameState.suitcase_layout = suitcase.to_layout()
	GameState.wardrobe_layout = closet.to_layout()
	if changed:
		GameState.packing = {}   # bavul değişti: yeniden kontrol edilmeli
	var weight := ContentDB.total_weight(GameState.suitcase)
	weight_bar.value = weight
	if _max_weight > 0.0:
		weight_label.text = "Ağırlık: %s / %s kg" % [ContentDB.format_kg(weight), ContentDB.format_kg(_max_weight)]
	else:
		weight_label.text = "Ağırlık: %s kg" % ContentDB.format_kg(weight)
	SaveManager.save_game()


# --- Düğmeler --------------------------------------------------------------

func _on_hint_pressed() -> void:
	if GameState.country_id == "":
		Hud.alert("İpucunu görebilmek için önce odadaki dünya haritasından gideceğin ülkeyi seç.", "Ülke seçilmedi", "bilgi")
		return
	var label: Vector2 = ContentDB.get_country(GameState.country_id).get("label", Vector2.ZERO)
	_say_packing("İpucu: %s, ekvatorun %s yarım küresinde (yaklaşık %d° %s enlemi, %d° %s boylamı). Mevsimleri ekvatorun hangi tarafında olduğu belirler; doğu ya da batıda olmak mevsimi değiştirmez." % [
		ContentDB.country_name(GameState.country_id), Season.hemisphere_name(label.y),
		absi(roundi(label.y)), Season.hemisphere_name(label.y), absi(roundi(label.x)), Season.east_west_name(label.x)])


func _on_travel_pressed() -> void:
	_cancel_held()
	var missing: PackedStringArray = []
	if GameState.country_id == "":
		missing.append("haritadan ülke seç")
	if not GameState.has_date():
		missing.append("takvimden tarih seç")
	if GameState.suitcase.is_empty():
		missing.append("bavula en az bir eşya koy")
	if not missing.is_empty():
		Hud.alert("Bavul kontrolünden önce şunları tamamla:\n•  " + "\n•  ".join(missing), "Bavul kontrolü yapılamadı")
		return
	var min_items := int(ContentDB.setting("packing_min_items"))
	if Season.split_always_good(GameState.suitcase)["mevsimlik"].size() < min_items:
		Hud.alert("Bavulunda en az %d giysi ya da hava durumuna göre seçilen eşya olmalı. Diş fırçası ve spor ayakkabı bu sayıya katılmaz." % min_items, "Bavulun henüz hazır değil")
		return
	var result := Season.evaluate_packing(GameState.country_id, GameState.month, GameState.suitcase)
	GameState.packing = result
	GameState.record_packing(result, Time.get_ticks_msec() - _opened_ms)
	_opened_ms = Time.get_ticks_msec()
	GameState.set_score("hazirlik", int(result["points"]))
	SaveManager.save_game()
	_show_result(result)


func _show_result(result: Dictionary) -> void:
	var season_name := Season.season_name(result["season"])
	var country := ContentDB.country_name(result["country_id"])
	result_title.text = ContentDB.text("packing_" + str(result["rating"]), {"mevsim": season_name})
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b], %s: orada [b]%s[/b] mevsimi (%s yarım küre)." % [
		country, GameState.date_text(), season_name, Season.hemisphere_name(result["latitude"])])
	lines.append("")
	lines.append("[color=#2e7d32]Uygun eşyalar (%d): %s[/color]" % [result["correct"].size(), _names(result["correct"])])
	lines.append("[color=#c62828]Uygun olmayan eşyalar (%d): %s[/color]" % [result["wrong"].size(), _names(result["wrong"])])
	if result["hemisphere_error"]:
		lines.append("")
		lines.append("[color=#e65100]" + ContentDB.text("hemisphere_warning", {
			"ulke": country, "yon": Season.hemisphere_name(result["latitude"])}) + "[/color]")
	elif result.get("season_error", false) and not result.get("different_hemisphere", false) and result["season"] in ["kis", "ilkbahar", "yaz", "sonbahar"]:
		lines.append("")
		lines.append("[color=#e65100]" + ContentDB.text("season_same_side", {
			"ulke": country, "yon": Season.hemisphere_name(result["latitude"]), "ay": GameState.month_name(),
			"mevsim": season_name}) + "[/color]")
	lines.append("")
	lines.append("[b]Hazırlık puanı: %d[/b]" % result["points"])
	result_text.text = "\n".join(lines)
	dim.show()
	result_panel.show()


func _names(ids: Array) -> String:
	if ids.is_empty():
		return "yok"
	return ", ".join(PackedStringArray(ids.map(func(id): return str(ContentDB.get_item(id).get("name", id)))))


func _close_result() -> void:
	dim.hide()
	result_panel.hide()


func _on_back_pressed() -> void:
	_cancel_held()
	_go_to(back_scene)


func _go_to(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		Hud.alert("Bu sahne henüz hazır değil: %s" % scene_path.get_file(), "Sahne bulunamadı")
		return
	Gecis.git(scene_path)
