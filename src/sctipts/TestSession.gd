# TestSession.gd (النسخة الجديدة المرنة)
extends Node

# البيانات الخام للنتائج (WPM, accuracy, questions_answered, etc.)
var last_results: Dictionary = {}

# شروط النجاح التي يحددها الاختبار
# مثال: {"wpm": 20, "accuracy": 0.90, "min_questions": 5}
var success_conditions: Dictionary = {}

# رقم المستوى الذي تم اختباره
var level_tested: int = 0

func clear():
	last_results = {}
	success_conditions = {}
	level_tested = 0
