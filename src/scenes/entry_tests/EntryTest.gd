# EntryTest.gd (النسخة الجديدة)
extends Control

@onready var success_button = $SuccessButton
@onready var failure_button = $FailureButton

# تعريف شروط النجاح لهذا الاختبار المحدد
const SUCCESS_CONDITIONS = {
	"wpm": 20,
	"accuracy": 0.90 # 90%
}

func _ready():
	success_button.pressed.connect(_on_test_finished.bind(true))
	failure_button.pressed.connect(_on_test_finished.bind(false))

func _on_test_finished(is_success: bool):
	TestSession.clear()

	# تحديد المستوى الذي تم اختباره
	var level_str = get_tree().current_scene.scene_file_path.get_file().get_basename().split("_")[1]
	TestSession.level_tested = int(level_str)
	
	# --- الأهم: تمرير شروط النجاح ---
	TestSession.success_conditions = SUCCESS_CONDITIONS

	# بناء قاموس النتائج الخام
	if is_success:
		TestSession.last_results = {
			"lesson_name": "Level %d Entry Test" % TestSession.level_tested,
			"wpm": SUCCESS_CONDITIONS.wpm + 5,
			"accuracy": SUCCESS_CONDITIONS.accuracy + 0.05,
			"time_string": "1:30",
			"errors": 2
		}
	else:
		TestSession.last_results = {
			"lesson_name": "Level %d Entry Test" % TestSession.level_tested,
			"wpm": SUCCESS_CONDITIONS.wpm - 5,
			"accuracy": SUCCESS_CONDITIONS.accuracy - 0.10,
			"time_string": "1:45",
			"errors": 10
		}
	
	# لم نعد نقرر النجاح هنا، فقط ننتقل
	get_tree().change_scene_to_file("res://scenes/ResultsPage.tscn")
