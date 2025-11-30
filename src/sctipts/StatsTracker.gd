# StatsTracker.gd
# المسؤولية: تتبع وحساب جميع إحصائيات الأداء (WPM, Accuracy, Time) وتحليل نقاط الضعف.

extends Node

#=============================================================================
# 1. SIGNALS (المخرجات)
#=============================================================================
# يتم إرسالها بشكل دوري لتحديث الواجهة بالإحصائيات الحالية.
signal stats_updated(stats: Dictionary)
# يتم إرسالها مرة واحدة عند انتهاء الاختبار مع النتائج النهائية الكاملة.
signal test_finished(results: Dictionary)

#=============================================================================
# 2. NODE REFERENCES & CONSTANTS
#=============================================================================
var update_timer: Timer

#=============================================================================
# 3. STATE VARIABLES (الحالة الداخلية)
#=============================================================================
var is_tracking: bool = false
var start_time: float = 0.0
var total_typed_chars: int = 0
var correct_typed_chars: int = 0
var error_count: int = 0

# متغيرات لتحليل نقاط الضعف
var last_key_press_time: float = 0.0
var key_press_times: Dictionary = {}


#=============================================================================
# 4. GODOT LIFECYCLE & INITIALIZATION
#=============================================================================

func _ready():
	update_timer = Timer.new()
	add_child(update_timer)
	update_timer.wait_time = 0.5
	update_timer.timeout.connect(_on_update_timer_timeout)


# دالة لربط هذا السكربت بإشارات محرك الكتابة.
# سيتم استدعاؤها من "المايسترو" (LessonScene.gd)
func connect_to_engine(engine: Node):
	engine.typing_started.connect(start_tracking)
	engine.char_typed_correctly.connect(_on_char_typed_correctly)
	engine.char_typed_incorrectly.connect(_on_char_typed_incorrectly)
	engine.typing_finished.connect(finish_tracking)

#=============================================================================
# 5. CORE TRACKING LOGIC (المنطق الأساسي للتتبع)
#=============================================================================

# تبدأ عند استلام إشارة "typing_started" من TypingEngine.
func start_tracking():
	is_tracking = true
	start_time = Time.get_ticks_msec()
	last_key_press_time = start_time
	update_timer.start()
	print("StatsTracker: Tracking started.")

# تتوقف عند استلام إشارة "typing_finished" من TypingEngine.
func finish_tracking():
	if not is_tracking: return
	is_tracking = false
	update_timer.stop()
	
	# حساب النتائج النهائية وإرسالها
	var final_results = calculate_final_results()
	test_finished.emit(final_results)
	print("StatsTracker: Tracking finished.")

# دالة لإعادة التعيين لبدء درس جديد.
func reset():
	is_tracking = false
	start_time = 0.0
	total_typed_chars = 0
	correct_typed_chars = 0
	error_count = 0
	key_press_times.clear()
	if update_timer and update_timer.is_stopped() == false:
		update_timer.stop()

#=============================================================================
# 6. SIGNAL HANDLERS (معالجة الإشارات المستقبلة)
#=============================================================================

func _on_char_typed_correctly(character: String, _index: int):
	if not is_tracking: return
	total_typed_chars += 1
	correct_typed_chars += 1
	_record_key_press_time(character)

func _on_char_typed_incorrectly(_typed_char: String, _expected_char: String, _index: int):
	if not is_tracking: return
	total_typed_chars += 1
	error_count += 1
	# لا نسجل وقت الضغطات الخاطئة في تحليل نقاط الضعف

# يتم استدعاؤها بواسطة المؤقت كل نصف ثانية.
func _on_update_timer_timeout():
	if not is_tracking: return
	
	var current_stats = _calculate_current_stats()
	stats_updated.emit(current_stats)

#=============================================================================
# 7. CALCULATION & ANALYSIS (الحسابات والتحليل)
#=============================================================================

func _calculate_current_stats() -> Dictionary:
	var elapsed_sec = (Time.get_ticks_msec() - start_time) / 1000.0
	
	# حساب WPM
	var wpm = 0
	if elapsed_sec > 0:
		var elapsed_min = elapsed_sec / 60.0
		# WPM يعتمد على 5 ضغطات مفاتيح لكل كلمة
		wpm = int((float(correct_typed_chars) / 5.0) / elapsed_min)
	
	# حساب الدقة
	var accuracy = 100
	if total_typed_chars > 0:
		accuracy = int((float(correct_typed_chars) / total_typed_chars) * 100.0)
	
	return {
		"wpm": wpm,
		"accuracy": accuracy,
		"elapsed_seconds": elapsed_sec
	}

func calculate_final_results() -> Dictionary:
	# استدعاء الدالة الحالية للحصول على WPM والدقة
	var final_stats = _calculate_current_stats()
	# تحليل نقاط الضعف
	var weak_points = _analyze_weak_points()
	
	# 1. حساب قيمة الدقة كـ float (عشري)
	var accuracy_float_value = 0.0
	if total_typed_chars > 0:
		accuracy_float_value = float(correct_typed_chars) / total_typed_chars
		
	var elapsed_sec = final_stats.elapsed_seconds
	var minutes = int(elapsed_sec / 60)
	var seconds = int(elapsed_sec) % 60
	var time_string_value = "%d:%02d" % [minutes, seconds]
	# تجميع كل شيء في قاموس واحد
	return {
		"wpm": final_stats.wpm,
		"accuracy": accuracy_float_value,   # <--- تم الإصلاح: الاسم "accuracy" والنوع float
		"time_string": time_string_value,   # <--- تم الإصلاح: الاسم "time_string" والنوع String
		"errors": error_count,
		"correct_chars": correct_typed_chars,
		"total_chars": total_typed_chars,
		"weak_points": weak_points
		# يمكنك إضافة أي بيانات أخرى تحتاجها شاشة النتائج هنا
	}

func _record_key_press_time(p_char: String):
	var current_time = Time.get_ticks_msec()
	var time_taken = current_time - last_key_press_time
	last_key_press_time = current_time
	
	# تجاهل الضغطات الأولى الطويلة جدًا
	if time_taken > 3000: return
	
	if not key_press_times.has(p_char):
		key_press_times[p_char] = []
	key_press_times[p_char].append(time_taken)

func _analyze_weak_points() -> Array:
	var avg_times = []
	for char_key in key_press_times:
		var times = key_press_times[char_key]
		if times.is_empty(): continue
		
		# تجاهل الضغطة الأولى لكل حرف لأنها قد تكون غير دقيقة
		if times.size() > 1: times.pop_front()
		if times.is_empty(): continue
		
		var sum = 0.0
		for t in times: sum += t
		var avg = sum / times.size()
		avg_times.append({"character": char_key, "avg_time_ms": avg, "count": times.size() + 1})
	
	avg_times.sort_custom(func(a, b): return a.avg_time_ms > b.avg_time_ms)
	return avg_times.slice(0, 5) # إرجاع أبطأ 5 مفاتيح
