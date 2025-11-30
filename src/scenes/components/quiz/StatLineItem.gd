# StatLineItem.gd
extends HBoxContainer

@onready var type_label: Label = $TypeLabel
@onready var score_label: Label = $ScoreLabel
@onready var score_bar: ProgressBar = $ScoreBar

func setup(type_name: String, correct_answers: int, total_questions: int):
	# تحويل اسم النوع إلى نص 
	type_label.text = type_name.replace("_", " ").capitalize()
	
	score_label.text = "%d/%d" % [correct_answers, total_questions]
	
	if total_questions > 0:
		score_bar.max_value = total_questions
		score_bar.value = correct_answers
	else:
		score_bar.max_value = 1
		score_bar.value = 0
