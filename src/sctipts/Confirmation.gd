# Confirmation.gd (النسخة المحسنة لتناسب نظامنا)
extends ColorRect

# --- الإشارات لم تتغير ---
signal confirmed
signal cancelled
signal confirmed_with_input(text)

# --- المراجع لم تتغير ---
@onready var message_label: RichTextLabel = $P/M/VB/MassageLabel
@onready var confirm_button: Button = $P/M/VB/HB/ConfirmButton
@onready var cancel_button: Button = $P/M/VB/HB/CancelButton
@onready var input_dialog: LineEdit = $P/M/VB/InputDialog
# (تم إزالة مرجع حقل الإدخال لأنه غير مطلوب لهذه المهمة)
var current_mode: int = MODE_CONFIRM # لتتبع الوضع الحالي
var target_level: int = 0 # <<<< لتخزين المستوى المستهدف
var test_scene_path_template: String = "res://scenes/entry_tests/level_%s_test.tscn" # <<<< قالب مسار المشهد

enum { MODE_CONFIRM, MODE_INPUT, MODE_LEVEL_TEST }

func _ready():
	confirm_button.pressed.connect(_on_confirm_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)
	hide()

# --- الدوال العامة (API) ---
# 1. دالة التأكيد البسيط
func show_simple_confirm(message: String):
	current_mode = MODE_CONFIRM
	message_label.text = message
	input_dialog.visible = false # تأكد من إخفاء حقل الإدخال
	_popup()

# 2. دالة اختبار الدخول (التي بنيناها)
func show_for_level_test(message: String, level_to_test: int):
	current_mode = MODE_LEVEL_TEST
	target_level = level_to_test
	message_label.text = message
	input_dialog.visible = false
	_popup()

# 3. دالة الإدخال الجديدة والسهلة
func show_with_input(message: String, placeholder: String = ""):
	current_mode = MODE_INPUT
	message_label.text = message
	input_dialog.visible = true # أظهر حقل الإدخال
	input_dialog.placeholder_text = placeholder
	input_dialog.clear()
	_popup()
	input_dialog.grab_focus() # التركيز على حقل الإدخال بدلاً من الزر

# --- معالجة الضغطات ---

func _on_confirm_pressed():
	hide()
	
	# استخدم match للتعامل مع كل وضع بشكل منظم
	match current_mode:
		MODE_CONFIRM:
			confirmed.emit()
		MODE_LEVEL_TEST:
			_execute_level_test_logic()
		MODE_INPUT:
			var input_text = input_dialog.text.strip_edges()
			confirmed_with_input.emit(input_text)

func _on_cancel_pressed():
	hide()
	cancelled.emit()

# --- الدوال المساعدة ---

# دالة خاصة لتنفيذ منطق اختبار المستوى
func _execute_level_test_logic():
	if target_level > 1:
		var scene_path = test_scene_path_template % target_level
		if ResourceLoader.exists(scene_path):
			get_tree().change_scene_to_file(scene_path)
		else:
			printerr("Confirmation: Scene file not found at path: ", scene_path)
	else:
		printerr("Confirmation: Invalid target_level for test.")

# دالة مساعدة لتجنب تكرار كود الإظهار
func _popup():
	show()
	if current_mode != MODE_INPUT:
		confirm_button.grab_focus()
