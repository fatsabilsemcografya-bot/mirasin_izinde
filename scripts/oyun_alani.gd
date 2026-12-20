# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# Keşif sahnesinde miras alanları arasındaki çocuk oyunu alanları: kum zemin, alçak çit, tabela,
# oyun türüne göre bir dekor (tebeşir seksek kareleri, hedef, ip, uçurtma direği, mangala tahtası) ve oynayan çocuklar.
class_name OyunAlani
extends RefCounted


static func build(game: Dictionary, front: Vector3) -> Node3D:
	var root := Node3D.new()
	root.rotation.y = atan2(front.x, front.z)
	var kind := str(game.get("tur", "isabet"))
	# Zemin: sıkıştırılmış toprak / kum
	var ground := CylinderMesh.new()
	ground.top_radius = 7.0
	ground.bottom_radius = 7.2
	ground.height = 0.12
	ground.radial_segments = 40
	_part(root, ground, Vector3(0, 0.06, 0), Color("#d8c08e"), "floor")
	# Alçak çit
	for k in 18:
		var a := TAU * k / 18.0
		if absf(wrapf(a, -PI, PI)) < 0.45:
			continue   # giriş açıklığı (ön taraf)
		var post := BoxMesh.new()
		post.size = Vector3(0.18, 0.9, 0.18)
		_part(root, post, Vector3(sin(a) * 7.4, 0.45, cos(a) * 7.4), Color("#8a5a2b"))
		var rail := BoxMesh.new()
		rail.size = Vector3(0.08, 0.1, 2.6)
		var r := _part(root, rail, Vector3(sin(a + PI / 18.0) * 7.35, 0.7, cos(a + PI / 18.0) * 7.35), Color("#a4733e"))
		r.rotation.y = a + PI / 18.0 + PI / 2.0
	# Tabela (girişin yanında)
	var pole := BoxMesh.new()
	pole.size = Vector3(0.16, 2.6, 0.16)
	_part(root, pole, Vector3(-2.6, 1.3, 7.45), Color("#6b4423"))
	var plank := BoxMesh.new()
	plank.size = Vector3(3.2, 1.0, 0.12)
	var board := _part(root, plank, Vector3(-2.6, 2.5, 7.62), Color("#f1e0b8"))
	board.material_override = Landmarks.mat(Color("#f1e0b8"), 0.9, true)
	var label := Label3D.new()
	label.text = "Çocuk oyunu\n%s" % str(game.get("ad", ""))
	label.font = JournalTheme.font("Bold")
	label.font_size = 64
	label.pixel_size = 0.0055
	label.modulate = Color("#30271d")
	label.outline_size = 0
	label.width = 560
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector3(-2.6, 2.5, 7.7)
	root.add_child(label)
	match kind:
		"seksek":
			_hopscotch(root)
		"isabet":
			_target(root, game)
		"ritim":
			_rope(root)
		"ucurtma":
			_kite(root)
		"mangala":
			_board(root)
	return root


static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, hint := "plain") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Landmarks.mat(color, 0.9, false, hint)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _chalk(parent: Node3D, center: Vector3, size: Vector2) -> void:
	for e in [[Vector3(0, 0, -size.y / 2), Vector3(size.x, 0.02, 0.1)], [Vector3(0, 0, size.y / 2), Vector3(size.x, 0.02, 0.1)],
			[Vector3(-size.x / 2, 0, 0), Vector3(0.1, 0.02, size.y)], [Vector3(size.x / 2, 0, 0), Vector3(0.1, 0.02, size.y)]]:
		var m := BoxMesh.new()
		m.size = e[1]
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = Landmarks.mat(Color(0.97, 0.97, 0.95), 0.9, true)
		mi.position = center + e[0]
		parent.add_child(mi)


static func _hopscotch(root: Node3D) -> void:
	var s := 1.1
	var cells := [[0, 0], [0, 1], [0, 2], [-0.5, 3], [0.5, 3], [0, 4], [-0.5, 5], [0.5, 5]]
	for i in cells.size():
		var c := Vector3(cells[i][0] * s, 0.13, 3.6 - cells[i][1] * s)
		_chalk(root, c, Vector2(s, s))
		var n := Label3D.new()
		n.text = str(i + 1)
		n.font_size = 96
		n.pixel_size = 0.006
		n.modulate = Color(0.97, 0.97, 0.95)
		n.outline_size = 0
		n.rotation_degrees.x = -90
		n.position = c + Vector3(0, 0.01, 0)
		root.add_child(n)
	var stone := SphereMesh.new()
	stone.radius = 0.16
	stone.height = 0.2
	_part(root, stone, Vector3(0.1, 0.2, 3.6 - 2 * s), Color("#6f6a66"))


static func _target(root: Node3D, game: Dictionary) -> void:
	for k in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.5 + k * 0.6
		ring.outer_radius = 0.62 + k * 0.6
		_part(root, ring, Vector3(0, 0.14, -2.5), Color("#b8432f") if k % 2 == 0 else Color("#f6f0e0"))
	var colors := [Color("#3b6d8f"), Color("#c0523e"), Color("#d8b13a"), Color("#3c7a55")]
	for k in 4:
		var ball := SphereMesh.new()
		ball.radius = 0.22
		ball.height = 0.44
		_part(root, ball, Vector3(-1.2 + k * 0.8, 0.34, 2.4 + (k % 2) * 0.5), colors[k])
	var id := str(game.get("id", ""))
	if id.contains("alakdolak") or id.contains("gillidanda") or id.contains("gena"):
		var stick := BoxMesh.new()
		stick.size = Vector3(0.1, 0.1, 1.6)
		var mi := _part(root, stick, Vector3(1.6, 0.2, 1.6), Color("#8a5a2b"))
		mi.rotation.y = 0.6


static func _rope(root: Node3D) -> void:
	for x in [-3.2, 3.2]:
		var post := CylinderMesh.new()
		post.top_radius = 0.12
		post.bottom_radius = 0.12
		post.height = 1.2
		_part(root, post, Vector3(x, 0.6, 0), Color("#8a5a2b"))
	for i in 24:
		var t := float(i) / 23.0
		var seg := SphereMesh.new()
		seg.radius = 0.06
		seg.height = 0.12
		var x := lerpf(-3.2, 3.2, t)
		_part(root, seg, Vector3(x, 1.15 + sin(PI * t) * 1.6, 0), Color("#d8642c"))


static func _kite(root: Node3D) -> void:
	var pole := CylinderMesh.new()
	pole.top_radius = 0.06
	pole.bottom_radius = 0.08
	pole.height = 5.0
	_part(root, pole, Vector3(2.5, 2.5, -2.0), Color("#8a5a2b"))
	var kite := Node3D.new()
	kite.position = Vector3(2.5, 6.4, -2.0)
	kite.rotation_degrees = Vector3(0, 0, 45)
	root.add_child(kite)
	var colors := [Color("#c0392b"), Color("#f1c40f"), Color("#2e86c1"), Color("#27ae60")]
	for k in 4:
		var q := BoxMesh.new()
		q.size = Vector3(0.7, 0.7, 0.04)
		var mi := _part(kite, q, Vector3((k % 2 - 0.5) * 0.7, (int(k / 2) - 0.5) * 0.7, 0), colors[k])
		mi.material_override = Landmarks.mat(colors[k], 0.9, true)
	for k in 6:
		var bow := SphereMesh.new()
		bow.radius = 0.1
		bow.height = 0.2
		_part(root, bow, Vector3(2.5 + k * 0.18, 5.7 - k * 0.35, -2.0), colors[k % 4])


static func _board(root: Node3D) -> void:
	var table := BoxMesh.new()
	table.size = Vector3(3.0, 0.7, 1.4)
	_part(root, table, Vector3(0, 0.35, -1.0), Color("#7a4f2a"))
	var board := BoxMesh.new()
	board.size = Vector3(2.7, 0.14, 1.1)
	_part(root, board, Vector3(0, 0.77, -1.0), Color("#a56d38"))
	for row in 2:
		for i in 6:
			var pit := CylinderMesh.new()
			pit.top_radius = 0.15
			pit.bottom_radius = 0.12
			pit.height = 0.03
			_part(root, pit, Vector3(-0.95 + i * 0.38, 0.85, -1.22 + row * 0.44), Color("#4a2d14"))
	for x in [-1.2, 1.2]:
		var store := BoxMesh.new()
		store.size = Vector3(0.22, 0.03, 0.8)
		_part(root, store, Vector3(x, 0.85, -1.0), Color("#4a2d14"))
	for side in [-1.0, 1.0]:
		var stool := CylinderMesh.new()
		stool.top_radius = 0.35
		stool.bottom_radius = 0.35
		stool.height = 0.45
		_part(root, stool, Vector3(0, 0.22, -1.0 + side * 1.4), Color("#8a5a2b"))
