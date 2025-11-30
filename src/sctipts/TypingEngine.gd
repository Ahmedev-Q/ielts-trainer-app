# TypingEngine.gd
# المسؤولية: معالجة إدخال المستخدم ومقارنته بالنص الهدف. لا علاقة له بالواجهة.

extends Node

#=============================================================================
# 1. SIGNALS (المخرجات)
#=============================================================================
# يتم إرسالها عند كتابة حرف صحيح.
signal char_typed_correctly(p_char, index)
# يتم إرسالها عند كتابة حرف خاطئ.
signal char_typed_incorrectly(typed_char, expected_char, index)
# يتم إرسالها عند بدء الكتابة لأول مرة.
signal typing_started
# يتم إرسالها عند اكتمال النص بنجاح.
signal typing_finished

#=============================================================================
# 2. STATE VARIABLES (الحالة الداخلية)
#=============================================================================
var target_text: String = ""
var current_char_index: int = 0
var is_typing: bool = false
var is_finished: bool = false

#=============================================================================
# 3. PUBLIC API (الدوال العامة)
#=============================================================================

# دالة لتهيئة المحرك بنص جديد.
func start_lesson(p_target_text: String):
	# استبدال فواصل الأسطر لضمان التوافق
	target_text = p_target_text.replace("\r\n", "\n")
	current_char_index = 0
	is_typing = false
	is_finished = false

# الدالة الرئيسية التي تستقبل إدخال المستخدم.
func process_key_input(event: InputEventKey):
	if is_finished or not event.is_pressed() or event.is_echo():
		return

	# إذا لم تبدأ الكتابة بعد، أرسل إشارة البدء.
	if not is_typing:
		# تجاهل بعض المفاتيح الأولية التي لا تعتبر كتابة.
		if event.keycode == KEY_SPACE and (event.get_unicode() == 0 or event.is_command_or_control_pressed()):
			return
		is_typing = true
		typing_started.emit()

	# تحديد الحرف المتوقع
	var expected_char = target_text[current_char_index]
	
	# تحديد الحرف المكتوب
	var typed_char = ""
	if event.keycode == KEY_ENTER:
		typed_char = "\n"
	else:
		var typed_char_code = event.get_unicode()
		if typed_char_code != 0:
			typed_char = str(char(typed_char_code))

	# إذا لم يكن هناك حرف قابل للطباعة، تجاهل.
	if typed_char.is_empty():
		return

	# المقارنة وإرسال الإشارة المناسبة
	if typed_char == expected_char:
		# صحيح
		current_char_index += 1
		char_typed_correctly.emit(typed_char, current_char_index - 1)
		
		# التحقق من انتهاء النص
		if current_char_index >= target_text.length():
			is_finished = true
			typing_finished.emit()
	else:
		# خاطئ
		char_typed_incorrectly.emit(typed_char, expected_char, current_char_index)

# دالة لإعادة تعيين المحرك.
func reset():
	target_text = ""
	current_char_index = 0
	is_typing = false
	is_finished = false
