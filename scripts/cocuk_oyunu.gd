# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Geleneksel çocuk oyunları (data/cocuk_oyunlari.csv). Keşif sahnesinde oyun alanına gidip E'ye basınca açılır.
# Beş oynanış türü vardır:
#   seksek  – taş karelerin üstünde kayar, sıradaki kareye denk getirmek için zamanlama
#   isabet  – güç çubuğuyla hedefe atış (misket, bocce, petank, çelik çomak, kendama, topaç...)
#   ritim   – ip / lastik / tüylü top en aşağıdayken zıplama
#   ucurtma – uçurtmayı rüzgâr şeridinde tutma
#   mangala – taş dağıtma oyunu (mankala ailesi), bilgisayara karşı kısa bir oyun
# CocukOyunu.run(host, oyun) → 0..100 arası puan (vazgeçerse -1).
class_name CocukOyunu
extends CanvasLayer

signal done(score: int)

var game: Dictionary = {}
var _kind := ""
var _area: Control
var _panel: PanelContainer
var _title: Label
var _info: Label
var _status: Label
var _buttons: HBoxContainer
var _playing := false
var _t := 0.0
var _rng := RandomNumberGenerator.new()

# seksek
var _sk_target := 1
var _sk_throws := 0
var _sk_hits := 0
var _sk_pos := 0.0        # 0..1 karelerin boyunca
var _sk_dir := 1.0
var _sk_speed := 0.55
var _sk_flash := 0.0
var _sk_last_ok := false
# isabet
var _is_power := 0.0
var _is_dir := 1.0
var _is_target := 0.6
var _is_throw := 0
var _is_scores: Array = []
var _is_flight := -1.0
var _is_land := 0.0
# ritim
var _rt_period := 1.1
var _rt_phase := 0.0
var _rt_beats := 0
var _rt_hits := 0
var _rt_jump := 0.0
var _rt_pressed := false
var _rt_total := 14
var _rt_msg := ""
# uçurtma
var _uc_y := 0.5
var _uc_v := 0.0
var _uc_band := 0.5
var _uc_in := 0.0
var _uc_len := 22.0
var _uc_hold := false
# mangala: 0-5 oyuncu kuyuları, 6 oyuncu hazinesi, 7-12 bilgisayar, 13 bilgisayar hazinesi
var _mg := []
var _mg_turn := 0
var _mg_busy := false
var _mg_moves := 0
var _mg_msg := ""


static func run(host: Node, data: Dictionary) -> int:
	var g := CocukOyunu.new()
	g.game = data
	host.add_child(g)
	var score: int = await g.done
	g.queue_free()
	return score


func _ready() -> void:
	layer = 96
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kind = str(game.get("tur", "isabet"))
	_rng.seed = hash(str(game.get("id", "")) + str(Time.get_ticks_msec()))
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.03, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.theme = JournalTheme.make_theme()
	_panel.add_theme_stylebox_override("panel", JournalTheme.table(26, 18))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(940, 560)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	_title = _label(34, JournalTheme.TITLE, JournalTheme.INK_RED)
	var local := str(game.get("yerel_ad", ""))
	_title.text = "Çocuk oyunu: %s" % game.get("ad", "")
	box.add_child(_title)
	var sub := _label(17, JournalTheme.BODY, JournalTheme.INK_SOFT)
	sub.text = "%s%s" % [ContentDB.country_name(str(game.get("ulke_kodu", ""))), ("  ·  yerel adı: " + local) if local != "" else ""]
	box.add_child(sub)
	_area = Control.new()
	_area.custom_minimum_size = Vector2(0, 330)
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_area.draw.connect(_draw_area)
	_area.gui_input.connect(_area_input)
	_area.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(_area)
	_info = _label(17, JournalTheme.BODY, JournalTheme.INK)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(880, 0)
	_info.text = "%s\nNasıl oynanır: %s" % [game.get("tanitim", ""), Dokunmatik.uyarla(str(game.get("nasil_oynanir", "")))]
	box.add_child(_info)
	_status = _label(20, JournalTheme.EMPHASIS, JournalTheme.INK_GREEN)
	box.add_child(_status)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 16)
	box.add_child(_buttons)
	_intro()


func _recenter() -> void:
	_panel.reset_size()
	_panel.position = ((get_viewport().get_visible_rect().size - _panel.size) * 0.5).max(Vector2(8, 8))


func _label(px: int, font: Font, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	return l


func _set_buttons(items: Array) -> void:
	for c in _buttons.get_children():
		c.queue_free()
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.custom_minimum_size = Vector2(220, 50)
		b.add_theme_font_size_override("font_size", 20)
		b.focus_mode = Control.FOCUS_NONE
		if it.size() > 2 and it[2]:
			JournalTheme.style_primary(b)
		b.pressed.connect(it[1])
		_buttons.add_child(b)


func _intro() -> void:
	_recenter.call_deferred()
	_status.text = ""
	_set_buttons([["Oyna", _start, true], ["Vazgeç", func(): done.emit(-1)]])
	_reset_state()
	_area.queue_redraw()


func _reset_state() -> void:
	_t = 0.0
	match _kind:
		"seksek":
			_sk_target = 1
			_sk_throws = 0
			_sk_hits = 0
			_sk_pos = 0.0
			_sk_dir = 1.0
			_sk_speed = 0.55
		"isabet":
			_is_throw = 0
			_is_scores = []
			_is_power = 0.0
			_is_flight = -1.0
			_is_target = _rng.randf_range(0.45, 0.85)
		"ritim":
			_rt_period = 1.15
			_rt_phase = 0.0
			_rt_beats = 0
			_rt_hits = 0
			_rt_pressed = false
			_rt_msg = ""
		"ucurtma":
			_uc_y = 0.5
			_uc_v = 0.0
			_uc_in = 0.0
		"mangala":
			_mg = [4, 4, 4, 4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 0]
			_mg_turn = 0
			_mg_moves = 0
			_mg_busy = false
			_mg_msg = Dokunmatik.uyarla("Senin sıran: alttaki kuyulardan birine tıkla.")


func _start() -> void:
	_recenter.call_deferred()
	_reset_state()
	_info.visible = false
	_playing = true
	_set_buttons([["Vazgeç", func(): _end(-1)]])
	_update_status()


func _end(score: int) -> void:
	_playing = false
	if score < 0:
		done.emit(-1)
		return
	_info.visible = true
	_recenter.call_deferred()
	_status.text = "Oyun bitti! Puanın: %d / 100" % score
	_set_buttons([["Tamam", func(): done.emit(score), true], ["Yeniden oyna", _start]])


func _update_status() -> void:
	match _kind:
		"seksek":
			_status.text = "Atış %d / 5   ·   Hedef kare: %d   ·   İsabet: %d" % [mini(_sk_throws + 1, 5), _sk_target, _sk_hits]
		"isabet":
			_status.text = "Atış %d / 3   ·   Puanlar: %s" % [mini(_is_throw + 1, 3), ", ".join(_is_scores.map(func(x): return str(x)))]
		"ritim":
			_status.text = "Zıplama %d / %d   ·   Başarılı: %d   %s" % [mini(_rt_beats + 1, _rt_total), _rt_total, _rt_hits, _rt_msg]
		"ucurtma":
			_status.text = "Süre: %d sn   ·   Rüzgârda kalma: %%%d" % [maxi(0, ceili(_uc_len - _t)), roundi(100.0 * _uc_in / maxf(_t, 0.01))]
		"mangala":
			_status.text = "Hazinen: %d   ·   Bilgisayar: %d   ·   %s" % [_mg[6], _mg[13], _mg_msg]


# --- Girdi -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		if not _playing:
			if event.pressed and event.physical_keycode == KEY_ENTER and _buttons.get_child_count() > 0:
				(_buttons.get_child(0) as Button).pressed.emit()
			return
		if _kind == "ucurtma":
			_uc_hold = event.pressed
		elif event.pressed:
			_action()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _playing:
			_end(-1)
		else:
			done.emit(-1)


func _area_input(event: InputEvent) -> void:
	if not _playing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if _kind == "ucurtma":
			_uc_hold = event.pressed
		elif _kind == "mangala":
			if event.pressed:
				_mg_click(event.position)
		elif event.pressed:
			_action()


func _action() -> void:
	match _kind:
		"seksek":
			_sk_throw()
		"isabet":
			_is_shoot()
		"ritim":
			_rt_jump_now()


# --- Oyun döngüsü -------------------------------------------------------------

func _process(delta: float) -> void:
	if not _playing:
		return
	_t += delta
	match _kind:
		"seksek":
			_sk_pos += _sk_dir * _sk_speed * delta
			if _sk_pos > 1.0:
				_sk_pos = 1.0
				_sk_dir = -1.0
			elif _sk_pos < 0.0:
				_sk_pos = 0.0
				_sk_dir = 1.0
			_sk_flash = maxf(0.0, _sk_flash - delta)
		"isabet":
			if _is_flight >= 0.0:
				_is_flight += delta / 1.1
				if _is_flight >= 1.0:
					_is_flight = -1.0
					var err := absf(_is_land - _is_target)
					var pts := clampi(roundi(100.0 - err * 380.0), 0, 100)
					_is_scores.append(pts)
					_is_throw += 1
					_is_target = _rng.randf_range(0.4, 0.9)
					if _is_throw >= 3:
						_update_status()
						var sum := 0
						for s in _is_scores:
							sum += int(s)
						_end(roundi(float(sum) / 3.0))
						return
			else:
				_is_power += _is_dir * delta * (0.75 + 0.18 * _is_throw)
				if _is_power > 1.0:
					_is_power = 1.0
					_is_dir = -1.0
				elif _is_power < 0.0:
					_is_power = 0.0
					_is_dir = 1.0
			_update_status()
		"ritim":
			var before := _rt_phase
			_rt_phase += delta / _rt_period
			_rt_jump = maxf(0.0, _rt_jump - delta * 2.4)
			# Faz 0.5: ip en altta. Pencere geçince değerlendir.
			if before < 0.62 and _rt_phase >= 0.62:
				if not _rt_pressed:
					_rt_msg = "· ipe takıldın!"
				_rt_beats += 1
				_rt_pressed = false
				_rt_period = maxf(0.62, _rt_period * 0.965)
				_update_status()
				if _rt_beats >= _rt_total:
					_end(roundi(100.0 * _rt_hits / _rt_total))
					return
			if _rt_phase >= 1.0:
				_rt_phase -= 1.0
		"ucurtma":
			_uc_band = 0.5 + 0.28 * sin(_t * 0.55) + 0.12 * sin(_t * 1.37 + 1.0)
			var accel := -0.95 if _uc_hold else 0.75
			_uc_v = clampf(_uc_v + accel * delta, -0.6, 0.6)
			_uc_y = clampf(_uc_y + _uc_v * delta, 0.03, 0.97)
			if _uc_y <= 0.03 or _uc_y >= 0.97:
				_uc_v = 0.0
			if absf(_uc_y - _uc_band) < 0.11:
				_uc_in += delta
			_update_status()
			if _t >= _uc_len:
				_end(clampi(roundi(100.0 * (_uc_in / _uc_len) / 0.7), 0, 100))
				return
	_area.queue_redraw()


# --- Seksek -----------------------------------------------------------------

## Karelerin düzeni: 1,2,3 tek; 4-5 yan yana; 6 tek; 7-8 yan yana. Yol boyunca konum 0..1.
func _sk_cells() -> Array:
	var w := _area.size.x
	var h := _area.size.y
	var s := minf(h / 6.2, 70.0)
	var x0 := w * 0.5
	var y0 := h - 20.0
	var cells := []
	var layout := [[1, 0.0], [2, 0.0], [3, 0.0], [4, -0.5], [5, 0.5], [6, 0.0], [7, -0.5], [8, 0.5]]
	var row := [0, 1, 2, 3, 3, 4, 5, 5]
	for i in layout.size():
		var r := Rect2(x0 + layout[i][1] * s - s * 0.5, y0 - (row[i] + 1) * s, s, s)
		cells.append({"n": layout[i][0], "rect": r})
	return cells


func _sk_stone_point() -> Vector2:
	var w := _area.size.x
	var h := _area.size.y
	var s := minf(h / 6.2, 70.0)
	var x := w * 0.5 + sin(_sk_pos * PI * 6.0) * s * 0.55 * (1.0 if _sk_pos > 0.42 else 0.0)
	return Vector2(x, h - 20.0 - _sk_pos * s * 6.0)


func _sk_throw() -> void:
	var p := _sk_stone_point()
	var ok := false
	for c in _sk_cells():
		if c["n"] == _sk_target and (c["rect"] as Rect2).grow(4.0).has_point(p):
			ok = true
	_sk_last_ok = ok
	_sk_flash = 0.7
	_sk_throws += 1
	if ok:
		_sk_hits += 1
		_sk_target = mini(_sk_target + 2, 8)
		_sk_speed += 0.08
	_update_status()
	if _sk_throws >= 5:
		_end(_sk_hits * 20)


# --- İsabet -----------------------------------------------------------------

func _is_shoot() -> void:
	if _is_flight >= 0.0:
		return
	_is_land = _is_power
	_is_flight = 0.0


# --- Ritim ------------------------------------------------------------------

func _rt_jump_now() -> void:
	if _rt_pressed or _rt_jump > 0.3:
		return
	_rt_jump = 1.0
	# İp faz 0.5'te en altta; ±0.13 içinde zıplamak başarılı.
	if absf(_rt_phase - 0.5) < 0.13:
		_rt_pressed = true
		_rt_hits += 1
		_rt_msg = "· güzel!"
	else:
		_rt_msg = "· erken!" if _rt_phase < 0.5 else "· geç!"
	_update_status()


# --- Mangala ------------------------------------------------------------------

func _mg_rects() -> Array:
	var w := _area.size.x
	var h := _area.size.y
	var pit := minf((w - 260.0) / 6.0, 96.0)
	var x0 := (w - pit * 6.0) * 0.5
	var out := []
	for i in 14:
		out.append(Rect2())
	for i in 6:
		out[i] = Rect2(x0 + i * pit + 6, h * 0.56, pit - 12, pit - 12)
		out[12 - i] = Rect2(x0 + i * pit + 6, h * 0.56 - pit - 10, pit - 12, pit - 12)
	out[6] = Rect2(x0 + pit * 6 + 14, h * 0.56 - pit - 10, 84, pit * 2 - 2)
	out[13] = Rect2(x0 - 98, h * 0.56 - pit - 10, 84, pit * 2 - 2)
	return out


func _mg_click(pos: Vector2) -> void:
	if _mg_turn != 0 or _mg_busy:
		return
	var rects := _mg_rects()
	for i in 6:
		if (rects[i] as Rect2).has_point(pos) and _mg[i] > 0:
			_mg_play(i)
			return


## Türk mangalası kuralları: ilk taş alınan kuyuya bırakılır (tek taşsa bir sonrakine), saat yönünün tersine dağıtılır.
func _mg_sow(board: Array, pit: int, player: int) -> Dictionary:
	var stones: int = board[pit]
	board[pit] = 0
	var idx := pit
	if stones == 1:
		idx = (pit + 1) % 14
		board[idx] += 1
		stones = 0
	else:
		board[pit] = 1
		stones -= 1
	var skip := 13 if player == 0 else 6
	while stones > 0:
		idx = (idx + 1) % 14
		if idx == skip:
			continue
		board[idx] += 1
		stones -= 1
	var own_store := 6 if player == 0 else 13
	var again := idx == own_store
	var own_side: bool = (idx >= 0 and idx <= 5) if player == 0 else (idx >= 7 and idx <= 12)
	if not again and not own_side and idx != 6 and idx != 13 and board[idx] % 2 == 0:
		board[own_store] += board[idx]
		board[idx] = 0
	elif not again and own_side and board[idx] == 1:
		var opp := 12 - idx
		if board[opp] > 0:
			board[own_store] += board[opp] + 1
			board[opp] = 0
			board[idx] = 0
	return {"again": again}


func _mg_side_empty(board: Array, player: int) -> bool:
	var r: Array = range(0, 6) if player == 0 else range(7, 13)
	for i in r:
		if board[i] > 0:
			return false
	return true


func _mg_play(pit: int) -> void:
	_mg_busy = true
	var res := _mg_sow(_mg, pit, _mg_turn)
	_mg_moves += 1
	_area.queue_redraw()
	if _mg_check_end():
		return
	if not res["again"]:
		_mg_turn = 1 - _mg_turn
	_mg_msg = "Senin sıran." if _mg_turn == 0 else "Bilgisayar düşünüyor..."
	if res["again"]:
		_mg_msg = ("Son taş hazinene düştü: bir kez daha oyna!" if _mg_turn == 0 else "Bilgisayar bir kez daha oynuyor...")
	_update_status()
	_mg_busy = false
	if _mg_turn == 1:
		await get_tree().create_timer(0.8).timeout
		if _playing:
			_mg_ai()


func _mg_ai() -> void:
	var best := -1
	var best_val := -INF
	for i in range(7, 13):
		if _mg[i] == 0:
			continue
		var b := _mg.duplicate()
		var res := _mg_sow(b, i, 1)
		var val := float(b[13] - _mg[13]) + (3.0 if res["again"] else 0.0) + _rng.randf() * 0.5
		if val > best_val:
			best_val = val
			best = i
	if best >= 0:
		_mg_play(best)


func _mg_check_end() -> bool:
	var empty0 := _mg_side_empty(_mg, 0)
	var empty1 := _mg_side_empty(_mg, 1)
	if not empty0 and not empty1 and _mg_moves < 60:
		return false
	# Taşları biten taraf, karşı taraftaki taşları da alır.
	var rest0 := 0
	var rest1 := 0
	for i in 6:
		rest0 += _mg[i]
		rest1 += _mg[12 - i]
		_mg[i] = 0
		_mg[12 - i] = 0
	if empty0:
		_mg[6] += rest0 + rest1
	elif empty1:
		_mg[13] += rest0 + rest1
	else:
		_mg[6] += rest0
		_mg[13] += rest1
	_mg_msg = "Kazandın!" if _mg[6] > _mg[13] else ("Berabere!" if _mg[6] == _mg[13] else "Bilgisayar kazandı.")
	_update_status()
	_area.queue_redraw()
	var score := 100 if _mg[6] > _mg[13] else (70 if _mg[6] == _mg[13] else clampi(roundi(100.0 * _mg[6] / 48.0), 20, 60))
	_end(score)
	return true


# --- Çizim ------------------------------------------------------------------

func _draw_area() -> void:
	var w := _area.size.x
	var h := _area.size.y
	var ground := Color("#d9c49a")
	match _kind:
		"ucurtma":
			_area.draw_rect(Rect2(0, 0, w, h), Color("#9fd0e8"))
		"mangala":
			_area.draw_rect(Rect2(0, 0, w, h), Color("#c99d64"))
		_:
			_area.draw_rect(Rect2(0, 0, w, h), ground)
	match _kind:
		"seksek":
			_draw_seksek()
		"isabet":
			_draw_isabet()
		"ritim":
			_draw_ritim()
		"ucurtma":
			_draw_ucurtma()
		"mangala":
			_draw_mangala()


func _kid(at: Vector2, scale_f: float, shirt: Color) -> void:
	_area.draw_circle(at + Vector2(0, -46) * scale_f, 11.0 * scale_f, Color("#c98d63"))
	_area.draw_rect(Rect2(at + Vector2(-10, -35) * scale_f, Vector2(20, 24) * scale_f), shirt)
	_area.draw_line(at + Vector2(-5, -11) * scale_f, at + Vector2(-7, 0) * scale_f, Color("#3b3a46"), 4.0 * scale_f)
	_area.draw_line(at + Vector2(5, -11) * scale_f, at + Vector2(7, 0) * scale_f, Color("#3b3a46"), 4.0 * scale_f)


func _draw_seksek() -> void:
	var chalk := Color(1, 1, 1, 0.9)
	for c in _sk_cells():
		var r: Rect2 = c["rect"]
		var fill := Color(1, 1, 1, 0.08)
		if c["n"] == _sk_target and _playing:
			fill = Color(1.0, 0.85, 0.3, 0.45)
		_area.draw_rect(r, fill)
		_area.draw_rect(r, chalk, false, 3.0)
		_area.draw_string(JournalTheme.TITLE, r.position + Vector2(r.size.x * 0.36, r.size.y * 0.68), str(c["n"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 30, chalk)
	if _playing:
		var p := _sk_stone_point()
		_area.draw_circle(p + Vector2(2, 3), 9.0, Color(0, 0, 0, 0.25))
		_area.draw_circle(p, 9.0, Color("#6f6a66"))
		_area.draw_circle(p + Vector2(-3, -3), 3.0, Color("#a6a19b"))
	if _sk_flash > 0.0:
		_area.draw_string(JournalTheme.TITLE, Vector2(30, 60), "İsabet!" if _sk_last_ok else "Çizgiye değdi!",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(JournalTheme.INK_GREEN if _sk_last_ok else JournalTheme.INK_RED, minf(1.0, _sk_flash * 2.0)))
	_kid(Vector2(_area.size.x * 0.5 + 160, _area.size.y - 20), 1.4, Color("#3f7fa6"))


func _draw_isabet() -> void:
	var w := _area.size.x
	var h := _area.size.y
	var ground_y := h - 60.0
	var x0 := 160.0
	var x1 := w - 60.0
	_area.draw_line(Vector2(0, ground_y), Vector2(w, ground_y), Color("#8b6c45"), 3.0)
	# Hedef
	var tx := lerpf(x0, x1, _is_target)
	_area.draw_set_transform(Vector2(tx, ground_y), 0.0, Vector2(1.0, 0.35))
	_area.draw_circle(Vector2.ZERO, 38.0, Color("#b8432f"), false, 4.0)
	_area.draw_circle(Vector2.ZERO, 22.0, Color("#f0e0b5"))
	_area.draw_circle(Vector2.ZERO, 8.0, Color("#b8432f"))
	_area.draw_set_transform(Vector2.ZERO)
	_kid(Vector2(x0 - 30, ground_y), 1.5, Color("#c0523e"))
	# Uçan top
	if _is_flight >= 0.0:
		var land_x := lerpf(x0, x1, _is_land)
		var x := lerpf(x0, land_x, _is_flight)
		var y := ground_y - 14.0 - sin(PI * _is_flight) * (60.0 + 160.0 * _is_land)
		_area.draw_circle(Vector2(x, ground_y - 2), 6.0, Color(0, 0, 0, 0.2))
		_area.draw_circle(Vector2(x, y), 11.0, Color("#3b6d8f"))
		_area.draw_circle(Vector2(x - 3, y - 3), 4.0, Color("#bfe3f5"))
	# Güç çubuğu
	var bar := Rect2(30, 30, 30, h - 120)
	_area.draw_rect(bar, Color("#f4e7c8"))
	var fill_h := bar.size.y * _is_power
	_area.draw_rect(Rect2(bar.position.x, bar.end.y - fill_h, bar.size.x, fill_h), Color("#3c7a55").lerp(Color("#b8432f"), _is_power))
	var ty := bar.end.y - bar.size.y * _is_target
	_area.draw_line(Vector2(bar.position.x - 6, ty), Vector2(bar.end.x + 6, ty), JournalTheme.INK, 3.0)
	_area.draw_rect(bar, JournalTheme.INK, false, 2.0)
	_area.draw_string(JournalTheme.BODY, Vector2(70, 46), "Güç", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, JournalTheme.INK)


func _draw_ritim() -> void:
	var w := _area.size.x
	var h := _area.size.y
	var ground_y := h - 40.0
	var left := Vector2(w * 0.5 - 220, ground_y - 50)
	var right := Vector2(w * 0.5 + 220, ground_y - 50)
	var jianzi := str(game.get("id", "")).contains("jianzi")
	var jump_h := sin(PI * clampf(_rt_jump, 0.0, 1.0)) * 70.0
	var jumper := Vector2(w * 0.5, ground_y - jump_h)
	if jianzi:
		# Tüylü top: zıplatma yüksekliği faza göre (0.5'te ayağa iner).
		var y := ground_y - 30 - absf(cos(PI * _rt_phase)) * 220.0
		_kid(Vector2(w * 0.5, ground_y), 1.6, Color("#b8432f"))
		_area.draw_circle(Vector2(w * 0.5 + 24, y), 8.0, Color("#d8b13a"))
		for k in 4:
			_area.draw_line(Vector2(w * 0.5 + 24, y), Vector2(w * 0.5 + 16 + k * 5, y - 22), Color("#3c7a55"), 3.0)
		return
	_kid(left + Vector2(-20, 50), 1.4, Color("#3c7a55"))
	_kid(right + Vector2(20, 50), 1.4, Color("#8a5aa8"))
	# İp: fazla dönen yay (0.5'te yerde, 0/1'de tepede).
	var depth := cos(TAU * _rt_phase)  # 1 tepede, -1 yerde
	var mid_y := lerpf(ground_y + 4, left.y - 170, (depth + 1.0) * 0.5)
	var pts := PackedVector2Array()
	for i in 21:
		var t := float(i) / 20.0
		var x := lerpf(left.x, right.x, t)
		var y := lerpf(left.y, right.y, t) + (mid_y - left.y) * sin(PI * t)
		pts.append(Vector2(x, y))
	var front := sin(TAU * _rt_phase) > 0.0
	if not front:
		_area.draw_polyline(pts, Color("#7a4f1d"), 4.0, true)
	_kid(jumper + Vector2(0, 0), 1.6, Color("#c0523e"))
	if front:
		_area.draw_polyline(pts, Color("#7a4f1d"), 4.0, true)


func _draw_ucurtma() -> void:
	var w := _area.size.x
	var h := _area.size.y
	var band_y := h * (1.0 - _uc_band)
	_area.draw_rect(Rect2(0, band_y - h * 0.11, w, h * 0.22), Color(0.6, 0.9, 0.55, 0.45))
	for k in 5:
		var x := fmod(_t * 160.0 + k * 230.0, w + 100.0) - 50.0
		_area.draw_line(Vector2(x, band_y - 12 + k % 2 * 18), Vector2(x + 60, band_y - 12 + k % 2 * 18), Color(1, 1, 1, 0.7), 3.0)
	var kid_at := Vector2(120, h - 10)
	_area.draw_rect(Rect2(0, h - 20, w, 20), Color("#7fae5c"))
	_kid(kid_at, 1.5, Color("#3f7fa6"))
	var kite := Vector2(w * 0.62 + sin(_t * 1.3) * 30.0, h * (1.0 - _uc_y))
	_area.draw_line(kid_at + Vector2(10, -40), kite, Color(1, 1, 1, 0.9), 1.5)
	var colors := [Color("#c0392b"), Color("#f1c40f"), Color("#2e86c1"), Color("#27ae60")]
	var tip := [Vector2(0, -34), Vector2(24, 0), Vector2(0, 40), Vector2(-24, 0)]
	for k in 4:
		_area.draw_colored_polygon(PackedVector2Array([kite, kite + tip[k], kite + tip[(k + 1) % 4]]), colors[k])
	for k in 5:
		_area.draw_circle(kite + Vector2(-8 - k * 10, 44 + k * 12 + sin(_t * 4.0 + k) * 5.0), 4.0, colors[k % 4])


func _draw_mangala() -> void:
	var rects := _mg_rects()
	var board_rect := Rect2(rects[13].position - Vector2(16, 16), Vector2(rects[6].end.x - rects[13].position.x + 32, rects[6].size.y + 32))
	_area.draw_rect(board_rect, Color("#8a5a2b"))
	_area.draw_rect(board_rect, Color("#5a3818"), false, 4.0)
	for i in 14:
		var r: Rect2 = rects[i]
		var mine := i <= 6
		var center := r.get_center()
		var radius := minf(r.size.x, r.size.y) * 0.5
		if i == 6 or i == 13:
			_area.draw_rect(r, Color("#5f3b1a"))
		else:
			_area.draw_circle(center, radius, Color("#5f3b1a"))
			if _playing and mine and _mg_turn == 0 and _mg[i] > 0 and not _mg_busy:
				_area.draw_circle(center, radius, Color("#f3d28c"), false, 3.0)
		var n: int = _mg[i]
		var seed_rng := RandomNumberGenerator.new()
		seed_rng.seed = i * 97
		for s in mini(n, 24):
			var off := Vector2(seed_rng.randf_range(-0.55, 0.55) * r.size.x * 0.6, seed_rng.randf_range(-0.55, 0.55) * r.size.y * 0.6)
			_area.draw_circle(center + off, 6.0, Color("#e9e3d5") if s % 3 else Color("#9bc1cf"))
		_area.draw_string(JournalTheme.EMPHASIS, Vector2(center.x - 10, r.end.y + 20 if mine and i != 6 else r.position.y - 6),
			str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	_area.draw_string(JournalTheme.BODY, Vector2(rects[0].position.x, rects[0].end.y + 44), "Senin kuyuların (sağdaki hazine senin)",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#fff2d7"))
	_area.draw_string(JournalTheme.BODY, Vector2(rects[12].position.x, rects[12].position.y - 28), "Bilgisayarın kuyuları",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#fff2d7"))
