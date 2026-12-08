# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Hud: ekranın sağ üstündeki para ve puan barı. Her sahnenin üstünde durur.
# Görünüşünü autoload/hud.tscn dosyasını açıp Inspector'dan değiştirebilirsiniz.
# Giriş ve pasaport ekranlarında gizlenir (o sahneler Hud.show_bar(false) çağırır).
extends CanvasLayer

@onready var bar: PanelContainer = $Bar
@onready var money_label: Label = $Bar/Margin/Row/MoneyLabel
@onready var score_label: Label = $Bar/Margin/Row/ScoreLabel

var _last_money: int = -1
var _last_score: int = -1


func _ready() -> void:
	GameState.stats_changed.connect(_refresh)
	_refresh()


func show_bar(value: bool) -> void:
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
