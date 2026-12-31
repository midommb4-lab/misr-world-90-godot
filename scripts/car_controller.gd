extends VehicleBody3D
## تحكم واقعي في العربية بفيزياء Godot 4 (VehicleBody3D) + كاميرا خارجية/داخلية (C) + نور (L) + نيترو (Shift)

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

var _body_mesh: MeshInstance3D
var _cabin_mesh: MeshInstance3D
var _custom_model: Node3D
var _head_l: SpotLight3D
var _head_r: SpotLight3D
var _cam_chase: Camera3D
var _cam_cockpit: Camera3D
var _cockpit_wheel: Node3D
var _neon_mesh: MeshInstance3D
var _sun: DirectionalLight3D

func _ready() -> void:
	mass = 1250.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.25, 0)
	_build_visuals()
	_build_wheels()
	_build_cameras()
	GameState.state_changed.connect(_apply_vehicle_spec)
	_apply_vehicle_spec()
	_sun = get_tree().root.find_child("SunLight", true, false)

func _build_visuals() -> void:
	# مجسم تصادم أساسي
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.1, 4.3)
	col.shape = box
	col.position = Vector3(0, 0.72, 0)
	add_child(col)

	# هيكل العربية الاحتياطي (يتخفى أوتوماتيك لما تحط ملف .glb في assets/models/)
	_body_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.88, 0.68, 4.35)
	_body_mesh.mesh = bm
	_body_mesh.position = Vector3(0, 0.62, 0)
	var mat := StandardMaterial3D.new()
	mat.metallic = 0.65
	mat.roughness = 0.25
	mat.albedo_color = GameState.paint_color
	_body_mesh.material_override = mat
	add_child(_body_mesh)

	# كبينة زجاج احتياطية
	_cabin_mesh = MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.56, 0.50, 2.05)
	_cabin_mesh.mesh = cm
	_cabin_mesh.position = Vector3(0, 1.12, -0.05)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color("#101a28")
	cmat.metallic = 0.7
	cmat.roughness = 0.12
	_cabin_mesh.material_override = cmat
	add_child(_cabin_mesh)

	# إضاءة خلفية حمراء (تبان بوضوح من ورا العربية) + سبويلر + عادم مزدوج
	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color("#ff2a1a")
	tail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for sx in [-0.62, 0.62]:
		var tl := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(0.42, 0.14, 0.08)
		tl.mesh = tbm
		tl.position = Vector3(sx, 0.08, 2.18)
		tl.material_override = tail_mat
		_body_mesh.add_child(tl)

		var exh := MeshInstance3D.new()
		var ecm := CylinderMesh.new()
		ecm.top_radius = 0.06
		ecm.bottom_radius = 0.06
		ecm.height = 0.22
		exh.mesh = ecm
		exh.rotation_degrees = Vector3(90, 0, 0)
		exh.position = Vector3(sx * 0.72, -0.22, 2.22)
		_body_mesh.add_child(exh)

	var spoiler := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(1.76, 0.06, 0.34)
	spoiler.mesh = sbm
	spoiler.position = Vector3(0, 0.56, 2.04)
	var spmat := StandardMaterial3D.new()
	spmat.albedo_color = Color("#11151d")
	spoiler.material_override = spmat
	_body_mesh.add_child(spoiler)

	# أنوار أمامية SpotLight حقيقية (واطي تلقائي بالليل / فلاشر عالي بزر L)
	_head_l = SpotLight3D.new()
	_head_l.position = Vector3(-0.62, 0.68, -2.2)
	_head_l.spot_range = 75.0
	_head_l.spot_angle = 36.0
	_head_l.light_energy = 0.0
	add_child(_head_l)

	_head_r = _head_l.duplicate()
	_head_r.position.x = 0.62
	add_child(_head_r)

	# نيون تحت العربية (Underglow NFS Style)
	_neon_mesh = MeshInstance3D.new()
	var nm := PlaneMesh.new()
	nm.size = Vector2(2.05, 4.0)
	_neon_mesh.mesh = nm
	_neon_mesh.position = Vector3(0, 0.06, 0)
	var nmat := StandardMaterial3D.new()
	nmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nmat.albedo_color = Color(0, 0.85, 1.0, 0.0)
	_neon_mesh.material_override = nmat
	add_child(_neon_mesh)

func _build_wheels() -> void:
	var positions := [
		["FL", Vector3(-0.92, 0.36, -1.35), true],
		["FR", Vector3(0.92, 0.36, -1.35), true],
		["RL", Vector3(-0.92, 0.36, 1.35), false],
		["RR", Vector3(0.92, 0.36, 1.35), false],
	]
	for p in positions:
		var w := VehicleWheel3D.new()
		w.name = p[0]
		w.position = p[1]
		w.use_as_steering = p[2]
		w.use_as_traction = true
		w.wheel_radius = 0.36
		w.suspension_travel = 0.22
		w.suspension_stiffness = 38.0
		w.damping_compression = 2.6
		w.damping_relaxation = 3.2
		w.wheel_friction_slip = 3.2

		var wm := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.36
		cyl.bottom_radius = 0.36
		cyl.height = 0.24
		wm.mesh = cyl
		wm.rotation_degrees = Vector3(0, 0, 90)
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color("#141414")
		wmat.roughness = 0.85
		wm.material_override = wmat
		w.add_child(wm)
		add_child(w)

func _build_cameras() -> void:
	_cam_chase = Camera3D.new()
	_cam_chase.position = Vector3(0, 3.0, 7.5)
	_cam_chase.current = true
	add_child(_cam_chase)

	# كاميرا جوّه العربية (Cockpit — قيادة شمال زي مصر!)
	_cam_cockpit = Camera3D.new()
	_cam_cockpit.position = Vector3(-0.34, 1.24, -0.15)
	_cam_cockpit.near = 0.05
	add_child(_cam_cockpit)

	# طارة بسيطة متحركة جوه الكابينة (تبان في cam_mode == 2)
	_cockpit_wheel = Node3D.new()
	_cockpit_wheel.position = Vector3(-0.34, 0.94, -0.68)
	var torus := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.14
	tm.outer_radius = 0.175
	torus.mesh = tm
	torus.rotation_degrees = Vector3(72, 0, 0)
	_cockpit_wheel.add_child(torus)
	_cockpit_wheel.visible = false
	add_child(_cockpit_wheel)

func _apply_vehicle_spec() -> void:
	var v: Dictionary = Catalog.get_vehicle(GameState.current_vehicle)
	var loaded := _try_load_glb("res://assets/models/%s.glb"% v["id"])
	if not loaded:
		loaded = _try_load_glb("res://assets/models/default_car.glb")
	if _body_mesh:
		_body_mesh.visible = not loaded
		var mat := _body_mesh.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color = v["color"]
	if _cabin_mesh:
		_cabin_mesh.visible = not loaded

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
	_cockpit_wheel.visible = (cam_mode == 2)
	var names := ["خارجي قريب", "خارجي بعيد", "من جوّه العربية"]
	GameState.emit_signal("toast", "كاميرا (C) الكاميرا: %s"% names[cam_mode])

func set_flasher(on: bool) -> void:
	if is_flashing == on:
		return
	is_flashing = on
	_update_lights()

func toggle_night() -> void:
	is_night = not is_night
	if _sun:
		_sun.light_energy = 0.15 if is_night else 1.8
	_update_lights()
	GameState.emit_signal("toast", "ليل/نهار (N) ليل (النور اشتغل تلقائي)"if is_night else "نهار (النور اتطفى تلقائي)")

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
	var rng := 75.0
	var ang := 36.0
	if is_flashing:
		# فلاشر عالي فوري
		energy = 12.0
		rng = 165.0
		ang = 48.0
	elif is_night:
		# نور واطي تلقائي بالليل
		energy = 4.5
		rng = 82.0
		ang = 38.0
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

	var base_force: float = float(v["engine"]) * eng_mult * (1.6 if nos_on else 1.0)
	# في Godot 4 اتجاه المحرك الموجب يدفع نحو +Z، والكاميرا خلف السيارة عند +Z تنظر إلى -Z
	# لذلك نعكس الإشارة حتى يتحرك W/Up للأمام بعيدًا عن الكاميرا و S/Down للخلف!
	engine_force = -thr * base_force
	brake = 32.0 if (Input.is_key_pressed(KEY_SPACE) or touch_brake) else 0.0
	steering = move_toward(steering, steer_in * max_steer, delta * 3.5)

	current_speed_kmh = linear_velocity.length() * 3.6
	gear = clamp(int(current_speed_kmh / 36.0) + 1, 1, 5)
	rpm = clamp(850.0 + fmod(current_speed_kmh, 36.0) * 155.0, 850.0, max_rpm)

	if current_speed_kmh > 2.0:
		GameState.fuel = max(0.0, GameState.fuel - delta * 0.06)

	if _cockpit_wheel.visible:
		_cockpit_wheel.rotation.z = -steering * 4.2

	if cam_mode == 0:
		_cam_chase.position = _cam_chase.position.lerp(Vector3(0, 3.0, 7.6), delta * 6.0)
		_cam_chase.look_at(global_position + Vector3(0, 1.0, 0))
	elif cam_mode == 1:
		_cam_chase.position = _cam_chase.position.lerp(Vector3(0, 5.2, 13.0), delta * 6.0)
		_cam_chase.look_at(global_position + Vector3(0, 1.0, 0))
