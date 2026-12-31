extends Node
## حالة اللعبة والاقتصاد والحفظ التلقائي (عالم مصر 90)

signal state_changed
signal toast(msg: String)

const SAVE_PATH := "user://misr_world90_save.json"

var money: float = 1500.0
var bank: float = 0.0
var loan: float = 0.0
var fuel: float = 100.0
var health: float = 100.0
var nos: float = 100.0
var current_vehicle: String = "toktok"
var current_job: String = "taxi"
var owned_vehicles: Array[String] = ["toktok"]
var owned_companies: Array[String] = []
var owned_homes: Array[Dictionary] = []
var upgrades: Dictionary = {"engine": 0, "brakes": 0, "grip": 0, "nitro": 0}
var paint_color: Color = Color("#2f8f4e")
var neon_color: Color = Color(0, 0, 0, 0)

var _income_timer: float = 0.0

func _ready() -> void:
	load_game()

func _process(delta: float) -> void:
	_income_timer += delta
	if _income_timer >= 60.0:
		_income_timer = 0.0
		var co_inc := 0.0
		for cid in owned_companies:
			for c in Catalog.COMPANIES:
				if c["id"] == cid:
					co_inc += c["income"]
		var hm_inc := 0.0
		for h in owned_homes:
			hm_inc += h.get("income", 0.0)
		var bk_inc: float = floor(bank * 0.02)
		var total: float = co_inc + hm_inc + bk_inc
		if total > 0:
			money += total
			save_game()
			emit_signal("state_changed")
			emit_signal("toast", "💵 أرباح تلقائية: +%d ج.م" % int(total))

func buy_or_equip_vehicle(id: String) -> void:
	var v: Dictionary = Catalog.get_vehicle(id)
	if id in owned_vehicles:
		current_vehicle = id
		paint_color = v["color"]
		save_game()
		emit_signal("state_changed")
		emit_signal("toast", "✅ ركبت: %s" % v["name"])
		return
	if money < v["price"]:
		emit_signal("toast", "فلوسك مش كفاية! محتاج %d ج.م" % int(v["price"] - money))
		return
	money -= v["price"]
	owned_vehicles.append(id)
	current_vehicle = id
	paint_color = v["color"]
	save_game()
	emit_signal("state_changed")
	emit_signal("toast", "🎉 مبروك! اشتريت %s" % v["name"])

func set_job(job_id: String) -> void:
	current_job = job_id
	var j: Dictionary = Catalog.get_job(job_id)
	save_game()
	emit_signal("state_changed")
	emit_signal("toast", "%s وظيفتك الآن: %s" % [j["icon"], j["name"]])

func complete_job_trip(distance_km: float) -> void:
	var j: Dictionary = Catalog.get_job(current_job)
	var reward := int((j["base"] + distance_km * 12.0) * j["mult"])
	money += reward
	save_game()
	emit_signal("state_changed")
	emit_signal("toast", "💰 استلمت +%d ج.م من شغل %s" % [reward, j["name"]])

func buy_property(prop_id: String, city_name: String) -> void:
	for p in Catalog.PROPERTIES:
		if p["id"] == prop_id:
			if money < p["price"]:
				emit_signal("toast", "فلوسك مش كفاية للعقار ده!")
				return
			money -= p["price"]
			owned_homes.append({"name": "%s · %s" % [p["name"], city_name], "city": city_name, "income": p["income"]})
			save_game()
			emit_signal("state_changed")
			emit_signal("toast", "🏠 مبروك! اشتريت %s في %s" % [p["name"], city_name])
			return

func buy_company(co_id: String) -> void:
	if co_id in owned_companies:
		return
	for c in Catalog.COMPANIES:
		if c["id"] == co_id:
			if money < c["price"]:
				emit_signal("toast", "فلوسك مش كفاية للشركة دي!")
				return
			money -= c["price"]
			owned_companies.append(co_id)
			save_game()
			emit_signal("state_changed")
			emit_signal("toast", "🏢 مبروك! امتلكت %s" % c["name"])
			return

func refuel_or_charge() -> void:
	if fuel >= 99.0:
		emit_signal("toast", "التانك / البطارية مليانة بالفعل!")
		return
	if money < 150.0:
		emit_signal("toast", "محتاج 150 ج.م للتفويل/الشحن")
		return
	money -= 150.0
	fuel = 100.0
	save_game()
	emit_signal("state_changed")
	emit_signal("toast", "⛽ تم التفويل/الشحن 100%!")

func repair_vehicle() -> void:
	if health >= 99.0:
		emit_signal("toast", "العربية سليمة 100%!")
		return
	if money < 200.0:
		emit_signal("toast", "محتاج 200 ج.م للإصلاح")
		return
	money -= 200.0
	health = 100.0
	save_game()
	emit_signal("state_changed")
	emit_signal("toast", "🔧 تم إصلاح العربية بالكامل!")

func upgrade_stat(stat: String) -> void:
	var lvl: int = int(upgrades.get(stat, 0))
	if lvl >= 5:
		return
	var cost := 2000 * (lvl + 1)
	if money < cost:
		emit_signal("toast", "محتاج %d ج.م للتطوير" % cost)
		return
	money -= cost
	upgrades[stat] = lvl + 1
	save_game()
	emit_signal("state_changed")
	emit_signal("toast", "🚀 اتطور %s للمستوى %d" % [stat, lvl + 1])

func deposit(amt: float) -> void:
	if money >= amt:
		money -= amt
		bank += amt
		save_game()
		emit_signal("state_changed")
		emit_signal("toast", "🏦 تم إيداع %d ج.م" % int(amt))

func take_loan(amt: float) -> void:
	if loan + amt <= 50000.0:
		loan += amt
		money += amt
		save_game()
		emit_signal("state_changed")
		emit_signal("toast", "💳 تم صرف قرض %d ج.م" % int(amt))

func save_game() -> void:
	var data := {
		"money": money, "bank": bank, "loan": loan,
		"current_vehicle": current_vehicle, "current_job": current_job,
		"owned_vehicles": owned_vehicles, "owned_companies": owned_companies,
		"owned_homes": owned_homes, "upgrades": upgrades,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	money = float(parsed.get("money", 1500.0))
	bank = float(parsed.get("bank", 0.0))
	loan = float(parsed.get("loan", 0.0))
	current_vehicle = str(parsed.get("current_vehicle", "toktok"))
	current_job = str(parsed.get("current_job", "taxi"))
	upgrades = parsed.get("upgrades", upgrades)
