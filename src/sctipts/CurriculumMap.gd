# CurriculumMap.gd
extends Control

# =============================================================================
# 1. CONSTANTS & EXPORTED VARIABLES
# =============================================================================

# تحميل مشهد زر المرحلة مسبقًا لتحسين الأداء
const MapNodeButtonScene = preload("res://scenes/components/MapNodeButton.tscn")
const CURRICULUM_JSON_PATH = "res://data/json/curriculum_map.json"

# متغير لتحديد المستوى الذي سيتم عرضه. يمكن تغييره لاحقًا من شاشة اختيار المستويات
#@export var current_level_id: String = "1"
@export var level_data: Dictionary
# =============================================================================
# 2. NODE REFERENCES
# =============================================================================
#@onready var background_music: AudioStreamPlayer = $BackgroundMusic
@onready var background_image: TextureRect = $BackgroundImage
@onready var scroll_container: ScrollContainer = $ScrollContainer
@onready var map_container: Control = $ScrollContainer/MapContainer
@onready var path_drawer: Line2D = $ScrollContainer/MapContainer/PathDrawer

# =============================================================================
# 3. STATE VARIABLES
# =============================================================================
const QuizRunnerScene = preload("res://scenes/components/quiz/QuizRunner.tscn")
#var curriculum_data: Dictionary = {}
var node_positions_map = {}
var is_dragging = false
var drag_start_position = Vector2.ZERO
var drag_start_scroll = 0.0

# =============================================================================
# 4. GODOT LIFECYCLE
# =============================================================================

func _ready():
	# 1. تحميل جميع بيانات الخرائط من ملف JSON
	#if not load_curriculum_data():
		#printerr("CurriculumMap: Failed to load or parse curriculum data. Scene will be empty.")
		#return
	
	# 2. عرض المستوى المحدد (حالياً المستوى "1" بشكل افتراضي)
	populate_map_for_level()
	scroll_container.gui_input.connect(_on_scroll_container_gui_input)

# =============================================================================
# 5. CORE LOGIC
# =============================================================================

# دالة تقرأ ملف JSON وتخزن بياناته
#func load_curriculum_data() -> bool:
	#if not FileAccess.file_exists(CURRICULUM_JSON_PATH):
		#printerr("File not found: ", CURRICULUM_JSON_PATH)
		#return false
	#
	#var file = FileAccess.open(CURRICULUM_JSON_PATH, FileAccess.READ)
	#var content = file.get_as_text()
	#
	#var json = JSON.new()
	#var error = json.parse(content)
	#if error != OK:
		#printerr("JSON Parse Error in curriculum map: ", json.get_error_message())
		#return false
		#
	#curriculum_data = json.get_data()
	#return true

# الدالة المحورية: تقوم بملء الخريطة بمراحل المستوى المحدد
func populate_map_for_level():
	# --- 1. تنظيف البيانات القديمة ---
	# مسح الأزرار القديمة فقط، مع الإبقاء على PathDrawer
	for child in map_container.get_children():
		if child != path_drawer:
			child.queue_free()
	# مسح النقاط القديمة من الخطوط ومواضع الأزرار
	path_drawer.clear_points()
	node_positions_map.clear()
	# --- 2. تحميل بيانات المستوى ---
	#var level_data = curriculum_data.get("levels", {}).get(level_id)
	if level_data == null or level_data.is_empty(): # <--- تحقق محسن
		print("CurriculumMap: No level_data provided. Map will be empty.")
		return
		
	# --- 3. تحديث الخلفية والموسيقى (وظيفة حالية) ---
	# ملاحظة: تأكد من أن المسارات في JSON صحيحة
	var bg_image_path = level_data.get("background_image", "")
	if not bg_image_path.is_empty():
		background_image.texture = load(bg_image_path)
	
	#var bg_music_path = level_data.get("background_music", "")
	#if not bg_music_path.is_empty():
		# بدلاً من تشغيل الصوت مباشرة، نطلب من AudioManager تشغيله
		#var music_stream = load(bg_music_path)
		#AudioManager.play_music(music_stream)
		
	# --- 4. إنشاء الأزرار وتخزين مواضعها ---
	# متغيرات لحساب الحجم الديناميكي (وظيفة حالية)
	var max_x_position = 0.0
	var map_nodes_count = 0
	# المرور على كل مرحلة (node) في بيانات المستوى
	for node_info in level_data.get("nodes", []):
		var map_node = MapNodeButtonScene.instantiate()
		
		
		# --- الجزء الجديد: التحقق من حالة القفل ---
		var required_node = node_info.get("unlock_requires", "")
		var is_locked = false
		# إذا كانت المرحلة تتطلب إنجاز مرحلة سابقة...
		if not required_node.is_empty():
			# ... تحقق مما إذا كانت تلك المرحلة السابقة لم تنجز بعد
			if not PlayerProgress.is_node_completed(required_node):
				is_locked = true
		# أضف حالة القفل إلى بيانات المرحلة قبل تمريرها للزر
		node_info["is_locked"] = is_locked
		# -----------------------------------------
		# حساب الموضع الفعلي (وظيفة حالية)
		var relative_pos = node_info.get("position", {"x": 0.5, "y": 0.5})
		var temp_map_width = get_viewport_rect().size.x * 2 # عرض مبدئي كبير
		var temp_map_height = get_viewport_rect().size.y
		var target_pos = Vector2(temp_map_width * relative_pos.x, temp_map_height * relative_pos.y)
		map_node.position = target_pos
		# إعداد الزر وربط إشارته (وظيفة حالية)
		map_node.setup(node_info)
		map_node.node_pressed.connect(_on_map_node_pressed)
		# إضافة الزر إلى حاوية الخريطة
		map_container.add_child(map_node)
		# نستخدم node_id كمفتاح، وموضع مركز الزر كقيمة
		node_positions_map[node_info.get("node_id")] = map_node.position + (map_node.size / 2.0)
		
		# تحديث متغيرات الحجم الديناميكي (وظيفة حالية)
		max_x_position = max(max_x_position, target_pos.x + map_node.size.x)
		map_nodes_count += 1
	# --- 5. رسم المسارات (الوظيفة الجديدة) ---
	# نمر على المسارات بعد إنشاء جميع الأزرار وتخزين مواضعها
	for path_info in level_data.get("paths", []):
		var path_nodes = path_info.get("nodes", [])
		if path_nodes.size() < 2:
			continue # لا يمكن رسم مسار من نقطة واحدة

		# إعداد خصائص الخط من JSON
		path_drawer.width = path_info.get("width", 10.0)
		path_drawer.default_color = Color(path_info.get("color", "#a8a8a8"))
		
		# إضافة النقاط إلى Line2D بالترتيب
		for node_id in path_nodes:
			if node_positions_map.has(node_id):
				path_drawer.add_point(node_positions_map[node_id])
			else:
				print("Warning: Node ID '", node_id, "' in path not found in map nodes.")
	# --- 6. ضبط حجم الخريطة للسكرول (وظيفة حالية) ---
	if map_nodes_count == 0:
		map_container.custom_minimum_size.x = get_viewport_rect().size.x
	else:
		map_container.custom_minimum_size.x = max_x_position + 200 # هامش إضافي
		
	map_container.custom_minimum_size.y = get_viewport_rect().size.y
	# تحديث الحجم في الإطار التالي لضمان عمل السكرول
	map_container.set_deferred("size", map_container.custom_minimum_size)
	# إعادة السكرول إلى البداية
	scroll_container.scroll_horizontal = 0


func _on_scroll_container_gui_input(event: InputEvent):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.is_pressed():
				is_dragging = true
				drag_start_position = event.position
				drag_start_scroll = scroll_container.scroll_horizontal
			else:
				is_dragging = false
		
	if event is InputEventMouseMotion:
		if is_dragging:
			var drag_delta = event.position.x - drag_start_position.x
			scroll_container.scroll_horizontal = drag_start_scroll - drag_delta
	
	if event is InputEventMouseMotion:
		if is_dragging:
			# أثناء السحب: احسب الفرق وحرك السكرول
			var drag_delta = event.position.x - drag_start_position.x
			scroll_container.scroll_horizontal = drag_start_scroll - drag_delta

# =============================================================================
# 6. SIGNAL HANDLERS
# =============================================================================

# دالة يتم استدعاؤها عند الضغط على أي زر مرحلة على الخريطة
func _on_map_node_pressed(node_data: Dictionary):
	print("Node pressed: ", node_data)
	# بمجرد الضغط على الزر (وهو غير مقفول)، نعتبر المرحلة مكتملة.
	var node_id = node_data.get("node_id", "")
	if not node_id.is_empty():
		PlayerProgress.complete_node(node_id)
	# --------------------------
	var node_type = node_data.get("type", "")
	# بناءً على نوع المرحلة، انتقل إلى المشهد المناسب
	match node_type:
		"reading":
			var lesson_id = node_data.get("lesson_id", "")
			if not lesson_id.is_empty():
				# جلب بيانات الدرس وتمريرها
				var lesson_data = DataManager.get_reading_lesson_by_id(lesson_id)
				if not lesson_data.is_empty():
					CurrentSession.selected_lesson_data = lesson_data
					get_tree().change_scene_to_file("res://scenes/ReadingScene.tscn")
				else:
					printerr("Could not find reading lesson with id: ", lesson_id)

		"typing":
			var lesson_id = node_data.get("lesson_id", "")
			if not lesson_id.is_empty():
				var lesson_data = DataManager.get_lesson_by_id(lesson_id)
				if not lesson_data.is_empty():
					CurrentSession.selected_lesson_data = lesson_data
					get_tree().change_scene_to_file("res://scenes/LessonScene.tscn")
				else:
					printerr("Could not find typing lesson with id: ", lesson_id)
		
		"quiz":
			print("Quiz node selected. Scene not implemented yet.")
			# get_tree().change_scene_to_file("res://scenes/QuizScene.tscn")
			var quiz_id = node_data.get("quiz_id", "") # تأكد من أن هذا الحقل موجود في JSON
			if not quiz_id.is_empty():
				# 1. حفظ الـ ID الذي سنستخدمه في المشهد التالي
				CurrentSession.selected_quiz_id = quiz_id
				# 2. الانتقال الكامل إلى مشهد الاختبار (بدون إنشاء نسخة أو تمرير بيانات)
				get_tree().change_scene_to_file("res://scenes/components/quiz/QuizScene.tscn")
			else:
				printerr("Quiz node pressed, but no 'quiz_id' found in node_data.")
					
		"video":
			var lesson_id = node_data.get("lesson_id", "")
			if not lesson_id.is_empty():
				# --- التعديل هنا: استخدم الدالة الجديدة ---
				var lesson_data = DataManager.get_video_lesson_by_id(lesson_id)
				if not lesson_data.is_empty():
					CurrentSession.selected_lesson_data = lesson_data
					get_tree().change_scene_to_file("res://scenes/VideoScene.tscn")
				# لا حاجة لـ else هنا، لأن الدالة الجديدة تطبع الخطأ بنفسها
					
		"boss_level":
			print("Boss level selected. Scene not implemented yet.")
			var lesson_id = node_data.get("lesson_id", "")
			if not lesson_id.is_empty():
				var lesson_data = DataManager.get_lesson_by_id(lesson_id)
				if not lesson_data.is_empty():
					CurrentSession.selected_lesson_data = lesson_data
					get_tree().change_scene_to_file("res://scenes/LessonScene.tscn")
				else:
					printerr("Could not find typing lesson with id: ", lesson_id)
		_:
			printerr("Unknown node type: ", node_type)
