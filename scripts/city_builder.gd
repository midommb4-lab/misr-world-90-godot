extends Node3D
## مدينة مصرية بأسلوب Need for Speed: أسفلت بخامة وحواف + عبور مشاة + نخل مصري + أعمدة إنارة + عمارات بنوافذ + محطات 3D كاملة

var _arabic_font: Font

func _ready() -> void:
	if ResourceLoader.exists("res://assets/fonts/arabic.ttf"):
		_arabic_font = load("res://assets/fonts/arabic.ttf")
	_build_ground()
	_build_roads()
	_build_buildings()
	_build_streetlamps_and_palms()
	_build_stations()

func _make_asphalt_texture() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in range(128):
		for x in range(128):
			var n: float = rng.randf_range(-0.025, 0.025)
			var c := Color(0.11 + n, 0.12 + n, 0.15 + n)
			# آثار كاوتش خفيفة
			if (x >= 26 and x <= 44) or (x >= 84 and x <= 102):
				c = c.darkened(0.12)
			if x < 4 or x > 123:
				c = Color(0.90, 0.92, 0.94)
			elif x >= 61 and x <= 66 and (y % 64) < 34:
				c = Color(0.98, 0.80, 0.12)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _make_facade_texture() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	img.fill(Color(0.58, 0.54, 0.48))
	for row in range(4):
		for col in range(4):
			var wx := col * 32 + 6
			var wy := row * 32 + 6
			var lit := ((row * 7 + col * 13) % 4 == 0)
			var base_w := Color(0.96, 0.84, 0.52) if lit else Color(0.12, 0.20, 0.32)
			for py in range(18):
				for px in range(20):
					var wcol := base_w.lightened(0.14) if py < 6 else base_w
					img.set_pixel(wx + px, wy + py, wcol)
			# خط فاصل بين الأدوار
			for px in range(32):
				img.set_pixel(col * 32 + px, row * 32 + 30, Color(0.32, 0.30, 0.28))
	return ImageTexture.create_from_image(img)

func _build_ground() -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1400, 1.0, 1400)
	col.shape = box
	col.position = Vector3(0, -0.5, 0)
	body.add_child(col)

	var mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	mesh.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#2b2f36")
	mat.roughness = 0.92
	mesh.material_override = mat
	body.add_child(mesh)
	add_child(body)

func _build_roads() -> void:
	var tex := _make_asphalt_texture()
	var road_mat_z := StandardMaterial3D.new()
	road_mat_z.albedo_texture = tex
	road_mat_z.roughness = 0.52
	road_mat_z.metallic = 0.14
	road_mat_z.uv1_scale = Vector3(1, 56, 1)

	var road_mat_x := StandardMaterial3D.new()
	road_mat_x.albedo_texture = tex
	road_mat_x.roughness = 0.52
	road_mat_x.metallic = 0.14
	road_mat_x.uv1_scale = Vector3(56, 1, 1)

	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_color = Color("#6b7280")
	curb_mat.roughness = 0.88

	var zebra_mat := StandardMaterial3D.new()
	zebra_mat.albedo_color = Color("#f1f5f9")
	zebra_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(-3, 4):
		var pos := i * 110.0
		var rz := MeshInstance3D.new()
		var pmz := PlaneMesh.new()
		pmz.size = Vector2(16, 1040)
		rz.mesh = pmz
		rz.position = Vector3(pos, 0.04, 0)
		rz.material_override = road_mat_z
		add_child(rz)

		var rx := MeshInstance3D.new()
		var pmx := PlaneMesh.new()
		pmx.size = Vector2(1040, 16)
		rx.mesh = pmx
		rx.position = Vector3(0, 0.05, pos)
		rx.material_override = road_mat_x
		add_child(rx)

		# خطوط عبور مشاة عند التقاطعات الرئيسية
		if i != 0:
			for k in range(-3, 4):
				var zb := MeshInstance3D.new()
				var zm := PlaneMesh.new()
				zm.size = Vector2(1.1, 4.2)
				zb.mesh = zm
				zb.position = Vector3(float(k) * 2.1, 0.06, pos - 9.8)
				zb.material_override = zebra_mat
				add_child(zb)

	# أرصفة على الشارع الرئيسي
	for sx in [-9.2, 9.2]:
		var cb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.4, 0.24, 1040)
		cb.mesh = bm
		cb.position = Vector3(sx, 0.12, 0)
		cb.material_override = curb_mat
		add_child(cb)

func _build_buildings() -> void:
	var ftex := _make_facade_texture()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var neon_cols := [Color("#00d9ff"), Color("#f59e0b"), Color("#ec4899"), Color("#10b981")]

	for gx in range(-3, 3):
		for gz in range(-3, 3):
			var cx := gx * 110.0 + 55.0
			var cz := gz * 110.0 + 55.0
			var h := rng.randf_range(20.0, 62.0)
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
			mat.albedo_color = Color.from_hsv(rng.randf_range(0.05, 0.12), 0.12, rng.randf_range(0.62, 0.90))
			mat.uv1_scale = Vector3(max(1.0, w / 14.0), max(1.0, h / 14.0), 1.0)
			mat.roughness = 0.78
			mi.material_override = mat
			b.add_child(mi)

			# تاج / شريط نيون خفيف أعلى الأبراج العالية
			if h > 36.0:
				var crown := MeshInstance3D.new()
				var cbm := BoxMesh.new()
				cbm.size = Vector3(w + 0.5, 0.9, d + 0.5)
				crown.mesh = cbm
				crown.position.y = h / 2.0 - 0.8
				var cmat := StandardMaterial3D.new()
				cmat.albedo_color = neon_cols[abs(gx + gz) % neon_cols.size()]
				cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				crown.material_override = cmat
				b.add_child(crown)

			add_child(b)

func _build_streetlamps_and_palms() -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#374151")
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color("#ffe599")
	bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color("#6b4f35")
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color("#2e6f3e")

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

			var arm := MeshInstance3D.new()
			var am := BoxMesh.new()
			am.size = Vector3(1.8, 0.12, 0.12)
			arm.mesh = am
			arm.position = Vector3(sx * 0.91, 7.45, float(z))
			arm.material_override = pole_mat
			add_child(arm)

			var bulb := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.7, 0.16, 0.34)
			bulb.mesh = bm
			bulb.position = Vector3(sx * 0.84, 7.36, float(z))
			bulb.material_override = bulb_mat
			add_child(bulb)

		# نخل مصري على الجانبين
		if z % 64 == 0:
			for px in [-13.5, 13.5]:
				var tr := MeshInstance3D.new()
				var trm := CylinderMesh.new()
				trm.top_radius = 0.18
				trm.bottom_radius = 0.28
				trm.height = 8.5
				tr.mesh = trm
				tr.position = Vector3(px, 4.25, float(z + 16))
				tr.material_override = trunk_mat
				add_child(tr)

				for a in range(5):
					var leaf := MeshInstance3D.new()
					var lm := BoxMesh.new()
					lm.size = Vector3(0.9, 0.16, 3.4)
					leaf.mesh = lm
					leaf.position = Vector3(px, 8.6, float(z + 16))
					leaf.rotation_degrees = Vector3(-18, a * 72.0, 0)
					leaf.material_override = leaf_mat
					add_child(leaf)

func _build_stations() -> void:
	var stations: Array = [
		["محطة بنزين", Vector3(22, 0, -35), Color("#f59e0b"), true],
		["شحن كهرباء", Vector3(-24, 0, -35), Color("#06b6d4"), true],
		["ورشة إصلاح", Vector3(22, 0, -85), Color("#ef4444"), true],
		["مركز تعديل", Vector3(-24, 0, -85), Color("#a855f7"), true],
		["البنك", Vector3(72, 0, -35), Color("#10b981"), false],
		["الشركات", Vector3(-72, 0, -35), Color("#3b82f6"), false],
		["معرض العربيات", Vector3(0, 0, -135), Color("#f43f5e"), false],
	]
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("#1e293b")
	dark_mat.roughness = 0.6

	for st in stations:
		var grp := Node3D.new()
		grp.position = st[1]
		var col: Color = st[2]
		var is_canopy: bool = st[3]

		var accent_mat := StandardMaterial3D.new()
		accent_mat.albedo_color = col
		accent_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 5.0
		tm.outer_radius = 5.6
		ring.mesh = tm
		ring.position.y = 0.1
		ring.material_override = accent_mat
		grp.add_child(ring)

		if is_canopy:
			var roof := MeshInstance3D.new()
			var rbm := BoxMesh.new()
			rbm.size = Vector3(11, 0.6, 8)
			roof.mesh = rbm
			roof.position.y = 5.0
			roof.material_override = dark_mat
			grp.add_child(roof)

			var band := MeshInstance3D.new()
			var bbm := BoxMesh.new()
			bbm.size = Vector3(11.3, 0.45, 8.3)
			band.mesh = bbm
			band.position.y = 5.35
			band.material_override = accent_mat
			grp.add_child(band)

			for sx in [-4.5, 4.5]:
				var pil := MeshInstance3D.new()
				var pbm := BoxMesh.new()
				pbm.size = Vector3(0.5, 5.0, 0.5)
				pil.mesh = pbm
				pil.position = Vector3(sx, 2.5, -2.5)
				pil.material_override = dark_mat
				grp.add_child(pil)
		else:
			var bldg := MeshInstance3D.new()
			var bld := BoxMesh.new()
			bld.size = Vector3(12, 12, 9)
			bldg.mesh = bld
			bldg.position = Vector3(0, 6, -6)
			bldg.material_override = dark_mat
			grp.add_child(bldg)

			var trim := MeshInstance3D.new()
			var trm := BoxMesh.new()
			trm.size = Vector3(12.3, 0.7, 9.3)
			trim.mesh = trm
			trim.position = Vector3(0, 11.6, -6)
			trim.material_override = accent_mat
			grp.add_child(trim)

		var lbl := Label3D.new()
		lbl.text = str(st[0])
		if _arabic_font:
			lbl.font = _arabic_font
		lbl.font_size = 56
		lbl.position.y = 8.4 if is_canopy else 14.5
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = col
		lbl.outline_size = 10
		lbl.outline_modulate = Color(0, 0, 0, 0.9)
		grp.add_child(lbl)
		add_child(grp)
