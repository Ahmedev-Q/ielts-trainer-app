# VideoScene.gd (النسخة النهائية النظيفة بدون تحذيرات)
extends Control

# --- مراجع العقد ---
@onready var video_player: VideoStreamPlayer = $VB/VideoPlayer
@onready var title_label: Label = $VB/HeaderPanel/M/TitleLabel
@onready var advice_label: Label = $AdviceLabel
@onready var play_pause_button: Button = $VB/FooterPanel/VB_Footer/HB_Controls/PlayPauseButton
@onready var rewind_button: Button = $VB/FooterPanel/VB_Footer/HB_Controls/RewindButton
@onready var time_label: Label = $VB/FooterPanel/VB_Footer/HB_Controls/TimeLabel
@onready var back_button: Button = $VB/FooterPanel/VB_Footer/HB_Controls/BackButton
@onready var video_slider: HSlider = $VB/FooterPanel/VB_Footer/VideoSlider
@onready var pop_up_quiz_panel: PanelContainer = $PopUpQuizPanel
@onready var quiz_question_label: Label = $PopUpQuizPanel/VB_Quiz/QuestionLabel
@onready var quiz_options_container: VBoxContainer = $PopUpQuizPanel/VB_Quiz/OptionsContainer
@onready var resume_timer: Timer = $ResumeTimer

const NotificationScene = preload("res://scenes/components/Notification.tscn")

# --- متغيرات الحالة ---
var lesson_data: Dictionary
var max_reached_position: float = 0.0
var is_slider_seeking: bool = false
var is_video_finished: bool = false
var pop_up_quiz_data: Dictionary
var pop_up_quiz_shown: bool = false
var block_slider_update: bool = false

func _ready():
	resume_timer.one_shot = true
	resume_timer.timeout.connect(_on_resume_timer_timeout)

	video_player.visible = false
	pop_up_quiz_panel.visible = false
	play_pause_button.text = "Play"
	
	lesson_data = CurrentSession.selected_lesson_data
	if lesson_data.is_empty(): _on_back_button_pressed(); return
			
	title_label.text = lesson_data.get("title", "Video Lesson")
	advice_label.text = lesson_data.get("advice", "Tip: Try to understand the main idea first.")
	var video_path = lesson_data.get("video_path", "")
	if not video_path.is_empty(): video_player.stream = load(video_path)
	
	play_pause_button.pressed.connect(_on_play_pause_pressed)
	rewind_button.pressed.connect(_on_rewind_pressed)
	back_button.pressed.connect(_on_back_button_pressed)
	video_player.finished.connect(_on_video_finished)
	
	video_slider.drag_started.connect(_on_slider_drag_started)
	video_slider.drag_ended.connect(_on_slider_drag_ended)
	
	if lesson_data.has("pop_up_quiz"):
		pop_up_quiz_data = lesson_data.pop_up_quiz
		prepare_pop_up_quiz()

# الإصلاح رقم 1: استخدام _delta بدلاً من delta
func _process(_delta: float):
	if not video_player.stream: return

	var stream_len = video_player.get_stream_length()
	if video_slider.max_value != stream_len and stream_len > 0:
		video_slider.max_value = stream_len

	var current_pos = video_player.stream_position
	
	if not is_slider_seeking and not block_slider_update:
		video_slider.value = current_pos
		
	time_label.text = "%s / %s" % [format_time(current_pos), format_time(stream_len)]
	
	if video_player.is_playing() and not is_video_finished:
		if current_pos > max_reached_position: max_reached_position = current_pos
	
	if not pop_up_quiz_data.is_empty() and not pop_up_quiz_shown:
		if current_pos >= pop_up_quiz_data.timestamp: show_pop_up_quiz()

# --- دوال التحكم ---

func _on_play_pause_pressed():
	if is_video_finished:
		is_video_finished = false
		max_reached_position = 0.0
		rewind_button.visible = true
		video_player.play()
		play_pause_button.text = "Pause"
		return

	if not video_player.visible:
		video_player.visible = true
		advice_label.visible = false
		video_player.play()
		play_pause_button.text = "Pause"
		return

	video_player.paused = not video_player.paused
	play_pause_button.text = "Pause" if not video_player.paused else "Play"

func _on_rewind_pressed():
	is_video_finished = false
	max_reached_position = 0.0
	seek_safely(0.0, true)

func _on_slider_drag_started():
	is_slider_seeking = true
	video_player.paused = true
	if not is_video_finished:
		play_pause_button.text = "Play"

func _on_slider_drag_ended(value_changed: bool):
	is_slider_seeking = false
	
	if not value_changed:
		if not is_video_finished:
			video_player.paused = false
			play_pause_button.text = "Pause"
		return

	var target_pos = video_slider.value
	
	if is_video_finished:
		if target_pos >= video_slider.max_value: return
		restart_from_seek(target_pos)
		return

	if target_pos > max_reached_position:
		target_pos = max_reached_position
		video_slider.value = target_pos
		show_notification("You can't skip ahead!")
	
	seek_safely(target_pos, true)

# الإصلاح رقم 2: تغيير اسم المتغير
func restart_from_seek(new_position: float) -> void:
	is_video_finished = false
	rewind_button.visible = true
	play_pause_button.text = "Pause"
	
	block_slider_update = true
	video_player.stream_position = new_position
	video_player.play()
	
	await get_tree().process_frame
	block_slider_update = false

func _on_video_finished():
	is_video_finished = true
	play_pause_button.text = "Replay"
	rewind_button.visible = false
	video_slider.value = video_slider.max_value

# --- دوال البحث الآمن ---

# الإصلاح رقم 2: تغيير اسم المتغير
func seek_safely(new_position: float, should_resume: bool):
	video_player.stream_position = new_position
	if should_resume:
		resume_timer.start(0.05)

func _on_resume_timer_timeout():
	if not is_slider_seeking:
		video_player.paused = false
		play_pause_button.text = "Pause"

# --- باقي الدوال ---

func _on_back_button_pressed():
	video_player.stop()
	get_tree().change_scene_to_file("res://scenes/LevelHub.tscn")

func prepare_pop_up_quiz():
	quiz_question_label.text = pop_up_quiz_data.question_text
	for child in quiz_options_container.get_children(): child.queue_free()
	for option_data in pop_up_quiz_data.options:
		var button = Button.new(); button.text = option_data.text
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_pop_up_option_selected.bind(option_data))
		quiz_options_container.add_child(button)

func show_pop_up_quiz():
	pop_up_quiz_shown = true
	video_player.paused = true
	play_pause_button.text = "Play"
	play_pause_button.disabled = true
	pop_up_quiz_panel.visible = true

func _on_pop_up_option_selected(option_data: Dictionary):
	pop_up_quiz_panel.visible = false
	play_pause_button.disabled = false
	if option_data.is_correct:
		show_notification("Correct!")
		video_player.paused = false
		play_pause_button.text = "Pause"
	else:
		show_notification("Not quite, let's watch that part again.")
		var rewind_pos = pop_up_quiz_data.get("rewind_on_fail", 0.0)
		max_reached_position = rewind_pos
		seek_safely(rewind_pos, true)

func show_notification(message: String):
	var notif = NotificationScene.instantiate(); add_child(notif); notif.show_message(message)

# الإصلاح رقم 3: استخدام القسمة العشرية
func format_time(seconds: float) -> String:
	var minutes = int(seconds / 60.0)
	var remaining_seconds = int(seconds) % 60
	return "%02d:%02d" % [minutes, remaining_seconds]
