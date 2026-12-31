extends Node3D
## يبني مدينة مصرية بأسلوب Need for Speed: شوارع أسفلت داكنة لامعة + عمارات منورة + أعمدة إنارة + محطات عالم 90

func _ready() -> void:
	_build_ground()
	_build_roads()
	_build_buildings()
	_build_stations()

func _build_ground() -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1200, 1.0, 1200)
	col.shape = box
	col.position = Vector3(0, -0.5, 0)
	body.add_child(col)

	var mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	mesh.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#1b212a")
	mat.roughness = 0.85
	mesh.material_override = mat
	body.add_child(mesh)
	add_child(body)

func _build_roads() -> void:
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color("#12151b")
	road_mat.roughness = 0.36
	road_mat.metallic = 0.18

	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color("#f5c211")
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(-3, 4):
		var z := i * 110.0
		var r := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1000, 0.06, 16)
		r.mesh = bm
		r.position = Vector3(0, 0.03, z)
		r.material_override = road_mat
		add_child(r)

		var l := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(1000, 0.08, 0.35)
		l.mesh = lm
		l.position = Vector3(0, 0.04, z)
		l.material_override = line_mat
		add_child(l)

		var r2 := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(16, 0.06, 1000)
		r2.mesh = bm2
		r2.position = Vector3(z, 0.03, 0)
		r2.material_override = road_mat
		add_child(r2)

func _build_buildings() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for gx in range(-3, 3):
		for gz in range(-3, 3):
			var cx := gx * 110.0 + 55.0
			var cz := gz * 110.0 + 55.0
			var h := rng.randf_range(16.0, 58.0)
			var w := rng.randf_range(26.0, 44.0)
			var d := rng.randf_range(26.0, 44.0)

			var b := StaticBody3D.new()
			b.position = Vector3(cx, h / 2.0, cz)
			var col := CollisionShape3D.new()
			var cs := BoxShape3D.new()
			cs.size = Vector3(w, h, d)
			col.shape = cs
			b.add_child(col)

			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w, h, d)
			mi.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color.from_hsv(rng.randf_range(0.06, 0.12), 0.18, rng.randf_range(0.35, 0.65))
			mat.roughness = 0.72
			mi.material_override = mat
			b.add_child(mi)
			add_child(b)

func _build_stations() -> void:
	var stations := [
		["⛽ بنزين", Vector3(22, 0, -35), Color("#f59e0b")],
		["⚡ شحن كهرباء", Vector3(-24, 0, -35), Color("#06b6d4")],
		["🔧 إصلاح", Vector3(22, 0, -85), Color("#ef4444")],
		["🎨 تعديل", Vector3(-24, 0, -85), Color("#a855f7")],
		["🏦 بنك", Vector3(72, 0, -35), Color("#10b981")],
		["🏢 شركات", Vector3(-72, 0, -35), Color("#3b82f6")],
		["🚗 معرض", Vector3(0, 0, -135), Color("#f43f5e")],
	]
	for st in stations:
		var grp := Node3D.new()
		grp.position = st[1]

		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 5.0
		tm.outer_radius = 5.8
		ring.mesh = tm
		ring.position.y = 0.1
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = st[2]
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rmat
		grp.add_child(ring)

		var lbl := Label3D.new()
		lbl.text = st[0]
		lbl.font_size = 56
		lbl.position.y = 8.0
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = st[2]
		grp.add_child(lbl)
		add_child(grp)
