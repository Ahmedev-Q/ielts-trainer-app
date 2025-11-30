# MainMenu.gd
extends Control

# اسحب حاوية الأزرار إلى هنا من المحرر، أو استخدم المسار.
@onready var levels_container = $LevelsContainer
@onready var version_label = $VersionLabel
@onready var confirmation = $Confirmation
# --- مراجع جديدة لنظام الدرس المخصص ---
@onready var custom_lesson_box: HBoxContainer = $CustomLessonBox
@onready var toggle_button: Button = $CustomLessonBox/ToggleButton
@onready var select_chars_button: Button = $CustomLessonBox/SelectCharsButton
@onready var paste_text_button: Button = $CustomLessonBox/PasteTextButton

var is_custom_open = false
const ANIMATION_DURATION = 0.4 # مدة الأنيميشن بالثواني
var box_original_width: float

func _ready():
	# المرور على جميع الأزرار وربطها بنفس الدالة.
	var level_number = 1
	for button in levels_container.get_children():
		if button is Button:
			# نمرر رقم المستوى مع الإشارة.
			button.pressed.connect(_on_level_button_pressed.bind(level_number))
			# تحقق من حالة القفل من نظام الحفظ
			if PlayerProgress.is_level_unlocked(level_number):
				button.modulate = Color.WHITE # اللون الطبيعي
				# (يمكننا تغيير لونه هنا أيضًا لجعله يبدو مقفلاً)
			else:
				button.modulate = Color(0.5, 0.5, 0.5) # اللون الرمادي
				
			level_number += 1
			
	
	# ربط الزر الرئيسي
	toggle_button.pressed.connect(_on_toggle_button_pressed)
	paste_text_button.pressed.connect(_on_paste_text_button_pressed)
	select_chars_button.pressed.connect(_on_select_chars_button_pressed)
	# نستخدم size_flags_stretch_ratio مباشرة
	toggle_button.size_flags_stretch_ratio = 1.0
	select_chars_button.size_flags_stretch_ratio = 0.0
	paste_text_button.size_flags_stretch_ratio = 0.0
	# إخفاء النصوص في البداية
	select_chars_button.text = ""
	paste_text_button.text = ""
	# تخزين العرض الأصلي للحاوية
	box_original_width = custom_lesson_box.size.x
	
	# جلب نسخة التطبيق من إعدادات المشروع وعرضها.
	version_label.text = "v" + ProjectSettings.get_setting("application/config/version") + " - Pre Alpha"

func _on_level_button_pressed(level: int):
	if PlayerProgress.is_level_unlocked(level):
		CurrentSession.selected_level = level
		get_tree().change_scene_to_file("res://scenes/LevelHub.tscn")
	else:
		var message = "You need to pass the entry test to unlock Level %s. Do you want to start the test now?" % level
		confirmation.show_for_level_test(message, level)

func _on_toggle_button_pressed():
	# تعطيل الزر فورًا لمنع الضغطات المتكررة
	toggle_button.disabled = true
	
	is_custom_open = not is_custom_open
	
	# إنشاء Tween وتشغيله بالتوازي
	var tween = create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	if is_custom_open:
		# --- حالة الفتح ---
		
		# === التعديل 2: تغيير النصوص فورًا ===
		toggle_button.text = "X"
		select_chars_button.text = "Chars"
		paste_text_button.text = "Paste"
		# ======================================
		
		select_chars_button.disabled = false
		paste_text_button.disabled = false
		
		# الأنيميشن المتوازي:
		tween.tween_property(select_chars_button, "size_flags_stretch_ratio", 0.4, ANIMATION_DURATION)
		tween.tween_property(paste_text_button, "size_flags_stretch_ratio", 0.4, ANIMATION_DURATION)
		tween.tween_property(toggle_button, "size_flags_stretch_ratio", 0.1, ANIMATION_DURATION)
		tween.tween_property(custom_lesson_box, "custom_minimum_size:x", box_original_width + 250, ANIMATION_DURATION)
		
		# انتظر انتهاء الأنيميشن
		await tween.finished
		
		# أضف التلميحات بعد انتهاء الأنيميشن (هذا أفضل لتجربة المستخدم)
		select_chars_button.tooltip_text = "Train on specific characters"
		paste_text_button.tooltip_text = "Train on your own text"
		
	else:
		# --- حالة الإغلاق ---

		# === التعديل 1: تغيير النص فورًا ===
		toggle_button.text = "Custom Lesson"
		# ======================================
		
		# إخفاء النصوص والتلميحات فورًا
		select_chars_button.text = ""
		paste_text_button.text = ""
		select_chars_button.tooltip_text = ""
		paste_text_button.tooltip_text = ""
		
		# الأنيميشن العكسي المتوازي:
		tween.tween_property(toggle_button, "size_flags_stretch_ratio", 1.0, ANIMATION_DURATION)
		tween.tween_property(select_chars_button, "size_flags_stretch_ratio", 0.0, ANIMATION_DURATION)
		tween.tween_property(paste_text_button, "size_flags_stretch_ratio", 0.0, ANIMATION_DURATION)
		tween.tween_property(custom_lesson_box, "custom_minimum_size:x", box_original_width, ANIMATION_DURATION)

		# انتظر انتهاء الأنيميشن
		await tween.finished
		
		# عطّل الأزرار بعد انتهاء الأنيميشن
		select_chars_button.disabled = true
		paste_text_button.disabled = true

	# أعد تفعيل الزر بعد انتهاء كل شيء
	toggle_button.disabled = false

func _on_paste_text_button_pressed():
	get_tree().change_scene_to_file("res://scenes/custom_lessons/PasteLessonScene.tscn")

func _on_select_chars_button_pressed():
	get_tree().change_scene_to_file("res://scenes/custom_lessons/CharsLessonScene.tscn")

	
