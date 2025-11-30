# Question_MultipleChoice.gd
extends Control

signal answered(is_correct: bool)

const OptionButtonScene = preload("res://scenes/components/quiz/OptionButton.tscn")

var is_answered := false

# دالة لتعبئة السؤال بالبيانات
func display_question(data: Dictionary):
	# --- ابحث عن العقد هنا مباشرة ---
	var question_label: Label = get_node("VB/QuestionLabel")
	var options_container: VBoxContainer = get_node("VB/OptionsContainer")
	var explanation_label: Label = get_node("VB/ExplanationPanel/ExplanationLabel")
	# --------------------------------

	question_label.text = data.get("question_text", "Error: No question text.")
	explanation_label.text = data.get("explanation", "")
	# تنظيف الخيارات القديمة
	for child in options_container.get_children():
		child.queue_free()
	# إنشاء أزرار الخيارات الجديدة
	for option_data in data.get("options", []):
		var option_button = OptionButtonScene.instantiate()
		option_button.setup(option_data)
		# ملاحظة: قمنا بتعديل _on_option_selected قليلاً أيضاً
		option_button.pressed.connect(_on_option_selected.bind(option_button, option_data, options_container))
		options_container.add_child(option_button)

# دالة عند اختيار إجابة (النسخة المعدّلة)
func _on_option_selected(button_node, option_data, options_container):
	if is_answered: return
	is_answered = true
	
	var is_correct = option_data.get("is_correct", false)
	# إيجاد explanation_panel هنا عند الحاجة إليه
	var explanation_panel: Panel = get_node("VB/ExplanationPanel")
	
	if is_correct:
		button_node.set_color("green")
	else:
		button_node.set_color("orange")
		explanation_panel.visible = true
		
		# إضاءة الإجابة الصحيحة
		for btn in options_container.get_children():
			if btn.is_correct_answer:
				btn.set_color("green_outline")
	
	answered.emit(is_correct)
