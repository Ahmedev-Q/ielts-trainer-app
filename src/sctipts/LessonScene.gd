# LessonScene.gd
# المايسترو: يدير دورة حياة الدرس ويربط بين جميع المكونات.
extends Control

var current_lesson_name: String = "Lesson" 
var current_lesson_id: String # متغير جديد للاحتفاظ بالـ ID
#=============================================================================
# 1. NODE REFERENCES
#=============================================================================
@onready var ui_controller: Control = $UI
@onready var typing_engine: Node = $Logic/TypingEngine
@onready var stats_tracker: Node = $Logic/StatsTracker
@onready var input_text_edit: TextEdit = $UI/VB/InputTextEdit # للتركيز فقط

#=============================================================================
# 2. GODOT LIFECYCLE
#=============================================================================
func _ready():
	# 1. ربط الإشارات: هذا هو الجزء الأهم.
	#    نخبر كل مكون بمن يجب أن يستمع إليه.
	stats_tracker.connect_to_engine(typing_engine)
	ui_controller.connect_to_signals(typing_engine, stats_tracker)
	# ربط إشارة انتهاء الاختبار من المتتبع إلى هذا المشهد.
	stats_tracker.test_finished.connect(_on_test_finished)
	
	var lesson_id: String
	var lesson_text = ""
	var lesson_name = ""
	if not CurrentSession.custom_lesson_data.is_empty():
		# إذا كان هناك درس مخصص، استخدمه
		lesson_text = CurrentSession.custom_lesson_data.get("text", "Custom text error.")
		lesson_name = CurrentSession.custom_lesson_data.get("title", "Custom Lesson")
		lesson_id = "custom"
	elif not CurrentSession.selected_lesson_data.is_empty():
		# وإلا، استخدم الدرس العادي
		lesson_text = CurrentSession.selected_lesson_data.get("text", "Lesson text error.")
		lesson_name = CurrentSession.selected_lesson_data.get("title", "Unnamed Lesson")
		lesson_id = CurrentSession.selected_lesson_data.get("id", "")
	else:
		# كحل أخير، استخدم نصًا افتراضيًا
		printerr("LessonScene: No lesson data found! Using default text.")
		lesson_text = "Error: No lesson text was provided."
		lesson_name = "Error"
		lesson_id = "error"
		
	start_new_lesson(lesson_text, lesson_name, lesson_id)
	# 6. التركيز على حقل الإدخال.
	input_text_edit.grab_focus()

func _input(event: InputEvent):
	# تمرير أحداث ضغطات المفاتيح مباشرة إلى محرك الكتابة.
	if event is InputEventKey:
		typing_engine.process_key_input(event)
		# الإصلاح: التحقق من وجود الـ Viewport قبل استخدامه
		var vp = get_viewport()
		if vp:
			vp.set_input_as_handled()

#=============================================================================
# 3. PUBLIC API & CONTROL
#=============================================================================

# دالة لبدء درس جديد.
func start_new_lesson(text: String, l_name: String, id: String):
	# تخزين اسم الدرس في متغير الكلاس لاستخدامه لاحقًا
	current_lesson_name = l_name
	current_lesson_id = id
	# إعادة تعيين جميع المكونات
	typing_engine.reset()
	stats_tracker.reset()
	# إعداد المكونات مع بيانات الدرس الجديد
	typing_engine.start_lesson(text)
	ui_controller.setup_lesson(text)

#=============================================================================
# 4. SIGNAL HANDLERS
#=============================================================================

# يتم استدعاؤها عند استلام إشارة "test_finished" من StatsTracker.
func _on_test_finished(results: Dictionary):
	print("--- LESSON FINISHED ---")
	print("Final WPM: ", results.wpm)
	print("Accuracy: ", results.accuracy * 100.0, "%") 
	print("Errors: ", results.errors)
	print("Slowest Keys: ", results.weak_points)
	results["lesson_name"] = current_lesson_name
	results["id"] = current_lesson_id
	results["is_custom"] = current_lesson_id == "custom"
	
	print("LessonScene: Saving final results to CurrentSession: ", results)
	CurrentSession.last_results = results
	get_tree().change_scene_to_file("res://scenes/ResultsPage.tscn")

func _on_back_button_pressed() -> void:
	CurrentSession.clear_custom_lesson()
	CurrentSession.clear_selected_lesson()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
