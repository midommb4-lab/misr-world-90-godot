extends CanvasLayer
## واجهة عربي RTL + لوحة عالم مصر 90 + أزرار لمس متوافقة مع iPhone و Android والكمبيوتر

var _car: VehicleBody3D
var _money_lbl: Label
var _speed_lbl: Label
var _stats_lbl: Label
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _hub_panel: PanelContainer
var _hub_list: VBoxContainer
var _phone_panel: PanelContainer
var _phone_body: VBoxContainer
var _city_opt: OptionButton

func _ready() -> void:
	_car = get_parent().find_child("PlayerCar", true, false)
	_build_hud()
	_build_touch_controls()
	_build_hub()
	_build_phone()
	GameState.state_changed.connect(_refresh)
	GameState.toast.connect(_show_toast)
	_refresh()

func _build_hud() -> void:
	var top := HBoxContainer.new()
	top.position = Vector2(18, 14)
	top.add_theme_constant_override("separation", 10)
	add_child(top)

	_money_lbl = _make_pill("💰 1,500 ج.م")
	top.add_child(_money_lbl)

	var hub_btn := Button.new()
	hub_btn.text = "🏙️ ع السريع (B)"
	hub_btn.pressed.connect(_toggle_hub)
	top.add_child(hub_btn)

	var phone_btn := Button.new()
	phone_btn.text = "📱 الموبايل (P)"
	phone_btn.pressed.connect(_toggle_phone)
	top.add_child(phone_btn)

	var job_btn := Button.new()
	job_btn.text = "💼 مشوار (+فلوس)"
	job_btn.pressed.connect(func(): GameState.complete_job_trip(2.5))
	top.add_child(job_btn)

	var cam_btn := Button.new()
	cam_btn.text = "🎥"
	cam_btn.pressed.connect(func(): if _car: _car.cycle_camera())
	top.add_child(cam_btn)

	var light_btn := Button.new()
	light_btn.text = "🔦 فلاشر (L)"
	light_btn.button_down.connect(func(): if _car: _car.set_flasher(true))
	light_btn.button_up.connect(func(): if _car: _car.set_flasher(false))
	top.add_child(light_btn)

	var night_btn := Button.new()
	night_btn.text = "🌙"
	night_btn.pressed.connect(func(): if _car: _car.toggle_night())
	top.add_child(night_btn)

	_speed_lbl = _make_pill("0 كم/س | G1")
	_speed_lbl.position = Vector2(20, 650)
	add_child(_speed_lbl)

	_stats_lbl = _make_pill("⛽ 100%  🔧 100%  🚀 100%")
	_stats_lbl.position = Vector2(260, 650)
	add_child(_stats_lbl)

	_toast_lbl = Label.new()
	_toast_lbl.position = Vector2(360, 62)
	_toast_lbl.add_theme_font_size_override("font_size", 20)
	_toast_lbl.add_theme_color_override("font_color", Color("#fbbf24"))
	add_child(_toast_lbl)

func _build_touch_controls() -> void:
	# أزرار لمس (تظهر تلقائيًا على الموبايل/التابلت — وتشتغل بالماوس كمان!)
	var show_touch := DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if not show_touch:
		return

	var make_pad := func(txt: String, pos: Vector2, sz: Vector2, on_down: Callable, on_up: Callable) -> void:
		var b := Button.new()
		b.text = txt
		b.position = pos
		b.size = sz
		b.add_theme_font_size_override("font_size", 24)
		b.modulate = Color(1, 1, 1, 0.78)
		b.button_down.connect(on_down)
		b.button_up.connect(on_up)
		add_child(b)

	make_pad.call("◀", Vector2(28, 520), Vector2(90, 90), func(): _car.touch_steer = 1.0, func(): _car.touch_steer = 0.0)
	make_pad.call("▶", Vector2(130, 520), Vector2(90, 90), func(): _car.touch_steer = -1.0, func(): _car.touch_steer = 0.0)
	make_pad.call("🛑", Vector2(940, 520), Vector2(88, 90), func(): _car.touch_brake = true, func(): _car.touch_brake = false)
	make_pad.call("🚀", Vector2(1040, 520), Vector2(88, 90), func(): _car.touch_nitro = true, func(): _car.touch_nitro = false)
	make_pad.call("⚡ بنزين", Vector2(1140, 480), Vector2(110, 130), func(): _car.touch_thr = 1.0, func(): _car.touch_thr = 0.0)

func _make_pill(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color.WHITE)
	return l

func _build_hub() -> void:
	_hub_panel = PanelContainer.new()
	_hub_panel.position = Vector2(120, 70)
	_hub_panel.size = Vector2(1040, 560)
	_hub_panel.visible = false
	add_child(_hub_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_hub_panel.add_child(vb)

	var tabs := HBoxContainer.new()
	vb.add_child(tabs)
	for t in [["🚗 المعرض", "shop"], ["💼 الوظائف", "jobs"], ["🏠 العقارات", "homes"], ["🏦 البنك", "bank"], ["🏢 الشركات", "comp"], ["🔧 تعديل وصيانة", "tune"]]:
		var b := Button.new()
		b.text = t[0]
		var tab_id: String = t[1]
		b.pressed.connect(func(): _fill_tab(tab_id))
		tabs.add_child(b)
	var close_b := Button.new()
	close_b.text = "✕ إغلاق"
	close_b.pressed.connect(_toggle_hub)
	tabs.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1000, 480)
	vb.add_child(scroll)
	_hub_list = VBoxContainer.new()
	_hub_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_hub_list)
	_fill_tab("shop")

func _clear_list() -> void:
	for c in _hub_list.get_children():
		c.queue_free()

func _fill_tab(tab: String) -> void:
	_clear_list()
	if tab == "shop":
		for v in Catalog.VEHICLES:
			var owned: bool = v["id"] in GameState.owned_vehicles
			var b := Button.new()
			var prefix := "🏍️ " if v["type"] == "bike" else "🚗 "
			b.text = "%s%s (%s) — %d كم/س — %s" % [prefix, v["name"], v["brand"], v["vmax"], "اركبها" if owned else "اشتري %d ج.م" % v["price"]]
			var vid: String = v["id"]
			b.pressed.connect(func(): GameState.buy_or_equip_vehicle(vid); _fill_tab("shop"))
			_hub_list.add_child(b)
	elif tab == "jobs":
		for j in Catalog.JOBS:
			var b := Button.new()
			b.text = "%s %s — أجر ×%.2f (بداية %d ج.م)" % [j["icon"], j["name"], j["mult"], j["base"]]
			var jid: String = j["id"]
			b.pressed.connect(func(): GameState.set_job(jid); _fill_tab("jobs"))
			_hub_list.add_child(b)
	elif tab == "homes":
		_city_opt = OptionButton.new()
		for c in Catalog.CITIES:
			_city_opt.add_item(c)
		_hub_list.add_child(_city_opt)
		for p in Catalog.PROPERTIES:
			var b := Button.new()
			b.text = "%s %s — %d ج.م (دخل +%d/دقيقة)" % [p["icon"], p["name"], p["price"], p["income"]]
			var pid: String = p["id"]
			b.pressed.connect(func(): GameState.buy_property(pid, _city_opt.get_item_text(_city_opt.selected)))
			_hub_list.add_child(b)
	elif tab == "bank":
		var info := Label.new()
		info.text = "🏦 رصيد البنك: %d ج.م  |  💳 القرض: %d ج.م (فوائد +2%% كل دقيقة)" % [int(GameState.bank), int(GameState.loan)]
		_hub_list.add_child(info)
		var d1 := Button.new(); d1.text = "إيداع 1,000 ج.م"; d1.pressed.connect(func(): GameState.deposit(1000.0); _fill_tab("bank")); _hub_list.add_child(d1)
		var l5 := Button.new(); l5.text = "قرض 5,000 ج.م"; l5.pressed.connect(func(): GameState.take_loan(5000.0); _fill_tab("bank")); _hub_list.add_child(l5)
		var l20 := Button.new(); l20.text = "قرض 20,000 ج.م"; l20.pressed.connect(func(): GameState.take_loan(20000.0); _fill_tab("bank")); _hub_list.add_child(l20)
	elif tab == "comp":
		for c in Catalog.COMPANIES:
			var has: bool = c["id"] in GameState.owned_companies
			var b := Button.new()
			b.text = "%s %s — %s (+%d/دقيقة)" % [c["icon"], c["name"], "مملوكة ✅" if has else "%d ج.م" % c["price"], c["income"]]
			var cid: String = c["id"]
			b.pressed.connect(func(): GameState.buy_company(cid); _fill_tab("comp"))
			_hub_list.add_child(b)
	elif tab == "tune":
		var f := Button.new(); f.text = "⛽ تفويل / ⚡ شحن 100% (150 ج.م)"; f.pressed.connect(GameState.refuel_or_charge); _hub_list.add_child(f)
		var r := Button.new(); r.text = "🔧 إصلاح كامل 100% (200 ج.م)"; r.pressed.connect(GameState.repair_vehicle); _hub_list.add_child(r)
		for st in [["engine", "🚀 موتور وتيربو"], ["brakes", "🛑 فرامل"], ["grip", "🛞 عفشة وكاوتش"], ["nitro", "🔥 نيترو NOS"]]:
			var lvl: int = int(GameState.upgrades.get(st[0], 0))
			var b := Button.new()
			b.text = "%s (مستوى %d/5) — تطوير %d ج.م" % [st[1], lvl, 2000 * (lvl + 1)]
			var key: String = st[0]
			b.pressed.connect(func(): GameState.upgrade_stat(key); _fill_tab("tune"))
			_hub_list.add_child(b)

func _toggle_hub() -> void:
	_hub_panel.visible = not _hub_panel.visible
	if _hub_panel.visible and _phone_panel:
		_phone_panel.visible = false

func _build_phone() -> void:
	_phone_panel = PanelContainer.new()
	_phone_panel.position = Vector2(930, 88)
	_phone_panel.size = Vector2(320, 500)
	_phone_panel.visible = false
	add_child(_phone_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_phone_panel.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)
	var title := Label.new()
	title.text = "📱 موبايل ع السريع"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	head.add_child(title)
	var close_b := Button.new()
	close_b.text = "✕"
	close_b.pressed.connect(_toggle_phone)
	head.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(296, 440)
	vb.add_child(scroll)
	_phone_body = VBoxContainer.new()
	_phone_body.add_theme_constant_override("separation", 6)
	scroll.add_child(_phone_body)
	_fill_phone("home")

func _clear_phone() -> void:
	for c in _phone_body.get_children():
		c.queue_free()

func _add_phone_btn(txt: String, fn: Callable) -> void:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(284, 38)
	b.pressed.connect(fn)
	_phone_body.add_child(b)

func _fill_phone(screen: String) -> void:
	_clear_phone()
	if screen == "home":
		_add_phone_btn("🛠️ طلب ونش إنقاذ", _call_tow_truck)
		_add_phone_btn("🚨 أرقام الطوارئ (122 / 123 / 180)", func(): _fill_phone("emergency"))
		_add_phone_btn("📍 اللوكيشن / الخريطة (GPS)", func(): _fill_phone("gps"))
		_add_phone_btn("⛽ تفويل / شحن طوارئ (200 ج.م)", _roadside_fuel)
		_add_phone_btn("🔧 صيانة متنقلة (250 ج.م)", _roadside_repair)
		_add_phone_btn("🚗 المعرض (شراء عربيات)", func(): _open_hub_tab("shop"))
		_add_phone_btn("🏦 البنك والقروض", func(): _open_hub_tab("bank"))
		_add_phone_btn("🏠 العقارات والبيوت", func(): _open_hub_tab("homes"))
		_add_phone_btn("💼 الوظائف", func(): _open_hub_tab("jobs"))
	elif screen == "emergency":
		var info := Label.new()
		info.text = "📞 اختر رقم الطوارئ:"
		_phone_body.add_child(info)
		_add_phone_btn("👮 الشرطة — 122", func(): _call_emergency("122", "الشرطة في الطريق إليك!"))
		_add_phone_btn("🚑 الإسعاف — 123", func(): _call_emergency("123", "سيارة الإسعاف في الطريق إليك!"))
		_add_phone_btn("🔥 المطافئ — 180", func(): _call_emergency("180", "عربيات المطافئ في الطريق إليك!"))
		_add_phone_btn("🛠️ ونش الطريق السريع", _call_tow_truck)
		_add_phone_btn("↩️ رجوع", func(): _fill_phone("home"))
	elif screen == "gps":
		var ginfo := Label.new()
		ginfo.text = "📍 اختر موقع للانتقال الفوري:"
		_phone_body.add_child(ginfo)
		var locs: Array = [
			["🏁 الشارع الرئيسي", Vector3(0, 1.0, 0)],
			["⛽ محطة بنزين", Vector3(22, 1.0, -28)],
			["⚡ شحن كهرباء", Vector3(-24, 1.0, -28)],
			["🔧 ورشة إصلاح", Vector3(22, 1.0, -78)],
			["🎨 مركز تعديل", Vector3(-24, 1.0, -78)],
			["🏦 البنك", Vector3(72, 1.0, -28)],
			["🏢 الشركات", Vector3(-72, 1.0, -28)],
			["🚗 معرض العربيات", Vector3(0, 1.0, -126)],
		]
		for loc in locs:
			var lname: String = str(loc[0])
			var lpos: Vector3 = loc[1]
			_add_phone_btn(lname, func(): _teleport_to(lname, lpos))
		_add_phone_btn("↩️ رجوع", func(): _fill_phone("home"))

func _open_hub_tab(tab_id: String) -> void:
	_phone_panel.visible = false
	_hub_panel.visible = true
	_fill_tab(tab_id)

func _toggle_phone() -> void:
	_phone_panel.visible = not _phone_panel.visible
	if _phone_panel.visible:
		_fill_phone("home")
		if _hub_panel:
			_hub_panel.visible = false

func _call_tow_truck() -> void:
	if _car:
		_car.global_position = Vector3(0, 1.2, 0)
		_car.rotation = Vector3.ZERO
		_car.linear_velocity = Vector3.ZERO
		_car.angular_velocity = Vector3.ZERO
	GameState.emit_signal("toast", "🛠️ وصل الونش! تم نقل عربيتك لأمان الشارع الرئيسي")
	_phone_panel.visible = false

func _call_emergency(num: String, msg: String) -> void:
	GameState.emit_signal("toast", "📞 جاري الاتصال بـ %s... %s" % [num, msg])
	_phone_panel.visible = false

func _roadside_fuel() -> void:
	if GameState.money < 200.0:
		GameState.emit_signal("toast", "محتاج 200 ج.م لخدمة التفويل المتنقل")
		return
	GameState.money -= 200.0
	GameState.fuel = 100.0
	GameState.save_game()
	GameState.emit_signal("state_changed")
	GameState.emit_signal("toast", "⛽ وصل مندوب الوقود وتم تفويل/شحن عربيتك 100%!")

func _roadside_repair() -> void:
	if GameState.money < 250.0:
		GameState.emit_signal("toast", "محتاج 250 ج.م لخدمة الصيانة المتنقلة")
		return
	GameState.money -= 250.0
	GameState.health = 100.0
	GameState.save_game()
	GameState.emit_signal("state_changed")
	GameState.emit_signal("toast", "🔧 وصل الفني وتم إصلاح عربيتك 100%!")

func _teleport_to(label_name: String, target: Vector3) -> void:
	if _car:
		_car.global_position = target
		_car.rotation = Vector3.ZERO
		_car.linear_velocity = Vector3.ZERO
		_car.angular_velocity = Vector3.ZERO
	GameState.emit_signal("toast", "📍 تم فتح اللوكيشن والوصول إلى: %s" % label_name)
	_phone_panel.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_B:
			_toggle_hub()
		elif event.keycode == KEY_P:
			_toggle_phone()

func _refresh() -> void:
	_money_lbl.text = "💰 %d ج.م  |  🏦 %d ج.م" % [int(GameState.money), int(GameState.bank)]

func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_timer = 3.2

func _process(delta: float) -> void:
	if _car:
		_speed_lbl.text = "%d كم/س | G%d | %d RPM" % [int(_car.current_speed_kmh), _car.gear, int(_car.rpm)]
	_stats_lbl.text = "⛽ %d%%  🔧 %d%%  🚀 %d%%" % [int(GameState.fuel), int(GameState.health), int(GameState.nos)]
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_lbl.text = ""
