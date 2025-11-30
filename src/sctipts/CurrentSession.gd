# CurrentSession.gd
extends Node

var selected_level: int = 1
var selected_lesson_data: Dictionary = {}
var custom_lesson_data: Dictionary = {}  
var last_results: Dictionary = {}
var selected_quiz_id: String = ""
var last_quiz_results: Dictionary = {}
# تم الاستغناء عن هذا المتغير، سيتم الوصول للنص من القواميس أعلاه
# var selected_lesson_text: String = "" 

func start_custom_lesson(text: String):
	custom_lesson_data = {
		"id": "custom",
		"title": "Custom Lesson",
		"text": text,
		"is_custom": true
	}

func clear_custom_lesson():
	custom_lesson_data = {}
# دالة جديدة لتنظيف بيانات الدرس العادي (للتناسق)
func clear_selected_lesson():
	selected_lesson_data = {}
	
func clear_last_results():
	last_results = {}
