# LevelSelect.gd

extends Control

# افترض أن حاوية الأزرار اسمها "LessonsContainer"
@onready var lessons_container = $LessonsContainer

func _ready():
	# المرور على جميع الأزرار داخل الحاوية وربط إشاراتها.
	for button in lessons_container.get_children():
		# التأكد من أن الابن هو زر من نوعنا.
		if button is Button and button.has_signal("lesson_selected"):
			button.lesson_selected.connect(_on_lesson_selected)

func _on_lesson_selected(lesson_id: String):
	print("LevelSelect: Lesson '", lesson_id, "' was selected. Preparing to change scene...")
	# 1. احصل على بيانات الدرس الكاملة من المدير.
	var lesson_data = DataManager.get_lesson_by_id(lesson_id)
	if lesson_data.is_empty():
		printerr("Could not start lesson. Invalid ID: ", lesson_id)
		return

	# 2. ضع نص الدرس المختار في الحامل العام (Singleton).
	CurrentSession.selected_lesson_text = lesson_data.text
	# 3. انتقل إلى مشهد الدرس الفعلي.
	get_tree().change_scene_to_file("res://scenes/LessonScene.tscn")
	
