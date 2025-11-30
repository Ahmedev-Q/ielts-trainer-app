# BaseLessonButton.gd

extends Button

#=============================================================================
# 1. SIGNALS (المخرجات)
#=============================================================================
# إشارة يتم إرسالها عند الضغط على الزر، مع إرفاق ID الدرس.
signal lesson_selected(lesson_id: String)

#=============================================================================
# 2. EXPORTED VARIABLES (متغيرات قابلة للتعديل من المحرر)
#=============================================================================
# هذا هو ID الدرس الذي سيمثله هذا الزر (e.g., "1-1", "1-2").
# سنقوم بتعيينه لكل زر موروث في محرر Godot.
@export var lesson_id: String = ""

#=============================================================================
# 3. GODOT LIFECYCLE
#=============================================================================
func _ready():
	# ربط إشارة "pressed" الخاصة بالزر بدالة خاصة بنا.
	self.pressed.connect(_on_pressed)

	# (اختياري ولكن موصى به) تحديث نص الزر تلقائيًا
	if not lesson_id.is_empty():
		# جلب بيانات الدرس من المدير العام
		var lesson_data = DataManager.get_lesson_by_id(lesson_id)
		if not lesson_data.is_empty():
			# تحديث نص الزر ليعرض عنوان الدرس
			self.text = lesson_data.title
		else:
			printerr("BaseLessonButton: Could not find lesson data for ID: ", lesson_id)
			self.text = "Error: Invalid ID"
			self.disabled = true # تعطيل الزر إذا كان ID خاطئًا

#=============================================================================
# 4. SIGNAL HANDLERS
#=============================================================================
func _on_pressed():
	# عند الضغط على الزر، أرسل إشارتنا المخصصة مع ID الدرس.
	if not lesson_id.is_empty() and not self.disabled:
		lesson_selected.emit(lesson_id)
