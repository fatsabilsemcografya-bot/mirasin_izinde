# YZ desteğiyle oluşturuldu (OpenAI Codex).
# Işıklı 3B dekor, üstündeki 2B kontrollerden bağımsız bir görünümde çizilir.
class_name PropStage
extends SubViewportContainer

@export_enum("intro", "room", "closet", "suitcase", "vehicle", "portrait") var display := "room"
@export var vehicle_id := "gemi"
## Yolculuk haritası için yukarıdan (eğik) bakış; set_pose ile araç rota yönüne döner.
@export var top_view := false

const TEAL := Color("#3d6e5a")
const WOOD := Color("#805532")
const WALNUT := Color("#4c3327")
const BRASS := Color("#c4a365")
const PAPER := Color("#f1dfbb")
const CASE := Color("#80503b")
const STONE := Color("#726559")
static var OBJECT_FONT: Font:
	get: return JournalTheme.TITLE
static var DESK: Texture2D:
	get: return JournalTheme._res("res://assets/ui/kesif_masasi.jpg") as Texture2D
static var RUG: Texture2D:
	get: return JournalTheme._res("res://assets/ui/oda_kilimi.jpg") as Texture2D

var _view: SubViewport
var _root: Node3D
var _camera: Camera3D
var _prop: Node3D
var _packed_fabric: Array[MeshInstance3D] = []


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

	_light(Vector3(-32, -33, 0), Color("#ffe0ac"), 1.18 if display == "room" else 1.45)
	_light(Vector3(-12, 143, 0), Color("#a8d7ea"), 0.66)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e9ddc7")
	env.environment.ambient_light_energy = 0.34 if display == "room" else 0.55
	_root.add_child(env)
	match display:
		"intro":
			_camera.position = Vector3(0, 0, 19)
			_camera.size = 7.2
			_intro()
		"room":
			_camera.position = Vector3(-0.9, 2.3, 19)
			_camera.look_at(Vector3.ZERO)
			_camera.size = 7.2
			_room()
		"closet":
			_camera.position = Vector3(4, 2.7, 6)
			_camera.look_at(Vector3(0, 0, 0))
			_camera.size = 2.48
			_closet(Vector3.ZERO, 1.5, true)
		"suitcase":
			_camera.position = Vector3(3.1, 3.5, 6)
			_camera.look_at(Vector3(0, 0.34, 0))
			_camera.size = 2.21
			_suitcase(Vector3.ZERO, 1.95, true)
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


func set_packed_items(count: int) -> void:
	for i in _packed_fabric.size():
		_packed_fabric[i].visible = i < count
	_redraw()


func _redraw() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _light(angles: Vector3, color: Color, energy: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = angles
	lamp.light_color = color
	lamp.light_energy = energy
	if energy > 1.0 and display in ["intro", "room"]:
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


func _ring(parent: Node3D, radius: float, wire: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - wire
	torus.outer_radius = radius + wire
	torus.rings = 36
	torus.ring_segments = 8
	return TravelModels.mesh_part(parent, torus, pos, color)


func _surface_label(parent: Node3D, title: String, face: Vector3, plate_size := Vector2.ZERO) -> void:
	var label := Label3D.new()
	label.text = title
	label.font = OBJECT_FONT
	label.font_size = 80
	label.pixel_size = 0.0029
	label.outline_size = 0
	label.modulate = Color("#fff0cc")
	label.position = face + Vector3(0, 0, 0.006)
	if plate_size != Vector2.ZERO:
		_box(parent, Vector3(plate_size.x, plate_size.y, 0.025), face, BRASS)
		_box(parent, Vector3(plate_size.x - 0.035, plate_size.y - 0.035, 0.025), face + Vector3(0, 0, 0.009), Color("#294a40"))
		label.position.z += 0.022
	parent.add_child(label)


func _room() -> void:
	_box(_root, Vector3(15, 7.5, 0.24), Vector3(0, 0.36, -2.3), Color("#405b50"))
	_box(_root, Vector3(17, 0.22, 21.4), Vector3(0, -1.88, 8.45), WOOD)
	_box(_root, Vector3(15, 0.18, 0.26), Vector3(0, -1.66, -2.08), WALNUT)
	_box(_root, Vector3(16, 1.29, 0.13), Vector3(0, -1.02, -2.02), Color("#3b4535"))
	_box(_root, Vector3(16, 0.065, 0.16), Vector3(0, -0.38, -1.95), Color("#a48253"))
	var runner := PlaneMesh.new()
	runner.size = Vector2(4.9, 8.8)
	var rug := TravelModels.mesh_part(_root, runner, Vector3(0.3, -1.752, 8.22), Color.WHITE)
	var wool := rug.material_override as StandardMaterial3D
	wool.albedo_texture = RUG
	wool.roughness = 1.0
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.15, 2.9, 3.2)
	lamp.light_color = Color("#ffcd91")
	lamp.light_energy = 3.7
	lamp.omni_range = 12.0
	_root.add_child(lamp)
	_box(_root, Vector3(2.07, 3.62, 0.35), Vector3(-4.90, -0.13, -1.94), WALNUT)
	_box(_root, Vector3(1.81, 3.43, 0.2), Vector3(-4.90, -0.13, -1.70), WOOD)
	for x in [-5.79, -4.01]:
		_box(_root, Vector3(0.072, 3.45, 0.12), Vector3(x, -0.13, -1.56), WALNUT)
	for y in [-1.78, 1.53]:
		_box(_root, Vector3(1.92, 0.073, 0.12), Vector3(-4.90, y, -1.56), WALNUT)
	for y in [-1.13, 0.67]:
		_box(_root, Vector3(1.37, 1.38, 0.065), Vector3(-4.9, y, -1.55), WALNUT)
	TravelModels.cylinder(_root, 0.075, 0.14, Vector3(-4.2, -0.16, -1.42), BRASS).rotation_degrees.x = 90
	_surface_label(_root, "Kapı", Vector3(-4.90, 0.67, -1.50), Vector2(1.04, 0.31))
	_box(_root, Vector3(4.94, 2.64, 0.26), Vector3(-0.99, 1.17, -1.97), WALNUT)
	for x in [-3.39, 1.41]:
		for y in [-0.06, 2.40]:
			_box(_root, Vector3(0.12, 0.12, 0.045), Vector3(x, y, -1.81), BRASS)
	_surface_label(_root, "Dünya haritası", Vector3(-0.99, 2.54, -1.84), Vector2(2.08, 0.27))
	_calendar(Vector3(2.55, 1.83, -1.66), 1.42)
	_closet(Vector3(4.77, 0.12, -1.00), 2.30)
	_suitcase(Vector3(0.17, -1.765, 6.1), 2.20, false)
	_box(_root, Vector3(3.27, 0.79, 0.60), Vector3(-1.21, -1.20, -1.54), WALNUT)
	_box(_root, Vector3(3.39, 0.083, 0.71), Vector3(-1.21, -0.775, -1.53), WOOD)
	for x in [-2.29, -1.21, -0.13]:
		_box(_root, Vector3(0.96, 0.36, 0.066), Vector3(x, -1.14, -1.20), Color("#65452f"))
		_box(_root, Vector3(0.16, 0.038, 0.060), Vector3(x, -1.12, -1.15), BRASS)
	var stack := Node3D.new()
	stack.position = Vector3(-2.25, -0.75, -1.15)
	_root.add_child(stack)
	_book(stack, Vector3.ZERO, 0.94, CASE, -7)
	_book(stack, Vector3(0.03, 0.16, 0), 0.80, TEAL, 10)


func _book(parent: Node3D, p: Vector3, w: float, color: Color, angle: float) -> void:
	var book := Node3D.new()
	book.position = p
	book.rotation_degrees.y = angle
	parent.add_child(book)
	_box(book, Vector3(w, 0.13, w * 0.72), Vector3.ZERO, color)
	_box(book, Vector3(w * 0.93, 0.087, w * 0.69), Vector3(0.024, 0, 0.029), PAPER)
	_box(book, Vector3(w, 0.023, w * 0.72), Vector3(0, 0.064, 0), color)


func _calendar(p: Vector3, w: float) -> void:
	var calendar := Node3D.new()
	calendar.position = p
	_root.add_child(calendar)
	var height := w * 1.22
	_box(calendar, Vector3(w * 1.06, height + 0.10, 0.13), Vector3.ZERO, WALNUT)
	_box(calendar, Vector3(w, height, 0.047), Vector3(0, -0.012, 0.09), Color("#cbb793"))
	_box(calendar, Vector3(w * 0.99, height * 0.98, 0.028), Vector3(0, 0, 0.126), PAPER)
	_box(calendar, Vector3(w, height * 0.20, 0.085), Vector3(0, height * 0.41, 0.13), TEAL)
	_surface_label(calendar, "Takvim", Vector3(0, height * 0.417, 0.176))
	for x in [-0.38, -0.13, 0.13, 0.38]:
		var binding := _ring(calendar, 0.064, 0.012, Vector3(w * x, height * 0.50, 0.166), BRASS)
		binding.rotation_degrees.z = 90
		_box(calendar, Vector3(0.045, 0.051, 0.025), Vector3(w * x, height * 0.467, 0.178), WALNUT)
	var year := GameState.year if GameState.has_date() else int(ContentDB.setting("first_year"))
	var month := GameState.month if GameState.has_date() else int(Time.get_date_dict_from_system()["month"])
	_calendar_ink(calendar, "%s %d" % [GameState.MONTH_NAMES[month - 1], year], Vector3(0, height * 0.239, 0.145), 0.00155)
	_box(calendar, Vector3(w * 0.83, 0.012, 0.007), Vector3(0, height * 0.167, 0.145), BRASS)
	var first := {"year": year, "month": month, "day": 1}
	var next := {"year": year + int(month == 12), "month": month % 12 + 1, "day": 1}
	var first_time := Time.get_unix_time_from_datetime_dict(first)
	var weekday := posmod(int(Time.get_datetime_dict_from_unix_time(first_time)["weekday"]) - 1, 7)
	var days := int((Time.get_unix_time_from_datetime_dict(next) - first_time) / 86400)
	for day in range(1, days + 1):
		var slot := weekday + day - 1
		var center := Vector3(w * (-0.36 + (slot % 7) * 0.12), height * (0.09 - floorf(slot / 7.0) * 0.087), 0.146)
		if GameState.has_date() and GameState.day == day:
			_box(calendar, Vector3(w * 0.103, height * 0.069, 0.012), center, Color("#a66b44"))
			center.z += 0.009
		_calendar_ink(calendar, str(day), center, 0.001)


func _calendar_ink(parent: Node3D, value: String, at: Vector3, scale_factor: float) -> void:
	var ink := Label3D.new()
	ink.text = value
	ink.font = JournalTheme.EMPHASIS
	ink.font_size = 54
	ink.pixel_size = scale_factor
	ink.outline_size = 0
	ink.modulate = Color("#38291e")
	ink.position = at
	parent.add_child(ink)


func _closet(p: Vector3, w: float, opened := false) -> void:
	var h := w * 1.66
	var closet := Node3D.new()
	closet.position = p
	_root.add_child(closet)
	_box(closet, Vector3(w, h, 0.12), Vector3(0, 0, -0.22), WALNUT)
	_box(closet, Vector3(w + 0.12, 0.12, 0.60), Vector3(0, h * 0.51, 0.015), WOOD)
	_box(closet, Vector3(w, 0.09, 0.54), Vector3(0, -h * 0.48, 0), WOOD)
	for side in [-1.0, 1.0]:
		_box(closet, Vector3(0.09, h, 0.54), Vector3(w * 0.48 * side, 0, 0), WOOD)
	if opened:
		_box(closet, Vector3(w * 0.89, 0.07, 0.49), Vector3(0, -h * 0.17, 0), WOOD)
		_box(closet, Vector3(w * 0.83, 0.043, 0.043), Vector3(0, h * 0.30, 0.10), BRASS)
		for i in 4:
			var fabric: Color = [TEAL, CASE, PAPER, WOOD][i]
			var x := (i - 1.5) * w * 0.20
			_box(closet, Vector3(w * 0.16, h * 0.25, 0.20), Vector3(x, h * 0.085, 0.12), fabric)
			_box(closet, Vector3(w * 0.16, 0.07, 0.29), Vector3(x, -h * 0.119, 0.09), fabric.darkened(0.18))
		for side in [-1.0, 1.0]:
			var hinge := Node3D.new()
			hinge.position = Vector3(w * 0.49 * side, 0, 0.27)
			hinge.rotation_degrees.y = 76.0 * side
			closet.add_child(hinge)
			_box(hinge, Vector3(w * 0.47, h * 0.95, 0.075), Vector3(-w * 0.235 * side, 0, 0), WOOD)
		return
	for side in [-1.0, 1.0]:
		var x: float = side * w * 0.244
		_box(closet, Vector3(w * 0.468, h * 0.955, 0.086), Vector3(x, 0, 0.30), WOOD)
		for y in [-h * 0.26, h * 0.25]:
			_box(closet, Vector3(w * 0.36, h * 0.30, 0.034), Vector3(x, y, 0.357), WALNUT)
			_box(closet, Vector3(w * 0.33, h * 0.28, 0.022), Vector3(x, y, 0.372), WOOD)
			if y < 0:
				_box(closet, Vector3(w * 0.10, w * 0.10, 0.012), Vector3(x, y, 0.386), BRASS).rotation_degrees.z = 45
				_box(closet, Vector3(w * 0.078, w * 0.078, 0.01), Vector3(x, y, 0.393), TEAL).rotation_degrees.z = 45
		_box(closet, Vector3(0.052, 0.23, 0.10), Vector3(side * w * 0.087, 0, 0.418), BRASS)
		_box(closet, Vector3(w * 0.12, 0.13, 0.36), Vector3(side * w * 0.38, -h * 0.51, 0), WALNUT)
	_surface_label(closet, "Dolap", Vector3(-w * 0.244, h * 0.25, 0.397), Vector2(0.86, 0.30))


func _suitcase(p: Vector3, w: float, opened: bool) -> void:
	var model := Node3D.new()
	model.position = p
	model.rotation_degrees.y = -10 if opened else -3
	_root.add_child(model)
	var h := w * 0.44
	var d := w * 0.32
	_box(model, Vector3(w, h, d), Vector3(0, h * 0.5, 0), CASE)
	_box(model, Vector3(w + 0.045, 0.052, d + 0.04), Vector3(0, h * 0.82, 0), WALNUT)
	for side in [-1.0, 1.0]:
		_box(model, Vector3(w * 0.072, h + 0.03, d + 0.045), Vector3(side * w * 0.35, h * 0.5, 0), WOOD)
		_box(model, Vector3(w * 0.08, w * 0.072, 0.07), Vector3(side * w * 0.25, h * 0.82, d * 0.52), BRASS)
		_box(model, Vector3(0.057, 0.10, 0.064), Vector3(side * w * 0.12, h + 0.05, 0), WALNUT)
	_box(model, Vector3(w * 0.28, 0.095, 0.095), Vector3(0, h + 0.105, 0), WALNUT)
	for x in [-w * 0.47, w * 0.47]:
		for y in [h * 0.10, h * 0.91]:
			_box(model, Vector3(w * 0.058, h * 0.15, 0.045), Vector3(x, y, d * 0.50), BRASS)
	if not opened:
		_surface_label(model, "Bavul", Vector3(0, h * 0.45, d * 0.5 + 0.013), Vector2(0.91, 0.29))
	if opened:
		_box(model, Vector3(w * 0.94, 0.06, d * 0.87), Vector3(0, h + 0.03, 0), PAPER)
		_box(model, Vector3(w, d, 0.10), Vector3(0, h + d * 0.46, -d * 0.44), CASE).rotation_degrees.x = -12
		_packed_fabric.append(_box(model, Vector3(w * 0.36, 0.12, d * 0.70), Vector3(-w * 0.23, h + 0.11, 0.01), TEAL))
		_packed_fabric.append(_box(model, Vector3(w * 0.27, 0.13, d * 0.65), Vector3(w * 0.25, h + 0.11, 0.01), PAPER))
