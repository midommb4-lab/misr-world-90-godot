extends Node3D
## مدينة مصرية واقعية: أسفلت بخامة وحواف + مباني بنوافذ + أعمدة إنارة + محطات بنصوص عربي واضحة

var _arabic_font: Font

func _ready() -> void:
	if ResourceLoader.exists("res://assets/fonts/arabic.ttf"):
		_arabic_font = load("res://assets/fonts/arabic.ttf")
	_build_ground()
	_build_roads()
	_build_buildings()
	_build_streetlamps()
	_build_stations()

func _make_asphalt_texture() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in range(128):
		for x in range(128):
			var n: float = rng.randf_range(-0.025, 0.025)
			var c := Color(0.11 + n, 0.12 + n, 0.15 + n)
			if x < 4 or x > 123:
				c = Color(0.88, 0.90, 0.92) # خط حافة أبيض
			elif x >= 61 and x <= 66 and (y % 64) < 34:
				c = Color(0.96, 0.78, 0.12) # خط وسط أصفر متقطع
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _make_facade_texture() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	img.fill(Color(0.68, 0.62, 0.54))
	for row in range(4):
		for col in range(4):
			var wx := col * 32 + 6
			var wy := row * 32 + 6
			for py in range(18):
				for px in range(20):
					var lit := ((row * 7 + col * 13) % 5 == 0)
					var wcol := Color(0.96, 0.84, 0.52) if lit else Color(0.14, 0.22, 0.34)
					if py < 6:
						wcol = wcol.lightened(0.12)
					img.set_pixel(wx + px, wy + py, wcol)
	return ImageTexture.create_from_image(img)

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
	mat.albedo_color = Color("#2e3239")
	mat.roughness = 0.92
	mesh.material_override = mat
	body.add_child(mesh)
	add_child(body)

func _build_roads() -> void:
	var tex := _make_asphalt_texture()
	var road_mat_z := StandardMaterial3D.new()
	road_mat_z.albedo_texture = tex
	road_mat_z.roughness = 0.65
	road_mat_z.uv1_scale = Vector3(1, 52, 1)

	var road_mat_x := StandardMaterial3D.new()
	road_mat_x.albedo_texture = tex
	road_mat_x.roughness = 0.65
	road_mat_x.uv1_scale = Vector3(52, 1, 1)

	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_color = Color("#6b7280")
	curb_mat.roughness = 0.9

	for i in range(-3, 4):
		var pos := i * 110.0
		# شارع طولي (باتجاه -Z/+Z)
		var rz := MeshInstance3D.new()
		var pmz := PlaneMesh.new()
		pmz.size = Vector2(16, 1000)
		rz.mesh = pmz
		rz.position = Vector3(pos, 0.04, 0)
		rz.material_override = road_mat_z
		add_child(rz)

		# شارع عرضي (باتجاه -X/+X)
		var rx := MeshInstance3D.new()
		var pmx := PlaneMesh.new()
		pmx.size = Vector2(1000, 16)
		rx.mesh = pmx
		rx.position = Vector3(0, 0.05, pos)
		rx.material_override = road_mat_x
		add_child(rx)

		# أرصفة جانبية على الشارع الرئيسي
		if i == 0:
			for sx in [-9.2, 9.2]:
				var cb := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(2.4, 0.22, 1000)
				cb.mesh = bm
				cb.position = Vector3(sx, 0.11, 0)
				cb.material_override = curb_mat
				add_child(cb)

func _build_buildings() -> void:
	var ftex := _make_facade_texture()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for gx in range(-3, 3):
		for gz in range(-3, 3):
			var cx := gx * 110.0 + 55.0
			var cz := gz * 110.0 + 55.0
			var h := rng.randf_range(18.0, 56.0)
			var w := rng.randf_range(28.0, 46.0)
			var d := rng.randf_range(28.0, 46.0)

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
			mat.albedo_texture = ftex
			mat.albedo_color = Color.from_hsv(rng.randf_range(0.06, 0.12), 0.14, rng.randf_range(0.65, 0.92))
			mat.uv1_scale = Vector3(max(1.0, w / 14.0), max(1.0, h / 14.0), 1.0)
			mat.roughness = 0.78
			mi.material_override = mat
			b.add_child(mi)
			add_child(b)

func _build_streetlamps() -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#374151")
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color("#ffe599")
	bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for z in range(-320, 321, 32):
		for sx in [-9.6, 9.6]:
			var pole := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.1
			pm.bottom_radius = 0.14
			pm.height = 7.5
			pole.mesh = pm
			pole.position = Vector3(sx, 3.75, float(z))
			pole.material_override = pole_mat
			add_child(pole)

			var bulb := MeshInstance3D.new()
			var bm := SphereMesh.new()
			bm.radius = 0.34
			bm.height = 0.68
			bulb.mesh = bm
			bulb.position = Vector3(sx * 0.88, 7.45, float(z))
			bulb.material_override = bulb_mat
			add_child(bulb)

func _build_stations() -> void:
	var stations: Array = [
		["محطة بنزين", Vector3(22, 0, -35), Color("#f59e0b")],
		["شحن كهرباء", Vector3(-24, 0, -35), Color("#06b6d4")],
		["ورشة إصلاح", Vector3(22, 0, -85), Color("#ef4444")],
		["مركز تعديل", Vector3(-24, 0, -85), Color("#a855f7")],
		["البنك", Vector3(72, 0, -35), Color("#10b981")],
		["الشركات", Vector3(-72, 0, -35), Color("#3b82f6")],
		["معرض العربيات", Vector3(0, 0, -135), Color("#f43f5e")],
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
		lbl.text = str(st[0])
		if _arabic_font:
			lbl.font = _arabic_font
		lbl.font_size = 56
		lbl.position.y = 8.0
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = st[2]
		lbl.outline_size = 10
		lbl.outline_modulate = Color(0, 0, 0, 0.9)
		grp.add_child(lbl)
		add_child(grp)
