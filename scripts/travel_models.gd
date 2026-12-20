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
	mesh.radial_segments = 28
	mesh.rings = 1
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


## Parlak boya, metal ya da cam yüzeyi (araçların yüksek ayrıntılı görünümü için).
static func finish(part: MeshInstance3D, kind: String) -> MeshInstance3D:
	var m := part.material_override as StandardMaterial3D
	match kind:
		"boya":
			m.roughness = 0.32
			m.metallic_specular = 0.7
		"metal":
			m.roughness = 0.28
			m.metallic = 0.75
		"cam":
			m.roughness = 0.08
			m.metallic = 0.35
			m.metallic_specular = 0.9
		"lastik":
			m.roughness = 0.9
		"isik":
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 0.8
	return part


static func sphere(parent: Node3D, radius: float, center: Vector3, color: Color, squash := Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 28
	mesh.rings = 14
	var part := mesh_part(parent, mesh, center, color)
	part.scale = squash
	return part


## Teker: lastik, jant ve göbek kapağı (yan eksen X boyunca).
static func wheel(parent: Node3D, radius: float, width: float, center: Vector3, side: float) -> void:
	finish(cylinder(parent, radius, width, center, RUBBER), "lastik").rotation_degrees.z = 90
	finish(cylinder(parent, radius * 0.62, width + 0.02, center, SILVER), "metal").rotation_degrees.z = 90
	finish(cylinder(parent, radius * 0.22, width + 0.05, center + Vector3(side * 0.01, 0, 0), Color("#6d7a80")), "metal").rotation_degrees.z = 90


## Kesitler Vector4(boyuna konum, yarı genişlik, merkez yüksekliği, yarı yükseklik).
## Kesit "süperelips"tir: k büyüdükçe köşeler dolgunlaşır (otobüs, vagon), k = 2 iken elips (uçak).
static func _shell(parent: Node3D, sections: Array[Vector4], color: Color, k := 2.0) -> MeshInstance3D:
	const SIDES := 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rings: Array[PackedVector3Array] = []
	for section in sections:
		var ring := PackedVector3Array()
		for i in SIDES:
			var angle := TAU * float(i) / SIDES
			var c := cos(angle)
			var s := sin(angle)
			var x := signf(c) * pow(absf(c), 2.0 / k)
			var y := signf(s) * pow(absf(s), 2.0 / k)
			ring.append(Vector3(x * section.y, section.z + y * section.w, section.x))
		rings.append(ring)
	for r in range(1, rings.size()):
		var last := rings[r - 1]
		var ring := rings[r]
		for i in SIDES:
			var next := (i + 1) % SIDES
			for vertex in [last[i], ring[next], last[next], last[i], ring[i], ring[next]]:
				st.add_vertex(vertex)
	st.generate_normals()
	var part := mesh_part(parent, st.commit(), Vector3.ZERO, color)
	part.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	return finish(part, "boya")


## Burnu ya da kıçı yumuşak bir eğriyle kapatan ara kesitler üretir (a'dan b'ye, çeyrek elips).
static func _taper(a: Vector4, z_end: float, end_w: float, end_y: float, end_h: float, steps := 6) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var e := 1.0 - sqrt(maxf(0.0, 1.0 - t * t))
		out.append(Vector4(lerpf(a.x, z_end, t), lerpf(a.y, end_w, e), lerpf(a.z, end_y, e), lerpf(a.w, end_h, e)))
	return out


## Kanat, kuyruk gibi uca doğru incelen ve geriye ok açısıyla kayan yüzey (açıklık +X, veter Z boyunca).
static func _panel(parent: Node3D, span: float, root_c: float, tip_c: float, sweep: float, thick: float, color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rt := thick * 0.5
	var tt := thick * 0.22
	# Kök (x=0) ve uç (x=span) kesitleri: ön kenar yuvarlak olsun diye 6 noktalı profil.
	var prof := func(x: float, z0: float, c: float, t: float) -> PackedVector3Array:
		return PackedVector3Array([Vector3(x, 0, z0), Vector3(x, t, z0 - c * 0.15), Vector3(x, t * 0.6, z0 - c * 0.6),
			Vector3(x, 0, z0 - c), Vector3(x, -t * 0.5, z0 - c * 0.6), Vector3(x, -t * 0.7, z0 - c * 0.15)])
	var a: PackedVector3Array = prof.call(0.0, root_c * 0.5, root_c, rt)
	var b: PackedVector3Array = prof.call(span, root_c * 0.5 - sweep, tip_c, tt)
	for i in 6:
		var n := (i + 1) % 6
		for v in [a[i], b[n], a[n], a[i], b[i], b[n]]:
			st.add_vertex(v)
	for i in range(1, 5):
		for v in [a[0], a[i], a[i + 1]]:
			st.add_vertex(v)
		for v in [b[0], b[i + 1], b[i]]:
			st.add_vertex(v)
	st.generate_normals()
	var part := mesh_part(parent, st.commit(), Vector3.ZERO, color)
	part.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	return part


static func _ferry(model: Node3D) -> void:
	# Su hattı daralan kıç, geniş orta kesit ve yükselen sivri baş (bulb'lu modern feribot).
	var hull: Array[Vector4] = [Vector4(-4.05, 0.02, 0.58, 0.02), Vector4(-3.95, 0.7, 0.6, 0.42),
		Vector4(-3.6, 1.02, 0.56, 0.52), Vector4(-2.95, 1.18, 0.55, 0.56), Vector4(1.6, 1.18, 0.58, 0.58)]
	hull.append_array(_taper(hull[-1], 4.2, 0.02, 0.98, 0.12, 8))
	_shell(model, hull, NAVY, 3.2)
	# Ana güverte ve kademeli üst yapı.
	box(model, Vector3(2.24, 0.14, 6.0), Vector3(0, 1.08, -0.45), IVORY)
	finish(box(model, Vector3(1.98, 0.87, 4.55), Vector3(0, 1.58, -0.56), IVORY), "boya")
	box(model, Vector3(2.06, 0.08, 4.78), Vector3(0, 2.05, -0.56), NAVY)
	finish(box(model, Vector3(1.7, 0.56, 3.05), Vector3(0, 2.36, -0.3), IVORY), "boya")
	box(model, Vector3(1.8, 0.1, 3.25), Vector3(0, 2.69, -0.2), IVORY)
	finish(box(model, Vector3(1.3, 0.38, 0.9), Vector3(0, 2.92, 0.55), IVORY), "boya")
	# Köprüüstü: öne eğik geniş camlar ve iki yanda kanat köprü.
	var bridge := finish(box(model, Vector3(1.6, 0.26, 0.05), Vector3(0, 2.5, 1.27), GLASS), "cam")
	bridge.rotation_degrees.x = -14
	finish(box(model, Vector3(1.2, 0.16, 0.04), Vector3(0, 2.95, 1.01), GLASS), "cam").rotation_degrees.x = -14
	box(model, Vector3(2.5, 0.06, 0.42), Vector3(0, 2.69, 1.05), IVORY)
	for side in [-1.0, 1.0]:
		# Kamara pencereleri (iki sıra) ve lombozlar.
		for i in 11:
			finish(box(model, Vector3(0.03, 0.2, 0.26), Vector3(side * 0.995, 1.72, -2.6 + i * 0.4), GLASS), "cam")
			finish(box(model, Vector3(0.03, 0.14, 0.22), Vector3(side * 0.995, 1.4, -2.6 + i * 0.4), GLASS), "cam")
		for i in 6:
			finish(box(model, Vector3(0.03, 0.15, 0.3), Vector3(side * 0.855, 2.43, -1.5 + i * 0.46), GLASS), "cam")
		for i in 8:
			finish(cylinder(model, 0.055, 0.03, Vector3(side * 1.165, 0.78, -2.9 + i * 0.6), GLASS), "cam").rotation_degrees.z = 90
		# Güverte korkulukları.
		box(model, Vector3(0.025, 0.025, 5.9), Vector3(side * 1.1, 1.36, -0.45), SILVER)
		for i in 15:
			box(model, Vector3(0.02, 0.26, 0.02), Vector3(side * 1.1, 1.24, -3.3 + i * 0.4), SILVER)
		box(model, Vector3(0.025, 0.025, 4.6), Vector3(side * 0.98, 2.28, -0.56), SILVER)
		# Turuncu filikalar ve mataforalar.
		for i in 3:
			var boat := sphere(model, 0.3, Vector3(side * 1.1, 2.18, -2.0 + i * 0.95), Color("#e8742c"), Vector3(0.55, 0.45, 1.25))
			finish(boat, "boya")
			box(model, Vector3(0.24, 0.04, 0.5), Vector3(side * 1.1, 2.33, -2.0 + i * 0.95), Color("#f3efe4"))
			box(model, Vector3(0.04, 0.42, 0.04), Vector3(side * 0.98, 2.3, -2.32 + i * 0.95), SILVER)
		# Su hattında kırmızı zehirli boya ve beyaz şerit, baş tarafta çapa.
		box(model, Vector3(0.04, 0.17, 5.3), Vector3(side * 1.17, 0.18, -0.55), RED)
		box(model, Vector3(0.04, 0.06, 5.3), Vector3(side * 1.18, 0.37, -0.55), IVORY)
		finish(box(model, Vector3(0.05, 0.24, 0.16), Vector3(side * 0.95, 0.95, 2.95), RUBBER), "metal")
	# Çift baca, radar direği, pruva vinci.
	for side in [-1.0, 1.0]:
		var funnel := finish(cylinder(model, 0.22, 0.82, Vector3(side * 0.42, 3.15, -1.25), RED), "boya")
		funnel.rotation_degrees.x = -12
		cylinder(model, 0.225, 0.12, Vector3(side * 0.42, 3.5, -1.33), RUBBER).rotation_degrees.x = -12
	finish(cylinder(model, 0.045, 1.1, Vector3(0, 3.55, 0.6), SILVER), "metal")
	box(model, Vector3(0.9, 0.06, 0.1), Vector3(0, 3.9, 0.6), IVORY)
	finish(box(model, Vector3(0.6, 0.05, 0.12), Vector3(0, 3.75, 0.62), RUBBER), "metal")
	finish(sphere(model, 0.06, Vector3(0, 4.12, 0.6), Color("#fff6c8")), "isik")
	finish(box(model, Vector3(0.5, 0.12, 0.26), Vector3(0, 1.2, 2.8), SILVER), "metal")
	finish(cylinder(model, 0.09, 0.3, Vector3(0, 1.32, 3.25), BRASS), "metal")
	# Kıçta bayrak direği ve kırmızı bayrak.
	finish(cylinder(model, 0.02, 0.6, Vector3(0, 1.44, -3.9), SILVER), "metal")
	box(model, Vector3(0.02, 0.18, 0.28), Vector3(0, 1.62, -4.05), RED)


static func _plane(model: Node3D) -> void:
	# Dar gövdeli yolcu uçağı: yuvarlak burun, uzun silindir gövde, yukarı kalkık kuyruk konisi.
	var body: Array[Vector4] = [Vector4(-4.2, 0.04, 0.98, 0.04), Vector4(-3.85, 0.18, 0.92, 0.16),
		Vector4(-3.3, 0.33, 0.82, 0.32), Vector4(-2.6, 0.48, 0.74, 0.5), Vector4(-2.0, 0.54, 0.72, 0.55),
		Vector4(2.8, 0.54, 0.72, 0.55)]
	body.append_array(_taper(body[-1], 4.18, 0.03, 0.62, 0.03, 9))
	_shell(model, body, IVORY)
	for side in [-1.0, 1.0]:
		# Ok açılı kanat (uca doğru incelir), kanat ucu dikey kanatçığı ve flap şeridi.
		var wing := _panel(model, 3.45, 1.35, 0.42, 1.25, 0.16, SILVER)
		finish(wing, "metal")
		wing.position = Vector3(side * 0.45, 0.3, 0.75)
		wing.scale.x = side
		wing.rotation_degrees.z = side * 5.0
		var winglet := finish(_panel(model, 0.5, 0.42, 0.2, 0.25, 0.05, NAVY), "boya")
		winglet.position = Vector3(side * 3.83, 0.62, -0.5)
		winglet.rotation_degrees.z = 90 if side > 0 else 90
		winglet.scale.x = 1.0
		var tail := finish(_panel(model, 1.35, 0.85, 0.35, 0.6, 0.08, SILVER), "metal")
		tail.position = Vector3(side * 0.18, 0.78, -3.0)
		tail.scale.x = side
		# Turbofan motor: nasel, ön fan, arka egzoz konisi, kanat bağlantısı.
		var eng := Vector3(side * 1.45, 0.08, 0.75)
		finish(cylinder(model, 0.3, 1.3, eng, IVORY), "boya").rotation_degrees.x = 90
		finish(cylinder(model, 0.32, 0.18, eng + Vector3(0, 0, 0.62), SILVER), "metal").rotation_degrees.x = 90
		finish(cylinder(model, 0.25, 0.03, eng + Vector3(0, 0, 0.72), Color("#3a4248")), "metal").rotation_degrees.x = 90
		finish(sphere(model, 0.09, eng + Vector3(0, 0, 0.72), SILVER), "metal")
		var cone := CylinderMesh.new()
		cone.top_radius = 0.06
		cone.bottom_radius = 0.2
		cone.height = 0.35
		cone.radial_segments = 24
		finish(mesh_part(model, cone, eng + Vector3(0, 0, -0.8), Color("#6d7a80")), "metal").rotation_degrees.x = -90
		box(model, Vector3(0.08, 0.3, 0.9), eng + Vector3(0, 0.26, 0.05), SILVER)
		# Yolcu pencereleri, kapılar ve kokpit camları.
		for i in 22:
			finish(box(model, Vector3(0.03, 0.1, 0.1), Vector3(side * 0.7, 0.74, -2.3 + i * 0.22), GLASS), "cam")
		for z in [2.85, -2.45]:
			box(model, Vector3(0.025, 0.34, 0.2), Vector3(side * 0.715, 0.6, z), Color("#c9ced1"))
		var cock := finish(box(model, Vector3(0.22, 0.12, 0.3), Vector3(side * 0.22, 0.98, 3.42), GLASS), "cam")
		cock.rotation_degrees = Vector3(-18, side * 24, 0)
		# Ana iniş takımı.
		finish(cylinder(model, 0.04, 0.35, Vector3(side * 0.55, -0.1, 0.0), SILVER), "metal")
		wheel(model, 0.13, 0.12, Vector3(side * 0.55, -0.27, 0.0), side)
	finish(box(model, Vector3(0.3, 0.1, 0.24), Vector3(0, 1.02, 3.52), GLASS), "cam").rotation_degrees.x = -26
	finish(cylinder(model, 0.035, 0.3, Vector3(0, -0.05, 3.2), SILVER), "metal")
	wheel(model, 0.09, 0.1, Vector3(0, -0.18, 3.2), 1.0)
	# Dikey kuyruk (öne yatık), firma rengi ve kırmızı bant; gövde boyunca şerit.
	var fin := finish(_panel(model, 1.45, 1.35, 0.6, 1.0, 0.13, NAVY), "boya")
	fin.position = Vector3(0, 0.85, -2.95)
	fin.rotation_degrees.z = 90
	var band := _panel(model, 0.35, 0.72, 0.62, 0.25, 0.14, RED)
	band.position = Vector3(0, 1.85, -3.68)
	band.rotation_degrees.z = 90
	for side in [-1.0, 1.0]:
		box(model, Vector3(0.02, 0.07, 6.0), Vector3(side * 0.715, 0.47, -0.1), NAVY)
		box(model, Vector3(0.02, 0.035, 6.0), Vector3(side * 0.72, 0.4, -0.1), RED)
	finish(sphere(model, 0.05, Vector3(0, 1.0, -2.0), RED), "isik")


static func _rail(model: Node3D, express: bool) -> void:
	var accent := RED if express else Color("#437963")
	for i in 2:
		var car := Node3D.new()
		car.position.z = 2.02 - i * 4.04
		model.add_child(car)
		var front := i == 0
		var shell: Array[Vector4] = [Vector4(-2.02, 0.05, 0.94, 0.05), Vector4(-1.98, 0.66, 0.99, 0.62),
			Vector4(-1.9, 0.72, 0.99, 0.67)]
		if front:
			var mid := Vector4(0.9 if express else 1.6, 0.72, 0.99, 0.67)
			shell.append(mid)
			if express:
				# Shinkansen benzeri uzun, yassı "ördek gagası" burun.
				shell.append_array(_taper(mid, 2.02, 0.08, 0.62, 0.05, 10))
			else:
				shell.append_array(_taper(mid, 2.0, 0.55, 0.85, 0.35, 5))
		else:
			shell.append(Vector4(1.9, 0.72, 0.99, 0.67))
			shell.append(Vector4(1.98, 0.66, 0.99, 0.62))
			shell.append(Vector4(2.02, 0.05, 0.94, 0.05))
		_shell(car, shell, IVORY, 3.5)
		for side in [-1.0, 1.0]:
			box(car, Vector3(0.05, 0.12, 3.5 if front else 3.85), Vector3(side * 0.73, 0.86, -0.25 if front else 0.0), accent)
			box(car, Vector3(0.05, 0.035, 3.5 if front else 3.85), Vector3(side * 0.735, 0.97, -0.25 if front else 0.0), BRASS)
			var nwin := 5 if front else 8
			for j in nwin:
				finish(box(car, Vector3(0.03, 0.24, 0.34), Vector3(side * 0.72, 1.2, -1.6 + j * 0.42), GLASS), "cam")
			# Kapılar.
			for z in ([-1.85] if front else [-1.85, 1.85]):
				box(car, Vector3(0.028, 0.6, 0.26), Vector3(side * 0.725, 0.98, z), Color("#c9ced1"))
				finish(box(car, Vector3(0.03, 0.2, 0.14), Vector3(side * 0.73, 1.16, z), GLASS), "cam")
			# Boji: iki dingil, yan çerçeve, fren diski.
			for z in [-1.3, 1.3]:
				box(car, Vector3(0.08, 0.18, 0.95), Vector3(side * 0.62, 0.3, z), RUBBER)
				for dz in [-0.3, 0.3]:
					wheel(car, 0.17, 0.08, Vector3(side * 0.55, 0.22, z + dz), side)
		box(car, Vector3(1.3, 0.12, 3.9), Vector3(0, 0.12, 0.0), RUBBER)
		# Çatı: klima kutuları, çatı şeridi.
		box(car, Vector3(0.6, 0.04, 3.5), Vector3(0, 1.4, -0.1), SILVER)
		for z in [-1.0, 0.6]:
			finish(box(car, Vector3(0.55, 0.12, 0.6), Vector3(0, 1.45, z), SILVER), "metal")
		if front:
			# Ön cam, farlar ve elektrikli trende pantograf.
			if express:
				finish(box(car, Vector3(0.6, 0.18, 0.5), Vector3(0, 1.17, 1.25), GLASS), "cam").rotation_degrees.x = 22
				for side in [-1.0, 1.0]:
					finish(sphere(car, 0.06, Vector3(side * 0.32, 0.72, 1.86), Color("#fff6c8"), Vector3(1.4, 0.7, 1)), "isik")
				box(car, Vector3(0.12, 0.06, 1.7), Vector3(0, 0.58, 1.1), accent)
			else:
				finish(box(car, Vector3(0.9, 0.36, 0.05), Vector3(0, 1.22, 1.93), GLASS), "cam").rotation_degrees.x = -12
				box(car, Vector3(1.6, 0.14, 0.06), Vector3(0, 0.72, 2.0), accent)
				for side in [-1.0, 1.0]:
					finish(sphere(car, 0.07, Vector3(side * 0.5, 0.85, 1.99), Color("#fff6c8")), "isik")
			var base := box(car, Vector3(0.4, 0.06, 0.4), Vector3(0, 1.45, -0.4), RUBBER)
			base.name = "pantograf"
			var arm := finish(box(car, Vector3(0.04, 0.04, 0.75), Vector3(0, 1.66, -0.25), SILVER), "metal")
			arm.rotation_degrees.x = 32
			var arm2 := finish(box(car, Vector3(0.04, 0.04, 0.6), Vector3(0, 1.8, -0.05), SILVER), "metal")
			arm2.rotation_degrees.x = -40
			box(car, Vector3(0.9, 0.04, 0.08), Vector3(0, 1.92, 0.05), RUBBER)
	# Vagonlar arası körük.
	box(model, Vector3(1.4, 1.1, 0.12), Vector3(0, 0.9, 0.0), RUBBER)


static func _coach(model: Node3D) -> void:
	# Şehirler arası otobüs: köşeleri yuvarlatılmış gövde, büyük ön cam, iki dingil.
	_shell(model, [
		Vector4(-3.6, 0.05, 1.04, 0.05), Vector4(-3.56, 0.8, 1.12, 0.78), Vector4(-3.45, 0.92, 1.15, 0.88),
		Vector4(3.3, 0.92, 1.15, 0.88), Vector4(3.52, 0.88, 1.12, 0.84), Vector4(3.64, 0.78, 1.08, 0.74),
		Vector4(3.68, 0.05, 1.0, 0.05),
	], IVORY, 4.0)
	var stripe := Color("#b57641")
	for side in [-1.0, 1.0]:
		box(model, Vector3(0.05, 0.22, 6.6), Vector3(side * 0.93, 0.92, 0.0), stripe)
		box(model, Vector3(0.05, 0.05, 6.6), Vector3(side * 0.935, 1.06, 0.0), NAVY)
		# Kesintisiz yan cam bandı ve pencere dikmeleri.
		finish(box(model, Vector3(0.03, 0.46, 6.0), Vector3(side * 0.9, 1.5, -0.2), GLASS), "cam")
		for i in 9:
			box(model, Vector3(0.035, 0.46, 0.05), Vector3(side * 0.905, 1.5, -3.1 + i * 0.72), Color("#1d2b33"))
		# Bagaj kapakları, ön kapı (sağda), aynalar.
		for i in 3:
			box(model, Vector3(0.03, 0.34, 1.1), Vector3(side * 0.93, 0.5, -1.6 + i * 1.2), Color("#dde2dd"))
		wheel(model, 0.43, 0.3, Vector3(side * 0.82, 0.43, 2.3), side)
		wheel(model, 0.43, 0.3, Vector3(side * 0.82, 0.43, -2.0), side)
		wheel(model, 0.43, 0.3, Vector3(side * 0.82, 0.43, -2.95), side)
		box(model, Vector3(0.04, 0.5, 0.95), Vector3(side * 0.95, 0.42, 2.3), RUBBER)
		finish(box(model, Vector3(0.05, 0.36, 0.12), Vector3(side * 1.26, 1.5, 3.45), RUBBER), "metal")
		finish(box(model, Vector3(0.26, 0.03, 0.03), Vector3(side * 1.13, 1.72, 3.45), RUBBER), "metal")
		finish(box(model, Vector3(0.24, 0.1, 0.04), Vector3(side * 0.7, 0.58, 3.67), Color("#fff6c8")), "isik")
		finish(box(model, Vector3(0.2, 0.12, 0.04), Vector3(side * 0.75, 0.6, -3.6), RED), "isik")
	box(model, Vector3(0.03, 1.1, 0.7), Vector3(0.93, 1.05, 2.85), Color("#dde2dd"))
	finish(box(model, Vector3(0.035, 0.5, 0.5), Vector3(0.935, 1.3, 2.85), GLASS), "cam")
	# Büyük ön cam ve silecekler, ızgara, plaka, yön tabelası.
	finish(box(model, Vector3(1.95, 0.85, 0.05), Vector3(0, 1.38, 3.62), GLASS), "cam").rotation_degrees.x = -8
	for x in [-0.4, 0.4]:
		box(model, Vector3(0.02, 0.4, 0.02), Vector3(x, 1.08, 3.69), RUBBER).rotation_degrees.z = 30
	finish(box(model, Vector3(1.2, 0.18, 0.04), Vector3(0, 0.72, 3.68), SILVER), "metal")
	box(model, Vector3(0.5, 0.12, 0.03), Vector3(0, 0.4, 3.69), Color.WHITE)
	finish(box(model, Vector3(1.3, 0.14, 0.04), Vector3(0, 1.9, 3.55), Color("#f2b33d")), "isik")
	finish(box(model, Vector3(1.85, 0.5, 0.05), Vector3(0, 1.3, -3.62), GLASS), "cam")
	# Çatıda klima.
	finish(box(model, Vector3(1.2, 0.18, 1.6), Vector3(0, 1.88, -1.6), SILVER), "metal")
	finish(box(model, Vector3(0.9, 0.08, 1.2), Vector3(0, 1.84, 1.0), SILVER), "metal")
