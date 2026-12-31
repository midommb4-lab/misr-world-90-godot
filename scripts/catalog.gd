extends Node
## كتالوج عالمي للعربيات والموتسيكلات (أسماء معدّلة لحقوق الشركات) + الوظائف + العقارات + الشركات + التعديلات

const VEHICLES: Array[Dictionary] = [
	{"id": "toktok", "name": "توك توك تيربو", "brand": "باجاچي", "type": "tuk", "price": 0, "vmax": 95, "engine": 180.0, "color": Color("#2f8f4e"), "fuel": "gas"},
	{"id": "vespa", "name": "فيسپا كلاسيك", "brand": "پياچيو", "type": "bike", "price": 1800, "vmax": 115, "engine": 210.0, "color": Color("#e63946"), "fuel": "gas"},
	{"id": "alex", "name": "تاكسي إسكندرية", "brand": "لاداكس", "type": "sedan", "price": 3500, "vmax": 165, "engine": 260.0, "color": Color("#f2b705"), "fuel": "gas"},
	{"id": "cairo", "name": "تاكسي القاهرة", "brand": "هيونداك", "type": "sedan", "price": 3800, "vmax": 162, "engine": 255.0, "color": Color("#f4f4f1"), "fuel": "gas"},
	{"id": "boxer", "name": "باچاچ بوكسر X", "brand": "باجاچي", "type": "bike", "price": 4200, "vmax": 137, "engine": 240.0, "color": Color("#1d4ed8"), "fuel": "gas"},
	{"id": "corolla", "name": "تويتا كورولا GT", "brand": "تويتا", "type": "sedan", "price": 9500, "vmax": 180, "engine": 290.0, "color": Color("#dbeafe"), "fuel": "gas"},
	{"id": "civic", "name": "هوندا سيڤك R", "brand": "هونداكس", "type": "sport", "price": 14500, "vmax": 205, "engine": 330.0, "color": Color("#f8fafc"), "fuel": "gas"},
	{"id": "micro", "name": "ميكروباص خط ٧", "brand": "تويتا ڤان", "type": "van", "price": 16000, "vmax": 145, "engine": 280.0, "color": Color("#e2e8f0"), "fuel": "gas"},
	{"id": "cbr", "name": "هوندا CBR-650", "brand": "هونداكس", "type": "bike", "price": 22000, "vmax": 230, "engine": 380.0, "color": Color("#ef4444"), "fuel": "gas"},
	{"id": "harley", "name": "هارلي كروزر 883", "brand": "هارليز", "type": "bike", "price": 28000, "vmax": 195, "engine": 340.0, "color": Color("#1f2937"), "fuel": "gas"},
	{"id": "jeep", "name": "جيب رانچلر", "brand": "جيپكس", "type": "jeep", "price": 32000, "vmax": 190, "engine": 345.0, "color": Color("#c9a66b"), "fuel": "gas"},
	{"id": "r1", "name": "ياماه R1-M", "brand": "ياماهاكس", "type": "bike", "price": 46000, "vmax": 285, "engine": 450.0, "color": Color("#2563eb"), "fuel": "gas"},
	{"id": "m3", "name": "بي إم إم M3-CS", "brand": "بي إم إم", "type": "sport", "price": 48000, "vmax": 265, "engine": 420.0, "color": Color("#0284c7"), "fuel": "gas"},
	{"id": "challenger", "name": "دودچ تشالينجر SRT", "brand": "دودچز", "type": "sport", "price": 54000, "vmax": 275, "engine": 440.0, "color": Color("#f97316"), "fuel": "gas"},
	{"id": "mustang", "name": "فورد موستانك GT", "brand": "فورديك", "type": "sport", "price": 56000, "vmax": 270, "engine": 430.0, "color": Color("#1d4ed8"), "fuel": "gas"},
	{"id": "model3", "name": "تيسلا موديل S-E", "brand": "تيسلار", "type": "sport", "price": 58000, "vmax": 260, "engine": 460.0, "color": Color("#e2e8f0"), "fuel": "ev"},
	{"id": "supra", "name": "تويتا سوبرا MK-X", "brand": "تويتا", "type": "sport", "price": 62000, "vmax": 278, "engine": 445.0, "color": Color("#ef4444"), "fuel": "gas"},
	{"id": "ducati", "name": "دوكاتي پانيگال V4", "brand": "دوكاتو", "type": "bike", "price": 68000, "vmax": 300, "engine": 490.0, "color": Color("#b91c1c"), "fuel": "gas"},
	{"id": "gclass", "name": "مرسيديز G-630", "brand": "مرسيديز", "type": "jeep", "price": 85000, "vmax": 235, "engine": 425.0, "color": Color("#111827"), "fuel": "gas"},
	{"id": "gtr", "name": "نيسان GTR-35X", "brand": "نيسار", "type": "sport", "price": 88000, "vmax": 305, "engine": 500.0, "color": Color("#94a3b8"), "fuel": "gas"},
	{"id": "h2r", "name": "كاوازاكي نينچا H2R", "brand": "كاوازاكس", "type": "bike", "price": 95000, "vmax": 340, "engine": 550.0, "color": Color("#10b981"), "fuel": "gas"},
	{"id": "porsche", "name": "بورش 911T GT", "brand": "بورشيك", "type": "sport", "price": 115000, "vmax": 312, "engine": 515.0, "color": Color("#eab308"), "fuel": "gas"},
	{"id": "urus", "name": "لامبورجو يوروس X", "brand": "لامبورجو", "type": "jeep", "price": 145000, "vmax": 290, "engine": 510.0, "color": Color("#facc15"), "fuel": "gas"},
	{"id": "ferrari", "name": "فراري 488-Pista", "brand": "فرارو", "type": "sport", "price": 175000, "vmax": 330, "engine": 560.0, "color": Color("#c41e2a"), "fuel": "gas"},
	{"id": "lambo", "name": "لامبورجو هوراكان", "brand": "لامبورجو", "type": "sport", "price": 195000, "vmax": 338, "engine": 580.0, "color": Color("#22c55e"), "fuel": "gas"},
	{"id": "mclaren", "name": "ماكلارو 765LT", "brand": "ماكلارو", "type": "sport", "price": 240000, "vmax": 345, "engine": 600.0, "color": Color("#ff6b00"), "fuel": "gas"},
	{"id": "bugatti", "name": "بوجاتو شيرون X", "brand": "بوجاتو", "type": "sport", "price": 420000, "vmax": 420, "engine": 720.0, "color": Color("#1e3a8a"), "fuel": "gas"},
]

const JOBS: Array[Dictionary] = [
	{"id": "taxi", "name": "سواق تاكسي", "icon": "🚕", "mult": 1.0, "base": 25},
	{"id": "delivery", "name": "دليفري / توصيل", "icon": "📦", "mult": 1.35, "base": 40},
	{"id": "cargo", "name": "نقل بضائع", "icon": "🚚", "mult": 1.85, "base": 75},
	{"id": "ambulance", "name": "إسعاف وطوارئ", "icon": "🚑", "mult": 2.1, "base": 95},
	{"id": "police", "name": "شرطة ومطاردة", "icon": "👮", "mult": 2.35, "base": 120},
	{"id": "vip", "name": "سواق VIP", "icon": "💼", "mult": 2.8, "base": 160},
]

const PROPERTIES: Array[Dictionary] = [
	{"id": "apt", "name": "شقة مودرن", "icon": "🏢", "price": 25000, "income": 40},
	{"id": "house", "name": "بيت مستقل", "icon": "🏠", "price": 75000, "income": 120},
	{"id": "villa", "name": "فيلا فاخرة", "icon": "🏡", "price": 220000, "income": 340},
	{"id": "palace", "name": "قصر ملكي", "icon": "🏰", "price": 750000, "income": 1200},
]

const CITIES: Array[String] = [
	"القاهرة", "الجيزة", "الإسكندرية", "الأقصر", "أسوان",
	"شرم الشيخ", "الغردقة", "بورسعيد", "الإسماعيلية", "السويس",
	"المنصورة", "طنطا", "أسيوط", "المنيا", "مرسى مطروح", "سيوة",
]

const COMPANIES: Array[Dictionary] = [
	{"id": "coffee", "name": "كافيه كورنيش", "icon": "☕", "price": 15000, "income": 25},
	{"id": "garage_co", "name": "مركز صيانة وتعديل", "icon": "🔧", "price": 45000, "income": 75},
	{"id": "delivery_co", "name": "شركة شحن ودليفري", "icon": "🚚", "price": 95000, "income": 160},
	{"id": "station_co", "name": "سلسلة محطات بنزين", "icon": "⛽", "price": 180000, "income": 310},
	{"id": "hotel_co", "name": "فندق سياحي 5 نجوم", "icon": "🏨", "price": 420000, "income": 720},
	{"id": "tech_co", "name": "شركة برمجيات وذكاء", "icon": "💻", "price": 850000, "income": 1500},
]

func get_vehicle(id: String) -> Dictionary:
	for v in VEHICLES:
		if v["id"] == id:
			return v
	return VEHICLES[0]

func get_job(id: String) -> Dictionary:
	for j in JOBS:
		if j["id"] == id:
			return j
	return JOBS[0]
