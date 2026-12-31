extends VehicleBody3D
## تحكم واقعي في العربية/الموتسيكل بفيزياء Godot 4 (VehicleBody3D)
## + مجسمات 3D مفصلة لكل فئة (سبورت، سيدان/تاكسي، جيب، ميكروباص، توك توك، موتسيكل)
## + دعم تلقائي لأي ملف .glb في assets/models/<id>.glb
## + كاميرا خارجية/داخلية (C) + نور تلقائي بالليل وفلاشر عالي (L) + نيترو (Shift)

@export var max_steer: float = 0.48
@export var max_rpm: float = 7200.0

var cam_mode: int = 0 # 0: خارجي قريب, 1: خارجي بعيد, 2: من جوّه العربية (Cockpit)
var is_flashing: bool = false # فلاشر عالي مع الضغط على L (والنور تلقائي بالليل)
var current_speed_kmh: float = 0.0
var gear: int = 1
var rpm: float = 850.0
var is_night: bool = false

# تحكم باللمس للموبايل (iPhone / Android)
var touch_thr: float = 0.0
var touch_steer: float = 0.0
var touch_brake: bool = false
var touch_nitro: bool = false

var _model_root: Node3D
var _custom_model: Node3D
var _head_l: SpotLight3D
var _head_r: SpotLight3D
var _tail_mat: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _cam_chase: Camera3D
var _cam_cockpit: Camera3D
var _cockpit_root: Node3D
var _cockpit_wheel: Node3D
var _neon_mesh: MeshInstance3D
var _nos_flame_l: MeshInstance3D
var _nos_flame_r: MeshInstance3D
var _sun: DirectionalLight3D
var _wheels: Array[VehicleWheel3D] = []

func _ready() -> void:
	mass = 1250.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.28, 0)

	_model_root = Node3D.new()
	_model_root.name = "VehicleVisuals"
	add_child(_model_root)

	_build_collision()
	_build_lights()
	_build_neon_and_nos()
	_build_wheels()
	_build_cameras()
	GameState.state_changed.connect(_apply_vehicle_spec)
	_apply_vehicle_spec()
	_sun = get_tree().root.find_child("SunLight", true, false)

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.1, 4.35)
	col.shape = box
	col.position = Vector3(0, 0.72, 0)
	add_child(col)

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, left_to_right: float = 0.5, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	pm.left_to_right = left_to_right
	mi.mesh = pm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 16
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _make_mat(col: Color, metal: float = 0.25, rough: float = 0.35, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _build_lights() -> void:
	_tail_mat = _make_mat(Color("#aa1111"), 0.0, 0.2, true)
	_head_mat = _make_mat(Color("#fff4cc"), 0.0, 0.2, true)

	_head_l = SpotLight3D.new()
	_head_l.position = Vector3(-0.62, 0.68, -2.25)
	_head_l.spot_range = 80.0
	_head_l.spot_angle = 38.0
	_head_l.light_energy = 0.0
	add_child(_head_l)

	_head_r = _head_l.duplicate()
	_head_r.position.x = 0.62
	add_child(_head_r)

func _build_neon_and_nos() -> void:
	_neon_mesh = MeshInstance3D.new()
	var nm := PlaneMesh.new()
	nm.size = Vector2(2.1, 4.1)
	_neon_mesh.mesh = nm
	_neon_mesh.position = Vector3(0, 0.06, 0)
	var nmat := StandardMaterial3D.new()
	nmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nmat.albedo_color = Color(0, 0.85, 1.0, 0.0)
	_neon_mesh.material_override = nmat
	add_child(_neon_mesh)

	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mat.albedo_color = Color(0.22, 0.78, 1.0, 0.0)

	_nos_flame_l = _cyl(self, 0.0, 0.13, 0.85, Vector3(-0.46, 0.36, 2.58), flame_mat, Vector3(90, 0, 0))
	_nos_flame_r = _cyl(self, 0.0, 0.13, 0.85, Vector3(0.46, 0.36, 2.58), flame_mat, Vector3(90, 0, 0))

func _build_wheels() -> void:
	var positions := [
		["FL", Vector3(-0.96, 0.38, -1.38), true],
		["FR", Vector3(0.96, 0.38, -1.38), true],
		["RL", Vector3(-0.96, 0.38, 1.38), false],
		["RR", Vector3(0.96, 0.38, 1.38), false],
	]
	var tire_mat := _make_mat(Color("#121417"), 0.05, 0.88)
	var rim_mat := _make_mat(Color("#d4d8e0"), 0.88, 0.22)
	var spoke_mat := _make_mat(Color("#1f2937"), 0.7, 0.3)

	for p in positions:
		var w := VehicleWheel3D.new()
		w.name = p[0]
		w.position = p[1]
		w.use_as_steering = p[2]
		w.use_as_traction = true
		w.wheel_radius = 0.38
		w.suspension_travel = 0.20
		w.suspension_stiffness = 40.0
		w.damping_compression = 2.8
		w.damping_relaxation = 3.4
		w.wheel_friction_slip = 3.4

		var wgrp := Node3D.new()
		_cyl(wgrp, 0.38, 0.38, 0.26, Vector3.ZERO, tire_mat, Vector3(0, 0, 90))
		_cyl(wgrp, 0.25, 0.25, 0.28, Vector3.ZERO, rim_mat, Vector3(0, 0, 90))
		# أضلاع جنط سبورت (توضح دوران العجلة!)
		_box(wgrp, Vector3(0.30, 0.44, 0.07), Vector3.ZERO, spoke_mat)
		_box(wgrp, Vector3(0.30, 0.07, 0.44), Vector3.ZERO, spoke_mat)
		w.add_child(wgrp)
		add_child(w)
		_wheels.append(w)

func _build_cameras() -> void:
	_cam_chase = Camera3D.new()
	_cam_chase.position = Vector3(0, 2.75, 7.2)
	_cam_chase.fov = 66.0
	_cam_chase.current = true
	add_child(_cam_chase)

	# كاميرا جوّه العربية (Cockpit — قيادة شمال زي مصر!)
	_cam_cockpit = Camera3D.new()
	_cam_cockpit.position = Vector3(-0.36, 1.24, -0.05)
	_cam_cockpit.fov = 72.0
	_cam_cockpit.near = 0.05
	add_child(_cam_cockpit)

	_cockpit_root = Node3D.new()
	_cockpit_root.visible = false
	add_child(_cockpit_root)

	# تابلوه + مظلة عدادات + مراية صالون + طارة سبورت
	var dash_mat := _make_mat(Color("#1b2029"), 0.15, 0.72)
	var trim_mat := _make_mat(Color("#0f1218"), 0.3, 0.55)
	var accent_mat := _make_mat(Color("#f2b705"), 0.4, 0.35)
	_box(_cockpit_root, Vector3(1.66, 0.30, 0.55), Vector3(0, 0.80, -0.86), dash_mat)
	_box(_cockpit_root, Vector3(0.46, 0.14, 0.24), Vector3(-0.36, 1.00, -0.78), trim_mat)
	_box(_cockpit_root, Vector3(0.36, 0.09, 0.02), Vector3(-0.36, 0.99, -0.66), _make_mat(Color("#0ea5e9"), 0.0, 0.2, true))
	_box(_cockpit_root, Vector3(0.24, 0.06, 0.04), Vector3(0, 1.38, -0.64), trim_mat) # مراية صالون

	_cockpit_wheel = Node3D.new()
	_cockpit_wheel.position = Vector3(-0.36, 0.94, -0.56)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.145
	tm.outer_radius = 0.175
	var rim := MeshInstance3D.new()
	rim.mesh = tm
	rim.rotation_degrees = Vector3(72, 0, 0)
	rim.material_override = trim_mat
	_cockpit_wheel.add_child(rim)
	_box(_cockpit_wheel, Vector3(0.03, 0.045, 0.04), Vector3(0, 0.15, 0.05), accent_mat) # علامة منتصف الطارة
	_box(_cockpit_wheel, Vector3(0.28, 0.035, 0.025), Vector3(0, 0, 0), _make_mat(Color("#9ca3af"), 0.8, 0.25))
	_cockpit_root.add_child(_cockpit_wheel)

func _build_procedural_model(v: Dictionary) -> void:
	for c in _model_root.get_children():
		c.queue_free()

	var vtype: String = str(v["type"])
	var body_col: Color = v["color"]
	var is_taxi: bool = v["id"] == "alex" or v["id"] == "cairo"

	var paint := _make_mat(body_col, 0.62, 0.22)
	var dark := _make_mat(Color("#12151c"), 0.25, 0.55)
	var chrome := _make_mat(Color("#d1d5db"), 0.9, 0.18)
	var glass := _make_mat(Color("#102032"), 0.78, 0.10)
	var plate_mat := _make_mat(Color("#f8fafc"), 0.1, 0.6)
	var taxi_yellow := _make_mat(Color("#f2b705"), 0.1, 0.3, true)

	# تعديل عرض/وضعية العجلات حسب نوع المركبة
	var is_bike := (vtype == "bike")
	var is_tuk := (vtype == "tuk")
	if _wheels.size() == 4:
		_wheels[0].visible = true
		_wheels[1].visible = not is_bike
		_wheels[2].visible = true
		_wheels[3].visible = not is_bike
		if is_bike:
			_wheels[0].position = Vector3(0, 0.36, -0.82)
			_wheels[2].position = Vector3(0, 0.36, 0.82)
		elif is_tuk:
			_wheels[0].position = Vector3(0, 0.34, -0.95)
			_wheels[1].visible = false
			_wheels[2].position = Vector3(-0.68, 0.34, 0.88)
			_wheels[3].position = Vector3(0.68, 0.34, 0.88)
		else:
			_wheels[0].position = Vector3(-0.96, 0.38, -1.38)
			_wheels[1].position = Vector3(0.96, 0.38, -1.38)
			_wheels[2].position = Vector3(-0.96, 0.38, 1.38)
			_wheels[3].position = Vector3(0.96, 0.38, 1.38)

	if vtype == "bike":
		# موتسيكل سبورت / كروزر 3D مفصّل
		_box(_model_root, Vector3(0.36, 0.34, 1.15), Vector3(0, 0.62, 0.0), dark) # شاسيه/موتور
		_box(_model_root, Vector3(0.42, 0.28, 0.68), Vector3(0, 0.88, -0.18), paint) # تانك
		_box(_model_root, Vector3(0.34, 0.14, 0.62), Vector3(0, 0.78, 0.42), dark) # مقعد
		_prism(_model_root, Vector3(0.44, 0.40, 0.62), Vector3(0, 0.88, -0.68), paint, 0.5, Vector3(0, 90, 0)) # فايبر أمامي
		_box(_model_root, Vector3(0.34, 0.24, 0.22), Vector3(0, 1.10, -0.56), glass, Vector3(28, 0, 0)) # زجاج أمامي
		_box(_model_root, Vector3(0.30, 0.14, 0.48), Vector3(0, 0.86, 0.88), paint, Vector3(12, 0, 0)) # ذيل رياضي
		_cyl(_model_root, 0.025, 0.025, 0.88, Vector3(0, 1.06, -0.45), dark, Vector3(0, 0, 90)) # جادون
		_cyl(_model_root, 0.045, 0.04, 0.85, Vector3(0.24, 0.46, 0.55), chrome, Vector3(82, 0, 0)) # شكمان
		_box(_model_root, Vector3(0.24, 0.12, 0.08), Vector3(0, 0.86, -0.96), _head_mat)
		_box(_model_root, Vector3(0.24, 0.08, 0.08), Vector3(0, 0.88, 1.12), _tail_mat)
	elif vtype == "tuk":
		# توك توك مصري 3D مميز بسقف وقوايم وزجاج أمامي
		_box(_model_root, Vector3(1.28, 0.48, 2.05), Vector3(0, 0.54, 0.12), paint)
		_box(_model_root, Vector3(0.72, 0.72, 0.76), Vector3(0, 0.66, -0.88), paint)
		_box(_model_root, Vector3(1.16, 0.54, 0.06), Vector3(0, 1.16, -0.66), glass, Vector3(-12, 0, 0))
		_box(_model_root, Vector3(1.24, 0.10, 1.72), Vector3(0, 1.56, 0.16), dark) # سقف قماش أسود
		for sx in [-0.56, 0.56]:
			_box(_model_root, Vector3(0.06, 0.82, 0.06), Vector3(sx, 1.16, -0.58), dark)
			_box(_model_root, Vector3(0.06, 0.82, 0.06), Vector3(sx, 1.16, 0.86), dark)
			_box(_model_root, Vector3(0.20, 0.12, 0.06), Vector3(sx * 0.72, 0.56, 1.16), _tail_mat)
		_box(_model_root, Vector3(1.08, 0.24, 0.56), Vector3(0, 0.84, 0.58), _make_mat(Color("#5c3a21"), 0.0, 0.8)) # كنبة ركاب
		_box(_model_root, Vector3(0.28, 0.16, 0.06), Vector3(0, 0.74, -1.28), _head_mat)
		_box(_model_root, Vector3(0.42, 0.14, 0.04), Vector3(0, 0.44, 1.16), plate_mat)
	elif vtype == "sport":
		# سوبركار منخفضة وهجومية بأسلوب Need for Speed
		_box(_model_root, Vector3(1.94, 0.36, 4.46), Vector3(0, 0.48, 0.0), paint)
		_box(_model_root, Vector3(1.88, 0.16, 1.72), Vector3(0, 0.70, -1.32), paint, Vector3(6, 0, 0)) # كبوت مايل
		_box(_model_root, Vector3(1.98, 0.07, 4.54), Vector3(0, 0.30, 0.0), dark) # سبليتر وعتب كربون
		_box(_model_root, Vector3(1.86, 0.18, 1.10), Vector3(0, 0.70, 1.60), paint, Vector3(-4, 0, 0)) # خلفية عريضة
		# كبينة انسيابية (زجاج مايل قدّام ووراً)
		_box(_model_root, Vector3(1.52, 0.40, 1.38), Vector3(0, 0.96, 0.08), glass)
		_prism(_model_root, Vector3(1.50, 0.38, 0.88), Vector3(0, 0.95, -0.96), glass, 1.0, Vector3(0, 90, 0))
		_prism(_model_root, Vector3(1.50, 0.36, 0.96), Vector3(0, 0.94, 1.14), glass, 0.0, Vector3(0, 90, 0))
		_box(_model_root, Vector3(1.42, 0.07, 1.24), Vector3(0, 1.18, 0.08), paint) # سقف
		# جناح خلفي ضخم
		_box(_model_root, Vector3(1.88, 0.06, 0.34), Vector3(0, 1.10, 2.08), dark)
		for sx in [-0.66, 0.66]:
			_box(_model_root, Vector3(0.06, 0.32, 0.22), Vector3(sx, 0.94, 2.04), dark)
			_box(_model_root, Vector3(0.46, 0.09, 0.07), Vector3(sx, 0.66, 2.24), _tail_mat) # مصابيح LED خلفية
			_box(_model_root, Vector3(0.44, 0.08, 0.08), Vector3(sx, 0.58, -2.24), _head_mat) # مصابيح LED أمامية
			_cyl(_model_root, 0.065, 0.065, 0.26, Vector3(sx * 0.72, 0.34, 2.26), chrome, Vector3(90, 0, 0)) # عادم
			_box(_model_root, Vector3(0.24, 0.11, 0.14), Vector3(sx * 1.48, 0.86, -0.68), dark) # مرايات جانبية
		_box(_model_root, Vector3(1.20, 0.06, 0.07), Vector3(0, 0.66, 2.24), _tail_mat) # شريط ضوء خلفي متصل!
		_box(_model_root, Vector3(0.50, 0.14, 0.04), Vector3(0, 0.46, 2.25), plate_mat)
	elif vtype == "van":
		# ميكروباص مصري 3D
		_box(_model_root, Vector3(1.94, 0.78, 4.90), Vector3(0, 0.74, 0.0), paint)
		_box(_model_root, Vector3(1.98, 0.16, 4.86), Vector3(0, 0.72, 0.0), _make_mat(Color("#2563eb"), 0.35, 0.3)) # شريط الخط الأزرق
		_box(_model_root, Vector3(1.84, 0.74, 3.85), Vector3(0, 1.48, 0.30), glass)
		_box(_model_root, Vector3(1.82, 0.10, 3.80), Vector3(0, 1.88, 0.30), paint)
		_box(_model_root, Vector3(0.62, 0.20, 0.28), Vector3(0, 2.02, -0.45), taxi_yellow)
		for sx in [-0.66, 0.66]:
			_box(_model_root, Vector3(0.30, 0.18, 0.08), Vector3(sx, 0.76, 2.46), _tail_mat)
			_box(_model_root, Vector3(0.34, 0.16, 0.08), Vector3(sx, 0.76, -2.46), _head_mat)
	elif vtype == "jeep":
		# جيب / SUV فخم مرتفع
		_box(_model_root, Vector3(1.96, 0.72, 4.46), Vector3(0, 0.80, 0.0), paint)
		_box(_model_root, Vector3(2.02, 0.16, 4.54), Vector3(0, 0.44, 0.0), dark)
		_box(_model_root, Vector3(1.78, 0.66, 2.55), Vector3(0, 1.46, 0.46), glass)
		_box(_model_root, Vector3(1.80, 0.10, 2.55), Vector3(0, 1.82, 0.46), dark)
		_cyl(_model_root, 0.38, 0.38, 0.26, Vector3(0, 1.06, 2.34), dark, Vector3(90, 0, 0)) # استبن خلفي
		for sx in [-0.68, 0.68]:
			_box(_model_root, Vector3(0.34, 0.14, 0.08), Vector3(sx, 0.92, 2.24), _tail_mat)
			_cyl(_model_root, 0.13, 0.13, 0.08, Vector3(sx, 0.88, -2.24), _head_mat, Vector3(90, 0, 0))
	else:
		# سيدان / تاكسي إسكندرية والقاهرة 3D مفصّل
		var trim_accent := dark if is_taxi else paint
		_box(_model_root, Vector3(1.86, 0.50, 4.32), Vector3(0, 0.58, 0.0), paint)
		_box(_model_root, Vector3(1.90, 0.14, 4.40), Vector3(0, 0.34, 0.0), dark) # مصدات
		_box(_model_root, Vector3(1.78, 0.12, 1.40), Vector3(0, 0.84, -1.42), trim_accent, Vector3(3, 0, 0)) # كبوت
		_box(_model_root, Vector3(1.78, 0.12, 1.00), Vector3(0, 0.84, 1.62), trim_accent) # شنطة
		_box(_model_root, Vector3(1.56, 0.48, 1.56), Vector3(0, 1.12, 0.08), glass)
		_prism(_model_root, Vector3(1.54, 0.46, 0.68), Vector3(0, 1.11, -0.96), glass, 1.0, Vector3(0, 90, 0))
		_prism(_model_root, Vector3(1.54, 0.44, 0.64), Vector3(0, 1.10, 1.12), glass, 0.0, Vector3(0, 90, 0))
		_box(_model_root, Vector3(1.52, 0.08, 1.50), Vector3(0, 1.38, 0.08), dark if v["id"] == "alex" else paint)
		if is_taxi:
			_box(_model_root, Vector3(0.58, 0.20, 0.26), Vector3(0, 1.52, 0.08), taxi_yellow) # علامة تاكسي
		for sx in [-0.62, 0.62]:
			_box(_model_root, Vector3(0.42, 0.13, 0.08), Vector3(sx, 0.68, 2.18), _tail_mat)
			_box(_model_root, Vector3(0.40, 0.12, 0.08), Vector3(sx, 0.68, -2.18), _head_mat)
			_cyl(_model_root, 0.055, 0.055, 0.22, Vector3(sx * 0.72, 0.32, 2.22), chrome, Vector3(90, 0, 0))
			_box(_model_root, Vector3(0.22, 0.11, 0.14), Vector3(sx * 1.48, 0.96, -0.62), dark)
		_box(_model_root, Vector3(0.48, 0.14, 0.04), Vector3(0, 0.50, 2.20), plate_mat)

func _apply_vehicle_spec() -> void:
	var v: Dictionary = Catalog.get_vehicle(GameState.current_vehicle)
	var loaded := _try_load_glb("res://assets/models/%s.glb" % v["id"])
	if not loaded:
		loaded = _try_load_glb("res://assets/models/default_car.glb")
	_model_root.visible = not loaded
	if not loaded:
		_build_procedural_model(v)

func _try_load_glb(path: String) -> bool:
	if _custom_model:
		_custom_model.queue_free()
		_custom_model = null
	if not ResourceLoader.exists(path):
		return false
	var res = load(path)
	if res is PackedScene:
		_custom_model = res.instantiate()
		_custom_model.name = "GLBModel"
		add_child(_custom_model)
		return true
	return false

func cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % 3
	_cam_chase.current = (cam_mode != 2)
	_cam_cockpit.current = (cam_mode == 2)
	_cockpit_root.visible = (cam_mode == 2)
	var names := ["خارجي قريب", "خارجي بعيد", "من جوّه العربية"]
	GameState.emit_signal("toast", "الكاميرا: %s" % names[cam_mode])

func set_flasher(on: bool) -> void:
	if is_flashing == on:
		return
	is_flashing = on
	_update_lights()

func toggle_night() -> void:
	is_night = not is_night
	if _sun:
		_sun.light_energy = 0.14 if is_night else 1.15
	_update_lights()
	GameState.emit_signal("toast", "ليل (النور اشتغل تلقائي)" if is_night else "نهار (النور اتطفى تلقائي)")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		if event.keycode == KEY_L:
			set_flasher(event.pressed)
			return
		if event.pressed:
			match event.keycode:
				KEY_C:
					cycle_camera()
				KEY_N:
					toggle_night()
				KEY_R:
					global_position += Vector3(0, 1.5, 0)
					rotation = Vector3(0, rotation.y, 0)
					linear_velocity = Vector3.ZERO

func _update_lights() -> void:
	var energy := 0.0
	var rng := 80.0
	var ang := 38.0
	if is_flashing:
		energy = 14.0
		rng = 170.0
		ang = 48.0
		_head_mat.albedo_color = Color(1.0, 1.0, 1.0)
	elif is_night:
		energy = 5.0
		rng = 88.0
		ang = 40.0
		_head_mat.albedo_color = Color(1.0, 0.96, 0.82)
	else:
		_head_mat.albedo_color = Color(0.82, 0.80, 0.72)
	_head_l.light_energy = energy
	_head_l.spot_range = rng
	_head_l.spot_angle = ang
	_head_r.light_energy = energy
	_head_r.spot_range = rng
	_head_r.spot_angle = ang

func _physics_process(delta: float) -> void:
	var v: Dictionary = Catalog.get_vehicle(GameState.current_vehicle)
	var eng_mult := 1.0 + float(GameState.upgrades.get("engine", 0)) * 0.14
	var nos_on := (Input.is_key_pressed(KEY_SHIFT) or touch_nitro) and GameState.nos > 1.0

	var thr := touch_thr
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		thr += 1.0
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		thr -= 1.0
	thr = clamp(thr, -1.0, 1.0)

	var steer_in := touch_steer
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		steer_in += 1.0
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		steer_in -= 1.0
	steer_in = clamp(steer_in, -1.0, 1.0)

	if nos_on and thr > 0.0:
		GameState.nos = max(0.0, GameState.nos - delta * 24.0)
	else:
		GameState.nos = min(100.0, GameState.nos + delta * 6.0)

	var braking := Input.is_key_pressed(KEY_SPACE) or touch_brake or (thr < -0.1)
	if _tail_mat:
		_tail_mat.albedo_color = Color("#ff2211") if braking else Color("#991111")

	var show_flame := nos_on and thr > 0.0
	for fl in [_nos_flame_l, _nos_flame_r]:
		if fl and fl.material_override is StandardMaterial3D:
			var fm := fl.material_override as StandardMaterial3D
			fm.albedo_color.a = 0.85 if show_flame else 0.0

	var base_force: float = float(v["engine"]) * eng_mult * (1.6 if nos_on else 1.0)
	# في Godot 4 المحرك الموجب يدفع نحو +Z، والكاميرا خلف السيارة عند +Z تنظر نحو -Z
	engine_force = -thr * base_force
	brake = 32.0 if (Input.is_key_pressed(KEY_SPACE) or touch_brake) else 0.0
	steering = move_toward(steering, steer_in * max_steer, delta * 3.5)

	current_speed_kmh = linear_velocity.length() * 3.6
	gear = clamp(int(current_speed_kmh / 36.0) + 1, 1, 5)
	rpm = clamp(850.0 + fmod(current_speed_kmh, 36.0) * 155.0, 850.0, max_rpm)

	if current_speed_kmh > 2.0:
		GameState.fuel = max(0.0, GameState.fuel - delta * 0.06)

	if _cockpit_root.visible and _cockpit_wheel:
		_cockpit_wheel.rotation.z = -steering * 4.2

	if cam_mode == 0:
		_cam_chase.position = _cam_chase.position.lerp(Vector3(0, 2.75, 7.2), delta * 6.0)
		_cam_chase.look_at(global_position + Vector3(0, 0.95, 0))
	elif cam_mode == 1:
		_cam_chase.position = _cam_chase.position.lerp(Vector3(0, 4.9, 12.6), delta * 6.0)
		_cam_chase.look_at(global_position + Vector3(0, 1.0, 0))
