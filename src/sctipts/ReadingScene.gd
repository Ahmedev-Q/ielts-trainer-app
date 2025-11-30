extends Control

# =============================================================================
# 1. NODE REFERENCES
# =============================================================================
@onready var title_label: Label = $M/VB/TitleLabel
@onready var passage_text_label: RichTextLabel = $M/VB/PassageTextLabel
@onready var timer_label: Label = $M/VB/ControlsContainer/TimerLabel
@onready var timer_start_button: Button = $M/VB/ControlsContainer/TimerStartButton
@onready var timer_pause_button: Button = $M/VB/ControlsContainer/TimerPauseButton
@onready var timer_reset_button: Button = $M/VB/ControlsContainer/TimerResetButton
@onready var play_tts_button: Button = $M/VB/ControlsContainer/PlayTTSButton
@onready var back_button: Button = $M/VB/ControlsContainer/BackButton
@onready var countdown_timer: Timer = $CountdownTimer
@onready var notification_sound_player: AudioStreamPlayer = $NotificationSoundPlayer

@onready var explanation_panel: PanelContainer = $ExplanationPanel
@onready var explanation_details_label: RichTextLabel = $ExplanationPanel/M/DetailsLabel

# =============================================================================
# 2. STATE VARIABLES
# =============================================================================
var lesson_data: Dictionary
var current_hovered_phrase_id: String = ""

var total_time_seconds: int = 90
var current_time_seconds: int
var is_timer_paused: bool = false

var is_tts_playing: bool = false
var tts_progress: float = 0.0
var tts_estimated_wpm: int = 150
var total_words: int = 0

# =============================================================================
# 3. GODOT LIFECYCLE
# =============================================================================
func _ready():
	# *** الحل الرئيسي: تفعيل BBCode ***
	passage_text_label.bbcode_enabled = true
	explanation_details_label.bbcode_enabled = true

	# إخفاء لوحة الشرح في البداية
	explanation_panel.modulate.a = 0.0
	explanation_panel.mouse_filter = MOUSE_FILTER_IGNORE # لمنع اللوحة من اعتراض إشارات الماوس

	# ربط الإشارات
	timer_start_button.pressed.connect(_on_timer_start)
	timer_pause_button.pressed.connect(_on_timer_pause)
	timer_reset_button.pressed.connect(_on_timer_reset)
	play_tts_button.pressed.connect(_on_play_tts)
	back_button.pressed.connect(_on_back)
	countdown_timer.timeout.connect(_on_countdown_tick)
	
	passage_text_label.meta_hover_started.connect(_on_meta_hover_started)
	passage_text_label.meta_hover_ended.connect(_on_meta_hover_ended)
	passage_text_label.meta_clicked.connect(_on_meta_clicked) # إضافة: للنقر

	# --- تحميل البيانات من DataManager ---
	# لم نعد نستخدم ID ثابت، بل نأخذ البيانات مباشرة
	lesson_data = CurrentSession.selected_lesson_data
	
	if lesson_data.is_empty(): 
		print("Error: No lesson data found in CurrentSession. Returning to hub.")
		_on_back() # دالة الرجوع التي لديك بالفعل
		return

	# إعداد الواجهة
	title_label.text = lesson_data.get("title", "No Title")
	total_words = lesson_data.get("text", "").split(" ", false).size()
	
	var processed_text = _process_text_for_explanations(lesson_data.get("text", ""), lesson_data.get("explanations", []))
	passage_text_label.text = processed_text
	
	_reset_timer_state()

func _process(delta: float):
	if is_tts_playing:
		var estimated_time = (float(total_words) / tts_estimated_wpm) * 60.0
		var increment_per_second = 1.0 / max(1.0, estimated_time)
		tts_progress = min(tts_progress + increment_per_second * delta, 1.0)
		passage_text_label.visible_ratio = tts_progress
		
	if explanation_panel.modulate.a > 0:
		_update_explanation_panel_position()

# =============================================================================
# 4. EXPLANATION PANEL LOGIC
# =============================================================================

func _process_text_for_explanations(text: String, explanations: Array) -> String:
	var processed_text = text
	
	# طباعة النص الأصلي قبل المعالجة للتأكد من أنه صحيح
	print("Original text received: '", text, "'")
	
	if explanations.is_empty():
		print("Warning: No explanations found for this lesson.")
		return text

	# ترتيب الشروحات من الأطول للأقصر لتجنب استبدال جزء من عبارة
	explanations.sort_custom(func(a, b): return a.text.length() > b.text.length())
	
	for explanation in explanations:
		var phrase_to_find = explanation.text
		var phrase_id = explanation.phrase_id
		
		# التأكد من أن النص يحتوي على العبارة (مع تجاهل حالة الأحرف)
		if processed_text.findn(phrase_to_find) != -1:
			# بناء الوسم التفاعلي
			var interactive_phrase = "[u][meta=%s]%s[/meta][/u]" % [phrase_id, phrase_to_find]
			
			# *** التغيير الرئيسي: استخدام replacen لتجاهل حالة الأحرف ***
			processed_text = processed_text.replacen(phrase_to_find, interactive_phrase)
			
			print("Replaced '", phrase_to_find, "' with BBCode.")
		else:
			# هذه الطباعة ستكشف لنا العبارات التي لم يتم العثور عليها
			print("Could not find phrase '", phrase_to_find, "' in the text.")

	# طباعة النص النهائي بعد المعالجة
	print("Processed text sent to label: '", processed_text, "'")
	return processed_text

func _on_meta_hover_started(meta):
	var phrase_id = str(meta)
	current_hovered_phrase_id = phrase_id
	
	var details = _find_explanation_details(phrase_id)
	if details.is_empty(): return
	
	var bbcode = ""
	bbcode += "[font_size=22][b]%s[/b][/font_size]\n" % _find_phrase_text_by_id(phrase_id)
	bbcode += "[font_size=18]%s[/font_size]\n\n" % details.get("meaning_user_lang", "")
	bbcode += "[color=lightblue]Example:[/color] [i]%s[/i]\n" % details.get("example", "")
	bbcode += "[color=lightgray]Pronunciation: %s[/color]\n" % details.get("pronunciation", "")
	
	var note = details.get("note")
	if note and note is Dictionary:
		var color = "orange" if note.get("level") == "important" else "lightgreen"
		bbcode += "\n[color=%s]Note: %s[/color]" % [color, note.get("text", "")]
		
	explanation_details_label.text = bbcode
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(explanation_panel, "modulate:a", 1.0, 0.2)

func _on_meta_hover_ended(meta):
	var phrase_id = str(meta)
	if current_hovered_phrase_id == phrase_id:
		var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_property(explanation_panel, "modulate:a", 0.0, 0.2)
		current_hovered_phrase_id = ""

func _on_meta_clicked(meta):
	# مثال: تشغيل نطق الكلمة عند النقر عليها
	var phrase_id = str(meta)
	print("Clicked on phrase: ", phrase_id)
	# هنا يمكنك إضافة كود لتشغيل الصوت المرتبط بالكلمة
	# AudioManager.play_pronunciation(phrase_id)

func _update_explanation_panel_position():
	var mouse_pos = get_global_mouse_position()
	var panel_size = explanation_panel.size
	var viewport_rect = get_viewport().get_visible_rect()
	
	var target_pos = mouse_pos + Vector2(25, 25)
	
	if target_pos.x + panel_size.x > viewport_rect.end.x:
		target_pos.x = mouse_pos.x - panel_size.x - 25
	if target_pos.y + panel_size.y > viewport_rect.end.y:
		target_pos.y = mouse_pos.y - panel_size.y - 25
		
	explanation_panel.global_position = target_pos

func _find_explanation_details(phrase_id: String) -> Dictionary:
	for explanation in lesson_data.get("explanations", []):
		if explanation.phrase_id == phrase_id:
			return explanation.get("details", {})
	return {}

func _find_phrase_text_by_id(phrase_id: String) -> String:
	for explanation in lesson_data.get("explanations", []):
		if explanation.phrase_id == phrase_id:
			return explanation.get("text", "")
	return ""

# =============================================================================
# 5. TIMER & TTS LOGIC
# =============================================================================
func _on_play_tts():
	is_tts_playing = not is_tts_playing
	if is_tts_playing:
		play_tts_button.text = "Stop TTS"
		tts_progress = 0.0
		passage_text_label.visible_ratio = 0.0
		print("Simulating TTS playback...")
	else:
		play_tts_button.text = "Play TTS"
		is_tts_playing = false
		passage_text_label.visible_ratio = 1.0

func _on_timer_start():
	if current_time_seconds > 0 and not countdown_timer.is_stopped(): return
	is_timer_paused = false
	countdown_timer.start()
	timer_start_button.disabled = true
	timer_pause_button.disabled = false

func _on_timer_pause():
	is_timer_paused = not is_timer_paused
	if is_timer_paused:
		countdown_timer.stop()
		timer_pause_button.text = "Resume"
	else:
		countdown_timer.start()
		timer_pause_button.text = "Pause"

func _on_timer_reset():
	_reset_timer_state()

func _on_countdown_tick():
	if is_timer_paused: return
	current_time_seconds -= 1
	_update_timer_label()
	if current_time_seconds <= 0:
		countdown_timer.stop()
		notification_sound_player.play()
		print("Time's up!")
		_reset_timer_state()

func _reset_timer_state():
	countdown_timer.stop()
	# استخدام المدة من ملف JSON
	total_time_seconds = lesson_data.get("duration_seconds", 90)
	current_time_seconds = total_time_seconds
	is_timer_paused = false
	_update_timer_label()
	timer_start_button.disabled = false
	timer_pause_button.disabled = true
	timer_pause_button.text = "Pause"
	# إعادة تعيين تأثير القراءة
	is_tts_playing = false
	play_tts_button.text = "Play TTS"
	passage_text_label.visible_ratio = 1.0

func _update_timer_label():
	var minutes = current_time_seconds / 60.0
	var seconds = current_time_seconds % 60
	timer_label.text = "%02d:%02d" % [minutes, seconds]

# =============================================================================
# 6. NAVIGATION
# =============================================================================
func _on_back():
	get_tree().change_scene_to_file("res://scenes/LevelHub.tscn")
