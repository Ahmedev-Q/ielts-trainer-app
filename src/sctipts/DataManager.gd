# DataManager.gd
# المسؤول عن تحميل وإدارة جميع بيانات اللعبة من الملفات.
extends Node

const CURRICULUM_JSON_PATH = "res://data/json/curriculum_map.json"
const LESSONS_JSON_PATH = "res://data/json/typing_lessons.json"
const READING_LESSONS_PATH = "res://data/json/reading_lessons.json"
const VIDEO_LESSONS_PATH = "res://data/json/video_lessons.json"
# مسار ملف الكلمات. هذا يطبق مبدأ "مركزية المسارات".
const WORDS_CSV_PATH = "res://data/words/words.csv"
# قاموس لتخزين الدروس بعد تحميلها.
# الهيكل: {"1": [درس1, درس2], "2": [درس3], ...}
var lessons_by_level = {}
# قاموس لتخزين جميع الكلمات بعد تحميلها.
# الهيكل: {"noun": ["apple", "book"], "verb": ["run", "eat"], ...}
var words_by_category = {}
# ... (الكود الحالي لـ lessons_by_level و words_by_category) ...
var reading_lessons_by_level = {}
var video_lessons_data = {}
var curriculum_data: Dictionary = {}

func _ready():
	load_all_data()

# دالة مركزية لتحميل جميع بيانات اللعبة.
func load_all_data():
	# تحميل الدروس
	var lessons_loaded = load_typing_lessons_from_json()
	if not lessons_loaded:
		print("ERROR: Failed to load lessons from JSON.")
	else:
		print("Lessons loaded successfully.")
	
	var reading_lessons_loaded = load_reading_lessons_from_json()
	if not reading_lessons_loaded:
		print("ERROR: Failed to load reading lessons.")
	else:
		print("Reading lessons loaded successfully.")
		
	# تحميل الكلمات
	var words_loaded = load_words_from_csv()
	if not words_loaded:
		# هذا يطبق مبدأ "التعامل المرن مع الأخطاء".
		print("ERROR: Failed to load words from CSV. Word generation will not work.")
	else:
		print("Words loaded successfully. Total categories: ", words_by_category.size())
		
	var video_lessons_loaded = load_video_lessons_from_json()
	if not video_lessons_loaded:
		print("ERROR: Failed to load video lessons.")
	else:
		print("Video lessons loaded successfully.")
		
	var curriculum_loaded = load_curriculum_data()
	if not curriculum_loaded:
		print("ERROR: Failed to load curriculum map data.")
	else:
		print("Curriculum map data loaded successfully.")

	load_curriculum_data()

	# لاحقًا، سنضيف هنا دوال تحميل الدروس والقصص
	# load_lessons()
	# load_stories()
# دالة تقرأ ملف json وتحول بياناته إلى قاموس منظم.
func load_typing_lessons_from_json() -> bool:
	if not FileAccess.file_exists(LESSONS_JSON_PATH):
		printerr("File not found at path: ", LESSONS_JSON_PATH)
		return false

	var file = FileAccess.open(LESSONS_JSON_PATH, FileAccess.READ)
	var content = file.get_as_text()
	file.close()

	var json = JSON.new()
	var error = json.parse(content)
	if error != OK:
		printerr("JSON Parse Error: ", json.get_error_message(), " in ", LESSONS_JSON_PATH, " at line ", json.get_error_line())
		return false
	# تحويل بيانات JSON إلى قاموس الدروس الخاص بنا
	lessons_by_level = json.get_data()
	return true
	
func get_lessons_for_level(level: int) -> Array:
	var level_key = str(level)
	if lessons_by_level.has(level_key):
		return lessons_by_level[level_key]
	return []

func get_lesson_by_id(lesson_id: String) -> Dictionary:
	# lesson_id هو "1-1", "2-3", etc.
	var parts = lesson_id.split("-")
	if parts.size() != 2:
		return {}
		
	var level_key = parts[0]
	if lessons_by_level.has(level_key):
		for lesson in lessons_by_level[level_key]:
			if lesson.id == lesson_id:
				return lesson
	return {}

func load_reading_lessons_from_json() -> bool:
	if not FileAccess.file_exists(READING_LESSONS_PATH):
		printerr("File not found at path: ", READING_LESSONS_PATH)
		return false

	var file = FileAccess.open(READING_LESSONS_PATH, FileAccess.READ)
	var content = file.get_as_text()
	file.close()

	var json = JSON.new()
	var error = json.parse(content)
	if error != OK:
		printerr("JSON Parse Error: ", json.get_error_message(), " in ", READING_LESSONS_PATH, " at line ", json.get_error_line())
		return false
	
	reading_lessons_by_level = json.get_data()
	return true
	
func get_reading_lessons_for_level(level: int) -> Array:
	var level_key = "level_%d" % level
	if reading_lessons_by_level.has(level_key):
		return reading_lessons_by_level[level_key]
	return []

func get_reading_lesson_by_id(lesson_id: String) -> Dictionary:
	# lesson_id هو "reading-1-1", "reading-1-2", etc.
	var parts = lesson_id.split("-")
	if parts.size() != 3: return {}
		
	var level_key = "level_%s" % parts[1]
	if reading_lessons_by_level.has(level_key):
		for lesson in reading_lessons_by_level[level_key]:
			if lesson.id == lesson_id:
				return lesson
	return {}
	
# دالة تقرأ ملف CSV وتحول بياناته إلى قاموس منظم.
func load_words_from_csv() -> bool:
	var file = FileAccess.open(WORDS_CSV_PATH, FileAccess.READ)
	if not FileAccess.file_exists(WORDS_CSV_PATH) or file == null:
		printerr("File not found at path: ", WORDS_CSV_PATH)
		return false

	# قراءة السطر الأول الذي يحتوي على أسماء التصنيفات (Header)
	var headers = file.get_csv_line()
	if headers.is_empty():
		printerr("CSV file is empty or header is missing.")
		return false

	# تهيئة القاموس مع قوائم فارغة لكل تصنيف
	for category in headers:
		words_by_category[category] = []

	# المرور على بقية الأسطر في الملف
	while not file.eof_reached():
		var line_words = file.get_csv_line()
		# التأكد من أن السطر ليس فارغًا
		if line_words.size() == 1 and line_words[0] == "":
			continue
		
		# إضافة كل كلمة في السطر إلى التصنيف المناسب لها
		for i in range(min(headers.size(), line_words.size())):
			var word = line_words[i].strip_edges()
			if not word.is_empty():
				var category = headers[i]
				words_by_category[category].append(word)

	file.close()
	return true

# دالة بسيطة للحصول على كلمة عشوائية من تصنيف معين (سنستخدمها لاحقًا)
func get_random_word(category: String) -> String:
	if words_by_category.has(category) and not words_by_category[category].is_empty():
		return words_by_category[category].pick_random()
	return ""

# دالة تقوم بتصفية قاموس الكلمات بأكمله بناءً على الأحرف المسموح بها
# @param allowed_chars: مصفوفة من الأحرف التي اختارها المستخدم (e.g., ["a", "s", "d", "f"])
# @return: قاموس جديد بنفس بنية words_by_category ولكنه يحتوي فقط على الكلمات الصالحة
# الدالة الآن لا تصفي، بل ترتب الكلمات حسب الأولوية
func get_words_from_allowed_chars(allowed_chars: Array) -> Dictionary:
	var char_set = {}
	for charactar in allowed_chars:
		char_set[charactar.to_lower()] = true

	var prioritized_words_by_category = {}
	
	for category in words_by_category:
		var words_with_scores = []
		
		for word in words_by_category[category]:
			# حساب درجة الأولوية للكلمة
			var score = 0
			var unique_chars_in_word = {}
			for char_in_word in word:
				# نستخدم قاموس لضمان حساب الحرف المشترك مرة واحدة فقط
				if char_set.has(char_in_word.to_lower()) and not unique_chars_in_word.has(char_in_word.to_lower()):
					score += 1
					unique_chars_in_word[char_in_word.to_lower()] = true
			
			# إضافة الكلمة فقط إذا كانت تحتوي على حرف مشترك واحد على الأقل
			if score > 0:
				# نخزن الكلمة مع درجتها كقاموس صغير
				words_with_scores.append({"word": word, "score": score})
		
		# --- الجزء السحري: ترتيب الكلمات تنازليًا حسب الدرجة ---
		if not words_with_scores.is_empty():
			words_with_scores.sort_custom(func(a, b): return a.score > b.score)
		
		# استخلاص الكلمات المرتبة فقط وإضافتها للقاموس النهائي
		var sorted_words_only = []
		for item in words_with_scores:
			sorted_words_only.append(item.word)
			
		prioritized_words_by_category[category] = sorted_words_only
				
	return prioritized_words_by_category

func get_next_lesson_data(current_lesson_id: String) -> Dictionary:
	# 1. استخراج رقم المستوى من ID الدرس الحالي (مثال: "1-5" -> 1)
	var level_num_str = current_lesson_id.split("-")[0]
	if not level_num_str.is_valid_int():
		return {} # ID غير صالح
	var level_num = int(level_num_str)

	# 2. جلب جميع الدروس لنفس المستوى
	var lessons_in_level = get_lessons_for_level(level_num)
	if lessons_in_level.is_empty():
		return {}

	# 3. البحث عن الدرس الحالي وتحديد مؤشره (index)
	for i in range(lessons_in_level.size()):
		if lessons_in_level[i].id == current_lesson_id:
			# 4. التحقق مما إذا كان هناك درس تالٍ
			if i + 1 < lessons_in_level.size():
				# وجدنا الدرس التالي، قم بإرجاع بياناته
				print("DataManager: Next lesson for '", current_lesson_id, "' is '", lessons_in_level[i+1].id, "'")
				return lessons_in_level[i+1]
			else:
				# هذا هو آخر درس في المستوى
				print("DataManager: '", current_lesson_id, "' is the last lesson of the level.")
				return {} # لا يوجد درس تالٍ
	# لم يتم العثور على الدرس الحالي أصلًا
	return {}


# دالة جديدة ومستقلة لتحميل بيانات الفيديو من ملف JSON الخاص بها
func load_video_lessons_from_json() -> bool:
	if not FileAccess.file_exists(VIDEO_LESSONS_PATH):
		printerr("File not found at path: ", VIDEO_LESSONS_PATH)
		return false

	var file = FileAccess.open(VIDEO_LESSONS_PATH, FileAccess.READ)
	var content = file.get_as_text()
	file.close()

	var json = JSON.new()
	var error = json.parse(content)
	if error != OK:
		printerr("JSON Parse Error: ", json.get_error_message(), " in ", VIDEO_LESSONS_PATH, " at line ", json.get_error_line())
		return false
	
	video_lessons_data = json.get_data()
	return true

# دالة جديدة ومستقلة لجلب بيانات درس فيديو محدد بواسطة الـ ID
func get_video_lesson_by_id(lesson_id: String) -> Dictionary:
	if video_lessons_data.has(lesson_id):
		return video_lessons_data[lesson_id]
	
	printerr("DataManager: Video lesson with id '", lesson_id, "' not found.")
	return {}


func load_curriculum_data() -> bool:
	if not FileAccess.file_exists(CURRICULUM_JSON_PATH):
		printerr("File not found: ", CURRICULUM_JSON_PATH)
		return false
	
	var file = FileAccess.open(CURRICULUM_JSON_PATH, FileAccess.READ)
	var content = file.get_as_text()
	
	var json = JSON.new()
	var error = json.parse(content)
	if error != OK:
		printerr("JSON Parse Error in curriculum map: ", json.get_error_message())
		return false
		
	curriculum_data = json.get_data()
	return true

func get_full_curriculum_data() -> Dictionary:
	return curriculum_data
