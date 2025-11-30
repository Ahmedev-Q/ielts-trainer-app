# QuestionAnalysisCard.gd
extends PanelContainer

@onready var question_text_label: Label = $M/VB/QuestionTextLabel
@onready var your_answer_label: Label = $M/VB/YourAnswerLabel
@onready var correct_answer_label: Label = $M/VB/CorrectAnswerLabel
@onready var explanation_panel: MarginContainer = $M/VB/M
@onready var explanation_label: Label = $M/VB/M/ExplanationLabel

# دالة الإعداد الرئيسية
func setup(answer_data: Dictionary):
	var question_data = answer_data.question_data
	var was_correct = answer_data.was_correct
	
	# عرض نص السؤال
	question_text_label.text = "Q: " + question_data.get("question_text", "N/A")
	
	# إيجاد نص الإجابة الصحيحة
	var correct_option_text = ""
	for option in question_data.options:
		if option.is_correct:
			correct_option_text = option.text
			break
			
	# عرض الإجابات
	if was_correct:
		# إذا كانت الإجابة صحيحة
		your_answer_label.text = "Your Answer: " + correct_option_text
		your_answer_label.add_theme_color_override("font_color", Color.GREEN)
		correct_answer_label.visible = false
		explanation_panel.visible = false
	else:
		# إذا كانت الإجابة خاطئة
		# (ملاحظة: حالياً لا نسجل إجابة المستخدم الخاطئة، لذا سنتركها فارغة مؤقتاً)
		your_answer_label.text = "Your Answer: [Incorrect]" # لاحقاً يمكننا عرض الإجابة الخاطئة الفعلية
		your_answer_label.add_theme_color_override("font_color", Color.ORANGE_RED)
		
		correct_answer_label.visible = true
		correct_answer_label.text = "Correct Answer: " + correct_option_text
		
		# عرض الشرح
		var explanation = question_data.get("explanation", "")
		if not explanation.is_empty():
			explanation_panel.visible = true
			explanation_label.text = explanation
		else:
			explanation_panel.visible = false
