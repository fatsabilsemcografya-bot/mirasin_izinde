# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# CanliDugme: bütün düğmelere küçük bir tepki verir. Üstüne gelince hafifçe büyür, basınca içeri göçer.
# Hud açılışta CanliDugme.baslat() çağırır; sahnelerde ayrıca bir şey yapmak gerekmez.
# Bir düğmede istenmezse: dugme.set_meta("canli_degil", true)
class_name CanliDugme
extends RefCounted


static func baslat(agac: SceneTree) -> void:
	agac.node_added.connect(func(n: Node):
		if n is Button:
			_bagla(n))


static func _bagla(b: Button) -> void:
	if b.has_meta("canli_bagli"):
		return
	b.set_meta("canli_bagli", true)
	b.mouse_entered.connect(func(): _boyut(b, 1.025))
	b.mouse_exited.connect(func(): _boyut(b, 1.0))
	b.button_down.connect(func(): _boyut(b, 0.965))
	b.button_up.connect(func(): _boyut(b, 1.0))


static func _boyut(b: Button, olcek: float) -> void:
	if not b.is_inside_tree() or b.has_meta("canli_degil") or (b.disabled and olcek != 1.0):
		return
	if b.has_meta("canli_tween"):
		(b.get_meta("canli_tween") as Tween).kill()
	b.pivot_offset = b.size / 2.0
	var tw := b.create_tween()
	b.set_meta("canli_tween", tw)
	tw.tween_property(b, "scale", Vector2.ONE * olcek, 0.09).set_trans(Tween.TRANS_SINE)
