# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Gezgin (birinci şahıs oyuncu). Godot 4 birinci şahıs eğitimlerindeki yapıyla kuruldu:
#   Player (CharacterBody3D) ─ CollisionShape3D (kapsül) ─ Head (Node3D) ─ Camera3D
#   - Fare sağa-sola: bütün gövde döner (rotate_y). Fare yukarı-aşağı: sadece Head döner (rotate_x), ±85° sınırlı.
#   - Hareket tuşları Proje Ayarları → Input Map'te: ileri, geri, sola, saga, zipla, kos.
#     (Tuşları oradan değiştirebilirsiniz; kod tuş adlarını değil eylem adlarını kullanır.)
#   - Kapsül şekli rampalarda takılmaz, köşelere sürtünmez.
#   - Yürürken kamera hafifçe sallanır (head bob); duraklat menüsünden kapatılabilir.
#   - Fare hassasiyeti ve "yukarı-aşağı ters" ayarı duraklat menüsünden (Esc) değiştirilir.
# Keşif sahnesi (explore.gd) karada kalma kuralını `can_stand` ile verir.
class_name ExplorePlayer
extends CharacterBody3D

const SPEED := 6.0
const RUN_SPEED := 13.0
const JUMP_VELOCITY := 5.0
const BOB_FREQ := 2.2
const BOB_AMP := 0.06

## Fare hassasiyeti (ayarlar menüsü değiştirir).
var sensitivity: float = 0.0025
var invert_y: bool = false
var head_bob: bool = true
## Hareket kapalı mı (konuşma, menü).
var frozen: bool = false
## Bu noktada durulabilir mi? (Sahne verir: denize yürümeyi engeller.)
var can_stand: Callable
## Dokunmatik yürüme çubuğu (sahne her karede yazar).
var touch_move := Vector2.ZERO
var touch_run := false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8) * 1.4
var _bob_t: float = 0.0
var _eye: float = 1.6

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var capsule: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	_eye = head.position.y


func _unhandled_input(event: InputEvent) -> void:
	if frozen or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		look(event.relative)


## Bakışı fare ya da parmak hareketi kadar çevirir.
func look(relative: Vector2) -> void:
	if frozen:
		return
	rotate_y(-relative.x * sensitivity)
	var dy: float = relative.y * sensitivity * (-1.0 if invert_y else 1.0)
	head.rotate_x(-dy)
	head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))


func jump() -> void:
	if not frozen and is_on_floor():
		velocity.y = JUMP_VELOCITY


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	if Input.is_action_just_pressed("zipla"):
		jump()
	var input_dir := Vector2.ZERO if frozen else Input.get_vector("sola", "saga", "ileri", "geri")
	if not frozen and touch_move != Vector2.ZERO:
		input_dir = touch_move
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := RUN_SPEED if Input.is_action_pressed("kos") or touch_run else SPEED
	if direction:
		velocity.x = lerpf(velocity.x, direction.x * speed, minf(1.0, delta * 10.0))
		velocity.z = lerpf(velocity.z, direction.z * speed, minf(1.0, delta * 10.0))
	else:
		velocity.x = move_toward(velocity.x, 0, speed * delta * 8.0)
		velocity.z = move_toward(velocity.z, 0, speed * delta * 8.0)
	var old := position
	move_and_slide()
	if can_stand.is_valid() and not can_stand.call(position):   # denize yürünmez: kıyıda dur
		position.x = old.x
		position.z = old.z
		velocity.x = 0
		velocity.z = 0
	# Yürürken kamera sallanması (head bob)
	var flat := Vector2(velocity.x, velocity.z).length()
	if head_bob and is_on_floor() and flat > 0.5:
		_bob_t += delta * flat * 0.5
	else:
		_bob_t = lerpf(_bob_t, roundf(_bob_t / PI) * PI, minf(1.0, delta * 6.0))
	head.position.y = _eye + (sin(_bob_t * BOB_FREQ) * BOB_AMP if head_bob else 0.0)
	head.position.x = cos(_bob_t * BOB_FREQ * 0.5) * BOB_AMP * 0.6 if head_bob else 0.0


## Oyuncunun kapsülü yeni konumda herhangi bir sabit engelle çakışıyor mu?
func can_spawn_at(point: Vector3) -> bool:
	if can_stand.is_valid() and not can_stand.call(point):
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule.shape
	query.transform = Transform3D(global_basis, point) * capsule.transform
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Bakışı bir noktaya çevirir (başlangıçta ve hızlı gidişte).
func look_at_point(p: Vector3) -> void:
	var d := p - global_position
	rotation.y = atan2(-d.x, -d.z)
	head.rotation.x = -0.05
