# YZ desteğiyle oluşturuldu (OpenAI Codex).
# Bütün araçların önü +Z yönündedir. Boyutlar, 3B vitrinler için ortak ölçeğe yakındır.
class_name TravelModels
extends RefCounted

const IVORY := Color("#edf1e9")
const NAVY := Color("#214356")
const GLASS := Color("#284459")
const RUBBER := Color("#293035")
const RED := Color("#a34738")
const BRASS := Color("#d6a659")
const SILVER := Color("#a5b3b8")


static func build(id: String) -> Node3D:
	var model := Node3D.new()
	match id:
		"gemi":
			_ferry(model)
		"ucak":
			_plane(model)
		"tren", "hizli_tren":
			_rail(model, id == "hizli_tren")
		_:
			_coach(model)
	return model


static func box(parent: Node3D, size: Vector3, center: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh_part(parent, mesh, center, color)


static func cylinder(parent: Node3D, radius: float, length: float, center: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 16
	return mesh_part(parent, mesh, center, color)


static func mesh_part(parent: Node3D, mesh: Mesh, center: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.63
	part.material_override = material
	part.position = center
	parent.add_child(part)
	return part


## Kesitler Vector4(boyuna konum, yarı genişlik, merkez yüksekliği, yarı yükseklik).
static func _shell(parent: Node3D, sections: Array[Vector4], color: Color) -> void:
	const SIDES := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for section in sections:
		var ring := PackedVector3Array()
		for i in SIDES:
			var angle := TAU * float(i) / SIDES
			ring.append(Vector3(cos(angle) * section.y, section.z + sin(angle) * section.w, section.x))
		if not last.is_empty():
			for i in SIDES:
				var next := (i + 1) % SIDES
				for vertex in [last[i], ring[next], last[next], last[i], ring[i], ring[next]]:
					st.add_vertex(vertex)
		last = ring
	st.generate_normals()
	var part := mesh_part(parent, st.commit(), Vector3.ZERO, color)
	part.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED


static func _ferry(model: Node3D) -> void:
	# Su hattı daralan kıç, geniş orta kesit ve yükselen sivri baş.
	_shell(model, [
		Vector4(-4.05, 0.02, 0.58, 0.02), Vector4(-3.76, 0.78, 0.55, 0.48),
		Vector4(-2.95, 1.18, 0.53, 0.55), Vector4(1.99, 1.18, 0.58, 0.58),
		Vector4(3.30, 0.68, 0.75, 0.48), Vector4(4.16, 0.03, 1.01, 0.08),
	], NAVY)
	box(model, Vector3(2.2, 0.17, 5.85), Vector3(0, 1.06, -0.45), IVORY)
	box(model, Vector3(1.94, 0.87, 4.48), Vector3(0, 1.56, -0.56), IVORY)
	box(model, Vector3(2.01, 0.10, 4.71), Vector3(0, 2.03, -0.56), NAVY)
	box(model, Vector3(1.65, 0.58, 2.95), Vector3(0, 2.33, -0.25), IVORY)
	box(model, Vector3(1.75, 0.13, 3.15), Vector3(0, 2.67, -0.16), IVORY)
	box(model, Vector3(1.56, 0.24, 0.035), Vector3(0, 2.48, 1.24), GLASS)
	for side in [-1.0, 1.0]:
		for i in 9:
			box(model, Vector3(0.036, 0.21, 0.27), Vector3(side * 0.978, 1.7, -2.51 + i * 0.47), GLASS)
		for i in 5:
			box(model, Vector3(0.034, 0.16, 0.31), Vector3(side * 0.829, 2.43, -1.39 + i * 0.54), GLASS)
		box(model, Vector3(0.055, 0.12, 0.86), Vector3(side * 0.96, 2.12, -1.8), BRASS)
		cylinder(model, 0.23, 0.76, Vector3(side * 0.44, 2.93, -1.18), RED).rotation_degrees.x = -12
	cylinder(model, 0.048, 1.04, Vector3(0, 3.01, 0.73), SILVER)
	box(model, Vector3(0.96, 0.07, 0.13), Vector3(0, 3.31, 0.73), IVORY)
	box(model, Vector3(0.54, 0.12, 0.24), Vector3(0, 1.16, 2.78), SILVER)
	# Su hattındaki kırmızı boya (gerçek gemilerde yosun tutmaz boya) ve turuncu filikalar.
	for side in [-1.0, 1.0]:
		box(model, Vector3(0.05, 0.16, 5.6), Vector3(side * 1.16, 0.18, -0.4), RED)
		box(model, Vector3(0.05, 0.06, 5.6), Vector3(side * 1.17, 0.36, -0.4), IVORY)
		for i in 3:
			box(model, Vector3(0.28, 0.2, 0.62), Vector3(side * 1.08, 2.05, -1.9 + i * 0.9), Color("#e8742c"))
	cylinder(model, 0.06, 0.08, Vector3(0, 3.55, 0.73), Color("#fff6c8"))


static func _plane(model: Node3D) -> void:
	_shell(model, [
		Vector4(-4.15, 0.03, 0.94, 0.04), Vector4(-3.3, 0.30, 0.78, 0.28),
		Vector4(-2.25, 0.54, 0.72, 0.55), Vector4(2.75, 0.54, 0.72, 0.55),
		Vector4(3.61, 0.34, 0.70, 0.36), Vector4(4.12, 0.03, 0.68, 0.04),
	], IVORY)
	for side in [-1.0, 1.0]:
		var wing := box(model, Vector3(3.38, 0.11, 0.96), Vector3(side * 1.98, 0.46, -0.1), SILVER)
		wing.rotation_degrees.y = side * 24.0
		var tail := box(model, Vector3(1.35, 0.09, 0.53), Vector3(side * 0.72, 0.86, -3.17), SILVER)
		tail.rotation_degrees.y = side * 20.0
		var engine := cylinder(model, 0.28, 1.38, Vector3(side * 1.31, 0.33, 0.48), IVORY)
		engine.rotation_degrees.x = 90
		cylinder(model, 0.23, 0.05, Vector3(side * 1.31, 0.33, 1.189), GLASS).rotation_degrees.x = 90
		for i in 13:
			box(model, Vector3(0.03, 0.12, 0.15), Vector3(side * 0.54, 0.8, -2.11 + i * 0.35), GLASS)
		box(model, Vector3(0.24, 0.13, 0.39), Vector3(side * 0.24, 1.01, 3.35), GLASS).rotation_degrees.y = side * 22
	box(model, Vector3(0.12, 1.04, 0.92), Vector3(0, 1.38, -3.08), NAVY).rotation_degrees.x = -22
	# Gövde boyunca renkli şerit, kuyrukta kırmızı bant, kanat uçlarında dikey kanatçık.
	for side in [-1.0, 1.0]:
		box(model, Vector3(0.03, 0.07, 5.6), Vector3(side * 0.55, 0.62, 0.0), NAVY)
		box(model, Vector3(0.03, 0.04, 5.6), Vector3(side * 0.55, 0.53, 0.0), RED)
		var tip := box(model, Vector3(0.05, 0.42, 0.34), Vector3(side * 3.42, 0.62, -0.88), NAVY)
		tip.rotation_degrees.y = side * 24.0
	box(model, Vector3(0.13, 0.26, 0.7), Vector3(0, 1.62, -3.2), RED).rotation_degrees.x = -22


static func _rail(model: Node3D, express: bool) -> void:
	var accent := RED if express else Color("#437963")
	for i in 2:
		var car := Node3D.new()
		car.position.z = 2.02 - i * 4.04
		model.add_child(car)
		var nose := 1.38 if express else 1.75
		_shell(car, [
			Vector4(-2.02, 0.05, 0.94, 0.05), Vector4(-1.80, 0.72, 0.99, 0.67),
			Vector4(nose, 0.72, 0.99, 0.67), Vector4(1.94, 0.55, 0.83, 0.47),
			Vector4(2.04, 0.025, 0.53, 0.04),
		], IVORY)
		for side in [-1.0, 1.0]:
			box(car, Vector3(0.082, 0.13, 3.60), Vector3(side * 0.715, 0.88, -0.04), accent)
			for j in 6:
				box(car, Vector3(0.04, 0.24, 0.37), Vector3(side * 0.69, 1.20, -1.48 + j * 0.47), GLASS)
			for z in [-1.2, 1.2]:
				cylinder(car, 0.24, 0.17, Vector3(side * 0.48, 0.28, z), RUBBER).rotation_degrees.z = 90
		box(car, Vector3(0.79, 0.25, 0.07), Vector3(0, 1.17, 1.78), GLASS).rotation_degrees.x = -38 if express else -12
		box(car, Vector3(0.65, 0.09, 0.18), Vector3(0, 0.65, 1.91), BRASS)
		# Elektrikli tren: çatıda pantograf (akım alıcı) ve çatı şeridi.
		box(car, Vector3(0.5, 0.05, 3.4), Vector3(0, 1.4, -0.04), SILVER)
		if i == 0:
			var arm := box(car, Vector3(0.06, 0.06, 0.9), Vector3(0, 1.62, -0.3), RUBBER)
			arm.rotation_degrees.x = 28
			box(car, Vector3(0.9, 0.05, 0.08), Vector3(0, 1.82, 0.08), RUBBER)


static func _coach(model: Node3D) -> void:
	_shell(model, [
		Vector4(-3.52, 0.06, 1.04, 0.06), Vector4(-3.35, 0.92, 1.15, 0.88),
		Vector4(3.28, 0.92, 1.15, 0.88), Vector4(3.59, 0.72, 1.12, 0.68),
		Vector4(3.66, 0.05, 0.99, 0.05),
	], IVORY)
	for side in [-1.0, 1.0]:
		box(model, Vector3(0.07, 0.26, 6.45), Vector3(side * 0.93, 0.97, -0.03), Color("#b57641"))
		for i in 7:
			box(model, Vector3(0.035, 0.30, 0.74), Vector3(side * 0.875, 1.52, -2.8 + i * 0.89), GLASS)
		for z in [-2.24, 2.28]:
			cylinder(model, 0.43, 0.29, Vector3(side * 0.75, 0.43, z), RUBBER).rotation_degrees.z = 90
			cylinder(model, 0.21, 0.033, Vector3(side * 0.91, 0.43, z), SILVER).rotation_degrees.z = 90
		box(model, Vector3(0.23, 0.13, 0.06), Vector3(side * 0.61, 0.66, 3.61), BRASS)
	box(model, Vector3(1.42, 0.47, 0.10), Vector3(0, 1.39, 3.51), GLASS).rotation_degrees.x = -10
	# Çatıda klima, önde yön tabelası ve dikiz aynaları.
	box(model, Vector3(1.2, 0.18, 1.6), Vector3(0, 1.88, -1.6), SILVER)
	box(model, Vector3(1.1, 0.14, 0.06), Vector3(0, 1.72, 3.56), Color("#f2b33d"))
	for side in [-1.0, 1.0]:
		box(model, Vector3(0.06, 0.3, 0.1), Vector3(side * 1.25, 1.35, 3.45), RUBBER)
