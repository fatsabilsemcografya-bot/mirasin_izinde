# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# HeldItemLayer: elde taşınan eşyayı fare imlecinin altında çizer (yarı saydam).
class_name HeldItemLayer
extends Control

var item_id: String = ""
var rotated: bool = false
## Eşyanın hangi karesinden tutulduğu (fare o karenin ortasında durur).
var grab_cell: Vector2i = Vector2i.ZERO
var cell_size: float = 52.0
## Dokunmatikte eşya, dokunulan son karede bekler (parmak düğmeye gidince peşinden gitmesin). INF = imleci izle.
var fixed_pos: Vector2 = Vector2.INF


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if item_id != "":
		queue_redraw()


func _draw() -> void:
	if item_id == "":
		return
	var mouse := get_local_mouse_position() if fixed_pos == Vector2.INF else fixed_pos
	var pos := mouse - (Vector2(grab_cell) + Vector2(0.5, 0.5)) * cell_size
	modulate.a = 0.85
	InventoryGrid.draw_item(self, item_id, pos, ContentDB.item_size(item_id, rotated), cell_size, true)
