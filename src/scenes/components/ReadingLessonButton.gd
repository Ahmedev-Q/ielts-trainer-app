class_name ReadingLessonButton
extends Control

signal reading_lesson_selected(lesson_data: Dictionary)

var lesson_data: Dictionary:
	set(new_data):
		lesson_data = new_data
		if is_inside_tree():
			_update_button_display()

@onready var button_node: Button = $ButtonNode
@onready var title_label: Label = $TitleLabel
@onready var lesson_image: TextureRect = $LessonImage 

func _ready():
	button_node.pressed.connect(_on_button_pressed)
	if not lesson_data.is_empty():
		_update_button_display()

func _update_button_display():
	if lesson_data.is_empty():
		title_label.text = "Error: No Data"
		button_node.disabled = true
		return
	
	title_label.text = lesson_data.get("title", "Unnamed Lesson")
	
	# --- الجزء الجديد: تحميل الصورة ---
	var image_path = lesson_data.get("image_path", "")
	if not image_path.is_empty() and FileAccess.file_exists(image_path):
		lesson_image.texture = load(image_path)
	else:
		# (اختياري) ضع صورة افتراضية إذا لم يتم العثور على الصورة
		lesson_image.texture = load("res://assets/images/ashkal.jpg") 

	button_node.disabled = false

func _on_button_pressed():
	if not lesson_data.is_empty() and not button_node.disabled:
		reading_lesson_selected.emit(lesson_data)
