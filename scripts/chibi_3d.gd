# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Chibi3D: 3D karakter.
#   - look["model"] bir .glb/.gltf yolu ise hazır model yüklenir (assets/modeller/: Kenney Mini Characters,
#     KayKit Adventurers; ikisi de CC0). Boyu otomatik ayarlanır, "idle"/"walk" adlı animasyonlar oynatılır.
#   - Model yoksa ya da yüklenemezse Godot'nun hazır şekillerinden (kapsül, küre, silindir) kurulan
#     sevimli karakter çizilir.
# Görünüş PersonArt ile aynı sözlükle verilir: skin, hair, outfit, hat, hat_style, beard, robe.
class_name Chibi3D
extends Node3D

## Yürüyor mu (bacak sallama + zıplama).
var walking: bool = false
## Baktığı yön (radyan, Y ekseni etrafında).
var heading: float = 0.0

## Hazır modelin hedef boyu (dünya birimi).
const MODEL_HEIGHT := 1.35

var _t: float = 0.0
var _body: Node3D
var _anim: AnimationPlayer
var _idle_anim: String = ""
var _walk_anim: String = ""
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D


func setup(look: Dictionary, backpack := false) -> void:
	for c in get_children():
		c.queue_free()
	var skin: Color = look.get("skin", Color(0.85, 0.65, 0.5))
	var hair: Color = look.get("hair", Color(0.2, 0.15, 0.1))
	var outfit: Color = look.get("outfit", Color(0.2, 0.5, 0.8))
	var hat: Color = look.get("hat", Color(0, 0, 0, 0))
	var beard: Color = look.get("beard", Color(0, 0, 0, 0))
	var robe: bool = look.get("robe", false)
	var style: String = str(look.get("hat_style", "sapka"))
	_body = Node3D.new()
	add_child(_body)
	_anim = null
	if str(look.get("model", "")) != "" and _load_model(str(look["model"])):
		var blob := _mesh(_cyl(0.3, 0.3, 0.01), Color(0, 0, 0, 0.35))
		blob.position.y = 0.01
		blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(blob)
		return
	# Gölge diski
	var shadow := _mesh(_cyl(0.28, 0.28, 0.01), Color(0, 0, 0, 0.35))
	shadow.position.y = 0.01
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	# Bacaklar
	var trousers := outfit.darkened(0.55)
	_leg_l = _mesh(_capsule(0.075, 0.36), trousers)
	_leg_r = _mesh(_capsule(0.075, 0.36), trousers)
	_leg_l.position = Vector3(-0.09, 0.2, 0)
	_leg_r.position = Vector3(0.09, 0.2, 0)
	_body.add_child(_leg_l)
	_body.add_child(_leg_r)
	# Gövde (uzun giysi: koni gibi kaftan)
	var torso: MeshInstance3D
	if robe:
		torso = _mesh(_cyl(0.17, 0.27, 0.62), outfit)
		torso.position.y = 0.43
	else:
		torso = _mesh(_capsule(0.19, 0.5), outfit)
		torso.position.y = 0.58
	_body.add_child(torso)
	if robe and look.has("heritage_trim"):
		var trim: Color = look["heritage_trim"]
		var belt := _mesh(_cyl(0.213, 0.222, 0.045), trim.darkened(0.16))
		belt.position.y = 0.49
		_body.add_child(belt)
		var seam := _mesh(_box(Vector3(0.027, 0.42, 0.03)), trim)
		seam.position = Vector3(0.026, 0.443, 0.207)
		_body.add_child(seam)
	# Kollar
	for side in [-1, 1]:
		var arm := _mesh(_capsule(0.06, 0.34), outfit.darkened(0.1))
		arm.position = Vector3(0.23 * side, 0.6, 0)
		arm.rotation.z = 0.25 * side
		_body.add_child(arm)
		var hand := _mesh(_sphere(0.06), skin)
		hand.position = Vector3(0.27 * side, 0.43, 0)
		_body.add_child(hand)
	if backpack:
		var bag := _mesh(_box(Vector3(0.28, 0.32, 0.14)), outfit.darkened(0.35))
		bag.position = Vector3(0, 0.62, -0.2)
		_body.add_child(bag)
	# Baş (büyük, sevimli)
	var head := _mesh(_sphere(0.22), skin)
	head.position.y = 1.03
	_body.add_child(head)
	var hair_cap := _mesh(_sphere(0.235), hair)
	hair_cap.position = Vector3(0, 1.08, -0.03)
	hair_cap.scale = Vector3(1, 0.85, 1)
	_body.add_child(hair_cap)
	for side in [-1, 1]:
		var eye := _mesh(_sphere(0.03), Color(0.08, 0.06, 0.05))
		eye.position = Vector3(0.08 * side, 1.05, 0.2)
		_body.add_child(eye)
	if beard.a > 0.0:
		var b := _mesh(_sphere(0.17), beard)
		b.position = Vector3(0, 0.92, 0.09)
		b.scale = Vector3(1, 0.8, 0.8)
		_body.add_child(b)
	if hat.a > 0.0:
		_add_hat(style, hat)


func _add_hat(style: String, color: Color) -> void:
	match style:
		"sarik":
			var t := _mesh(_sphere(0.27), color)
			t.position.y = 1.2
			t.scale = Vector3(1.05, 0.75, 1.05)
			_body.add_child(t)
		"bere":
			var b := _mesh(_cyl(0.25, 0.25, 0.07), color)
			b.position = Vector3(0.04, 1.24, 0)
			b.rotation.z = -0.25
			_body.add_child(b)
		"tac":
			var c := _mesh(_cyl(0.2, 0.2, 0.12), color)
			c.position.y = 1.27
			_body.add_child(c)
			for i in 5:
				var a := TAU * i / 5.0
				var spike := _mesh(_cyl(0.0, 0.045, 0.12), color)
				spike.position = Vector3(cos(a) * 0.18, 1.38, sin(a) * 0.18)
				_body.add_child(spike)
		"kask":
			var h := _mesh(_sphere(0.25), color)
			h.position.y = 1.1
			_body.add_child(h)
			var crest := _mesh(_box(Vector3(0.05, 0.16, 0.36)), color.darkened(0.4))
			crest.position.y = 1.36
			_body.add_child(crest)
		_:
			var brim := _mesh(_cyl(0.32, 0.32, 0.03), color)
			brim.position.y = 1.2
			_body.add_child(brim)
			var top := _mesh(_cyl(0.18, 0.2, 0.2), color)
			top.position.y = 1.31
			_body.add_child(top)


func _process(delta: float) -> void:
	if _body == null:
		return
	rotation.y = lerp_angle(rotation.y, heading, minf(1.0, delta * 10.0))
	if _anim != null:
		var want := _walk_anim if walking and _walk_anim != "" else _idle_anim
		if want != "" and _anim.current_animation != want:
			_anim.play(want, 0.2)
		return
	if walking:
		_t += delta * 11.0
		_body.position.y = absf(sin(_t)) * 0.06
		_leg_l.rotation.x = sin(_t) * 0.6
		_leg_r.rotation.x = -sin(_t) * 0.6
	else:
		_t = 0.0
		_body.position.y = lerpf(_body.position.y, 0.0, minf(1.0, delta * 10.0))
		_leg_l.rotation.x = 0.0
		_leg_r.rotation.x = 0.0


## Bir yöne doğru bak (dünya koordinatında yön).
func face(dir: Vector3) -> void:
	if Vector2(dir.x, dir.z).length() > 0.001:
		heading = atan2(dir.x, dir.z)


func _mesh(m: Mesh, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	return mi


func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	m.rings = 4
	return m


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 16
	return m


func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m


## Hazır modeli yükler, boyunu MODEL_HEIGHT'a getirir, animasyonları bulur. Başarısızsa false.
func _load_model(path: String) -> bool:
	if not ResourceLoader.exists(path):
		push_warning("Karakter modeli bulunamadı: %s (çizim karakter kullanılacak)" % path)
		return false
	var scene := load(path) as PackedScene
	if scene == null:
		return false
	var model := scene.instantiate() as Node3D
	if model == null:
		return false
	_body.add_child(model)
	_hide_props(model)
	var box := _bounds(model, Transform3D.IDENTITY)
	if box.size.y > 0.001:
		var s := MODEL_HEIGHT / box.size.y
		model.scale = Vector3(s, s, s)
		model.position.y = -box.position.y * s
	_anim = _find_anim(model)
	if _anim:
		_idle_anim = _pick(["idle"])
		_walk_anim = _pick(["walking_a", "walk", "run"])
		for n in [_idle_anim, _walk_anim]:
			if n != "":
				_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		if _idle_anim != "":
			_anim.play(_idle_anim)
	return true


func _pick(keys: Array) -> String:
	for k in keys:
		for n in _anim.get_animation_list():
			if str(n).to_lower().contains(k) and not str(n).to_lower().contains("combat"):
				return str(n)
	return ""


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null


func _bounds(n: Node, xf: Transform3D) -> AABB:
	var box := AABB()
	var have := false
	if n is Node3D and not (n as Node3D).visible:
		return box
	var here: Transform3D = xf * ((n as Node3D).transform if n is Node3D else Transform3D.IDENTITY)
	if n is VisualInstance3D and not (n is Light3D):
		box = here * (n as VisualInstance3D).get_aabb()
		have = true
	for c in n.get_children():
		var b := _bounds(c, here)
		if b.size != Vector3.ZERO:
			box = b if not have else box.merge(b)
			have = true
	return box


## Hazır modellerin elindeki eşyaları (kılıç, kalkan, asa, büyü kitabı, arbalet, bıçak) gizler:
## bunlar görüntü kirliliği yapıyor ve miras gezisine uymuyor. Göstermek için show_props = true.
@export var show_props: bool = false
const PROP_WORDS := ["sword", "shield", "staff", "wand", "spellbook", "crossbow", "knife", "throwable", "axe", "dagger", "bow", "mug"]

func _hide_props(n: Node) -> void:
	if show_props:
		return
	var low := String(n.name).to_lower()
	if n is Node3D and (low.begins_with("handslot") or PROP_WORDS.any(func(w): return low.contains(w))):
		(n as Node3D).visible = false
		return
	for c in n.get_children():
		_hide_props(c)
