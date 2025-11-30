# ResultsPage.gd (النسخة النهائية والمخصصة لهيكل المشهد الخاص بك)
extends Control

# =============================================================================
# 1. NODE REFERENCES (مطابقة تمامًا لهيكل المشهد في الصور)
# =============================================================================
@onready var title_label: Label = $VB/TitleLabel
@onready var motivational_label: Label = $VB/MotivationalLabel
@onready var badges_grid: GridContainer = $VB/BadgesGrid

@onready var wpm_label: Label = $M/VB/WpmLabel
@onready var wpm_progress_bar: ProgressBar = $M/VB/WpmProgressBar
@onready var accuracy_label: Label = $M/VB/AccuracyLabel
@onready var accuracy_progress_bar: ProgressBar = $M/VB/AccuracyProgressBar
@onready var time_label: Label = $M/VB/TimeLabel
@onready var errors_label: Label = $M/VB/ErrorsLabel
@onready var weak_points_label: RichTextLabel = $M/VB/WeakPointsLabel

@onready var feather_container: HBoxContainer = $M/VB/FeatherRatingContainer

@onready var retry_button: Button = $FinishButtons/RetryButton
@onready var home_button: Button = $FinishButtons/HomeButton
@onready var enter_level_button: Button = $FinishButtons/EnterLevelButton
@onready var next_lesson_button: Button = $FinishButtons/NextLessonButton

@onready var celebration_particles: CPUParticles2D = $CelebrationParticles

# =============================================================================
# 2. PRELOAD & STATE VARIABLES
# =============================================================================
#const FEATHER_FULL = preload("res://icons/resha.png") # <--- تأكد من صحة هذا المسار
#const FEATHER_EMPTY = preload("res://icons/shadow.png") # <--- تأكد من صحة هذا المسار

const MOTIVATIONAL_QUOTES = [
	"Great effort! Every key press is a step forward.",
	"Progress, not perfection. You're doing great!",
	"Your speed is improving! Keep it up.",
	"Fantastic accuracy! Your focus is impressive.",
	"Another lesson down. You're building a great habit!",
]

var results: Dictionary
var next_lesson_data: Dictionary
var is_entry_test: bool = false
# =============================================================================
# 3. GODOT LIFECYCLE & CONNECTIONS
# =============================================================================
func _ready() -> void:
	if not CurrentSession.last_results.is_empty():
		# المصدر هو درس عادي
		print("ResultsPage: Loading data from CurrentSession.")
		results = CurrentSession.last_results
		is_entry_test = false
	elif not TestSession.last_results.is_empty():
		# المصدر هو اختبار دخول
		print("ResultsPage: Loading data from TestSession.")
		results = TestSession.last_results
		is_entry_test = true
	else:
		# لا توجد بيانات على الإطلاق
		printerr("ERROR: No results data found in TestSession OR CurrentSession. Returning to home.")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
		return
		
	print("ResultsPage: Starting animation with results: ", results)
	# ربط إشارات الأزرار
	retry_button.pressed.connect(_on_retry_pressed)
	home_button.pressed.connect(_on_home_pressed)
	enter_level_button.pressed.connect(_on_enter_level_pressed)
	next_lesson_button.pressed.connect(_on_next_lesson_pressed)

	# إخفاء جميع أزرار التنقل في البداية
	enter_level_button.visible = false
	next_lesson_button.visible = false
	retry_button.visible = false
	home_button.visible = false
	
	# إخفاء العناصر التي ستظهر لاحقًا
	badges_grid.visible = false
	motivational_label.text = ""

	# ابدأ الأنيميشن وعرض النتائج
	animate_all_results()

# =============================================================================
# 4. CORE ANIMATION & DISPLAY LOGIC
# =============================================================================
func animate_all_results():
	var wpm = results.get("wpm", 0)
	var accuracy_percent = results.get("accuracy", 0.0) * 100.0
	var time_string = results.get("time_string", "0:00")
	var errors = results.get("errors", 0)
	var weak_points_data = results.get("weak_points", [])
	display_weak_points(weak_points_data)
	var goals = results.get("goals", {})
	var wpm_target = goals.get("wpm_target", 10)
	var accuracy_target = goals.get("accuracy_target", 80)

	var wpm_percent = float(wpm) / wpm_target * 100.0
	
	var lesson_name = results.get("lesson_name", "Test Results")
	title_label.text = lesson_name
	# تهيئة الليبلات قبل الأنيميشن
	wpm_label.text = "WPM (%d): 0" % wpm_target
	accuracy_label.text = "Accuracy (%d%%): 0%%" % accuracy_target
	time_label.text = "Time: %s" % time_string
	errors_label.text = "Mistakes: %d" % errors
	# أنيميشن عداد الأرقام وأشرطة التقدم
	var main_tween = create_tween().set_parallel()
	main_tween.tween_method(update_wpm_display.bind(wpm_target), 0, wpm, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	main_tween.tween_property(wpm_progress_bar, "value", wpm_percent, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	main_tween.tween_method(update_accuracy_display.bind(accuracy_target), 0, accuracy_percent, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	main_tween.tween_property(accuracy_progress_bar, "value", accuracy_percent, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# انتظر انتهاء الأنيميشن الرئيسي قبل إظهار باقي العناصر
	await main_tween.finished
# أولاً، تحقق مما إذا كان الاختبار ناجحًا
	var was_successful = check_if_test_was_successful()
# عرض العناصر الإضافية بعد انتهاء الأنيميشن
	motivational_label.text = MOTIVATIONAL_QUOTES.pick_random()
	display_feather_rating(wpm, accuracy_percent)
# شغل الاحتفالات إذا كان الاختبار ناجحًا
	if was_successful:
		celebration_particles.emitting = true
# أخيرًا، قم بإعداد أزرار التنقل
# مرر النتيجة لتجنب إعادة حسابها مرة أخرى
	setup_navigation_buttons(was_successful) 

# =============================================================================
# 5. NAVIGATION LOGIC
# =============================================================================

func check_if_test_was_successful() -> bool:
	# الحالة الأولى: اختبار دخول
	if is_entry_test:
		print("ResultsPage: Checking success for an Entry Test.")
		var conditions = TestSession.success_conditions
		var player_results = TestSession.last_results
		
		if conditions.is_empty():
			print("ResultsPage: No success conditions for this test, assuming success.")
			return true # إذا لم تكن هناك شروط، اعتبره ناجحًا
		
		for key in conditions:
			if not player_results.has(key):
				print("Condition check failed: Player result for '", key, "' is missing.")
				return false
			
			if player_results[key] < conditions[key]:
				print("Condition check failed: For '", key, "', got ", player_results[key], " but needed ", conditions[key])
				return false
		
		print("All conditions met. Test successful!")
		return true

	# الحالة الثانية والثالثة: درس عادي أو مخصص
	else:
		# تحقق مما إذا كان الدرس مخصصًا (ليس له أهداف)
		if results.get("is_custom", false):
			print("ResultsPage: This is a Custom Lesson, always considered successful for navigation.")
			return true # الدروس المخصصة ناجحة دائمًا (لا يوجد "درس تالٍ" لها)
			
		# هذا درس عادي، تحقق من أهدافه
		print("ResultsPage: Checking success for a standard lesson.")
		var goals = results.get("goals", {})
		
		if goals.is_empty():
			print("ResultsPage: No goals found for this lesson, assuming success.")
			return true # إذا لم تكن هناك أهداف، اعتبره ناجحًا
			
		var wpm_target = goals.get("wpm_target", 0)
		# حول النسبة المئوية للهدف إلى float (مثال: 90 -> 0.90)
		var accuracy_target_float = goals.get("accuracy_target", 0.0) / 100.0

		# تحقق من الأهداف
		var wpm_met = results.get("wpm", 0) >= wpm_target
		var accuracy_met = results.get("accuracy", 0.0) >= accuracy_target_float

		if wpm_met and accuracy_met:
			print("ResultsPage: Lesson goals met! (WPM & Accuracy)")
			return true
		else:
			print("ResultsPage: Lesson goals NOT met. WPM Met: ", wpm_met, ", Accuracy Met: ", accuracy_met)
			return false

func setup_navigation_buttons(was_successful: bool):
	retry_button.visible = true
	home_button.visible = true
	
	if is_entry_test:
		# سلوك اختبار الدخول (يبقى كما هو)
		enter_level_button.visible = was_successful
		next_lesson_button.visible = false # تأكد من إخفائه هنا
		if was_successful:
			print("ResultsPage: Entry test successful! Unlocking level:", TestSession.level_tested)
			PlayerProgress.unlock_level(TestSession.level_tested) 
			enter_level_button.grab_focus()
		else:
			retry_button.grab_focus()
	else:
		# سلوك الدرس العادي (المنطق الجديد)
		enter_level_button.visible = false # تأكد من إخفائه هنا
		
		if was_successful:
			# ابحث عن الدرس التالي
			var current_lesson_id = results.get("id", "")
			next_lesson_data = DataManager.get_next_lesson_data(current_lesson_id)
			# أظهر الزر فقط إذا وجدنا درسًا تاليًا
			if not next_lesson_data.is_empty():
				next_lesson_button.visible = true
				next_lesson_button.grab_focus()
			else:
				# هذا آخر درس، لا تظهر الزر وركز على زر الرئيسية
				next_lesson_button.visible = false
				home_button.grab_focus()
		else:
			# لم ينجح في الدرس، لا تظهر زر التالي
			next_lesson_button.visible = false
			retry_button.grab_focus()
	
# =============================================================================
# 6. BUTTON HANDLERS
# =============================================================================
func _on_enter_level_pressed():
	# عند الضغط على "دخول المستوى"، انتقل إلى مركز المستوى
	CurrentSession.selected_level = TestSession.level_tested
	get_tree().change_scene_to_file("res://scenes/LevelHub.tscn")
	clear_session_data()

func _on_next_lesson_pressed():
	print("ResultsPage: 'Next Lesson' pressed. Loading lesson '", next_lesson_data.id, "'")
	# الخطوة 1 (القديمة): قم بتنظيف البيانات القديمة أولاً
	clear_session_data()
	# الخطوة 2 (الجديدة): قم بتحديث بيانات الدرس المحدد في CurrentSession
	CurrentSession.selected_lesson_data = next_lesson_data
	# الخطوة 3 (الجديدة): أعد تحميل مشهد الدرس، الذي سيقرأ البيانات الجديدة
	get_tree().change_scene_to_file("res://scenes/LessonScene.tscn")
	
func _on_retry_pressed():
	# أعد تشغيل مشهد الاختبار الصحيح
	if is_entry_test:
		# إعادة محاولة اختبار الدخول
		var scene_path = "res://scenes/entry_tests/level_%s_test.tscn" % TestSession.level_tested
		if ResourceLoader.exists(scene_path):
			get_tree().change_scene_to_file(scene_path)
		else:
			_on_home_pressed()
	else:
		# إعادة محاولة الدرس العادي (العودة إلى مشهد الدرس)
		get_tree().change_scene_to_file("res://scenes/LessonScene.tscn")
	# تنظيف البيانات بعد اتخاذ القرار
	
func _on_home_pressed():
	# العودة إلى القائمة الرئيسية
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	clear_session_data()

# =============================================================================
# 7. HELPER FUNCTIONS
# =============================================================================
func display_weak_points(weak_points: Array):
	# تأكد من أن RichTextLabel يستخدم BBCode
	weak_points_label.bbcode_enabled = true
	
	if weak_points.is_empty():
		weak_points_label.text = "[center]No specific weak points detected. Great job![/center]"
		return
	# بناء النص المنسق
	var bbcode_text = "Slowest Keys\n"
	for point in weak_points:
		var character = point.get("character", "?")
		var avg_time_ms = point.get("avg_time_ms", 0.0)
		var count = point.get("count", 0)
		# 2. تسمية الأحرف الخاصة
		match character:
			" ":
				character = "Space"
			"\n":
				character = "Enter"
			"\t":
				character = "Tab"
		
		var time_in_seconds = avg_time_ms / 1000.0
		var time_string = ""
		# 3. تلوين الوقت البطيء باللون البرتقالي
		if time_in_seconds >= 1.0:
			# استخدم BBCode لتلوين النص
			time_string = "[color=orange]%.2fs[/color]" % time_in_seconds
		else:
			time_string = "%.2fs" % time_in_seconds
		# 4. بناء السطر بالشكل الجديد المطلوب
		bbcode_text += "• %s -- Avg --> %s (%dx)\n" % [character, time_string, count]
	weak_points_label.text = bbcode_text

func update_wpm_display(value: float, target: int):
	wpm_label.text = "WPM (%d): %d" % [target, int(value)]

func update_accuracy_display(value: float, target: int):
	accuracy_label.text = "Accuracy (%d%%): %d%%" % [target, int(value)]

func display_feather_rating(wpm: int, accuracy: float):
	var rating = 0
	if accuracy >= 75.0:
		rating = 1
		if accuracy >= 82.0: rating += 1
		if accuracy >= 90.0: rating += 1
		if wpm >= 20: rating += 1
		if wpm >= 20 and accuracy >= 95.0: rating += 1
	rating = min(rating, 5)
	
func clear_session_data():
	if is_entry_test:
		print("ResultsPage: Clearing TestSession data.")
		TestSession.clear()
	else:
		print("ResultsPage: Clearing CurrentSession lesson results.")
		CurrentSession.clear_last_results()
		# للتحضير للدرس القادم
		if results.get("is_custom", false):
			print("ResultsPage: Clearing custom lesson data source.")
			CurrentSession.clear_custom_lesson()
		else:
			print("ResultsPage: Clearing selected lesson data source.")
			CurrentSession.clear_selected_lesson()
		
		
	#var feathers = feather_container.get_children()
	#for i in range(feathers.size()):
#		if i < rating:
#			feathers[i].texture = FEATHER_FULL
#		else:
#			feathers[i].texture = FEATHER_EMPTY
