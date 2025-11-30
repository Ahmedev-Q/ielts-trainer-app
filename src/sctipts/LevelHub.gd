extends Control

# =============================================================================
# 1. NODE REFERENCES
# =============================================================================
@onready var curriculum_tab_button = $SectionTabsContainer/CurriculumTabButton
@onready var typing_tab_button = $SectionTabsContainer/TypingTabButton
@onready var reading_listening_tab_button = $SectionTabsContainer/ReadingListeningTabButton

@onready var curriculum_section_panel = $SectionsContainer/CurriculumSectionPanel
@onready var typing_section_panel = $SectionsContainer/TypingSectionPanel
@onready var reading_listening_section_panel = $SectionsContainer/ReadingListeningSectionPanel

# حاويات الدروس
@onready var typing_lessons_container = $SectionsContainer/TypingSectionPanel/ScrollContainer/TypingLessonsContainer
@onready var reading_lessons_container = $SectionsContainer/ReadingListeningSectionPanel/ScrollContainer/ReadingLessonsContainer

@onready var back_button = $BackButton

# تحميل مشاهد الأزرار مسبقًا
const TypingLessonButtonScene = preload("res://scenes/components/BaseLessonButton.tscn")
const ReadingLessonButtonScene = preload("res://scenes/components/ReadingLessonButton.tscn")
const CurriculumMapScene = preload("res://scenes/CurriculumMap.tscn")
# =============================================================================
# 2. GODOT LIFECYCLE
# =============================================================================
var level_curriculum_data: Dictionary 

func _ready():
	# 1. ربط الأزرار كالمعتاد
	curriculum_tab_button.pressed.connect(show_curriculum_section)
	typing_tab_button.pressed.connect(show_typing_section)
	reading_listening_tab_button.pressed.connect(show_reading_listening_section)
	back_button.pressed.connect(_on_back_button_pressed)

	# 2. تحميل بيانات الخريطة للمستوى المحدد
	var all_map_data = DataManager.get_full_curriculum_data() 
	level_curriculum_data = all_map_data.get("levels", {}).get(str(CurrentSession.selected_level), {})
	
	if level_curriculum_data.is_empty():
		printerr("LevelHub: Could not find curriculum data for level '", CurrentSession.selected_level, "'.")
		return
	
	# --- 3. تشغيل الموسيقى هنا! (المكان الصحيح) ---
	var bg_music_path = level_curriculum_data.get("background_music", "")
	if not bg_music_path.is_empty():
		var music_stream = load(bg_music_path)
		AudioManager.play_music(music_stream)
	# ---------------------------------------------------
	# 4. إنشاء وتمرير البيانات إلى الخريطة
	var map_instance = CurriculumMapScene.instantiate()
	map_instance.level_data = level_curriculum_data
	curriculum_section_panel.add_child(map_instance)
	
	# 5. عرض قسم الخريطة
	show_curriculum_section()


# =============================================================================
# 3. SECTION DISPLAY LOGIC
# =============================================================================
func show_typing_section():
	print("Hub: Switching to Typing section.")
	# 1. خفض الصوت إلى مستوى منخفض جداً (تأثير الانتقال)
	AudioManager.fade_to(AudioManager.VOLUME_LESSONS_DB - 10, 0.3)
	# 2. انتظر حتى ينتهي الخفض الأولي
	await get_tree().create_timer(0.3).timeout
	# 3. ارفع الصوت إلى المستوى المستهدف للدروس
	AudioManager.fade_to(AudioManager.VOLUME_LESSONS_DB, 0.4)
	
	curriculum_section_panel.visible = false
	typing_section_panel.visible = true
	reading_listening_section_panel.visible = false
	
	curriculum_tab_button.disabled = false
	typing_tab_button.disabled = true
	reading_listening_tab_button.disabled = false
	
	populate_typing_lessons()

func show_reading_listening_section():
	print("Hub: Switching to Reading & Listening section.")
	AudioManager.fade_to(AudioManager.VOLUME_LESSONS_DB - 10, 0.3)
	await get_tree().create_timer(0.3).timeout
	AudioManager.fade_to(AudioManager.VOLUME_LESSONS_DB, 0.4)
	
	curriculum_section_panel.visible = false
	typing_section_panel.visible = false
	reading_listening_section_panel.visible = true
	
	curriculum_tab_button.disabled = false
	typing_tab_button.disabled = false
	reading_listening_tab_button.disabled = true
	populate_reading_lessons()

func show_curriculum_section():
	print("Hub: Switching to Curriculum section.")
	AudioManager.fade_to(AudioManager.VOLUME_MAP_DB - 10, 0.3)
	await get_tree().create_timer(0.3).timeout
	AudioManager.fade_to(AudioManager.VOLUME_MAP_DB, 0.4)
	
	curriculum_section_panel.visible = true
	typing_section_panel.visible = false
	reading_listening_section_panel.visible = false
	
	curriculum_tab_button.disabled = true
	typing_tab_button.disabled = false
	reading_listening_tab_button.disabled = false
	
# =============================================================================
# 4. LESSON POPULATION LOGIC
# =============================================================================
func populate_typing_lessons():
	for child in typing_lessons_container.get_children():
		child.queue_free()
	
	var lessons_array = DataManager.get_lessons_for_level(CurrentSession.selected_level)
	if lessons_array.is_empty(): return

	for lesson_data in lessons_array:
		var lesson_button = TypingLessonButtonScene.instantiate()
		lesson_button.lesson_id = lesson_data.id
		lesson_button.lesson_selected.connect(_on_typing_lesson_pressed)
		typing_lessons_container.add_child(lesson_button)

# --- الدالة الجديدة لدروس القراءة ---
func populate_reading_lessons():
	# تنظيف الأزرار القديمة
	for child in reading_lessons_container.get_children():
		child.queue_free()
	
	# جلب دروس القراءة للمستوى المختار
	var lessons_array = DataManager.get_reading_lessons_for_level(CurrentSession.selected_level)
	if lessons_array.is_empty():
		print("No reading lessons found for level ", CurrentSession.selected_level)
		return

	# إنشاء زر لكل درس قراءة
	for lesson_data in lessons_array:
		var lesson_button = ReadingLessonButtonScene.instantiate()
		
		# تمرير بيانات الدرس الكاملة للزر
		lesson_button.lesson_data = lesson_data
		
		# ربط إشارة الزر بدالة الانتقال إلى مشهد القراءة
		lesson_button.reading_lesson_selected.connect(_on_reading_lesson_pressed)
		
		reading_lessons_container.add_child(lesson_button)

# =============================================================================
# 5. SIGNAL HANDLERS
# =============================================================================
func _on_typing_lesson_pressed(lesson_id: String):
	var lesson_data = DataManager.get_lesson_by_id(lesson_id)
	if lesson_data.is_empty(): return
	
	CurrentSession.selected_lesson_data = lesson_data
	get_tree().change_scene_to_file("res://scenes/LessonScene.tscn")

# --- دالة الربط الجديدة ---
func _on_reading_lesson_pressed(lesson_data: Dictionary):
	print("Hub: Reading lesson '", lesson_data.get("title", ""), "' selected. Changing to ReadingScene.")
	# حفظ بيانات الدرس في الجلسة الحالية
	# (ملاحظة: مشهد ReadingScene يجب أن يقرأ من هذا المتغير)
	CurrentSession.selected_lesson_data = lesson_data
	
	# الانتقال إلى مشهد القراءة
	get_tree().change_scene_to_file("res://scenes/ReadingScene.tscn")

func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

# في LevelHub.gd

# ... (الكود الحالي) ...

# =============================================================================
# --- 7. التحكم التلقائي في الموسيقى (القسم الجديد) ---
# =============================================================================

## هذه الدالة يتم استدعاؤها تلقائياً بواسطة Godot عندما يدخل هذا المشهد إلى الشجرة
#func _enter_tree():
	## --- 2. استخدم المتغير الذي قمنا بتعريفه ---
	#if not level_curriculum_data.is_empty():
		#var bg_music_path = level_curriculum_data.get("background_music", "")
		#if not bg_music_path.is_empty():
			#var music_stream = load(bg_music_path)
			#AudioManager.play_music(music_stream)



# هذه الدالة يتم استدعاؤها تلقائياً بواسطة Godot عندما يخرج هذا المشهد من الشجرة
func _exit_tree():
	# عند مغادرة هذا المشهد (لأي سبب كان)، أوقف الموسيقى
	AudioManager.stop_music(0.4) # تلاشي لمدة 0.4 ثانية
