# TestsResultPage.gd
extends Control

# --- مراجع العقد ---
@onready var score_label: Label = $VB/HeaderPanel/M/VB/ScoreLabel
@onready var motivational_label: Label = $VB/HeaderPanel/M/VB/MotivationalLabel
@onready var analysis_container: VBoxContainer = $VB/AnalysisSection/M/Scroll/AnalysisContainer
@onready var review_container: VBoxContainer = $VB/ReviewSection/M/Scroll/ReviewContainer
@onready var back_button: Button = $BackButton

# --- تحميل المشاهد الفرعية مسبقاً ---
const QuestionAnalysisCard = preload("res://scenes/components/quiz/QuestionAnalysisCard.tscn")
const StatLineItem = preload("res://scenes/components/quiz/StatLineItem.tscn") # سننشئه بعد قليل

func _ready():
	back_button.pressed.connect(_on_back_button_pressed)
	
	# تحقق من وجود بيانات النتائج
	if CurrentSession.last_quiz_results.is_empty():
		printerr("TestsResultPage: No quiz results found in CurrentSession. Returning to map.")
		_on_back_button_pressed()
		return
		
	var results = CurrentSession.last_quiz_results
	
	# 1. عرض النتيجة الإجمالية
	score_label.text = "%d / %d" % [results.score, results.total_questions]
	# يمكنك إضافة منطق للرسالة التشجيعية هنا بناءً على النسبة المئوية
	
	# 2. تحليل الأداء حسب النوع (تنفيذ فكرتك)
	var performance_by_type = analyze_performance_by_type(results.analysis_data)
	display_performance_stats(performance_by_type)
	
	# 3. عرض المراجعة التفصيلية للأسئلة
	populate_detailed_review(results.analysis_data)

# =============================================================================
# --- دالة التحليل الخاصة (هذه هي فكرتك!) ---
# =============================================================================
func analyze_performance_by_type(analysis_data: Array) -> Dictionary:
	var performance = {}
	# الهيكل: { "multiple_choice_text": {"correct": 0, "total": 0}, ... }

	for answer in analysis_data:
		var question_data = answer.question_data
		var question_type = question_data.get("type", "unknown")
		
		# إذا كان هذا أول سؤال من نوعه، قم بتهيئة القاموس له
		if not performance.has(question_type):
			performance[question_type] = {"correct": 0, "total": 0}
			
		# تحديث العدادات
		performance[question_type].total += 1
		if answer.was_correct:
			performance[question_type].correct += 1
			
	return performance

# --- دوال العرض ---

func display_performance_stats(performance_data: Dictionary):
	# تنظيف العرض القديم
	for child in analysis_container.get_children():
		child.queue_free()
		
	for type in performance_data:
		var stats = performance_data[type]
		var stat_item = StatLineItem.instantiate()
		# 1. أضف العقدة إلى الشجرة أولاً
		analysis_container.add_child(stat_item)
		# 2. الآن فقط، بعد أن أصبحت جزءاً من المشهد، استدعِ دالة الإعداد
		stat_item.setup(type, stats.correct, stats.total)

func populate_detailed_review(analysis_data: Array):
	# تنظيف العرض القديم
	for child in review_container.get_children():
		child.queue_free()

	for answer_data in analysis_data:
		var card = QuestionAnalysisCard.instantiate()
		# 1. أضف البطاقة إلى الشجرة أولاً
		review_container.add_child(card)
		# 2. الآن فقط، استدعِ دالة الإعداد
		card.setup(answer_data) 

func _on_back_button_pressed():
	# تنظيف البيانات بعد عرضها
	CurrentSession.last_quiz_results = {}
	get_tree().change_scene_to_file("res://scenes/LevelHub.tscn")
