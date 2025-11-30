# MapNodeButton.gd
class_name MapNodeButton
extends Control

signal node_pressed(node_data: Dictionary)

# سنقوم بتعبئة هذا القاموس من الكود الرئيسي
var node_data: Dictionary

# مراجع العقد
@onready var node_texture: TextureRect = $NodeTexture
@onready var icon_texture: TextureRect = $IconTexture
@onready var node_button: Button = $NodeButton
@onready var node_title: Label = $NodeTitle
@onready var lock_icon: TextureRect = $LockIcon

# قاموس لربط نوع الأيقونة بمسار الصورة
const ICONS = {
	"reading": preload("res://assets/images/٥.png"),
	"typing": preload("res://assets/images/٢.png"),
	"quiz": preload("res://assets/images/٣.png"),
	"video": preload("res://assets/images/٤.png"),
	"boss": preload("res://assets/images/١.png"),
	"default": preload("res://assets/images/٦.png")
}

func _ready():
	# نتأكد من وجود الزر الرئيسي ونربط إشارته
	if node_button != null:
		node_button.pressed.connect(_on_pressed)
	else:
		printerr("FATAL ERROR in MapNodeButton: NodeButton not found. Cannot proceed.")

# --- الدالة المحورية مع تعديل جوهري ---
func setup(data: Dictionary):
	self.node_data = data
	
	# --- الوصول المباشر والآمن للعقد ---
	# بدلاً من استخدام متغيرات @onready، نستخدم get_node() هنا
	# هذا يضمن أننا نبحث عن العقدة بعد أن تم إضافة الزر إلى الشجرة الرئيسية
	
	# بدلاً من الاعتماد على @onready، ابحث عن الزر هنا مباشرة
	node_button = get_node_or_null("NodeButton")
	# تحقق أمني مهم جداً
	if node_button == null:
		printerr("MapNodeButton SETUP ERROR: Could not find 'NodeButton'.")
		return
	# --------------------
	var title_label = get_node_or_null("NodeTitle") as Label
	var icon_tex = get_node_or_null("IconTexture") as TextureRect
	
	# فحص أمان للتأكد من أننا وجدنا العقد
	if title_label == null:
		printerr("SETUP ERROR: Could not find 'NodeTitle' Label.")
		return
		
	if icon_tex == null:
		printerr("SETUP ERROR: Could not find 'IconTexture' TextureRect.")
		return

	# الآن فقط، وبعد أن تأكدنا من وجودهم، نستخدمهم
	title_label.text = node_data.get("node_id", "N/A")
	
	var icon_type = node_data.get("icon", "default")
	if ICONS.has(icon_type):
		icon_tex.texture = ICONS[icon_type]
	else:
		icon_tex.texture = ICONS["default"]

	# --- الجزء الجديد: تطبيق حالة القفل ---
	var is_locked = node_data.get("is_locked", false)
	# عطّل الزر إذا كانت المرحلة مقفولة
	node_button.disabled = is_locked # الآن هذا السطر سيعمل بأمان
	if is_locked:
		self.modulate = Color(0.5, 0.5, 0.5, 0.8)
		# إذا كان لديك أيقونة قفل، يمكنك إظهارها هنا
		lock_icon = get_node_or_null("LockIcon")
		if lock_icon: lock_icon.visible = true
	else:
		self.modulate = Color.WHITE
		lock_icon = get_node_or_null("LockIcon")
		if lock_icon: lock_icon.visible = false

func _on_pressed():
	# إرسال جميع بيانات المرحلة عند الضغط
	node_pressed.emit(node_data)
