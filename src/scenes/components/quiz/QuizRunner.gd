# QuizRunner.gd
extends Control

@onready var quiz_title_label: Label = $VB/HeaderPanel/HB/QuizTitleLabel
@onready var progress_label: Label = $VB/HeaderPanel/HB/ProgressLabel
@onready var question_host: Control = $VB/QuestionHost
@onready var next_button: Button = $VB/NextButton

# متغيرات لتخزين بيانات الاختبار وحالة التقدم
var all_quizzes_data: Dictionary
var current_quiz_data: Dictionary
var current_question_index: int = -1
var score: int = 0
var user_answers = []
# قاموس لربط نوع السؤال بمشهد السؤال المقابل
const QUESTION_SCENES = {
	"multiple_choice_text": preload("res://scenes/components/quiz/Question_MultipleChoice.tscn")
	# لاحقاً يمكننا إضافة أنواع أخرى هنا
	# "multiple_choice_audio": preload("res://scenes/components/quiz/Question_Audio.tscn")
}

func _ready():
	next_button.pressed.connect(_on_next_button_pressed)
	
	# 1. تحميل جميع الاختبارات من ملف JSON
	if not load_all_quizzes():
		printerr("QuizRunner: Failed to load quizzes data. Aborting.")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn") # العودة للقائمة الرئيسية عند الخطأ
		return
	# استدعاء دالة start_quiz وتمرير الـ ID لها
	start_quiz(CurrentSession.selected_quiz_id)

# --- دوال الإعداد والتحميل ---

func load_all_quizzes() -> bool:
	var file = FileAccess.open("res://data/json/quizzes.json", FileAccess.READ)
	if not file:
		printerr("File not found: quizzes.json")
		return false
	
	var json_data = JSON.parse_string(file.get_as_text())
	if json_data == null:
		printerr("Error parsing quizzes.json")
		return false
		
	all_quizzes_data = json_data
	return true

func start_quiz(quiz_id_from_session: String):
	# التحقق من أن الـ ID ليس فارغاً
	if quiz_id_from_session.is_empty():
		printerr("QuizRunner: No quiz_id provided from CurrentSession. Aborting.")
		get_tree().change_scene_to_file("res://scenes/LevelHub.tscn")
		return

	# جلب بيانات الاختبار المحدد باستخدام الـ ID الذي تم تمريره
	current_quiz_data = all_quizzes_data.get(quiz_id_from_session)
	# التحقق من أننا وجدنا بيانات الاختبار
	if current_quiz_data == null:
		printerr("QuizRunner: Quiz with ID '", quiz_id_from_session, "' not found in quizzes.json.")
		get_tree().change_scene_to_file("res://scenes/LevelHub.tscn")
		return
	# تهيئة الحالة
	quiz_title_label.text = current_quiz_data.get("title", "Quiz")
	current_question_index = -1
	score = 0
	# عرض السؤال الأول
	show_next_question()

func show_next_question():
	current_question_index += 1
	
	# تحقق مما إذا كانت الأسئلة قد انتهت
	if current_question_index >= current_quiz_data.questions.size():
		end_quiz()
		return
		
	# تحديث شريط التقدم
	progress_label.text = "%d / %d" % [current_question_index + 1, current_quiz_data.questions.size()]
	next_button.visible = false # إخفاء زر "التالي" مع كل سؤال جديد
	
	# تنظيف السؤال القديم (إن وجد)
	if question_host.get_child_count() > 0:
		question_host.get_child(0).queue_free()
		
	# جلب بيانات السؤال الحالي
	var question_data = current_quiz_data.questions[current_question_index]
	var question_type = question_data.get("type", "")
	
	# تحميل مشهد السؤال المناسب
	if not QUESTION_SCENES.has(question_type):
		printerr("QuizRunner: Unknown question type '", question_type, "'.")
		return
		
	var question_scene = QUESTION_SCENES[question_type].instantiate()
	question_scene.display_question(question_data)
	question_scene.answered.connect(_on_question_answered)
	question_host.add_child(question_scene)

func _on_question_answered(is_correct: bool):
	if is_correct:
		score += 1
	var question_data = current_quiz_data.questions[current_question_index]
	user_answers.append({
		"question_data": question_data,
		"was_correct": is_correct
		})
		# لاحقاً يمكننا إضافة إجابة المستخدم الفعلية هنا
	# أظهر زر "التالي" بعد أن يجيب المستخدم
	next_button.visible = true
	next_button.grab_focus()

func _on_next_button_pressed():
	show_next_question()

func end_quiz():
	print("Quiz finished! Final score: ", score, " out of ", current_quiz_data.questions.size())
	# --- الجزء الجديد: حفظ النتائج والانتقال ---
	CurrentSession.last_quiz_results = {
		"title": current_quiz_data.get("title", "Quiz Results"),
		"score": score,
		"total_questions": current_quiz_data.questions.size(),
		"analysis_data": user_answers
	}
	get_tree().change_scene_to_file("res://scenes/TestsResultPage.tscn")
	
