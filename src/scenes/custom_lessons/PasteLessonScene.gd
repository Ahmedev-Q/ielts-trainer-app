# PasteLessonScene.gd
extends Control

@onready var text_edit: TextEdit = $VBoxContainer/TextEdit
@onready var start_button: Button = $VBoxContainer/StartTrainingButton
@onready var back_button: Button = $VBoxContainer/BackButton

func _ready():
	start_button.pressed.connect(_on_start_training_pressed)
	back_button.pressed.connect(_on_back_button_pressed)
	
	# اجعل زر البدء معطلاً إذا لم يكن هناك نص
	start_button.disabled = true
	text_edit.text_changed.connect(_on_text_changed)

func _on_text_changed():
	# تفعيل/تعطيل الزر بناءً على وجود نص
	start_button.disabled = text_edit.text.strip_edges().is_empty()

func _on_start_training_pressed():
	var lesson_text = text_edit.text.strip_edges()
	
	# التأكد مرة أخرى من أن النص ليس فارغًا
	if lesson_text.is_empty():
		return
		
	# استخدام CurrentSession لتمرير النص إلى مشهد الدرس
	CurrentSession.start_custom_lesson(lesson_text)
	get_tree().change_scene_to_file("res://scenes/LessonScene.tscn")

func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
