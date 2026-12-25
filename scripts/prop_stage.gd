# YZ desteğiyle oluşturuldu (OpenAI Codex).
# Işıklı 3B dekor, üstündeki 2B kontrollerden bağımsız bir görünümde çizilir.
class_name PropStage
extends SubViewportContainer

@export_enum("intro", "vehicle", "portrait") var display := "vehicle"
@export var vehicle_id := "gemi"
## Yolculuk haritası için yukarıdan (eğik) bakış; set_pose ile araç rota yönüne döner.
@export var top_view := false

const WOOD := Color("#805532")
const WALNUT := Color("#4c3327")
const BRASS := Color("#c4a365")
static var DESK: Texture2D:
	get: return JournalTheme._res("res://assets/ui/kesif_masasi.jpg") as Texture2D

var _view: SubViewport
var _root: Node3D
var _camera: Camera3D
var _prop: Node3D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	stretch_shrink = 1
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.handle_input_locally = false
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(_view)
	_root = Node3D.new()
	_view.add_child(_root)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_root.add_child(_camera)
	_camera.make_current()

	_light(Vector3(-32, -33, 0), Color("#ffe0ac"), 1.45)
	_light(Vector3(-12, 143, 0), Color("#a8d7ea"), 0.66)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e9ddc7")
	env.environment.ambient_light_energy = 0.55
	_root.add_child(env)
	match display:
		"intro":
			_camera.position = Vector3(0, 0, 19)
			_camera.size = 7.2
			_intro()
		"portrait":
			_camera.position = Vector3(0.72, 1.57, 3.8)
			_camera.look_at(Vector3(0, 0.69, 0))
			_camera.size = 1.52
			TravelModels.cylinder(_root, 0.46, 0.085, Vector3.ZERO, Color("#b69a65"))
		"vehicle":
			# Araçlar küçük kutularda çizildiği için kenarları yumuşat (4x MSAA, Uyumluluk modunda da çalışır).
			_view.msaa_3d = Viewport.MSAA_4X
			if top_view:
				_camera.position = Vector3(0, 15, 6.5)
				_camera.look_at(Vector3(0, 0.6, 0))
				_camera.size = 11.5
			else:
				_camera.position = Vector3(10, 7, 6)
				_camera.look_at(Vector3(0, 1.3, 0))
				_camera.size = 5.25
			set_vehicle(vehicle_id)
	resized.connect(_redraw)


func set_portrait(colors: Dictionary) -> void:
	if is_instance_valid(_prop):
		_prop.free()
	var avatar := Chibi3D.new()
	_prop = avatar
	_root.add_child(avatar)
	avatar.position.y = 0.047
	avatar.rotation_degrees.y = -9
	avatar.setup(colors, true)
	_redraw()


func set_vehicle(id: String) -> void:
	vehicle_id = id
	if _root == null:
		return
	if is_instance_valid(_prop):
		_prop.free()
	_prop = TravelModels.build(id)
	_root.add_child(_prop)
	_redraw()


## Aracı döndürür: yaw = rota yönü (radyan, ekranda), roll = yalpa, pitch = burun yukarı/aşağı.
func set_pose(yaw: float, roll := 0.0, pitch := 0.0) -> void:
	if not is_instance_valid(_prop):
		return
	_prop.rotation = Vector3(pitch, yaw, roll)
	_redraw()


func _redraw() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _light(angles: Vector3, color: Color, energy: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = angles
	lamp.light_color = color
	lamp.light_energy = energy
	if energy > 1.0 and display == "intro":
		lamp.shadow_enabled = true
		lamp.directional_shadow_max_distance = 25.0
	_root.add_child(lamp)


func _box(parent: Node3D, dimensions: Vector3, center: Vector3, color: Color) -> MeshInstance3D:
	var part := TravelModels.box(parent, dimensions, center, color)
	if color == WOOD or color == WALNUT:
		Dokular.apply(part.material_override as StandardMaterial3D, "ahsap")
	return part


func _intro() -> void:
	var surface := QuadMesh.new()
	surface.size = Vector2(12.8, 7.2)
	var desk := TravelModels.mesh_part(_root, surface, Vector3(0, 0, -2.0), Color.WHITE)
	var material := desk.material_override as StandardMaterial3D
	material.albedo_texture = DESK
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	desk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Close foreground prop, lit separately from the photographic desk surface.
	var pen := Node3D.new()
	pen.position = Vector3(2.86, -2.98, 0)
	pen.rotation_degrees.z = -112
	_root.add_child(pen)
	TravelModels.cylinder(pen, 0.033, 1.10, Vector3.ZERO, Color("#25453e"))
	TravelModels.cylinder(pen, 0.039, 0.12, Vector3(0, 0.36, 0), BRASS)
	TravelModels.cylinder(pen, 0.036, 0.065, Vector3(0, -0.53, 0), BRASS)
	TravelModels.cylinder(pen, 0.024, 0.17, Vector3(0, 0.59, 0), BRASS)
