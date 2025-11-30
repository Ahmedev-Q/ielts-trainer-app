class_name CharacterButton
extends Button

# --- الإشارة الجديدة: ترسل فقط الحرف الفعلي الذي تم الضغط عليه ---
signal char_toggled(char_toggled: String, is_selected: bool)

@export var character: String = ""
@export var shift_character: String = ""

var current_char = "" # لتخزين الحرف المعروض حاليًا

func _ready():
	current_char = character
	text = current_char
	toggle_mode = true
	pressed.connect(_on_button_pressed)

func _on_button_pressed():
	# نرسل دائمًا الحرف الحالي المعروض وحالة الضغط
	char_toggled.emit(current_char, button_pressed)

# --- الدالة الجديدة والمحورية ---
func set_shift_mode(is_shifted: bool, selected_chars: Dictionary):
	# 1. تحديد الحرف الذي يجب عرضه
	if is_shifted and not shift_character.is_empty():
		current_char = shift_character
	else:
		current_char = character
	text = current_char
	# 2. تحديث حالة الضغط (الاختيار) للزر
	# الزر يكون مضغوطًا إذا كان الحرف الحالي موجودًا في قائمة الاختيارات
	if selected_chars.has(current_char):
		button_pressed = true
	else:
		button_pressed = false

# هذه الدالة تسمح للكود الخارجي بمحاكاة ضغطة زر كاملة
func simulate_press():
	# 1. تغيير حالة الضغط (كأن المستخدم ضغط عليه)
	self.button_pressed = not self.button_pressed
	# 2. استدعاء الدالة التي تتعامل مع هذا التغيير (والتي بدورها ترسل الإشارة)
	# هذا يضمن أن نفس المنطق يتم تطبيقه سواء كان الإدخال من الماوس أو الكيبورد
	_on_button_pressed()
