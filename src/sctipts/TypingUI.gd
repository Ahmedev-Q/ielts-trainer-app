# TypingUI.gd
# المسؤولية: إدارة وتحديث جميع عناصر الواجهة الرسومية في مشهد الدرس.

extends Control

#=============================================================================
# 1. NODE REFERENCES (مراجع العقد)
#=============================================================================
@onready var cursor_background: ColorRect = $VB/TargetTextLabel/CursorBackground
@onready var cursor_label: Label = $VB/TargetTextLabel/CursorLabel

@onready var target_text_label: RichTextLabel = $VB/TargetTextLabel
@onready var wpm_label: Label = $VBox/WpmLabel
@onready var accuracy_label: Label = $VBox/AccuracyLabel
@onready var time_label: Label = $VBox/TimeLabel

# أدوات قياس حجم النص للمؤشر الذكي
var typed_text_measurer: Label
var next_char_measurer: Label

#=============================================================================
# 2. CONSTANTS (الثوابت)
#=============================================================================
const CORRECT_COLOR = Color.GREEN
const ERROR_COLOR = Color(1, 0.767, 0, 0.973)
const CURSOR_NORMAL_COLOR = Color(0.5, 0.8, 1.0) # لون ليبل المؤشر (_)
const CURSOR_ERROR_COLOR = Color(1, 0, 0.017, 0.643)
const CURSOR_BG_COLOR = Color(0.8, 0.8, 0.8, 0.35) # لون خلفية الحرف

#=============================================================================
# 3. STATE VARIABLES (الحالة الداخلية)
#=============================================================================
var target_text: String = ""

#=============================================================================
# 4. GODOT LIFECYCLE & INITIALIZATION
#=============================================================================
func _ready():
	# تهيئة المؤشر الذكي وأدوات القياس
	_initialize_measurers() # دالة جديدة لإنشاء أدوات القياس فقط
	
	# إعدادات المؤشر الأولية
	cursor_label.text = "_"
	cursor_background.color = CURSOR_BG_COLOR
	
	# إخفاء المؤشر في البداية
	cursor_background.visible = false
	cursor_label.visible = false

# دالة لربط الواجهة بإشارات المحركات الأخرى.
func connect_to_signals(engine: Node, stats: Node):
	engine.char_typed_correctly.connect(_on_char_typed_correctly)
	engine.char_typed_incorrectly.connect(_on_char_typed_incorrectly)
	engine.typing_finished.connect(_on_typing_finished)
	
	stats.stats_updated.connect(_on_stats_updated)

#=============================================================================
# 5. PUBLIC API (الدوال العامة)
#=============================================================================

# دالة لتهيئة الواجهة مع نص درس جديد.
func setup_lesson(p_target_text: String):
	target_text = p_target_text.replace("\r\n", "\n")
	target_text_label.bbcode_enabled = true
	target_text_label.text = target_text
	
	# إعادة تعيين الإحصائيات المعروضة
	wpm_label.text = "0\nWPM"
	accuracy_label.text = "100%\nAccuracy"
	time_label.text = "0:00\nTime"
	
	# تحديث المؤشر لوضعه في البداية
	_update_cursor_position(0)
	cursor_background.visible = true
	cursor_label.visible = true

#=============================================================================
# 6. SIGNAL HANDLERS (معالجة الإشارات المستقبلة)
#=============================================================================

func _on_char_typed_correctly(_char: String, _index: int):
	_update_colored_text(_index + 1)
	_update_cursor_position(_index + 1)

func _on_char_typed_incorrectly(_typed_char: String, _expected_char: String, _index: int):
	# ⭐ ميزة وميض الخطأ وتلوين الحرف الخاطئ
	cursor_background.color = CURSOR_ERROR_COLOR # غير لون الخلفية
	_update_colored_text(_index, _index) # مرر مؤشر الخطأ
	
	await get_tree().create_timer(0.2).timeout
	
	if is_instance_valid(self):
		cursor_background.color = CURSOR_BG_COLOR # أعد اللون الطبيعي
		_update_colored_text(_index) # أعد رسم النص بدون تلوين الخطأ


func _on_typing_finished():
	# إخفاء المؤشر عند انتهاء الاختبار
	cursor_background.visible = false
	cursor_label.visible = false

func _on_stats_updated(stats: Dictionary):
	# تحديث ليبلات الإحصائيات بالبيانات الجديدة
	wpm_label.text = "%d\nWPM" % stats.wpm
	accuracy_label.text = "%d%%\nAccuracy" % stats.accuracy
	
	var elapsed_sec = stats.elapsed_seconds
	var minutes = int(elapsed_sec / 60)
	var seconds = int(elapsed_sec) % 60
	time_label.text = "%d:%02d\nTime" % [minutes, seconds]

#=============================================================================
# 7. UI UPDATE LOGIC (منطق تحديث الواجهة)
#=============================================================================

func _update_colored_text(correct_upto_index: int, error_char_index: int = -1):
	if correct_upto_index > target_text.length(): return

	var new_bbcode = ""
	# الجزء الصحيح
	var correct_part = target_text.substr(0, correct_upto_index)
	new_bbcode += "[color=#%s]%s[/color]" % [CORRECT_COLOR.to_html(false), correct_part]

	# الجزء المتبقي
	if correct_upto_index < target_text.length():
		if error_char_index == correct_upto_index:
			# إذا كان هناك خطأ في الحرف الحالي
			var error_char = target_text[error_char_index]
			var remaining_after_error = target_text.substr(error_char_index + 1)
			new_bbcode += "[color=#%s]%s[/color]" % [ERROR_COLOR.to_html(false), error_char]
			new_bbcode += remaining_after_error
		else:
			# الحالة الطبيعية
			new_bbcode += target_text.substr(correct_upto_index)
	
	target_text_label.text = new_bbcode
	
func _update_cursor_position(char_index: int):
	if char_index >= target_text.length():
		cursor_background.visible = false
		cursor_label.visible = false
		return

	var typed_part = target_text.substr(0, char_index)
	var lines = typed_part.split("\n")
	var last_line = lines[-1]
	
	typed_text_measurer.text = last_line
	var x_pos = typed_text_measurer.get_minimum_size().x
	
	var line_height = target_text_label.get_theme_font_size("normal_font_size")
	var y_pos = (lines.size() - 1) * line_height
	
	var next_char = target_text[char_index]
	next_char_measurer.text = next_char
	var char_size = next_char_measurer.get_minimum_size()
	
	if char_size.x < 5: char_size.x = 5
	
	# ضع الخلفية والليبل في نفس المكان
	cursor_background.position = Vector2(x_pos, y_pos)
	cursor_background.size = char_size
	cursor_label.position = Vector2(x_pos, y_pos)
	cursor_label.size = char_size


#=============================================================================
# 8. HELPER METHODS (الدوال المساعدة)
#=============================================================================

func _initialize_measurers():
	# هذه الدالة تنشئ فقط أدوات القياس
	var main_font = get_theme_default_font()
	var main_font_size = get_theme_default_font_size()

	typed_text_measurer = Label.new()
	typed_text_measurer.add_theme_font_override("font", main_font)
	typed_text_measurer.add_theme_font_size_override("font_size", main_font_size)
	add_child(typed_text_measurer)
	typed_text_measurer.visible = false

	next_char_measurer = Label.new()
	next_char_measurer.add_theme_font_override("font", main_font)
	next_char_measurer.add_theme_font_size_override("font_size", main_font_size)
	add_child(next_char_measurer)
	next_char_measurer.visible = false
